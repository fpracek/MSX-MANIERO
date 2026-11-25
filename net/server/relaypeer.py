"""Peer di prova per lo spike: entra nella stanza e rimanda ogni INPUT ricevuto (stesso frame) all'altro giocatore."""
import socket, sys
host, port, room = (sys.argv[1] if len(sys.argv) > 1 else "127.0.0.1"), 9100, 1
s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); s.settimeout(1.0); s.connect((host, port))
s.send(bytes([0x10, 1, room])); r = s.recv(20); slot = r[3]
print("peer: slot", slot, flush=True)
n = 0; s.settimeout(1.0)
import time; t0 = time.time()
while time.time() - t0 < float(sys.argv[2] if len(sys.argv) > 2 else 60):
    try: p = s.recv(100)
    except socket.timeout: continue
    if p[0] == 0x93:
        s.send(bytes([0x11, room, slot]) + p[2:5] + p[5:5 + p[4]] if False else bytes([0x11, room, slot, p[2], p[3], p[4]]) + p[5:5 + p[4]]); n += 1
print("peer: rimandati", n)
