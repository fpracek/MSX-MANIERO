"""SamPr World - carattere ridefinito dell'HUD (font di Il Maniero, N. Brogelli): 64 glifi 8x8 (ASCII 32-95, solo maiuscole)
+ 4 icone (64 cuore, 65 chiave, 66 casella munizioni vuota, 67 piena) in SCREEN 5 (4 byte per riga, 8 righe = 32 byte per
glifo). Lettere: riempimento = indice 15, contorno nero = indice 1; il trasparente diventa nero (le fasce dell'HUD sono su
fondo nero). Il motore (src/tall.asm, hud) sostituisce l'indice 15 con il colore dello schema; le icone (64-67) hanno i
loro colori. I glifi di '#', '$', '%', '&', '@' (mai usati nei testi dell'HUD) sono i 5 pezzi del disegno della frusta (WHIP_HUD),
che la fascia bassa mostra al posto delle caselle delle munizioni quando l'eroe impugna la frusta (hd_ammo in src/hud.asm): non
usano l'indice 15, quindi il colore dello schema non li cambia. Uscita: src/hudfont.inc (dentro il segmento ROM 3, finestra A000)."""
import os
from PIL import Image
import fontedits

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..")
im = Image.open(os.path.join(ROOT, "assets", "maniero", "src", "font1.png")).convert("RGBA")
lines = ["; generato da tools/gen_hudfont.py - NON modificare a mano: font dell'HUD (ASCII 32-95 + 4 icone), 32 byte per glifo",
         "hudfont:"]
ED = fontedits.load("hudfont")                   # glifi ridisegnati con il Creator

# frusta nella fascia bassa: 40x8 px = 5 glifi. Manico (6 marrone, 7 arancione, pomolo giallo B) a sinistra, frusta arancione (7) ondulata,
# punta gialla (B); '.' = nero (fondo dell'HUD)
WHIP_CHARS = "#$%&@"
WHIP_HUD = [
    "........................................",
    "...........................777.......BB.",
    "..........................7...7.....7BB.",
    ".6666666665...............7....7...7....",
    ".B7676767657.....7777...77......7.7.....",
    ".6666666665.7...7....777.........7......",
    "............77.7........................",
    "..............7.........................",
]
assert len(WHIP_HUD) == 8 and all(len(r) == 8 * len(WHIP_CHARS) for r in WHIP_HUD)
WHIP_COL = {".": 1, "5": 5, "6": 6, "7": 7, "B": 11}
WHIP_GLYPH = {ord(ch) - 32: [[WHIP_COL[c] for c in row[k * 8:k * 8 + 8]] for row in WHIP_HUD] for k, ch in enumerate(WHIP_CHARS)}
for g in range(64):
    gx, gy = (g % 32) * 8, (g // 32) * 8
    rows = []
    for y in range(8):
        px = []
        for x in range(8):
            r, gg, b, a = im.getpixel((gx + x, gy + y))
            if a == 0 or (r, gg, b) == (255, 0, 255):
                px.append(1)
            elif (r, gg, b) == (255, 255, 255):
                px.append(15)
            else:
                px.append(1)
        if g in WHIP_GLYPH:
            px = WHIP_GLYPH[g][y]
        if g in ED:
            px = ED[g][y]
        rows += [(px[i] << 4) | px[i + 1] for i in range(0, 8, 2)]
    lines.append("        db " + ",".join(str(v) for v in rows))
ICONS = [
    ["........", ".99.99..", "9999999.", "9999999.", ".99999..", "..999...", "...9....", "........"],                 # cuore (7 px + vuoto)
    ["........", "..BBBB..", ".B....B.", ".B....B.", "..BBBB..", "...B....", "...BB...", "...B...."],                 # chiave
    ["........", ".AAAAAA.", ".A....A.", ".A....A.", ".A....A.", ".A....A.", ".AAAAAA.", "........"],                 # munizioni vuote
    ["........", ".AAAAAA.", ".AAAAAA.", ".AAAAAA.", ".AAAAAA.", ".AAAAAA.", ".AAAAAA.", "........"],                 # munizioni piene
]
ICOL = {".": 1, "9": 9, "B": 11, "A": 10}
for k, ic in enumerate(ICONS):
    rows = []
    for y, ln in enumerate(ic):
        px = ED[64 + k][y] if 64 + k in ED else [ICOL[c] for c in ln]
        rows += [(px[i] << 4) | px[i + 1] for i in range(0, 8, 2)]
    lines.append("        db " + ",".join(str(v) for v in rows))
lines += ["hudfont_end:"]
open(os.path.join(ROOT, "src", "hudfont.inc"), "w", encoding="utf-8").write("\n".join(lines) + "\n")
print("68 glifi, %d byte" % (68 * 32))
