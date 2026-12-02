"""Generate the Collapsible Tabs handle's art (32-bit TGA), 2.0.0-beta29.

Drawn to Shweep's own mockup: the window's edge bends out of its line into a six-sided tab, a solid arrow inside.
Folded ("out"), the edge bends out of the window; open ("in"), it bends into it. Each skin has its own edge: Modern's
two lines (a light one, then a dark one), Classic's gold metal. The arrow is its own white file, tinted in the game.

    python3 tools/generate_tab_handle.py

Writes BagSmith/Media/ui-tabhandle-<skin>-<out|in>-<h|v>.tga (h: along the bottom edge, the outside down; v: along
the left edge, the outside to the left; the right edge uses v flipped) and ui-tabhandle-arrow-<down|right>.tga.

Every measure is in the game's UI units, PX of the file's pixels to one. The numbers in View.TAB_HANDLE.art
(View.lua) must match CANVAS, LINE and the shape below.
"""
from pathlib import Path
import math
import struct

MEDIA = Path(__file__).resolve().parents[1] / 'BagSmith' / 'Media'
PX, SAMPLES = 4, 4
CANVAS = (64, 32)       # along the edge, across it (UI units): 256 x 128 pixels
LINE = 16               # the edge's line, across from the canvas's outside end
LONG, DEPTH, CHAMFER = 46, 8, 8   # the tab: its base along the edge, how far it bends, its cut corners (45 degrees)

# The window's edge, outside in: each ring's thickness and color. Modern: the frame's light line, then its dark one.
# Classic: the frame's metal, dark rims round a gold that is brightest near the outside, as the game's frame art.
SKINS = {
    'modern': dict(rings=[(0.7, (85, 76, 66)), (1.4, (16, 15, 13))], fill=(26, 24, 20),
                   clear_out=1.2, clear_in=2.0),
    'classic': dict(rings=[(0.6, (12, 3, 0)), (0.6, (96, 70, 38)), (0.6, (159, 132, 98)), (0.6, (118, 88, 52)),
                           (0.6, (62, 38, 8)), (0.6, (14, 5, 0))], fill=(39, 33, 26),
                    clear_out=3.8, clear_in=4.0),
}


def seg_dist(px, py, ax, ay, bx, by):
    dx, dy = bx - ax, by - ay
    t = max(0.0, min(1.0, ((px - ax) * dx + (py - ay) * dy) / (dx * dx + dy * dy)))
    return math.hypot(px - (ax + t * dx), py - (ay + t * dy))


def shape(skin, way):
    """The color at a point (along, across), across measured outward from the edge's line; None outside the art."""
    st = SKINS[skin]
    d = 1 if way == 'out' else -1            # which way the tab bends: outward or into the window
    a, b = (CANVAS[0] - LONG) / 2, (CANVAS[0] + LONG) / 2
    tip = d * DEPTH
    poly = [(a, 0.0), (a + CHAMFER, tip), (b - CHAMFER, tip), (b, 0.0)]
    total = sum(t for t, _ in st['rings'])

    def color(x, y):
        # inside the tab: between the line and its three outer sides
        on_side = y * d >= 0
        inside = False
        if on_side and abs(y) <= DEPTH:
            reach = abs(y)                    # the cut corners: 45 degrees
            inside = (a + reach * CHAMFER / DEPTH) <= x <= (b - reach * CHAMFER / DEPTH)
        if inside:
            return st['fill']
        # the rings, round the three outer sides, on the tab's side of the line only
        if on_side:
            dist = min(seg_dist(x, y, *poly[i], *poly[i + 1]) for i in range(3))
            if dist < total:
                acc = total
                for t, col in st['rings']:   # outermost first: the farthest from the tab
                    acc -= t
                    if dist >= acc:
                        return col
        # the window's own edge across the tab's base, cleared so the edge runs round the tab instead
        if a <= x <= b:
            lo, hi = (-st['clear_in'], 0.0) if way == 'out' else (0.0, st['clear_out'])
            if lo <= y <= hi:
                return st['fill']
        return None
    return color


def render(skin, way):
    w, h = CANVAS[0] * PX, CANVAS[1] * PX
    col = shape(skin, way)
    rows = []
    for py in range(h):
        row = []
        for px in range(w):
            acc = [0, 0, 0, 0]
            for sy in range(SAMPLES):
                for sx in range(SAMPLES):
                    x = (px + (sx + .5) / SAMPLES) / PX
                    # across: the canvas's top is the window's inside, its bottom the outside
                    y = (LINE - (CANVAS[1] - (py + (sy + .5) / SAMPLES) / PX))
                    c = col(x, y)
                    if c:
                        acc[0] += c[0]; acc[1] += c[1]; acc[2] += c[2]; acc[3] += 1
            n = acc[3]
            if n:
                row.append((round(acc[0] / n), round(acc[1] / n), round(acc[2] / n), round(255 * n / SAMPLES ** 2)))
            else:
                row.append((0, 0, 0, 0))
        rows.append(row)
    return rows


def arrow(direction):
    """A solid triangle, white, with a thin dark rim (it keeps its edge on any color), 8 by 8 UI units."""
    size = 8 * PX
    def inside(x, y, grow):
        # pointing down: a base along the top, the tip at the bottom
        cx, top, bot, half = 4.0, 1.6 - grow, 6.9 + grow * 1.4, 3.4 + grow
        if not (top <= y <= bot):
            return False
        return abs(x - cx) <= half * (bot - y) / (bot - top)
    rows = []
    for py in range(size):
        row = []
        for px in range(size):
            core = rim = 0
            for sy in range(SAMPLES):
                for sx in range(SAMPLES):
                    x, y = (px + (sx + .5) / SAMPLES) / PX, (py + (sy + .5) / SAMPLES) / PX
                    if direction == 'right':
                        x, y = y, x
                    if inside(x, y, 0):
                        core += 1
                    elif inside(x, y, 0.55):
                        rim += 1
            n = core + rim
            v = round(255 * core / n) if n else 0
            row.append((v, v, v, round(255 * n / SAMPLES ** 2)))
        rows.append(row)
    return rows


def write_tga(path, rows):
    """32-bit TGA, run-length encoded, rows bottom first (the origin the game's other files use)."""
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
            out.append(127 + n)                                     # a run of n (one is a run too)
            out.extend(pixels[i])
            i += n
    path.write_bytes(header + out)


def turn(rows):
    """Along the bottom edge (outside down) to along the left edge (outside to the left): a quarter turn clockwise."""
    h, w = len(rows), len(rows[0])
    return [[rows[h - 1 - c][r] for c in range(h)] for r in range(w)]


def generate():
    for skin in SKINS:
        for way in ('out', 'in'):
            rows = render(skin, way)
            write_tga(MEDIA / f'ui-tabhandle-{skin}-{way}-h.tga', rows)
            write_tga(MEDIA / f'ui-tabhandle-{skin}-{way}-v.tga', turn(rows))
    write_tga(MEDIA / 'ui-tabhandle-arrow-down.tga', arrow('down'))
    write_tga(MEDIA / 'ui-tabhandle-arrow-right.tga', arrow('right'))


if __name__ == '__main__':
    generate()
