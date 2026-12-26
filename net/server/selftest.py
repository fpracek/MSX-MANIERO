"""Self-test del protocollo livelli: server in-process (nessuna rete), store temporaneo."""
import struct
import tempfile

import levelserver as ls

tmp = tempfile.mkdtemp()
store = ls.Store(tmp)
ls.seed(store)
srv = ls.Server(store)
A = ("127.0.0.1", 5000)
rid = [0]


def req(op, payload):
    rid[0] += 1
    return srv.handle(bytes([op, rid[0]]) + payload, A)


# LIST
r = req(1, bytes([0]))
total, page, count = struct.unpack_from("<HBB", r, 3)
assert r[:3] == bytes([0x81, rid[0], 0]) and total == 5 and count == 5, r
print("LIST ok:", total, "livelli")

# tutti i livelli della campagna sono noti al server (CAMPAIGN_LEVELS = cp_n di src/campaign.asm), quello dopo no
for i, want in [(k, 0) for k in range(5)] + [(5, 6)]:
    r = req(0x22, ls.fixed("testuser", 12) + ls.fixed("TESTKEY-0123456", 16) + struct.pack("<HBB", 0x8000 | i, 1, 0))
    assert r[2] == want, (i, r)
print("START ok: livelli della campagna 1-5 accettati, 6 rifiutato")

# GET completo del livello 2 a pezzi da 128
off, blob = 0, b""
while True:
    r = req(2, struct.pack("<HHB", 2, off, 128))
    assert r[2] == 0
    lid, o, tot, n = struct.unpack_from("<HHHB", r, 3)
    blob += r[10:10 + n]
    off += n
    if off >= tot:
        break
assert ls.valid_blob(blob) and len(blob) == tot
print("GET ok:", len(blob), "byte, CRC valido")

# PUT con chiave sbagliata
r = req(3, ls.fixed("testuser", 12) + ls.fixed("SBAGLIATA", 16) + ls.fixed("x", 16) + struct.pack("<H", 10))
assert r[2] == 1
print("PUT con chiave errata rifiutato")

# PUT corretto
newblob = ls.make_blob(bytes(i & 255 for i in range(300)))
r = req(3, ls.fixed("testuser", 12) + ls.fixed("TESTKEY-0123456", 16) + ls.fixed("Mio livello", 16)
        + struct.pack("<H", len(newblob)))
assert r[2] == 0
upid = r[3]
for o in range(0, len(newblob), 128):
    part = newblob[o:o + 128]
    r = req(4, bytes([upid]) + struct.pack("<HB", o, len(part)) + part)
    assert r[2] == 0
r = req(5, bytes([upid]))
assert r[2] == 0
newid = struct.unpack_from("<H", r, 3)[0]
print("PUT ok: nuovo id", newid)

# titolo gia' presente (anche con maiuscole diverse): rifiutato
for t in ("Mio livello", "MIO LIVELLO", "cellar"):
    r = req(3, ls.fixed("testuser", 12) + ls.fixed("TESTKEY-0123456", 16) + ls.fixed(t, 16) + struct.pack("<H", len(newblob)))
    assert r[2] == 10, (t, r)
print("titolo duplicato rifiutato")

# PUT con CRC rotto
bad = bytearray(newblob)
bad[10] ^= 1
r = req(3, ls.fixed("testuser", 12) + ls.fixed("TESTKEY-0123456", 16) + ls.fixed("rotto", 16)
        + struct.pack("<H", len(bad)))
upid = r[3]
r = req(4, bytes([upid]) + struct.pack("<HB", 0, 200) + bytes(bad[:200]))
r = req(4, bytes([upid]) + struct.pack("<HB", 200, len(bad) - 200) + bytes(bad[200:]))
r = req(5, bytes([upid]))
assert r[2] == 2
print("PUT con CRC rotto rifiutato")

# LIST finale
r = req(1, bytes([0]))
assert struct.unpack_from("<H", r, 3)[0] == 6
# ---- classifiche ----
U = lambda n: ls.fixed(n, 12)
K = ls.fixed("TESTKEY-0123456", 16)
srv.store.users.update({"anna": "KEYANNA", "bob": "KEYBOB"})


clock = [1000.0]
srv.scores.clock = lambda: clock[0]              # orologio finto: il tempo "reale" lo decide il test


def start(user, key, level, cat, room=0):
    r = req(0x22, U(user) + ls.fixed(key, 16) + struct.pack("<HBB", level, cat, room))
    return r[2], struct.unpack_from("<I", r, 3)[0]


def score(user, key, level, cat, room, hz, frames, items, deaths, ticket=None, real=None):
    """START + (tempo reale trascorso) + SCORE. real=None: il tempo reale e' quello dichiarato + 4 s (jingle, salvataggio, rete)."""
    if ticket is None:
        ticket = start(user, key, level, cat, room)[1]
    clock[0] += frames / hz + 4 if real is None else real
    return req(0x20, U(user) + ls.fixed(key, 16) + struct.pack("<HBBBHBBI", level, cat, room, hz, frames, items, deaths, ticket))


C0 = 0x8000
r = score("anna", "SBAGLIATA", C0, 1, 0, 50, 3000, 10, 0)
assert r[2] == 1
r = score("anna", "KEYANNA", C0, 1, 0, 50, 10, 10, 0)           # troppo breve
assert r[2] == 11
r = score("anna", "KEYANNA", 0x8009, 1, 0, 50, 3000, 10, 0)     # livello inesistente
assert r[2] == 6
# anna: 60 s, 10 oggetti, 0 vite perse = 5000+1000-300 = 5700
r = score("anna", "KEYANNA", C0, 1, 0, 50, 3000, 10, 0)
st, (rank, total, pts, best) = r[2], struct.unpack_from("<HHHB", r, 3)
assert (st, rank, total, pts, best) == (0, 1, 1, 5700, 1), r
# bob: 40 s, 8 oggetti, 1 vita persa = 5000+800-400-200 = 5200 -> secondo
r = score("bob", "KEYBOB", C0, 1, 0, 60, 2400, 8, 1)
rank, total, pts, best = struct.unpack_from("<HHHB", r, 3)
assert (rank, total, pts, best) == (2, 2, 5200, 1), (rank, total, pts)
# bob migliora: 30 s, 12 oggetti, 0 vite = 5000+1200-150 = 6050 -> primo; un risultato peggiore non toglie il record
r = score("bob", "KEYBOB", C0, 1, 0, 60, 1800, 12, 0)
assert struct.unpack_from("<HHHB", r, 3) == (1, 2, 6050, 1)
r = score("bob", "KEYBOB", C0, 1, 0, 60, 4000, 1, 3)
assert struct.unpack_from("<HHHB", r, 3) == (1, 2, 6050, 0)      # il record migliore resta
# TOP
r = req(0x21, struct.pack("<HBB", C0, 1, 0))
total, n = struct.unpack_from("<HB", r, 3)
assert (r[2], total, n) == (0, 2, 2) and len(r) == 6 + 2 * 19, (r[:6], len(r))
assert ls.unfix(r[6:18]) == "bob" and struct.unpack_from("<H", r, 18)[0] == 6050
assert tuple(r[20:25]) == (0, 30, 0, 12, 0)                     # 0:30.0, 12 oggetti, 0 vite
assert ls.unfix(r[25:37]) == "anna"
# coppia online: due macchine, stessa stanza e stessi risultati
rA = score("anna", "KEYANNA", C0 + 1, 3, 7, 50, 2500, 20, 0)
rB = score("bob", "KEYBOB", C0 + 1, 3, 7, 50, 2500, 20, 0)
assert struct.unpack_from("<HHH", rA, 3)[:2] == (1, 1) and struct.unpack_from("<HHH", rB, 3)[:2] == (1, 1)
r = req(0x21, struct.pack("<HBB", C0 + 1, 2, 0))
assert struct.unpack_from("<HB", r, 3) == (1, 1) and ls.unfix(r[6:18]) == "anna+bob", r
# coppia locale
r = score("anna", "KEYANNA", C0 + 2, 2, 0, 50, 2000, 5, 0)
r = req(0x21, struct.pack("<HBB", C0 + 2, 2, 0))
assert struct.unpack_from("<HB", r, 3) == (1, 1) and ls.unfix(r[6:18]) == "anna+2P", r
# livello del server (id 1) e classifica pubblicabile in HTML
r = score("anna", "KEYANNA", 1, 1, 0, 50, 2000, 3, 1)
assert r[2] == 0
import scores as sc
html = sc.render_html(srv.scores.export(srv.titles()))
assert "Campaign level 1" in html and "bob" in html
# ---- certificazione dei tempi ----
assert start("anna", "SBAGLIATA", C0, 1)[0] == 1
assert start("anna", "KEYANNA", 0x8009, 1)[0] == 6
r = score("anna", "KEYANNA", C0 + 3, 1, 0, 50, 3000, 10, 0, ticket=0)                        # senza ticket
assert r[2] == 12, r
st, tk = start("anna", "KEYANNA", C0 + 3, 1)
assert st == 0 and tk != 0
r = score("anna", "KEYANNA", C0 + 3, 1, 0, 50, 3000, 10, 0, ticket=tk, real=60 + 4)           # ticket buono
assert r[2] == 0, r
r = score("anna", "KEYANNA", C0 + 3, 1, 0, 50, 3000, 10, 0, ticket=tk, real=64)               # ticket gia' usato
assert r[2] == 12, r
st, tk = start("anna", "KEYANNA", C0 + 3, 1)
r = score("bob", "KEYBOB", C0 + 3, 1, 0, 50, 3000, 10, 0, ticket=tk, real=64)                 # ticket di un altro utente
assert r[2] == 12, r
st, tk = start("anna", "KEYANNA", C0 + 3, 1)
r = score("anna", "KEYANNA", C0 + 2, 1, 0, 50, 3000, 10, 0, ticket=tk, real=64)               # ticket di un altro livello
assert r[2] == 12, r
st, tk = start("anna", "KEYANNA", C0 + 3, 1)
r = score("anna", "KEYANNA", C0 + 3, 1, 0, 50, 3000, 10, 0, ticket=tk, real=200)              # tempo inventato: dichiara 60 s ma ne sono passati 200
assert r[2] == 13, r
st, tk = start("anna", "KEYANNA", C0 + 3, 1)
r = score("anna", "KEYANNA", C0 + 3, 1, 0, 50, 3000, 10, 0, ticket=tk, real=20)               # emulazione accelerata: 60 s di gioco in 20 reali
assert r[2] == 13, r
st, tk = start("anna", "KEYANNA", C0 + 3, 1)
r = score("anna", "KEYANNA", C0 + 3, 1, 0, 50, 3000, 10, 0, ticket=tk, real=60 + 7)           # dentro la tolleranza (avvio + rete)
assert r[2] == 0, r
st, tk = start("anna", "KEYANNA", C0 + 3, 1)
r = score("anna", "KEYANNA", C0 + 3, 1, 0, 50, 3000, 10, 0, ticket=tk, real=60 + 12)          # 12 s di troppo: respinto
assert r[2] == 13, r
for i in range(20):                                                                           # al massimo 16 ticket aperti per utente
    start("bob", "KEYBOB", C0, 1)
assert sum(1 for t in srv.scores.tickets.values() if t["user"] == "bob") == 16
print("certificazione ok")

print("classifiche ok")

print("self-test: TUTTO OK")
