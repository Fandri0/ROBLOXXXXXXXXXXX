"""Regenerate the StyleKit surface and palette proof. Python 3.8+, standard library only."""

from pathlib import Path
from struct import pack
from zlib import compress, crc32
import math


ROOT = Path(__file__).resolve().parent
PITCH = 128  # one stud in the UV map
HALF = 36.0
RADIUS = 2.5
PALETTES = {
    "Meadow": ((121, 226, 37), (135, 236, 47)),
    "Coolant": ((38, 212, 208), (59, 224, 214)),
    "Glitch": ((162, 81, 233), (176, 94, 243)),
    "Garden": ((35, 89, 217), (40, 99, 228)),
}


def chunk(kind, data):
    return pack(">I", len(data)) + kind + data + pack(">I", crc32(kind + data))


def save_png(path, rows, channels):
    width = len(rows[0]) // channels
    assert all(len(row) == width * channels for row in rows)
    header = pack(">IIBBBBB", width, len(rows), 8, {3: 2, 4: 6}[channels], 0, 0, 0)
    data = compress(b"".join(b"\0" + row for row in rows), 9)
    path.write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", header)
                     + chunk(b"sRGB", b"\0") + chunk(b"IDAT", data) + chunk(b"IEND", b""))


def distance(x, y):
    """Signed distance to a square with a small rounded edge."""
    dx, dy = abs(x) - HALF + RADIUS, abs(y) - HALF + RADIUS
    return math.hypot(max(dx, 0), max(dy, 0)) + min(max(dx, dy), 0) - RADIUS


def sample(x, y):
    """Return a neutral light or dark overlay. Only the substrate supplies hue."""
    x, y = x - PITCH / 2 + 1.5, y - PITCH / 2 + 3
    face = distance(x, y)
    if face <= 0:
        # Upper left bevel catches light, lower right bevel shades the face.
        edge = min(1, max(0, 1 + face / 3.5))
        highlight = (-x * 0.65 - y) / HALF
        return 0.045 + 0.017 * highlight + 0.20 * edge * highlight
    # Offset the base a little to reveal the pressed plastic side.
    base = distance(x - 3, y - 6)
    if min(base, distance(x - 1.5, y - 3)) <= 0:
        return -0.19 - 0.055 * min(1, face / 5)
    d = max(0, min(face, base))
    contact = 0.070 * math.exp(-0.5 * (d / 2.4) ** 2)
    cast = max(0, distance(x - 4, y - 8))
    return -contact - 0.088 * math.exp(-0.5 * (cast / 4.1) ** 2)


def pixel(x, y):
    # 4x4 supersampling in premultiplied alpha. Store ordinary RGBA in the PNG.
    alpha = light = 0.0
    for i in range(4):
        for j in range(4):
            value = sample(x + (i + 0.5) / 4, y + (j + 0.5) / 4)
            alpha += abs(value)
            light += max(0, value)
    a = round(255 * alpha / 16)
    gray = round(255 * light / alpha) if a else 0
    return bytes((gray, gray, gray, a))


def proof(cell):
    """Four checkerboard panels. Box filter to 24 pixels per stud via 3x subsampling."""
    size, studs = 24, 16
    # Average light and transmittance independently, so no dark alpha fringes.
    stamp = []
    for y in range(size):
        row = []
        for x in range(size):
            light = alpha = 0
            for i in range(3):
                for j in range(3):
                    u = int((x + (i + 0.5) / 3) * PITCH / size)
                    v = int((y + (j + 0.5) / 3) * PITCH / size)
                    g, _, _, a = cell[v][4 * u:4 * u + 4]
                    light += g * a
                    alpha += a
            row.append((light / 2295, 1 - alpha / 2295))
        stamp.append(row)
    panels = []
    for colors in PALETTES.values():
        tiles = []
        for color in colors:
            patch = [bytes(round(l + t * c) for l, t in row for c in color) for row in stamp]
            assert len(set(b"".join(patch)[::3])) > 8
            tiles.append([line * (studs // 2) for line in patch] * (studs // 2))
        top = [a + b for a, b in zip(*tiles)]
        bottom = [b + a for a, b in zip(*tiles)]
        panels.append(top + bottom)
    return [a + b for a, b in zip(panels[0] + panels[2], panels[1] + panels[3])]


def main():
    cell = [b"".join(pixel(x, y) for x in range(PITCH)) for y in range(PITCH)]
    # Transparent margin on all edges, including internal repeat boundaries.
    assert not any(cell[0] + cell[-1])
    assert all(not any(row[:4] + row[-4:]) for row in cell)
    assert 45 <= max(b"".join(cell)[3::4]) <= 100
    rows = [row * 2 for row in cell] * 2
    save_png(ROOT / "Studs.png", rows, 4)
    save_png(ROOT / "Studs-preview.png", proof(cell), 3)
    print("OK: 256x256 RGBA, seamless 2x2 repeat, 4 themes, 8 colors")


if __name__ == "__main__":
    main()
