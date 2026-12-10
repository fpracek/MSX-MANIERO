"""THE MANOR - font "arcade anni 80" della schermata iniziale (menu.asm), da assets/maniero/src/arcade_font1.png (256x24, 96 glifi
8x8, ASCII 32-127: le minuscole sono copie delle maiuscole, '{' cuore, '}' copyright). Si tiene solo la forma (1 bit per pixel,
8 byte per glifo): il colore lo da' una rampa di 8 indici di palette, uno per riga (arcdraw.asm), cosi' la sfumatura
giallo -> arancio -> rosso dell'originale si ottiene con la palette del gioco e si possono avere piu' colori.
Uscite: src/arcfont.inc e assets/arcfont_preview.png (rampe applicate).
Inoltre il titolo del menu ("THE MANOR") gia' disegnato: doppia dimensione, sfumatura del fuoco e contorno scuro di 1 pixel, 4 bit per
pixel (SCREEN 5), in src/titlebmp.inc (segmento 2, copiato in VRAM da mn_draw) e assets/titlebmp_preview.png."""
import os
from PIL import Image
import fontedits

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..")
im = Image.open(os.path.join(ROOT, "assets", "maniero", "src", "arcade_font1.png")).convert("RGB")
OFF = {(0, 0, 0), (255, 0, 255)}

glyphs = []
for g in range(96):
    gx, gy = (g % 32) * 8, (g // 32) * 8
    rows = []
    for y in range(8):
        v = 0
        for x in range(8):
            v = (v << 1) | (im.getpixel((gx + x, gy + y)) not in OFF)
        rows.append(v)
    glyphs.append(rows)
for gi, px in fontedits.load("arcfont").items():        # glifi ridisegnati con il Creator
    glyphs[gi] = [sum((1 if v else 0) << (7 - x) for x, v in enumerate(r)) for r in px]

# glifi sostituiti per le fasce dell'HUD (riepilogo, summary.asm): '^' casella piena, '_' casella vuota (munizioni),
# '|' cuore vuoto (accanto a '{', cuore pieno)
EXTRA = {
    "^": ["........", ".######.", ".######.", ".######.", ".######.", ".######.", ".######.", "........"],
    "_": ["........", ".######.", ".#....#.", ".#....#.", ".#....#.", ".#....#.", ".######.", "........"],
    "|": ["........", ".##.##..", "#..#..#.", "#.....#.", ".#...#..", "..#.#...", "...#....", "........"],
}
for ch, art in EXTRA.items():
    glyphs[ord(ch) - 32] = [int(r.replace("#", "1").replace(".", "0"), 2) for r in art]

lines = ["; generato da tools/gen_arcfont.py - NON modificare a mano: font arcade del menu (ASCII 32-127), 8 byte per glifo",
         "arcfont:"]
for rows in glyphs:
    lines.append("        db " + ",".join("0x%02X" % v for v in rows))
lines.append("arcfont_end:")
open(os.path.join(ROOT, "src", "arcfont.inc"), "w", encoding="utf-8").write("\n".join(lines) + "\n")

# anteprima con la palette del gioco e le rampe di arcdraw.asm
pal = open(os.path.join(ROOT, "assets", "palette.bin"), "rb").read()
PAL = [((pal[2 * i] >> 4 & 7) * 255 // 7, (pal[2 * i + 1] & 7) * 255 // 7, (pal[2 * i] & 7) * 255 // 7) for i in range(16)]
RAMPS = {"FIRE": [11, 11, 7, 7, 7, 7, 12, 12], "ICE": [15, 15, 14, 14, 14, 14, 13, 13],
         "CHROME": [15, 15, 15, 15, 10, 10, 10, 10], "PINK": [15, 9, 9, 9, 9, 8, 8, 8]}
out = Image.new("RGB", (256 * 2, 8 * 3 * len(RAMPS) * 2), PAL[1])
for k, ramp in enumerate(RAMPS.values()):
    for g, rows in enumerate(glyphs):
        for y in range(8):
            for x in range(8):
                if rows[y] >> (7 - x) & 1:
                    px, py = ((g % 32) * 8 + x) * 2, ((k * 3 + g // 32) * 8 + y) * 2
                    for dx in (0, 1):
                        for dy in (0, 1):
                            out.putpixel((px + dx, py + dy), PAL[ramp[y]])
out.save(os.path.join(ROOT, "assets", "arcfont_preview.png"))
print("96 glifi, %d byte" % (96 * 8))

# ---------------------------------------------------------------- titolo del menu, gia' disegnato (4 bpp)
TITLE = "THE MANOR"
FIRE = RAMPS["FIRE"]
OUTLINE = 5                 # marrone scuro (palette del gioco)
BG = 1                      # nero
W, H = len(TITLE) * 16 + 4, 18          # 2 px di margine a sinistra/destra e 1 riga sopra/sotto per il contorno
pix = [[0] * W for _ in range(H)]       # 0 = vuoto, altrimenti indice di palette
for i, ch in enumerate(TITLE):
    rows = glyphs[ord(ch) - 32]
    for gy in range(8):
        for gx in range(8):
            if rows[gy] >> (7 - gx) & 1:
                for dy in (0, 1):
                    for dx in (0, 1):
                        pix[1 + gy * 2 + dy][2 + i * 16 + gx * 2 + dx] = FIRE[gy]
lit = [[v > 0 for v in r] for r in pix]
for y in range(H):
    for x in range(W):
        if not lit[y][x] and any(0 <= y + dy < H and 0 <= x + dx < W and lit[y + dy][x + dx]
                                 for dy in (-1, 0, 1) for dx in (-1, 0, 1)):
            pix[y][x] = -1
# righe vuote in fondo (la riga 7 dei glifi e' vuota)
while not any(pix[-1]):
    pix.pop()
H = len(pix)
assert W % 2 == 0
data = []
for y in range(H):
    row = [OUTLINE if v == -1 else (v or BG) for v in pix[y]]
    data.append([(row[x] << 4) | row[x + 1] for x in range(0, W, 2)])
lines = ["; generato da tools/gen_arcfont.py - NON modificare a mano: titolo del menu (%s), SCREEN 5, %dx%d pixel" % (TITLE, W, H),
         "TTL_W   equ %d                ; byte per riga" % (W // 2), "TTL_H   equ %d" % H, "ttl_bmp:"]
for r in data:
    lines.append("        db " + ",".join(str(v) for v in r))
open(os.path.join(ROOT, "src", "titlebmp.inc"), "w", encoding="utf-8").write("\n".join(lines) + "\n")
prev = Image.new("RGB", (W * 3, H * 3))
for y in range(H):
    for x in range(W):
        v = pix[y][x]
        c = PAL[OUTLINE if v == -1 else (v or BG)]
        for dy in range(3):
            for dx in range(3):
                prev.putpixel((x * 3 + dx, y * 3 + dy), c)
prev.save(os.path.join(ROOT, "assets", "titlebmp_preview.png"))
print("titolo %dx%d, %d byte" % (W, H, W // 2 * H))
