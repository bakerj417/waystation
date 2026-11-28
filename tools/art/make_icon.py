"""Draws the Waystation icon (a gold map pin with an anvil inside) into Media/Icon.tga.

Usage: python3 -I tools/art/make_icon.py [--png <path> <size>]
With --png it also writes a large PNG (e.g. 400 px for the CurseForge project avatar).
Shapes are signed distance fields rendered with supersampling, so no image library is needed.
Output is a 64x64 uncompressed 32-bit TGA, which the client loads as a texture. Deterministic.
"""
import math
import struct
import sys
import zlib
from pathlib import Path

OUT = Path(__file__).resolve().parents[2] / "Media" / "Icon.tga"
SIZE, SAMPLES, BORDER = 64, 4, 0.035


def seg_dist(px, py, ax, ay, bx, by):
    dx, dy = bx - ax, by - ay
    t = max(0.0, min(1.0, ((px - ax) * dx + (py - ay) * dy) / (dx * dx + dy * dy)))
    return math.hypot(px - ax - t * dx, py - ay - t * dy)


def poly(points):
    def sdf(x, y):
        d, inside = 1e9, False
        for i, (ax, ay) in enumerate(points):
            bx, by = points[(i + 1) % len(points)]
            d = min(d, seg_dist(x, y, ax, ay, bx, by))
            if (ay > y) != (by > y) and x < (bx - ax) * (y - ay) / (by - ay) + ax:
                inside = not inside
        return -d if inside else d
    return sdf


def circle(cx, cy, r):
    return lambda x, y: math.hypot(x - cx, y - cy) - r


def union(*shapes):
    return lambda x, y: min(s(x, y) for s in shapes)


def fit(shape, x0, y0, size):
    return lambda x, y: shape((x - x0) / size, (y - y0) / size) * size


def lerp(a, b, t):
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(len(a)))


ANVIL = poly([(0.00, 0.26), (0.30, 0.20), (1.00, 0.20), (1.00, 0.40), (0.80, 0.42), (0.66, 0.56),
              (0.66, 0.68), (0.86, 0.78), (0.86, 0.90), (0.14, 0.90), (0.14, 0.78), (0.34, 0.68),
              (0.34, 0.56), (0.22, 0.44), (0.08, 0.36)])
INK = (0.06, 0.05, 0.05)


def background(x, y):
    return lerp((0.16, 0.34, 0.42), (0.03, 0.08, 0.12), min(1.0, math.hypot(x - 0.5, y - 0.45) / 0.75))


def gold(_, y):
    return lerp((1.00, 0.88, 0.48), (0.80, 0.52, 0.16), max(0.0, min(1.0, y)))


LAYERS = [  # shape, paint, opacity, outline width
    (lambda x, y: math.hypot((x - 0.5) / 2.2, y - 0.93) - 0.05, lambda x, y: (0.0, 0.0, 0.0), 0.5, 0),
    (union(circle(0.5, 0.38, 0.27), poly([(0.27, 0.52), (0.5, 0.93), (0.73, 0.52)])), gold, 1.0, 0.035),
    (fit(ANVIL, 0.31, 0.21, 0.38), lambda x, y: INK, 1.0, 0),
]


def sample(x, y, aa):
    color = background(x, y)
    for shape, paint, opacity, outline in LAYERS:
        d = shape(x, y)
        if outline:
            color = lerp(color, INK, max(0.0, min(1.0, 0.5 - (d - outline) / aa)) * opacity)
        color = lerp(color, paint(x, y), max(0.0, min(1.0, 0.5 - d / aa)) * opacity)
    edge = min(x, y, 1 - x, 1 - y)
    return lerp(color, (0.0, 0.0, 0.0), 0.55 * (1 - edge / BORDER)) if edge < BORDER else color


def render(size, n=SAMPLES):
    aa = 1.5 / size
    rows = []
    for py in range(size):
        row = []
        for px in range(size):
            acc = [0.0, 0.0, 0.0]
            for sy in range(n):
                for sx in range(n):
                    c = sample((px + (sx + 0.5) / n) / size, (py + (sy + 0.5) / n) / size, aa)
                    acc = [acc[i] + c[i] for i in range(3)]
            row.append(tuple(max(0, min(255, round(v / n ** 2 * 255))) for v in acc))
        rows.append(row)
    return rows


def write_tga(path, rows):
    size = len(rows)
    header = struct.pack("<BBBHHBHHHHBB", 0, 0, 2, 0, 0, 0, 0, 0, size, size, 32, 8 | 0x20)
    body = bytes(v for row in rows for r, g, b in row for v in (b, g, r, 255))
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(header + body)


def write_png(path, rows):
    raw = b"".join(b"\x00" + bytes(v for px in row for v in px) for row in rows)

    def chunk(kind, data):
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data) & 0xFFFFFFFF)
    header = struct.pack(">IIBBBBB", len(rows[0]), len(rows), 8, 2, 0, 0, 0)
    path.parent.mkdir(parents=True, exist_ok=True)
    signature = b"\x89PNG\r\n\x1a\n"
    path.write_bytes(signature + chunk(b"IHDR", header) + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))


def main(argv):
    write_tga(OUT, render(SIZE))
    print(f"wrote {OUT}")
    if len(argv) == 3 and argv[0] == "--png":
        path = Path(argv[1])
        write_png(path, render(int(argv[2]), 2))
        print(f"wrote {path}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
