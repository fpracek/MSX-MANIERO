"""THE MANOR - glifi dei font modificati con il Creator (scheda Font): assets/font_edits.json.
gen_textfont.py, gen_arcfont.py e gen_hudfont.py li riapplicano dopo aver costruito il font, cosi' rigenerare non cancella le modifiche.
Formato: {"fonts": {"textfont": [{"glyph": 33, "char": "A", "pixels": [8 stringhe di 8 cifre esadecimali], "orig": [...]}, ...]}}
glyph = indice nel font (carattere = 32 + glyph); pixel: font a 1 bit 0/1, hudfont indice della palette."""
import json
import os

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")


def load(key):
    """{indice del glifo: 8 righe di 8 valori} per il font key ('textfont', 'arcfont', 'hudfont')."""
    f = os.path.join(ROOT, "assets", "font_edits.json")
    if not os.path.exists(f):
        return {}
    with open(f, encoding="utf-8") as fh:
        d = json.load(fh)
    out = {}
    for e in d.get("fonts", {}).get(key, []):
        rows = [[int(c, 16) for c in r] for r in e["pixels"]]
        assert len(rows) == 8 and all(len(r) == 8 for r in rows), (key, e.get("glyph"))
        out[int(e["glyph"])] = rows
    if out:
        print("%s: %d glifi da assets/font_edits.json" % (key, len(out)))
    return out
