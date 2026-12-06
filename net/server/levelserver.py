"""Server UDP dei livelli per MSXMAKER (solo libreria standard).

Protocollo (tutti i numeri a piu' byte sono little-endian, stringhe a larghezza fissa
riempite con 0). Ogni risposta = codice richiesta | 0x80, poi lo stesso rid.

  01 LIST   : 01 rid page
     -> 81 rid status total2 page count  (count record da 22 byte)
        record: id2 size2 title16 rating1 flags1
  02 GET    : 02 rid id2 off2 maxlen
     -> 82 rid status id2 off2 total2 len data[len]
  03 PUTBEG : 03 rid user12 key16 title16 size2
     -> 83 rid status upid
  04 PUTCHK : 04 rid upid off2 len data[len]
     -> 84 rid status
  05 PUTEND : 05 rid upid
     -> 85 rid status newid2

Gioco in due da remoto (relay, nessun stato di gioco sul server):
  10 JOIN   : 10 rid room
     -> 90 rid status slot nplayers      (slot 0/1; stanza piena = status 8)
  11 INPUT  : 11 room slot frame2 n in[n]   (n tasti, l'ultimo e' del fotogramma 'frame', i precedenti sono
              ritrasmissioni ridondanti); NESSUNA risposta: il server lo inoltra all'altro giocatore come
     -> 93 slot frame2 n in[n]
  12 PING   : 12 rid payload...  -> 92 rid payload... (eco, per misurare la latenza)
  Una stanza si libera dopo 120 s senza traffico; un giocatore muto da 15 s lascia il posto a chi si unisce.

Classifiche per livello (scores.py: punti = 5000 + 100 a oggetto - 400 a vita persa - 5 a secondo):
  22 START  : 22 rid user12 key16 level2 cat1 room1          (ticket all'avvio del livello: certifica il tempo)
     -> A2 rid status ticket4
  20 SCORE  : 20 rid user12 key16 level2 cat1 room1 hz1 frames2 items1 deaths1 ticket4
              cat: 1 solo, 2 coppia sullo stesso computer, 3 coppia online (room = stanza); hz = 50/60; level: bit15 = campagna
     -> A0 rid status rank2 total2 points2 newbest1
  21 TOP    : 21 rid level2 cat1 page1   (cat 1 = soli, 2 = coppie; 8 voci per pagina)
     -> A1 rid status total2 count1 + count record da 19 byte: name12 points2 min1 sec1 tenth1 items1 deaths1

status: 0 ok, 1 autenticazione, 2 formato, 3 troppo grande, 4 upload sconosciuto, 10 titolo gia' presente (senza distinzione
fra maiuscole e minuscole),
        5 offset fuori sequenza, 6 livello inesistente, 7 limite utente, 9 richiesta errata, 11 partita non plausibile (troppo breve),
        12 ticket mancante/non valido/gia' usato, 13 tempo non coerente con l'orologio del server

Un livello e' un blob opaco: "LV" ... CRC16 (CCITT-FALSE, little-endian) negli ultimi 2 byte.
Nota di sicurezza: UDP in chiaro, la chiave viaggia in chiaro (da sostituire con
challenge-response prima di un uso pubblico).
"""
import json
import os
import socket
import struct
import sys
import time

import scores

HOST = "127.0.0.1"
PORT = 9100
HERE = os.path.dirname(os.path.abspath(__file__))
STORE = os.path.join(HERE, "store")
MAX_SIZE = 4096
PAGE = 6
MAX_PER_USER = 50
UPLOAD_TTL = 60
ROOM_TTL = 120
CAMPAIGN_LEVELS = 4        # livelli fissi della campagna (src/campaign.asm cp_n)
STALE = 15                 # secondi senza traffico dopo i quali un giocatore puo' essere sostituito


def crc16(data: bytes) -> int:
    crc = 0xFFFF
    for b in data:
        crc ^= b << 8
        for _ in range(8):
            crc = ((crc << 1) ^ 0x1021) & 0xFFFF if crc & 0x8000 else (crc << 1) & 0xFFFF
    return crc


def valid_blob(blob: bytes) -> bool:
    return (len(blob) >= 6 and blob[:2] == b"LV"
            and crc16(blob[:-2]) == int.from_bytes(blob[-2:], "little"))


def make_blob(payload: bytes) -> bytes:
    body = b"LV" + payload
    return body + crc16(body).to_bytes(2, "little")


def fixed(s: str, n: int) -> bytes:
    return s.encode("latin-1", "replace")[:n].ljust(n, b"\0")


def unfix(b: bytes) -> str:
    return b.split(b"\0", 1)[0].decode("latin-1")


class Store:
    def __init__(self, root):
        self.root = root
        os.makedirs(root, exist_ok=True)
        self.index_path = os.path.join(root, "index.json")
        self.users_path = os.path.join(root, "users.json")
        self.index = json.load(open(self.index_path)) if os.path.exists(self.index_path) else {}
        self.users = json.load(open(self.users_path)) if os.path.exists(self.users_path) else {}

    def save_index(self):
        json.dump(self.index, open(self.index_path, "w"), indent=1)

    def blob_path(self, lid):
        return os.path.join(self.root, "%05d.lvl" % lid)

    def next_id(self):
        return max([int(k) for k in self.index] + [0]) + 1

    def add(self, title, author, blob):
        lid = self.next_id()
        open(self.blob_path(lid), "wb").write(blob)
        self.index[str(lid)] = {"title": title, "author": author, "size": len(blob),
                                "rating": 0, "time": int(time.time())}
        self.save_index()
        return lid


class Server:
    def __init__(self, store, log=None):
        self.store = store
        self.uploads = {}          # (addr, upid) -> dict
        self.log = log or (lambda *a: None)
        self.rooms = {}            # room -> {"addr": [a0, a1], "t": ultimo traffico}
        self.out = []              # pacchetti da inviare ad altri indirizzi: (addr, bytes)
        self.scores = scores.Scores(store.root)

    # ---- gestori ----
    def handle(self, data: bytes, addr):
        if len(data) < 2:
            return None
        op, rid = data[0], data[1]
        fn = {1: self.h_list, 2: self.h_get, 3: self.h_putbeg,
              4: self.h_putchk, 5: self.h_putend, 0x10: self.h_join,
              0x11: self.h_input, 0x12: self.h_ping,
              0x20: self.h_score, 0x21: self.h_top, 0x22: self.h_start}.get(op)
        if not fn:
            return bytes([op | 0x80, rid, 9])
        try:
            return fn(op, rid, data, addr)
        except (struct.error, IndexError):
            return bytes([op | 0x80, rid, 9])

    def h_list(self, op, rid, d, addr):
        page = d[2]
        ids = sorted(int(k) for k in self.store.index)
        chunk = ids[page * PAGE:(page + 1) * PAGE]
        out = bytearray([0x81, rid, 0])
        out += struct.pack("<HBB", len(ids), page, len(chunk))
        for lid in chunk:
            e = self.store.index[str(lid)]
            out += struct.pack("<HH", lid, e["size"]) + fixed(e["title"], 16)
            out += bytes([e.get("rating", 0) & 255, 0])
        return bytes(out)

    def h_get(self, op, rid, d, addr):
        lid, off, maxlen = struct.unpack_from("<HHB", d, 2)
        e = self.store.index.get(str(lid))
        if not e:
            return bytes([0x82, rid, 6])
        blob = open(self.store.blob_path(lid), "rb").read()
        maxlen = max(1, min(maxlen, 200))
        part = blob[off:off + maxlen]
        return bytes([0x82, rid, 0]) + struct.pack("<HHHB", lid, off, len(blob), len(part)) + part

    # ---- relay per il gioco in due ----
    def room_get(self, room, create):
        now = time.time()
        for k in [k for k, v in self.rooms.items() if now - v["t"] > ROOM_TTL]:
            del self.rooms[k]
        if room not in self.rooms and create:
            self.rooms[room] = {"addr": [None, None], "seen": [0, 0], "t": now}
        return self.rooms.get(room)

    def h_join(self, op, rid, d, addr):
        room = d[2]
        r = self.room_get(room, True)
        now = r["t"] = time.time()
        if addr in r["addr"]:
            slot = r["addr"].index(addr)
        else:
            for i in (0, 1):                # un giocatore sparito (nessun traffico da STALE s) lascia il posto
                if r["addr"][i] and now - r["seen"][i] > STALE:
                    r["addr"][i] = None
            if None in r["addr"]:
                slot = r["addr"].index(None)
                r["addr"][slot] = addr
            else:
                return bytes([0x90, rid, 8, 0, 2])
        r["seen"][slot] = now
        return bytes([0x90, rid, 0, slot, sum(1 for a in r["addr"] if a)])

    def h_input(self, op, rid, d, addr):
        # rid = numero di stanza in questo pacchetto: 11 room slot frame2 n in[n]
        room, slot = d[1], d[2]
        r = self.room_get(room, False)
        if not r or slot > 1 or r["addr"][slot] != addr:
            return None
        r["t"] = r["seen"][slot] = time.time()
        peer = r["addr"][1 - slot]
        if peer:
            n = d[5]
            self.out.append((peer, bytes([0x93, slot]) + d[3:6] + d[6:6 + n]))
        return None

    def h_ping(self, op, rid, d, addr):
        return bytes([0x92]) + d[1:]

    # ---- classifiche ----
    def level_labels(self):
        return {"C%d" % i for i in range(CAMPAIGN_LEVELS)} | {"S%s" % k for k in self.store.index}

    def h_start(self, op, rid, d, addr):
        user = unfix(d[2:14])
        key = unfix(d[14:30])
        level, cat, room = struct.unpack_from("<HBB", d, 30)
        if not self.authed(user, key):
            return bytes([0xA2, rid, 1, 0, 0, 0, 0])
        if cat not in (1, 2, 3):
            return bytes([0xA2, rid, 2, 0, 0, 0, 0])
        if scores.level_label(level) not in self.level_labels():
            return bytes([0xA2, rid, 6, 0, 0, 0, 0])
        t = self.scores.start(user, level, cat)
        self.log("start %s %s cat=%d" % (user, scores.level_label(level), cat))
        return bytes([0xA2, rid, 0]) + struct.pack("<I", t)

    def h_score(self, op, rid, d, addr):
        user = unfix(d[2:14])
        key = unfix(d[14:30])
        level, cat, room, hz, frames, items, deaths, ticket = struct.unpack_from("<HBBBHBBI", d, 30)
        if not self.authed(user, key):
            return bytes([0xA0, rid, 1, 0, 0, 0, 0, 0, 0])
        st, rank, total, points, best = self.scores.submit(user, level, cat, room, hz, frames, items, deaths,
                                                           labels=self.level_labels(), ticket=ticket)
        self.log("score %s %s cat=%d f=%d i=%d d=%d -> st=%d rank=%d/%d pts=%d"
                 % (user, scores.level_label(level), cat, frames, items, deaths, st, rank, total, points))
        return bytes([0xA0, rid, st]) + struct.pack("<HHHB", rank, total, points, best)

    def h_top(self, op, rid, d, addr):
        level, cat, page = struct.unpack_from("<HBB", d, 2)
        if scores.level_label(level) not in self.level_labels():
            return bytes([0xA1, rid, 6, 0, 0, 0])
        total, rows = self.scores.top_page(level, cat, page)
        return bytes([0xA1, rid, 0]) + struct.pack("<HB", total, len(rows)) + b"".join(rows)

    def titles(self):
        t = {"C%d" % i: "Campaign level %d" % (i + 1) for i in range(CAMPAIGN_LEVELS)}
        t.update({"S%s" % k: e["title"] for k, e in self.store.index.items()})
        return t

    def authed(self, user, key):
        return self.store.users.get(user) == key

    def h_putbeg(self, op, rid, d, addr):
        user = unfix(d[2:14])
        key = unfix(d[14:30])
        title = unfix(d[30:46])
        (size,) = struct.unpack_from("<H", d, 46)
        if not self.authed(user, key):
            return bytes([0x83, rid, 1, 0])
        if size > MAX_SIZE or size < 6:
            return bytes([0x83, rid, 3, 0])
        if self.title_taken(title):
            return bytes([0x83, rid, 10, 0])
        mine = sum(1 for e in self.store.index.values() if e["author"] == user)
        if mine >= MAX_PER_USER:
            return bytes([0x83, rid, 7, 0])
        now = time.time()
        self.uploads = {k: v for k, v in self.uploads.items() if now - v["t"] < UPLOAD_TTL}
        upid = 1
        while (addr, upid) in self.uploads:
            upid += 1
        self.uploads[(addr, upid)] = {"user": user, "title": title, "size": size,
                                      "buf": bytearray(), "t": now}
        return bytes([0x83, rid, 0, upid])

    def title_taken(self, title):
        t = title.strip().casefold()
        return any(e["title"].strip().casefold() == t for e in self.store.index.values())

    def h_putchk(self, op, rid, d, addr):
        upid = d[2]
        off, n = struct.unpack_from("<HB", d, 3)
        up = self.uploads.get((addr, upid))
        if not up:
            return bytes([0x84, rid, 4])
        if off < len(up["buf"]):          # ritrasmissione: gia' ricevuto
            return bytes([0x84, rid, 0])
        if off != len(up["buf"]):
            return bytes([0x84, rid, 5])
        up["buf"] += d[6:6 + n]
        up["t"] = time.time()
        return bytes([0x84, rid, 0])

    def h_putend(self, op, rid, d, addr):
        upid = d[2]
        up = self.uploads.get((addr, upid))
        if not up:
            return bytes([0x85, rid, 4, 0, 0])
        if len(up["buf"]) != up["size"] or not valid_blob(bytes(up["buf"])):
            del self.uploads[(addr, upid)]
            return bytes([0x85, rid, 2, 0, 0])
        if self.title_taken(up["title"]):          # (un altro giocatore ha pubblicato lo stesso titolo nel frattempo)
            del self.uploads[(addr, upid)]
            return bytes([0x85, rid, 10, 0, 0])
        lid = self.store.add(up["title"], up["user"], bytes(up["buf"]))
        del self.uploads[(addr, upid)]
        return bytes([0x85, rid, 0]) + struct.pack("<H", lid)


def seed(store):
    """Livelli di esempio + utente di prova (valori segnaposto)."""
    if not store.users:
        store.users = {"testuser": "TESTKEY-0123456"}
        json.dump(store.users, open(store.users_path, "w"), indent=1)
    try:
        from seedlevels import SEED
    except ImportError:                    # senza il file dei livelli: segnaposto non giocabili
        SEED = [(t, make_blob(bytes(range(256)) * 2)) for t in ("Starter Meadow", "Crystal Cave", "Castle Gate")]
    # i livelli "server" di vecchie versioni (formato non piu' valido) vengono sostituiti da quelli attuali
    titles = {t for t, _ in SEED}
    for k in [k for k, e in store.index.items() if e["author"] == "server" and e["title"] not in titles]:
        try:
            os.remove(store.blob_path(int(k)))
        except OSError:
            pass
        del store.index[k]
    store.save_index()
    have = {e["title"] for e in store.index.values()}
    for title, blob in SEED:
        if title not in have:
            store.add(title, "server", blob)


def main():
    import argparse
    ap = argparse.ArgumentParser(description="Server UDP dei livelli di THE MANOR")
    ap.add_argument("host", nargs="?", default=HOST, help="indirizzo di ascolto (0.0.0.0 = tutte le interfacce)")
    ap.add_argument("ttl", nargs="?", type=float, default=0, help="secondi di vita (0 = per sempre)")
    ap.add_argument("--port", type=int, default=PORT)
    ap.add_argument("--store", default=STORE, help="cartella dei dati (livelli, utenti, classifiche)")
    ap.add_argument("--http", type=int, default=0, help="porta di una pagina web con le classifiche (0 = disattivata)")
    args = ap.parse_args()
    store = Store(args.store)
    seed(store)
    srv = Server(store)
    if args.http:
        scores.serve_http(srv, args.host, args.http)
        print("Classifiche su http://%s:%d/ (JSON: /api)" % (args.host, args.http), flush=True)
    sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    sock.bind((args.host, args.port))
    sock.settimeout(1.0)
    print("THE MANOR level server in ascolto su %s:%d (%d livelli, %d utenti). Ctrl+C per fermare."
          % (args.host, args.port, len(store.index), len(store.users)), flush=True)
    logf = open(os.path.join(HERE, "server.log"), "a")
    t0 = time.time()
    try:
        while args.ttl <= 0 or time.time() - t0 < args.ttl:
            try:
                data, addr = sock.recvfrom(1500)
            except socket.timeout:
                continue
            resp = srv.handle(data, addr)
            line = "%s %s op=%02X -> %s" % (time.strftime("%H:%M:%S"), addr, data[0] if data else 0,
                                            resp[:3].hex() if resp else None)
            logf.write(line + "\n")
            logf.flush()
            if resp:
                sock.sendto(resp, addr)
            for a, pkt in srv.out:
                sock.sendto(pkt, a)
            srv.out.clear()
    except KeyboardInterrupt:
        print("fermato")


if __name__ == "__main__":
    main()
