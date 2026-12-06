"""Classifiche per livello di THE MANOR (solo libreria standard).

Ogni partita finita con successo produce una "corsa": tempo, oggetti raccolti, vite perse. Il server calcola i punti
(il client non e' attendibile) e tiene, per ogni livello e per ogni categoria, la corsa migliore di ogni giocatore o coppia.

  livello  : u16. Bit 15 = livello della campagna (indice 0..3), altrimenti id del livello pubblicato sul server.
  categoria: 1 = solo, 2 = coppia (sullo stesso computer), 3 = coppia online (stanza di gioco in due).
             La classifica delle coppie (2) raccoglie le categorie 2 e 3.
  punti    : max(0, BASE + ITEM_PTS * oggetti - DEATH_PTS * vite_perse - decimi_di_secondo // 2)
             (5000 + 100 a oggetto - 400 a vita persa - 5 a secondo). A parita' di punti vince il tempo minore.

Certificazione dei tempi (ticket): all'avvio di un livello il gioco chiede un ticket (START); il server annota l'ora. Alla fine il
risultato deve riportare quel ticket (monouso, legato a utente, livello e categoria) e il tempo dichiarato deve combaciare con
l'orologio del server: i fotogrammi/hz non possono essere inferiori al tempo reale trascorso (meno CERT_LOW s e CERT_REL, che coprono
il jingle, il salvataggio e la rete dopo la vittoria) ne' superiori (piu' CERT_HIGH s). Senza ticket valido il risultato non entra in
classifica. Cosi' un tempo inventato, un replay rallentato (TAS) o un'emulazione accelerata non passano; oggetti e vite perse
restano dichiarati dal client (vedi docs/LEADERBOARD.md).

Coppie online: le due macchine fanno la stessa partita (lockstep) e mandano ciascuna la propria corsa con lo stesso numero di
stanza e gli stessi risultati. La prima viene registrata subito col solo nome; la seconda, entro PAIR_WINDOW secondi e
con gli stessi valori, completa la voce con il nome del partner.
"""
import json
import os
import secrets
import time

BASE = 5000
ITEM_PTS = 100
DEATH_PTS = 400
MIN_FRAMES = 150           # meno di ~3 s per un livello: non e' una partita vera
PAIR_WINDOW = 120
CERT_LOW = 8.0             # secondi: il tempo reale puo' superare quello dichiarato di tanto (avvio, jingle, salvataggio, rete)
CERT_REL = 0.02            # + 2% (deriva del clock dell'MSX / dell'emulatore)
CERT_HIGH = 3.0            # il tempo dichiarato non puo' superare quello reale piu' di cosi'
TICKET_TTL = 6 * 3600
MAX_TICKETS = 16           # ticket aperti per utente
ST_OK, ST_AUTH, ST_FORMAT = 0, 1, 2
ST_NOLEVEL, ST_IMPLAUSIBLE, ST_NOTICKET, ST_TIMEMISMATCH = 6, 11, 12, 13


def level_label(level):
    return "C%d" % (level & 0x7FFF) if level & 0x8000 else "S%d" % level


def calc_points(items, deaths, ds):
    return max(0, BASE + ITEM_PTS * items - DEATH_PTS * deaths - ds // 2)


def fmt_time(ds):
    return "%d:%02d.%d" % (ds // 600, (ds // 10) % 60, ds % 10)


def fixed(s, n):
    return s.encode("latin-1", "replace")[:n].ljust(n, b"\0")


class Scores:
    def __init__(self, root):
        self.path = os.path.join(root, "scores.json")
        # {"C0": {"1": {chiave: voce}, "2": {...}}}   voce = names, points, ds, items, deaths, t, runs
        self.data = json.load(open(self.path)) if os.path.exists(self.path) else {}
        self.pending = {}          # (livello, stanza, frames, oggetti, vite) -> (chiave della voce, utente, t)
        self.tickets = {}          # ticket -> {user, level, cat, t0}
        self.clock = time.time

    def save(self):
        tmp = self.path + ".tmp"
        json.dump(self.data, open(tmp, "w"), indent=1)
        os.replace(tmp, self.path)

    def board(self, level, cat):
        return self.data.setdefault(level_label(level), {}).setdefault("1" if cat == 1 else "2", {})

    def ranking(self, level, cat):
        b = self.board(level, cat)
        return sorted(b.values(), key=lambda e: (-e["points"], e["ds"], e["t"]))

    def start(self, user, level, cat):
        """Apre una corsa certificata: ritorna il ticket (u32 != 0)."""
        now = self.clock()
        self.tickets = {k: v for k, v in self.tickets.items() if now - v["t0"] < TICKET_TTL}
        mine = sorted((k for k, v in self.tickets.items() if v["user"] == user), key=lambda k: self.tickets[k]["t0"])
        for k in mine[:max(0, len(mine) - MAX_TICKETS + 1)]:
            del self.tickets[k]
        while True:
            t = secrets.randbits(32)
            if t and t not in self.tickets:
                break
        self.tickets[t] = {"user": user, "level": level, "cat": cat, "t0": now}
        return t

    def check_ticket(self, ticket, user, level, cat, hz, frames):
        """Ritorna (status, secondi reali). Il ticket si consuma comunque (monouso)."""
        tk = self.tickets.pop(ticket, None)
        if not tk or tk["user"] != user or tk["level"] != level or tk["cat"] != cat:
            return ST_NOTICKET, 0.0
        real = self.clock() - tk["t0"]
        claimed = frames / hz
        if claimed < real - CERT_LOW - CERT_REL * real or claimed > real + CERT_HIGH:
            return ST_TIMEMISMATCH, real
        return ST_OK, real

    def submit(self, user, level, cat, room, hz, frames, items, deaths, labels=None, now=None, ticket=None):
        """Registra una corsa. Ritorna (status, rank, totale, punti, nuovo_record).
        ticket=None: nessuna verifica (solo prove interne); altrimenti il tempo deve essere certificato."""
        now = now or self.clock()
        if cat not in (1, 2, 3) or hz not in (50, 60):
            return ST_FORMAT, 0, 0, 0, 0
        if frames < MIN_FRAMES:
            return ST_IMPLAUSIBLE, 0, 0, 0, 0
        if labels is not None and level_label(level) not in labels:
            return ST_NOLEVEL, 0, 0, 0, 0
        cert = None
        if ticket is not None:
            st, real = self.check_ticket(ticket, user, level, cat, hz, frames)
            if st != ST_OK:
                return st, 0, 0, 0, 0
            cert = round(real, 1)
        ds = frames * 10 // hz
        points = calc_points(items, deaths, ds)
        board = self.board(level, cat)
        names = [user]
        key = user
        if cat == 2:
            names = [user, "(local)"]
            key = user + "+(local)"
        elif cat == 3:
            self.pending = {k: v for k, v in self.pending.items() if now - v[2] < PAIR_WINDOW}
            pk = (level, room, frames, items, deaths)
            p = self.pending.get(pk)
            if p and p[1] != user and p[0] in board:
                entry = board[p[0]]                      # il partner e' gia' registrato: si completa la voce
                entry["names"] = sorted([p[1], user])
                newkey = "+".join(entry["names"])
                del board[p[0]]
                board[newkey] = entry
                del self.pending[pk]
                self.save()
                return self._answer(level, cat, entry, False)
            key = user + "+?"
            self.pending[pk] = (key, user, now)
        entry = board.get(key)
        new_best = entry is None or points > entry["points"] or (points == entry["points"] and ds < entry["ds"])
        if entry is None:
            entry = board[key] = {"names": names, "points": points, "ds": ds, "items": items,
                                  "deaths": deaths, "t": int(now), "runs": 0, "cert": cert}
        elif new_best:
            entry.update(points=points, ds=ds, items=items, deaths=deaths, t=int(now), cert=cert)
        entry["runs"] = entry.get("runs", 0) + 1
        self.save()
        return self._answer(level, cat, entry, new_best)

    def _answer(self, level, cat, entry, new_best):
        rk = self.ranking(level, cat)
        return ST_OK, rk.index(entry) + 1, len(rk), entry["points"], 1 if new_best else 0

    @staticmethod
    def label_of(entry):
        n = entry["names"]
        if len(n) == 1:
            return n[0][:12]
        if n[1] == "(local)":
            return n[0][:9] + "+2P"
        return (n[0][:5] + "+" + n[1][:5])[:12]

    def top_page(self, level, cat, page, per_page=8):
        rk = self.ranking(level, cat)
        part = rk[page * per_page:(page + 1) * per_page]
        out = []
        for e in part:
            ds = e["ds"]
            out.append(fixed(self.label_of(e), 12) + e["points"].to_bytes(2, "little")
                       + bytes([min(ds // 600, 255), (ds // 10) % 60, ds % 10, min(e["items"], 255),
                                min(e["deaths"], 255)]))
        return len(rk), out

    # ---- esportazione per la pagina web / la riga di comando ----
    def export(self, titles):
        res = {}
        for label, cats in sorted(self.data.items()):
            for cat, board in cats.items():
                rows = sorted(board.values(), key=lambda e: (-e["points"], e["ds"], e["t"]))
                res.setdefault(label, {})["solo" if cat == "1" else "pairs"] = [
                    {"rank": i + 1, "players": e["names"], "points": e["points"], "time": fmt_time(e["ds"]),
                     "items": e["items"], "deaths": e["deaths"], "runs": e.get("runs", 1),
                     "certified": e.get("cert") is not None}
                    for i, e in enumerate(rows)]
        return {"formula": {"base": BASE, "per_item": ITEM_PTS, "per_life_lost": DEATH_PTS, "per_second": -5},
                "titles": titles, "levels": res}


# ---- pagina web della competizione (sola lettura): python levelserver.py --http 8080 ----
def render_html(exp):
    from html import escape
    f = exp["formula"]
    out = ["<!doctype html><meta charset=utf-8><title>THE MANOR - leaderboards</title>",
           "<style>body{font-family:sans-serif;background:#1b1b2b;color:#eee;max-width:860px;margin:2em auto}"
           "table{border-collapse:collapse;margin:.5em 0 1.5em}td,th{padding:.2em .8em;text-align:right}"
           "td:nth-child(2),th:nth-child(2){text-align:left}tr:nth-child(2) td{color:#fc3}h2{margin-bottom:0}</style>",
           "<h1>THE MANOR - leaderboards</h1><p>Points = %d + %d per item - %d per life lost - %d per second "
           "(ties: faster time wins). &#10003; = time certified by the server clock.</p>" % (f["base"], f["per_item"], f["per_life_lost"], -f["per_second"])]
    for label, cats in exp["levels"].items():
        for cat, name in (("solo", "Solo"), ("pairs", "Pairs")):
            rows = cats.get(cat)
            if not rows:
                continue
            out.append("<h2>%s - %s</h2><table><tr><th>#<th>Player<th>Points<th>Time<th>Items<th>Lives lost</tr>"
                       % (escape(exp["titles"].get(label, label)), name))
            for r in rows:
                out.append("<tr><td>%d<td>%s<td>%d<td>%s%s<td>%d<td>%d</tr>"
                           % (r["rank"], escape(" + ".join(r["players"])), r["points"], r["time"],
                              " &#10003;" if r.get("certified") else "", r["items"], r["deaths"]))
            out.append("</table>")
    if not exp["levels"]:
        out.append("<p>No runs yet.</p>")
    return "\n".join(out)


def serve_http(srv, host, port):
    import threading
    from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

    class H(BaseHTTPRequestHandler):
        def do_GET(self):
            exp = srv.scores.export(srv.titles())
            if self.path.startswith("/api"):
                body, ctype = json.dumps(exp, indent=1).encode(), "application/json"
            else:
                body, ctype = render_html(exp).encode(), "text/html; charset=utf-8"
            self.send_response(200)
            self.send_header("Content-Type", ctype)
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)

        def log_message(self, *a):
            pass

    httpd = ThreadingHTTPServer((host, port), H)
    threading.Thread(target=httpd.serve_forever, daemon=True).start()
    return httpd
