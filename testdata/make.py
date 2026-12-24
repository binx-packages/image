"""Draws the test pictures and hashes decoded ones (see make.sh).

  make.py draw DIR          plain.ppm, tiny.ppm and clear.pam in DIR
  make.py hash NAME FILE    one line of expected.txt from a PPM, PGM or PAM
"""
import math
import sys


def draw(folder):
    w, h = 61, 47
    plain, clear = bytearray(), bytearray()
    seed = 1
    for y in range(h):
        for x in range(w):
            # A sky, a sun, hills, and some grain.
            r, g, b = 90 + 2 * x, 140 + y, 220 - 2 * y
            if math.hypot(x - 44, y - 12) < 8:
                r, g, b = 250, 200, 40
            if y > 30 + 6 * math.sin(x / 7):
                r, g, b = 30 + x, 110 - y, 40
            if 8 <= x < 20 and 20 <= y < 40:
                r, g, b = (200, 30, 30) if (x // 3 + y // 3) % 2 else (240, 240, 235)
            seed = (seed * 1103515245 + 12345) & 0x7FFFFFFF
            grain = (seed >> 16) % 9 - 4
            c = [max(0, min(255, v + grain)) for v in (r, g, b)]
            plain += bytes(c)
            clear += bytes(c + [max(0, min(255, int(255 - 9 * max(0, math.hypot(x - 30, y - 23) - 10))))])
    open(folder + "/plain.ppm", "wb").write(b"P6 %d %d 255\n" % (w, h) + plain)
    open(folder + "/clear.pam", "wb").write(
        b"P7\nWIDTH %d\nHEIGHT %d\nDEPTH 4\nMAXVAL 255\nTUPLTYPE RGB_ALPHA\nENDHDR\n" % (w, h) + clear)
    tiny = b"".join(bytes(plain[3 * (y * w + 8):3 * (y * w + 11)]) for y in range(18, 23))
    open(folder + "/tiny.ppm", "wb").write(b"P6 3 5 255\n" + tiny)


def pixels(data):
    if data[:2] == b"P7":
        head, data = data.split(b"ENDHDR\n", 1)
        fields = dict(l.split(None, 1) for l in head.split(b"\n")[1:] if l)
        return int(fields[b"WIDTH"]), int(fields[b"HEIGHT"]), int(fields[b"DEPTH"]), data
    magic, w, h, rest = data.split(None, 3)
    top, data = rest[:3], rest[4:]
    assert top == b"255"
    return int(w), int(h), 1 if magic == b"P5" else 3, data


def hashed(data):
    """As `sum` in the tests; what can't be seen counts as 0."""
    w, h, depth, d = pixels(data)
    s = 0
    for i in range(0, w * h * depth, depth):
        if depth == 1:
            p = d[i] * 0x1010100 | 255
        else:
            a = d[i + 3] if depth == 4 else 255
            p = 0 if a == 0 else d[i] << 24 | d[i + 1] << 16 | d[i + 2] << 8 | a
        s = (s * 31 + p) & 0xFFFFFFFFFFFF
    return w, h, s


if sys.argv[1] == "draw":
    draw(sys.argv[2])
else:
    print(sys.argv[2], *hashed(open(sys.argv[3], "rb").read()))
