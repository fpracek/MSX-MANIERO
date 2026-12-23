"""SamPr World - musica e effetti per l'SCC della Yamanooto.

Produce il blocco audio (messo a offset 2048 del segmento 4 della ROM, vedi gen_sprites.py):
  +0   righe del brano (2 byte)      +2  frame per riga      +3 riservato
  +4   4 forme d'onda da 32 byte (lead quadra, basso triangolo, arpeggio impulso, effetti quadra)
  +132 tabella periodi SCC, 96 note x 2 byte (indice n = nota MIDI 23+n: 1 = C1)
  +324 24 effetti x 8 byte: periodo(2) delta/frame(2, con segno) volume decremento frame successivo(0xFF = fine)
  +516 brano: per ogni riga 3 byte (lead, basso, arpeggio): 0 = silenzio, 0xFE = continua, altro = nota
Periodo SCC = 111860.8 / frequenza - 1.   Brano: re minore, 8 battute x 8 crome (64 righe), in loop.
"""
import math
import os

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets")
NAMES = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def midi(name):
    n = NAMES[name[0]]
    i = 1
    while name[i] in "#b":
        n += 1 if name[i] == "#" else -1
        i += 1
    return 12 * (int(name[i:]) + 1) + n


def idx(name):
    n = midi(name) - 23
    assert 1 <= n < 96, name
    return n


def period(m):
    f = 440.0 * 2 ** ((m - 69) / 12.0)
    return max(1, min(4095, round(111860.8 / f) - 1))


def waves():
    sq = [90] * 16 + [-90] * 16
    tri = [int(-120 + 240 * abs(16 - i) / 16) if False else int(round(-120 + (240 * (i / 16 if i < 16 else (32 - i) / 16)))) for i in range(32)]
    pulse = [90] * 8 + [-90] * 24
    sq2 = [100] * 16 + [-100] * 16
    return [bytes(v & 255 for v in w) for w in (sq, tri, pulse, sq2)]


# battute: (accordo radice, terza, quinta) per arpeggio e basso
CH = {"Dm": ("D", ["D4", "F4", "A4"], "D2", "A2"), "Bb": ("Bb", ["Bb3", "D4", "F4"], "Bb1", "F2"),
      "F": ("F", ["F3", "A3", "C4"], "F2", "C3"), "C": ("C", ["C4", "E4", "G4"], "C2", "G2"),
      "A": ("A", ["A3", "C#4", "E4"], "A1", "E2"),
      "Am": ("A", ["A3", "C4", "E4"], "A1", "E2"), "E": ("E", ["E3", "G#3", "B3"], "E2", "B2"),
      "G": ("G", ["G3", "B3", "D4"], "G1", "D2"), "Em": ("E", ["E3", "G3", "B3"], "E2", "B2"),
      "D": ("D", ["D4", "F#4", "A4"], "D2", "A2"), "B": ("B", ["B3", "D#4", "F#4"], "B1", "F#2")}
PROG = ["Dm", "Bb", "F", "C", "Dm", "Bb", "A", "Dm"]
MELODY = [  # (nota, righe); una battuta = 8 righe
    [("A4", 2), ("D5", 2), ("F5", 2), ("E5", 1), ("D5", 1)],
    [("D5", 2), ("Bb4", 2), ("D5", 2), ("C5", 1), ("Bb4", 1)],
    [("C5", 2), ("A4", 2), ("C5", 2), ("D5", 1), ("C5", 1)],
    [("E5", 4), ("G5", 2), ("E5", 2)],
    [("F5", 2), ("A5", 2), ("G5", 2), ("F5", 2)],
    [("G5", 2), ("F5", 2), ("D5", 2), ("Bb4", 2)],
    [("C#5", 2), ("E5", 2), ("A5", 4)],
    [("D5", 4), (None, 2), ("A4", 2)],
]


def song(PROG=PROG, MELODY=MELODY):
    rows = []
    for b, chord in enumerate(PROG):
        root, tones, bass, fifth = CH[chord]
        lead = []
        for n, ln in MELODY[b]:
            lead += [idx(n) if n else 0] + [0xFE if n else 0] * (ln - 1)
        assert len(lead) == 8
        arp = [idx(tones[i]) for i in (0, 1, 2, 1, 0, 1, 2, 1)]
        bs = [idx(bass), 0xFE, idx(bass), 0xFE, idx(bass), 0xFE, idx(fifth), 0xFE]
        for r in range(8):
            rows.append(bytes([lead[r], bs[r], arp[r]]))
    return rows


# brani degli altri capitoli (il capitolo 1 e' quello sopra): 2 La minore cupo, 3 Do maggiore solenne, 4 Mi minore teso
SONGS = [
    (PROG, MELODY),
    (["Am", "F", "Dm", "E", "Am", "F", "E", "Am"], [
        [("E5", 4), ("C5", 2), ("A4", 2)], [("A4", 4), ("C5", 2), ("F5", 2)], [("D5", 2), ("F5", 2), ("E5", 2), ("D5", 2)],
        [("G#4", 2), ("B4", 2), ("E5", 4)], [("C5", 2), ("E5", 2), ("A5", 2), ("E5", 2)], [("F5", 4), ("C5", 2), ("A4", 2)],
        [("B4", 2), ("G#4", 2), ("B4", 2), ("E5", 2)], [("A4", 6), (None, 2)]]),
    (["C", "G", "Am", "F", "C", "G", "F", "C"], [
        [("E5", 2), ("G5", 2), ("C6", 4)], [("B5", 2), ("G5", 2), ("D5", 4)], [("C6", 2), ("A5", 2), ("E5", 4)],
        [("A5", 2), ("F5", 2), ("C5", 4)], [("G5", 2), ("E5", 2), ("G5", 2), ("C6", 2)], [("D6", 4), ("B5", 2), ("G5", 2)],
        [("A5", 2), ("C6", 2), ("F5", 4)], [("E5", 2), ("D5", 2), ("C5", 4)]]),
    (["Em", "C", "D", "Em", "Em", "C", "B", "Em"], [
        [("B4", 1), ("E5", 1), ("B4", 1), ("E5", 1), ("G5", 2), ("E5", 2)], [("C5", 1), ("E5", 1), ("C5", 1), ("E5", 1), ("G5", 2), ("E5", 2)],
        [("D5", 1), ("F#5", 1), ("D5", 1), ("F#5", 1), ("A5", 2), ("F#5", 2)], [("G5", 2), ("F#5", 2), ("E5", 4)],
        [("B5", 2), ("A5", 2), ("G5", 2), ("E5", 2)], [("G5", 2), ("E5", 2), ("C5", 4)],
        [("D#5", 2), ("F#5", 2), ("B5", 4)], [("E5", 6), (None, 2)]]),
]


# effetti: periodo, delta, volume, decremento, frame, successivo
SFX = [
    (400, -14, 12, 0, 10, 0xFF),     # 0 salto
    (105, 0, 12, 0, 3, 2),           # 1 moneta (1/2)
    (70, 0, 12, 1, 9, 0xFF),         # 2 moneta (2/2)
    (600, 22, 13, 1, 10, 0xFF),      # 3 schiacciato
    (300, 12, 12, 1, 8, 0xFF),       # 4 blocco colpito
    (200, 11, 13, 0, 30, 0xFF),      # 5 morte
    (106, 0, 12, 0, 5, 7),           # 6 vittoria C6
    (85, 0, 12, 0, 5, 8),            # 7 E6
    (71, 0, 12, 0, 5, 9),            # 8 G6
    (53, 0, 13, 1, 18, 0xFF),        # 9 C7
    (80, -3, 12, 0, 6, 11),          # 10 chiave / portone (1/2)
    (58, -1, 12, 1, 10, 0xFF),       # 11 (2/2)
    (95, 0, 12, 0, 4, 13),           # 12 forziere (1/3)
    (75, 0, 12, 0, 4, 14),           # 13 (2/3)
    (60, 0, 13, 1, 14, 0xFF),        # 14 (3/3)
    (140, 0, 11, 2, 3, 0xFF),        # 15 conteggio
    (106, 0, 12, 0, 4, 17),          # 16 PERFECT C6
    (85, 0, 12, 0, 4, 18),           # 17 E6
    (71, 0, 12, 0, 4, 19),           # 18 G6
    (53, 0, 12, 0, 4, 20),           # 19 C7
    (42, 0, 13, 1, 22, 0xFF),        # 20 E7 lungo
    (260, 0, 13, 0, 7, 22),          # 21 allarme (1/3)
    (190, 0, 13, 0, 7, 23),          # 22
    (260, 0, 13, 1, 9, 0xFF),        # 23
]


def build():
    out = bytearray()
    rows = song()
    out += len(rows).to_bytes(2, "little") + bytes([8, 0])
    for w in waves():
        assert len(w) == 32
        out += w
    assert len(out) == 132
    for n in range(96):
        out += period(23 + n).to_bytes(2, "little") if n else (0).to_bytes(2, "little")
    assert len(out) == 324
    for p, d, v, dec, fr, nxt in SFX:
        out += p.to_bytes(2, "little") + (d & 0xFFFF).to_bytes(2, "little") + bytes([v, dec, fr, nxt])
    out += bytes(8 * (24 - len(SFX)))
    assert len(out) == 516
    for pg, ml in SONGS:                        # ogni brano occupa 256 byte (64 righe x 3 + riempimento): capitolo = indice alto
        sr = song(pg, ml)
        assert len(sr) == 64
        out += b"".join(sr).ljust(256, bytes(1))
    return bytes(out), len(rows)


# musica del menu (assets/menumus.bin, segmento 36, src/menumus.asm): re minore, lenta, 24 battute x 8 righe (A A' B) in loop
MENU_TEMPO = 11                                 # frame per riga
MENU_CH = dict(CH, Gm=("G", ["G3", "Bb3", "D4"], "G1", "D2"))
MENU = [  # (accordo, melodia della battuta)
    ("Dm", [("D5", 3), ("E5", 1), ("F5", 4)]), ("A", [("E5", 3), ("D5", 1), ("C#5", 4)]),
    ("Dm", [("D5", 2), ("A4", 2), ("F4", 4)]), ("Bb", [("Bb4", 2), ("C5", 2), ("D5", 4)]),
    ("Gm", [("G4", 2), ("Bb4", 2), ("D5", 4)]), ("Dm", [("F5", 3), ("E5", 1), ("D5", 4)]),
    ("A", [("C#5", 2), ("E5", 2), ("G5", 4)]), ("A", [("E5", 2), ("C#5", 2), ("A4", 3), (None, 1)]),
    ("Dm", [("D5", 3), ("E5", 1), ("F5", 4)]), ("A", [("E5", 3), ("F5", 1), ("G5", 4)]),
    ("Dm", [("A5", 4), ("F5", 2), ("D5", 2)]), ("Bb", [("Bb5", 3), ("A5", 1), ("F5", 4)]),
    ("Gm", [("G5", 3), ("F5", 1), ("D5", 4)]), ("Dm", [("F5", 2), ("E5", 2), ("D5", 4)]),
    ("A", [("E5", 2), ("G5", 2), ("C#5", 4)]), ("Dm", [("D5", 6), (None, 2)]),
    ("F", [("C5", 2), ("F5", 2), ("A5", 4)]), ("C", [("G5", 3), ("F5", 1), ("E5", 4)]),
    ("Gm", [("D5", 2), ("G5", 2), ("Bb5", 4)]), ("Dm", [("A5", 3), ("G5", 1), ("F5", 4)]),
    ("Bb", [("D5", 2), ("F5", 2), ("Bb5", 2), ("A5", 2)]), ("Gm", [("G5", 4), ("D5", 2), ("Bb4", 2)]),
    ("A", [("A4", 2), ("C#5", 2), ("E5", 2), ("G5", 2)]), ("A", [("E5", 3), ("C#5", 1), ("A4", 2), (None, 2)]),
]


def build_menu():
    out = bytearray([MENU_TEMPO]) + b"".join(waves())
    for n in range(96):
        out += (period(23 + n) if n else 0).to_bytes(2, "little")
    assert len(out) == 321
    for chord, mel in MENU:
        _, tones, bass, fifth = MENU_CH[chord]
        lead = []
        for n, ln in mel:
            lead += [idx(n) if n else 0] + [0xFE] * (ln - 1)
        assert len(lead) == 8, (chord, mel)
        arp = [idx(tones[i]) for i in (0, 1, 2, 1, 0, 2, 1, 2)]
        bs = [idx(bass), 0xFE, 0xFE, 0xFE, idx(fifth), 0xFE, idx(bass), 0xFE]
        for r in zip(lead, bs, arp):
            out += bytes(r)
    return bytes(out + b"\xff")


if __name__ == "__main__":
    blob, n = build()
    open(os.path.join(OUT, "audio.bin"), "wb").write(blob)
    print("audio.bin: %d byte, %d righe di brano, %d effetti" % (len(blob), n, len(SFX)))
    blob = build_menu()
    open(os.path.join(OUT, "menumus.bin"), "wb").write(blob)
    print("menumus.bin: %d byte, %d righe" % (len(blob), 8 * len(MENU)))
