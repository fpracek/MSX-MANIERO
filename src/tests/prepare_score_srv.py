"""Prepara l'archivio di prova per t_score_srv.tcl: 4 livelli di esempio + un livello piatto (assets/levels/01.lvl) = id 5."""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "net", "server"))
import levelserver as ls

store_dir = sys.argv[1]
os.makedirs(store_dir, exist_ok=True)
store = ls.Store(store_dir)
ls.seed(store)
blob = open(os.path.join(ROOT, "assets", "levels", "01.lvl"), "rb").read()
assert ls.valid_blob(blob)
print("livello piatto id", store.add("Flat test", "tester", blob))
