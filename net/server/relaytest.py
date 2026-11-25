"""Prova del relay (nessun MSX): due client UDP nella stessa stanza si scambiano i tasti; misura anche l'eco."""
import socket, subprocess, sys, time, os
HERE = os.path.dirname(os.path.abspath(__file__))
PORT = 9111
srv = subprocess.Popen([sys.executable, os.path.join(HERE, "levelserver.py"), "127.0.0.1", "8", "--port", str(PORT)],
                       stdout=subprocess.DEVNULL)
time.sleep(0.8)
def cl():
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); s.settimeout(1.0); s.connect(("127.0.0.1", PORT)); return s
a, b, c = cl(), cl(), cl()
def rt(s, pkt):
    s.send(pkt); return s.recv(100)
ok = True
def chk(name, cond):
    global ok; ok &= bool(cond); print(("ok   " if cond else "FAIL ") + name)
ra, rb, rc = rt(a, bytes([0x10, 1, 7])), rt(b, bytes([0x10, 1, 7])), rt(c, bytes([0x10, 1, 7]))
chk("join slot 0", ra[:5] == bytes([0x90, 1, 0, 0, 1]))
chk("join slot 1", rb[:5] == bytes([0x90, 1, 0, 1, 2]))
chk("stanza piena", rc[2] == 8)
import levelserver; levelserver.STALE = 0.5
chk("rejoin stesso slot", rt(a, bytes([0x10, 2, 7]))[3] == 0)
a.send(bytes([0x11, 7, 0, 5, 0, 2, 0x80, 0x01]))           # frame 5, 2 tasti
p = b.recv(100)
chk("inoltro a B", p == bytes([0x93, 0, 5, 0, 2, 0x80, 0x01]))
b.send(bytes([0x11, 7, 1, 5, 0, 1, 0x10]))
chk("inoltro ad A", a.recv(100) == bytes([0x93, 1, 5, 0, 1, 0x10]))
c.send(bytes([0x11, 7, 0, 9, 0, 1, 0xFF]))
b.settimeout(0.3)
try: b.recv(100); chk("intruso ignorato", False)
except socket.timeout: chk("intruso ignorato", True)
b.settimeout(1.0)
chk("eco", rt(a, bytes([0x12, 9, 1, 2, 3])) == bytes([0x92, 9, 1, 2, 3]))
t = time.perf_counter(); N = 500
for i in range(N):
    a.send(bytes([0x11, 7, 0, i & 255, 0, 1, i & 255])); b.recv(100)
print("inoltro A->B: %.3f ms medio (loopback)" % ((time.perf_counter() - t) * 1000 / N))
# il modulo importato non e' il server avviato: per la prova dell'eviction si usa un Server locale
S = levelserver.Server(levelserver.Store(os.path.join(HERE, "store")))
S.rooms.clear()
A, B, C = ("a", 1), ("b", 2), ("c", 3)
chk("evict: a", S.handle(bytes([0x10, 1, 9]), A)[3] == 0)
chk("evict: b", S.handle(bytes([0x10, 1, 9]), B)[3] == 1)
chk("evict: piena", S.handle(bytes([0x10, 1, 9]), C)[2] == 8)
time.sleep(0.7)
S.handle(bytes([0x11, 9, 1, 0, 0, 1, 5]), B)      # b e' vivo
chk("evict: c prende il posto di a", S.handle(bytes([0x10, 1, 9]), C)[:4] == bytes([0x90, 1, 0, 0]))
srv.terminate()
print("TUTTO OK" if ok else "ERRORI"); sys.exit(0 if ok else 1)
