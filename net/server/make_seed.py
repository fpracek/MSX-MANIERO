"""Rigenera seedlevels.py con i livelli della campagna (livelli alti, HUD e scorrimento come in locale).
Uso: python make_seed.py   (legge ../../assets/campaign.bin; copia il risultato anche in ../../dist)"""
import base64, os, shutil, struct
HERE = os.path.dirname(os.path.abspath(__file__))
d = open(os.path.join(HERE, "..", "..", "assets", "campaign.bin"), "rb").read()
out = ['"""Livelli con cui parte il server: i livelli della campagna (livelli alti), generato da make_seed.py."""',
       "import base64", "", "SEED = ["]
for i in range(d[0]):
    off, ln = struct.unpack_from("<HH", d, 1 + i * 20)
    title = d[1 + i * 20 + 4:1 + i * 20 + 20].split(b"\0")[0].decode("latin-1")
    out.append("    (%r, base64.b64decode(%r))," % (title, base64.b64encode(d[off:off + ln]).decode()))
out.append("]")
p = os.path.join(HERE, "seedlevels.py")
open(p, "w", encoding="utf-8").write("\n".join(out) + "\n")
shutil.copy(p, os.path.join(HERE, "..", "..", "dist", "seedlevels.py"))
print("scritto", p)
