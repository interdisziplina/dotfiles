#!/usr/bin/python3 -I
"""A mouse for the nested session (lib.sh: mouse). Words are done one after the other:
  to X Y    by DX DY    click|right|middle    down    up    drag X Y (slowly, from the last "to")    wait SECONDS
A drag has to be one call, let go included: every call is a mouse of its own."""
import os, socket, struct, sys, time
wd = os.environ["WAYLAND_DISPLAY"]
if wd == os.environ.get("REAL_WD", wd): sys.exit("mouse.py: not the test session")
s = socket.socket(socket.AF_UNIX); s.connect(f"{os.environ['XDG_RUNTIME_DIR']}/{wd}")
def send(o, op, b=b""): s.sendall(struct.pack("<IHH", o, op, 8 + len(b)) + b)
def text(x): x = x.encode() + b"\0"; return struct.pack("<I", len(x)) + x + b"\0" * (-len(x) % 4)
# Wayland by hand: 2 is the registry, 4 the pointer manager, 5 our pointer
send(1, 1, struct.pack("<I", 2)); send(1, 0, struct.pack("<I", 3))
buf, names, done = b"", {}, False
while not done:
    buf += s.recv(65536)
    while len(buf) >= 8:
        o, op, n = struct.unpack("<IHH", buf[:8])
        if len(buf) < n: break
        b, buf = buf[8:n], buf[n:]
        if o == 2 and op == 0:
            name, l = struct.unpack("<II", b[:8]); names[b[8:7 + l].decode()] = name
        elif o == 1 and op == 0: sys.exit(f"mouse.py: {b!r}")
        elif o == 3: done = True
M = "zwlr_virtual_pointer_manager_v1"
send(2, 0, struct.pack("<I", names[M]) + text(M) + struct.pack("<II", 1, 4)); send(4, 0, struct.pack("<II", 0, 5))
now = lambda: int(time.monotonic() * 1000) & 0xffffffff
def by(x, y): send(5, 0, struct.pack("<Iii", now(), int(x * 256), int(y * 256))); send(5, 4)
def button(code, on): send(5, 2, struct.pack("<III", now(), code, on)); send(5, 4); time.sleep(.04)
at = (0, 0)
a = sys.argv[1:]
while a:
    k = a.pop(0)
    if k in ("to", "drag", "by"): x, y = float(a.pop(0)), float(a.pop(0))
    if k == "to":       # into the corner first: only steps work on every arrangement of screens
        by(-9000, -9000); time.sleep(.02); by(x, y); at = (x, y); time.sleep(.05); by(1, 0); by(-1, 0)
    elif k == "by": by(x, y)
    elif k == "drag":
        for _ in range(12): by((x - at[0]) / 12, (y - at[1]) / 12); time.sleep(.015)
        at = (x, y)
    elif k in ("down", "up"): button(0x110, int(k == "down"))
    elif k in ("click", "right", "middle"):
        for on in (1, 0): button({"click": 0x110, "right": 0x111, "middle": 0x112}[k], on)
    elif k == "wait": time.sleep(float(a.pop(0)))
    else: sys.exit(f"mouse.py: unknown word {k}")
    time.sleep(.05)
time.sleep(.1); send(1, 0, struct.pack("<I", 6)); s.recv(65536)
