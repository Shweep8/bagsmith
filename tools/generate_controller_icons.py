"""Generate two small white icons (32-bit TGA, 64 x 64), tinted in the game like the item menu's others. 2.5.0-beta4.

ui-chat.tga: a speech bubble with three dots, for the item menu's Share in Chat (Shweep on beta3: "Share in Chat needs
a Chat bubble icon"). ui-controller.tga: a controller, for Settings' Controller card. Drawn as the menu's other icons
are (the star, the pouch, the wallet): bold white shapes and 5-texel outlines, rounded, with a soft edge of one texel
(8 by 8 samples a texel), white everywhere so a tint is the whole color.

    python3 tools/generate_controller_icons.py
"""
from pathlib import Path
import math
import struct

MEDIA = Path(__file__).resolve().parents[1] / 'BagSmith' / 'Media'
SIZE, SAMPLES, STROKE = 64, 8, 5.0


def round_rect(px, py, x0, y0, x1, y1, r):
    """signed distance to a rounded rectangle (negative inside)"""
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    hx, hy = (x1 - x0) / 2 - r, (y1 - y0) / 2 - r
    qx, qy = abs(px - cx) - hx, abs(py - cy) - hy
    return math.hypot(max(qx, 0), max(qy, 0)) + min(max(qx, qy), 0) - r


def circle(px, py, cx, cy, r):
    return math.hypot(px - cx, py - cy) - r


def triangle(px, py, a, b, c):
    """inside a triangle (any winding)"""
    def side(p, q, r):
        return (p[0] - r[0]) * (q[1] - r[1]) - (q[0] - r[0]) * (p[1] - r[1])
    p = (px, py)
    d1, d2, d3 = side(p, a, b), side(p, b, c), side(p, c, a)
    neg = d1 < 0 or d2 < 0 or d3 < 0
    pos = d1 > 0 or d2 > 0 or d3 > 0
    return not (neg and pos)


def ring(d):
    """on the outline: the band STROKE wide just inside the shape's edge"""
    return -STROKE <= d <= 0


def chat(px, py):
    body = round_rect(px, py, 6, 8, 58, 46, 11)
    if ring(body):
        return True
    if body > -0.5 and triangle(px, py, (15, 43), (29, 43), (11, 58)):   # the tail, below the bubble's edge
        return True
    return any(circle(px, py, x, 27, 4) <= 0 for x in (20, 32, 44))       # three dots


def controller(px, py):
    # the body: a wide rounded bar and two grips, one shape
    body = min(round_rect(px, py, 6, 16, 58, 42, 12), circle(px, py, 17, 41, 11), circle(px, py, 47, 41, 11))
    if ring(body):
        return True
    # a cross on the left, two buttons on the right
    if (abs(px - 20) <= 7 and abs(py - 29) <= 2.2) or (abs(px - 20) <= 2.2 and abs(py - 29) <= 7):
        return True
    return circle(px, py, 41, 26, 3.4) <= 0 or circle(px, py, 47, 32, 3.4) <= 0


def render(shape):
    rows = []
    for y in range(SIZE):
        row = []
        for x in range(SIZE):
            n = sum(shape(x + (sx + .5) / SAMPLES, y + (sy + .5) / SAMPLES)
                    for sy in range(SAMPLES) for sx in range(SAMPLES))
            row.append((255, 255, 255, round(255 * n / SAMPLES ** 2)))
        rows.append(row)
    return rows


def write_tga(path, rows):
    """32-bit TGA, run-length encoded, rows bottom first (as the game's other files are)."""
    h, w = len(rows), len(rows[0])
    header = struct.pack('<BBBHHBHHHHBB', 0, 0, 10, 0, 0, 0, 0, 0, w, h, 32, 8)
    out = bytearray()
    for row in reversed(rows):
        pixels = [bytes((p[2], p[1], p[0], p[3])) for p in row]   # BGRA
        i = 0
        while i < w:
            n = 1
            while i + n < w and n < 128 and pixels[i + n] == pixels[i]:
                n += 1
            out.append(127 + n)
            out.extend(pixels[i])
            i += n
    path.write_bytes(header + out)


if __name__ == '__main__':
    write_tga(MEDIA / 'ui-chat.tga', render(chat))
    write_tga(MEDIA / 'ui-controller.tga', render(controller))
