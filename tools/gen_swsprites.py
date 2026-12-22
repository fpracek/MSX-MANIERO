"""SamPr World - sprite SOFTWARE compilati (triplo buffer, solo V9958): un frame = codice Z80 che scrive in VRAM
solo i pixel opachi (SCREEN 5: 2 pixel per byte, quindi lo sprite sta su x pari).

Ingressi: assets/maniero/src/sprite.png (Il Maniero, N. Brogelli) quantizzato con la palette di assets/maniero/palette.json
(vedi tools/gen_maniero.py). I frame si scelgono in FRAMES sotto (id di frame -> indice nella tavola 16 per riga).
I frame ridisegnati con il Creator (scheda Sprite) stanno in assets/swsprite_edits.json e si riapplicano per nome.
Uscite (editor/): swfr10..13.inc, swfr33..35.inc = codice dei frame, uno per segmento ROM (finestra 8000, `disp 0x8000`);
                  swtab.inc = tabelle id -> (segmento, indirizzo), incluso nel segmento 3.

Convenzione di chiamata di ogni frame (variante A: lo sprite non attraversa il confine di 16 KB della VRAM):
    C = 0x98
    DE = indirizzo VRAM dell'angolo in alto a sinistra: (indirizzo & 0x3FFF) | 0x4000   (R#14 gia' impostato dal chiamante)
Il codice imposta l'indirizzo a ogni "run" (spostamento relativo al run precedente) e scrive i dati con OUTI da una
tabella di dati (HL). Il pixel trasparente di un byte mezzo opaco viene riempito col nero (contorno): i bordi
diventano al massimo 1 px piu' spessi.
"""
import json
import os
import re
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import gen_maniero as GM  # noqa: E402

ROOT = os.path.join(HERE, "..")
OUTD = os.path.join(ROOT, "src")
SEGS = [10, 11, 12, 13, 33, 34, 35]  # segmenti ROM dei frame (riempiti in ordine; 36-62 sono liberi, vedi docs/TECHNICAL.md)
SEG_MAX = 8120                 # byte utili per segmento (codice + dati)

# eroe: frame di camminata a destra / sinistra nella tavola (0-7 destra, 8-15 sinistra)
HERO_R = {"idle": 0, "runa": 2, "runb": 4, "jump": 6}
# giocatore 2: stesso eroe, abiti rossi (blu 14 -> rosso 12, blu scuro 13 -> marrone scuro 5)
P2_MAP = {14: 12, 13: 5}

# (nome, indice nella tavola, rimappatura colori)
FRAMES = []
for side, off in (("r", 0), ("l", 8)):
    for k in ("idle", "runa", "runb", "jump"):
        FRAMES.append(("h1%s_%s" % (side, k), HERO_R[k] + off, None))          # id 0-7: giocatore 1 (p_frame)
for side, off in (("r", 0), ("l", 8)):
    for k in ("idle", "runa", "runb", "jump"):
        FRAMES.append(("h2%s_%s" % (side, k), HERO_R[k] + off, P2_MAP))        # id 8-15: giocatore 2
for i in range(6):
    FRAMES.append(("gob_r%d" % i, 26 + i, None))                                # id 16-21: goblin (soldato) a destra
for i in range(6):
    FRAMES.append(("gob_l%d" % i, 34 + i, None))                                # id 22-27: a sinistra
for i in range(6):
    FRAMES.append(("bat_r%d" % i, 64 + i, None))                                # id 28-33: pipistrello (medico) a destra
for i in range(6):
    FRAMES.append(("bat_l%d" % i, 72 + i, None))                                # id 34-39: a sinistra
for i in range(6):
    FRAMES.append(("pol_r%d" % i, 80 + i, None))                                # id 40-45: poliziotto a destra
for i in range(6):
    FRAMES.append(("pol_l%d" % i, 88 + i, None))                                # id 46-51: a sinistra
for who, remap in (("h1", None), ("h2", P2_MAP)):                               # id 52-55: eroe che sale/scende le scale (di schiena,
    for k in ("a", "b"):                                                        # disegnato da synth_climb: a = mano sinistra su, b = destra)
        FRAMES.append(("%s_climb_%s" % (who, k), None, remap))
FRAMES.append(("bul", 16, None))                                                # id 56: proiettile (palla bianca, cella 16 della tavola)
for i in range(4):
    FRAMES.append(("coin%d" % i, 21 + i, None))                                 # id 57-60: moneta bonus che gira (celle 21-24)
FRAMES.append(("plL", None, None))                                              # id 61-62: piattaforma mobile 32x8 = due meta' 16x16
FRAMES.append(("plR", None, None))
BOSS_MAP = {13: 12, 2: 5}                                                       # il colonnello: poliziotto ingrandito 2x, divisa rossa
for side, n in (("r", 80), ("l", 88)):                                          # id 63-70: 4 quadranti (alto sx, alto dx, basso sx, basso dx) per verso
    for q in range(4):
        FRAMES.append(("bs%s%d" % (side, q), n, BOSS_MAP))
for k in ("a", "b"):                                                           # id 71-74: frusta (a = caricamento, b = tesa), destra / sinistra
    for side in ("r", "l"):
        FRAMES.append(("wh%s_%s" % (k, side), None, None))
for who in ("gob", "bat", "pol"):                                               # id 75-86: nemico stordito dal balzo (schiacciato, stelline
    for side in ("r", "l"):                                                     # sulla testa), 4 frame per tipo: destra A/B, sinistra A/B
        for k in range(2):
            FRAMES.append(("%s_s%s%d" % (who, side, k), None, None))
for who, remap in (("h1", None), ("h2", P2_MAP)):                               # id 87-88: scala, posa di mezzo (mani alle spalle)
    FRAMES.append(("%s_climb_m" % who, None, remap))
for who in ("gob", "bat", "pol"):                                               # id 89-94: nemico abbattuto (schiacciato a terra, occhi
    for side in ("r", "l"):                                                     # chiusi): destra, sinistra per tipo
        FRAMES.append(("%s_d%s" % (who, side), None, None))
for i in range(3):                                                              # id 95-97: e poi nuvola, sbuffo, schegge (celle 17-19)
    FRAMES.append(("puff%d" % i, 17 + i, None))
for who, remap in (("h1", None), ("h2", P2_MAP)):                               # id 98-103: eroe colpito (a), che si accascia (b), a terra (c);
    for k in ("a", "b", "c"):                                                   # poi la stessa nuvola dei nemici
        FRAMES.append(("%s_die_%s" % (who, k), None, remap))
for i in range(3):                                                              # id 104-106: lapide che spunta da terra (il tile T_TOMB)
    FRAMES.append(("tomb%d" % i, None, None))
for who in "12":                                                                # id 107-122: eroe travestito da poliziotto (tile T_UNIF),
    for side in "rl":                                                           # nello stesso ordine di 0-15; 123-125: sulle scale, di
        for k in ("idle", "runa", "runb", "jump"):                              # schiena, uguali per i due giocatori
            FRAMES.append(("p%s%s_%s" % (who, side, k), None, None))
for k in "abm":
    FRAMES.append(("p1_climb_" + k, None, None))
assert len(FRAMES) <= 128, "sjasmplus: al massimo 128 valori per riga in swtab.inc (il Creator legge le tabelle su una riga sola)"

# eroe di schiena sulla scala: la cella 128 della tavola (le celle 128-135 cambiano solo i piedi, 128 e 132 sono uguali) con due
# guanti bianchi che si aggrappano. Ciclo nel gioco (ogni 4 px di y): a, m, b, m. a = mano sinistra in alto (sopra la tesa),
# destra in basso, piede destro sollevato; b = il contrario; m = mani alle spalle, piedi a terra.
CLIMB_CELL = 128
GLOVE = ["1111", "1FF1", "1AA1", "1111"]
CLIMB = {"a": [(0, 1, GLOVE[:3]), (12, 8, GLOVE)], "b": [(12, 1, GLOVE[:3]), (0, 8, GLOVE)],
         "m": [(0, 6, GLOVE), (12, 6, GLOVE)]}
CLIMB_FOOT = {"a": slice(8, 14), "b": slice(2, 8), "m": None}


def synth_climb(base, k):
    a = np.array(base, dtype=np.uint8).copy()
    for x, y, rows in CLIMB[k]:
        for j, r in enumerate(rows):
            for i, ch in enumerate(r):
                a[y + j, x + i] = int(ch, 16)
    xs = CLIMB_FOOT[k]
    if xs is not None:                          # piede sollevato di una riga
        a[12:15, xs] = a[13:16, xs].copy()
        a[15, xs] = 0
    return a

# stordito: il frame 0 del nemico schiacciato a 12 righe (appoggiato in basso) e due stelline gialle col centro bianco in alto,
# che cambiano posto tra la posa 0 e la 1
STUN_H = 12
STUN_STARS = ([(3, 1), (12, 2)], [(7, 1), (2, 2)])


def synth_stun(base, k):
    a = np.array(base, dtype=np.uint8)
    ys = [y for y in range(16) if a[y].any()]
    body = a[ys[0]:ys[-1] + 1]
    out = np.zeros((16, 16), dtype=np.uint8)
    out[16 - STUN_H:] = body[[i * len(body) // STUN_H for i in range(STUN_H)]]
    for cx, cy in STUN_STARS[k]:
        for dx, dy in ((0, -1), (0, 1), (-1, 0), (1, 0)):
            out[cy + dy, cx + dx] = 11
        out[cy, cx] = 15
    return out

# abbattuto: schiacciato a terra (righe 9-15), cappello con lo stemma e occhi chiusi; verso destra, l'altro e' specchiato
DIE = {
    "gob": ["....11111111....", "..115566fcf611..", "1155555555555511", "1666666666666661", "1661116666111661", "1aa5666666665331",
            "1111111111111111"],
    "bat": ["....11111111....", "..11aaff6f6f11..", "11aaaaaaaaaaaa11", "1999999999999991", "1991119999111991", "1aa8999999998331",
            "1111111111111111"],
    "pol": ["....11111111....", "..11dd227f7211..", "11dddddddddddd11", "1ffffffffffffff1", "1ff111ffff111ff1", "1ddaffffffffa221",
            "1111111111111111"],
}


def synth_die(name):
    out = np.zeros((16, 16), dtype=np.uint8)
    for j, row in enumerate(DIE[name[:3]]):
        out[9 + j] = [0 if ch == "." else int(ch, 16) for ch in row]
    return out[:, ::-1] if name.endswith("l") else out

# morte dell'eroe (HERO_DIE, appoggiate in basso): a = colpito, braccia in alto, occhi a X e bocca aperta; b = si accascia col cappello
# storto; c = a terra sotto il cappello. Giocatore 2: stessi disegni con P2_MAP
HERO_DIE = {
    "a": ["....11111111....", "....16464641....", "....15646461....", "....12333331....", "1111222333221111", "1565656464646461",
          "1111111111111111", "1FF11E1EE1E11FF1", "1AA1E1EEEE1E1AA1", "11111E1EE1E11111", "..1EEEE11EEEE1..", "..1DEEE11EEED1..",
          "..111DDDDDD111..", "..17F77DDDD771..", "..177771177771..", "..111111111111.."],
    "b": ["......11111111..", "......15646461..", "......12333331..", "1111222333221111", "1565656464646461", "1111111111111111",
          "1FF11E1EE1E11FF1", "1AA1E1EEEE1E1AA1", "11111E1EE1E11111", "17F77DDDDDD77F71", "1111111111111111"],
    "c": ["....11111111....", "....15646461....", "1565656464646461", "1111111111111111", "1EE111EEEE111EE1", "177DDEEEEEEDD771",
          "1111111111111111"],
}


TOMB_H = (6, 11, 16)            # righe fuori da terra nei tre frame


def synth_tomb(k):
    """il tile T_TOMB (assets/tiles.bin: prima gira gen_tiles.py), modifiche del Creator comprese, che sale dal bordo basso della cella"""
    inc = open(os.path.join(ROOT, "assets", "tileset.inc"), encoding="utf-8").read()
    n = int(re.search(r"^T_TOMB\s+equ\s+(\d+)", inc, re.M).group(1))
    raw = np.frombuffer(open(os.path.join(ROOT, "assets", "tiles.bin"), "rb").read()[n * 128:n * 128 + 128], dtype=np.uint8)
    tile = np.stack([raw >> 4, raw & 15], axis=1).reshape(16, 16)
    out = np.zeros((16, 16), dtype=np.uint8)
    out[16 - TOMB_H[k]:] = tile[:TOMB_H[k]]
    return out


# travestimento: berretto da poliziotto al posto del cappello (7 righe; nel salto 6, senza quella vuota), la faccia resta quella
# dell'eroe, sotto la giacca blu con il distintivo dorato
CAP = ["................", "....11111111....", "..11DDDBBDDD11..", "1122DDDBBDDDD211", "122DDDDDDDDDD221", "1122222222222211",
       "..111111111111.."]
JACKET = {14: 13, 13: 2, 12: 13, 5: 2}


def synth_cop(base, name):
    """base = lo stesso frame dell'eroe (o la cella di schiena, per le scale)"""
    out = np.array(base, dtype=np.uint8).copy()
    cap = np.array([[0 if ch == "." else int(ch, 16) for ch in r] for r in CAP], dtype=np.uint8)
    climb = "_climb_" in name
    if climb:
        cap[cap == 11] = 13
    elif name[2] == "l":
        cap = cap[:, ::-1]
    n = 7
    if name.endswith("jump"):
        cap, n = cap[1:], 6
    out[:n] = cap
    body = out[n if climb else n + 4:]
    src = body.copy()
    for a, b in JACKET.items():
        body[src == a] = b
    if climb:
        return synth_climb(out, name[-1])
    body[0, 6 if name[2] == "r" else 9] = 11
    return out


def synth_hero_die(k):
    out = np.zeros((16, 16), dtype=np.uint8)
    rows = HERO_DIE[k]
    for j, row in enumerate(rows):
        out[16 - len(rows) + j] = [0 if ch == "." else int(ch, 16) for ch in row]
    return out

# frusta: cella accanto all'eroe, la mano sta sul bordo sinistro (verso destra); indici di palette, '.' = trasparente
WHIP = {
    "a": {1: "......6677......", 2: "....66....77....", 3: "....66......77..", 4: "..66............",
          5: "..66............", 6: "..66............", 7: "66..............", 8: "55.............."},
    "b": {7: "......6677......", 8: "556666....7777..", 9: "............77BB"},
}


def synth_whip(name):
    idx = np.zeros((16, 16), dtype=np.uint8)
    for y, row in WHIP[name[2]].items():
        idx[y, :] = [0 if ch == "." else int(ch, 16) for ch in row]
    return idx[:, ::-1] if name.endswith("l") else idx


def synth(name):
    """tavola 16x8 in alto della cella (resto trasparente); contorno nero, riga chiara, rivetto"""
    idx = np.zeros((16, 16), dtype=np.uint8)
    for y in range(8):
        col = (1, 7, 6, 6, 6, 5, 5, 1)[y]
        idx[y, :] = col
    edge = 0 if name == "plL" else 15
    idx[0:8, edge] = 1
    idx[0, :] = 1
    idx[7, :] = 1
    idx[3, 8 if name == "plL" else 7] = 5
    return idx


EDITS = os.path.join(ROOT, "assets", "swsprite_edits.json")


def load_edits():
    """frame ridisegnati con il Creator: nome -> 16x16 indici (0 = trasparente)"""
    if not os.path.exists(EDITS):
        return {}
    out = {}
    for e in json.load(open(EDITS, encoding="utf-8")).get("frames", []):
        rows = e["pixels"]
        assert len(rows) == 16 and all(len(r) == 16 for r in rows), "swsprite_edits.json: %s non e' 16x16" % e["name"]
        out[e["name"]] = np.array([[int(ch, 16) for ch in r] for r in rows], dtype=np.uint8)
    return out


def load_frames():
    pal = [tuple(c) for c in json.load(open(os.path.join(ROOT, "assets", "maniero", "palette.json")))["colors"]]
    edits = load_edits()
    cells = {c[0]: c for c in GM.load_cells(os.path.join(ROOT, "assets", "maniero", "src", "sprite.png"))}
    cache = {}
    out = []
    for name, n, remap in FRAMES:
        if name in edits:
            out.append((name, pad_rows(edits[name])))
            continue
        if n is None and name[0] == "h" and "_climb_" in name:
            _, c, op = cells[(CLIMB_CELL % 16, CLIMB_CELL // 16)]
            idx = synth_climb(GM.quantize(c, op, pal, cache), name[-1])
            for a, b in (remap or {}).items():
                idx[idx == a] = b
            out.append((name, pad_rows(idx)))
            continue
        if n is None and name[0] == "p" and name[1] in "12":
            if "_climb_" in name:
                _, c, op = cells[(CLIMB_CELL % 16, CLIMB_CELL // 16)]
                base = GM.quantize(c, op, pal, cache)
            else:
                base = dict(out)["h" + name[1:]]                # come compilato (modifiche del Creator comprese)
            out.append((name, pad_rows(synth_cop(base, name))))
            continue
        if n is None and name.startswith("tomb"):
            out.append((name, pad_rows(synth_tomb(int(name[4])))))
            continue
        if n is None and "_die_" in name:
            idx = synth_hero_die(name[-1])
            for a, b in (remap or {}).items():
                idx[idx == a] = b
            out.append((name, pad_rows(idx)))
            continue
        if n is None and name[3:5] in ("_s",):
            base = dict(out)["%s_%s0" % (name[:3], name[5])]       # il frame 0 del passo, come compilato (modifiche comprese)
            out.append((name, pad_rows(synth_stun(base, int(name[6])))))
            continue
        if n is None and name[3:5] == "_d":
            out.append((name, pad_rows(synth_die(name))))
            continue
        if n is None:
            out.append((name, pad_rows(synth_whip(name) if name.startswith("wh") else synth(name))))
            continue
        _, c, op = cells[(n % 16, n // 16)]
        idx = GM.quantize(c, op, pal, cache)
        if remap:
            idx = idx.copy()
            for a, b in remap.items():
                idx[idx == a] = b
        if name.startswith("bs"):
            q = int(name[-1])
            big = np.kron(idx, np.ones((2, 2), dtype=idx.dtype))
            idx = big[(q >> 1) * 16:(q >> 1) * 16 + 16, (q & 1) * 16:(q & 1) * 16 + 16]
        out.append((name, pad_rows(idx)))
    return out


def pad_rows(idx):
    """16 righe da 16 pixel; un byte (2 pixel) mezzo opaco completa il pixel trasparente col nero (indice 1)"""
    rows = [[int(v) for v in r] for r in idx]
    for px in rows:
        for k in range(0, 16, 2):
            a, b = px[k], px[k + 1]
            if (a == 0) != (b == 0):
                if a == 0:
                    px[k] = 1
                else:
                    px[k + 1] = 1
    return rows


def runs_of(rows):
    out = []
    for y, px in enumerate(rows):
        k = 0
        while k < 16:
            if px[k] == 0:
                k += 2
                continue
            s = k
            data = []
            while k < 16 and px[k] != 0:
                data.append((px[k] << 4) | px[k + 1])
                k += 2
            out.append((y, s // 2, data))
    return out


def emit_frame(name, rows):
    """-> (righe di asm, byte stimati)"""
    runs = runs_of(rows)
    lines = ["%s:" % name, "        ld hl,%s_d" % name]
    prev = 0
    data = []
    size = 3 + 1                                        # ld hl,nn + ret
    for (y, b, d) in runs:
        pos = y * 128 + b
        delta = pos - prev
        prev = pos
        lines.append("        ld a,e : add a,%d : ld e,a : out (0x99),a : ld a,d : adc a,%d : ld d,a : out (0x99),a"
                     % (delta & 255, delta >> 8))
        lines.append("        " + " : ".join(["outi"] * len(d)))
        data += d
        size += 12 + 2 * len(d)
    lines.append("        ret")
    lines.append("%s_d:   db %s" % (name, ",".join(str(x) for x in data)))
    return lines, size + len(data)


def main():
    frames = load_frames()
    segs = [[] for _ in SEGS]
    used = [0 for _ in SEGS]
    where = []
    for i, (name, rows) in enumerate(frames):
        lines, size = emit_frame(name, rows)
        k = next((j for j in range(len(SEGS)) if used[j] + size <= SEG_MAX), None)
        assert k is not None, "i frame non stanno nei segmenti %s" % SEGS
        segs[k].append(chr(10).join(lines))
        used[k] += size
        where.append(k)
    for k, body in enumerate(segs):
        path = os.path.join(OUTD, "swfr%d.inc" % SEGS[k])
        text = "; generato da tools/gen_swsprites.py - NON modificare a mano (segmento ROM %d, finestra 8000)\n" % SEGS[k]
        text += "        disp 0x8000\n" + "\n".join(body) + "\nswfr%d_end:\n        ent\n" % SEGS[k]
        open(path, "w", encoding="utf-8").write(text)
    tab = ["; generato da tools/gen_swsprites.py - NON modificare a mano: id di frame -> segmento e indirizzo (finestra 8000)",
           "SWF_COUNT equ %d" % len(frames)]
    for nm, v in (("SWF_HERO1", 0), ("SWF_HERO2", 8), ("SWF_GOB", 16), ("SWF_BAT", 28), ("SWF_POL", 40),
                  ("SWF_CLIMB1", 52), ("SWF_CLIMB2", 54), ("SWF_BUL", 56), ("SWF_COIN", 57), ("SWF_PLAT", 61), ("SWF_BOSS", 63),
                  ("SWF_WHIP", 71), ("SWF_STUN", 75), ("SWF_CLIMBM", 87),
                  ("SWF_DIE", 89), ("SWF_PUFF", 95), ("SWF_HDIE", 98), ("SWF_TOMB", 104), ("SWF_COP", 107)):
        tab.append("%s equ %d" % (nm, v))
    tab.append("swf_kb: db SWF_GOB,SWF_BAT,SWF_POL          ; primo frame di ogni sprite nemico (soldato, medico, poliziotto)")
    tab.append("swf_adr: dw " + ",".join(f[0] for f in frames))
    tab.append("swf_seg: db " + ",".join(str(SEGS[w]) for w in where))
    open(os.path.join(OUTD, "swtab.inc"), "w", encoding="utf-8").write("\n".join(tab) + "\n")
    if os.path.exists(EDITS):
        print("frame ridisegnati (assets/swsprite_edits.json): %d" % len(load_edits()))
    print("frame: %d, segmenti: %s (byte per segmento: %s)" % (len(frames), SEGS, used))


if __name__ == "__main__":
    main()
