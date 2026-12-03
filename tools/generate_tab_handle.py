"""Generate the Collapsible Tabs handle's art (32-bit TGA). 2.0.0-beta29, drawn anew in 2.0.0-beta30.

Drawn to Shweep's own mockup of 2 Dec, and his word on beta29 ("feels more like an extension of the frame rather than
layered on top of it ... a bit thicker framed so it matches in each theme"): the window's own edge, in each skin's own
colors and thickness, bends out of its line and back round a six-sided button set into the bend, a narrow recess
between them. Folded ("out") the edge bends out of the window and the button sits in the bump; open ("in") it bends
into the window and the button sits in the notch, its outer side where the edge's outer side was. Nothing is laid over
the frame past the window's bounds. The arrow is its own white file, tinted in the game.

    python3 tools/generate_tab_handle.py

Writes BagSmith/Media/ui-tabhandle-<skin>-<out|in>-<h|v>.tga (h: along the bottom edge, the outside down; v: along
the left edge, the outside to the left; the right edge uses v flipped), ui-tabhandle-arrow-<down|right>.tga, and the
Settings card's small handle, ui-tabhandle-card-<h|v>.tga (2.0.0-beta30, Shweep: "fix the skeleton for the collapsible
tabs so the handle looks better and more like a pointy thing").

Every measure is in the game's UI units, PX of the file's pixels to one. The numbers in View.TAB_HANDLE (View.lua)
must match CANVAS, LINE, LONG, DEPTH, BUTTON and each skin's EDGE below. The edge's rings were measured on Shweep's
beta29 screenshots, one screen pixel (1/1.45 of a UI unit) each, outside in.
"""
from pathlib import Path
import math
import struct

MEDIA = Path(__file__).resolve().parents[1] / 'BagSmith' / 'Media'
PX, SAMPLES = 4, 4
CANVAS = (64, 32)       # along the edge, across it (UI units): 256 x 128 pixels
LINE = 12               # the edge's outer side, this far in from the canvas's outside end (20 to its inside end)
LONG, CHAMFER = 46, 8   # the tab along the edge at its base, its cut corners (45 degrees)
BUTTON, RECESS = 8, 1.5
DEPTH = BUTTON + RECESS  # how far the edge bends: 9.5
ONE = 1 / 1.45          # one of Shweep's screen pixels

# Each skin's edge, outside in: (thickness, color). Classic: a dark outline, the gold metal, a dark line and a soft
# shade into the window; Modern: its light line, its dark line, a shade. A soft shadow falls outside the bent part.
EDGE = {
    'classic': dict(outline=(ONE, (8, 6, 3)),
                    rings=[(ONE, (78, 50, 11)), (ONE, (115, 87, 48)), (ONE, (163, 132, 90)), (ONE, (139, 113, 81)),
                           (ONE, (57, 39, 14)), (ONE, (63, 39, 6)), (ONE, (69, 41, 12)), (ONE, (25, 16, 6)),
                           (ONE, (4, 4, 3)), (ONE, (23, 20, 14)), (ONE, (30, 26, 18))],
                    shadow=[0.35, 0.15], inside=(37, 32, 24), recess=(20, 17, 12),
                    rim=[(ONE, (166, 129, 85)), (ONE, (78, 50, 11))], fill=((44, 37, 27), (27, 22, 16))),
    'modern': dict(outline=None,
                   rings=[(ONE, (56, 50, 42)), (ONE, (19, 17, 14)), (ONE, (15, 14, 11)), (ONE, (22, 20, 17))],
                   shadow=[0.55, 0.3], inside=(27, 25, 21), recess=(18, 17, 14),
                   rim=[(ONE, (78, 71, 61)), (ONE, (14, 13, 11))], fill=((36, 34, 29), (24, 22, 19))),
}


def thickness(skin):
    """the edge's rings, its outer side to its inner side (the outline lies outside the outer side)"""
    return sum(t for t, _ in EDGE[skin]['rings'])


def seg(px, py, ax, ay, bx, by):
    dx, dy = bx - ax, by - ay
    t = max(0.0, min(1.0, ((px - ax) * dx + (py - ay) * dy) / (dx * dx + dy * dy)))
    return math.hypot(px - (ax + t * dx), py - (ay + t * dy))


def inside_poly(x, y, poly):
    c = False
    for i in range(len(poly)):
        (x1, y1), (x2, y2) = poly[i], poly[i - 1]
        if (y1 > y) != (y2 > y) and x < (x2 - x1) * (y - y1) / (y2 - y1) + x1:
            c = not c
    return c


def ring_at(rings, dist):
    acc = 0
    for t, col in rings:
        acc += t
        if dist < acc:
            return col
    return None


def shape(skin, way):
    """color(u, v) -> (rgb, alpha) or None: u along the edge from the tab's middle, v inward from the edge's outer side"""
    st = EDGE[skin]
    T = thickness(skin)
    d = DEPTH if way == 'in' else -DEPTH
    a, b = -LONG / 2, LONG / 2
    bent = [(a, 0.0), (a + CHAMFER, d), (b - CHAMFER, d), (b, 0.0)]
    path = [(-99.0, 0.0)] + bent + [(99.0, 0.0)]
    inward = [(-99.0, 0.0)] + bent + [(99.0, 0.0), (99.0, 99.0), (-99.0, 99.0)]   # the window's side of the edge
    if way == 'in':
        button = [(a + RECESS, 0.0), (a + RECESS + CHAMFER * BUTTON / DEPTH, BUTTON),
                  (b - RECESS - CHAMFER * BUTTON / DEPTH, BUTTON), (b - RECESS, 0.0)]
        bump = bent                                   # the notch: between the frame's line and the bent edge
    else:
        top = -DEPTH + T + RECESS
        button = [(a + RECESS + 1.0, T), (a + CHAMFER + RECESS * 0.6, top), (b - CHAMFER - RECESS * 0.6, top),
                  (b - RECESS - 1.0, T)]
        bump = [(a, T), (a, 0.0)] + bent[1:3] + [(b, 0.0), (b, T)]
    ftop, fbot = st['fill']

    def button_color(u, v):
        dist = min(seg(u, v, *button[i], *button[(i + 1) % 4]) for i in range(4))
        c = ring_at(st['rim'], dist)
        if c:
            return c
        lo, hi = min(p[1] for p in button), max(p[1] for p in button)
        k = (v - lo) / (hi - lo) if hi > lo else 0
        if way == 'in':
            k = 1 - k                                 # lighter toward the window's outside
        return tuple(round(ftop[i] + (fbot[i] - ftop[i]) * k) for i in range(3))

    def color(u, v):
        on_window_side = inside_poly(u, v, inward)
        dists = [seg(u, v, *path[i], *path[i + 1]) for i in range(len(path) - 1)]
        dist = min(dists)
        nearest_bent = min(range(len(dists)), key=lambda i: dists[i]) in (1, 2, 3)
        # along the straight parts the edge is the frame's own: drawn there too, fading into it past the feet
        fade = 1.0 if abs(u) <= b + 3 else max(0.0, 1 - (abs(u) - (b + 3)) / 6)
        if on_window_side and dist < T:
            return ring_at(st['rings'], dist), fade
        if not on_window_side and nearest_bent:
            if st['outline'] and dist < st['outline'][0]:
                return st['outline'][1], 1.0
            off = dist - (st['outline'][0] if st['outline'] else 0)
            for i, alpha in enumerate(st['shadow']):
                if off < ONE * (i + 1):
                    if way == 'in' and inside_poly(u, v, bump):
                        break                         # (in the notch the recess is drawn below)
                    return (0, 0, 0), alpha
        if a <= u <= b and inside_poly(u, v, bump):
            if inside_poly(u, v, button):
                return button_color(u, v), 1.0
            return (st['recess'] if way == 'in' else st['inside']), 1.0
        return None
    return color


def render(skin, way):
    w, h = CANVAS[0] * PX, CANVAS[1] * PX
    col = shape(skin, way)
    rows = []
    for py in range(h):
        row = []
        for px in range(w):
            acc, wsum = [0.0, 0.0, 0.0], 0.0
            for sy in range(SAMPLES):
                for sx in range(SAMPLES):
                    u = (px + (sx + .5) / SAMPLES) / PX - CANVAS[0] / 2
                    v = CANVAS[1] - (py + (sy + .5) / SAMPLES) / PX - LINE   # the canvas's top is the window's inside
                    r = col(u, v)
                    if r and r[0] is not None and r[1] > 0:
                        c, al = r
                        acc[0] += c[0] * al; acc[1] += c[1] * al; acc[2] += c[2] * al; wsum += al
            if wsum > 0:
                row.append((round(acc[0] / wsum), round(acc[1] / wsum), round(acc[2] / wsum), round(255 * wsum / SAMPLES ** 2)))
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


# The card's small handle (Settings > Tabs > Collapsible Tabs, the On card), in the drawing's own units: 16 along the
# window's edge, 8 across, 4 file pixels to one. Along the bottom edge, the outside down: the edge bends up into the
# window round a six-sided tab, an arrow in it pointing out at the tabs. White (tinted to the look's accent in the game)
# on a dark fill that hides the window's edge line behind it.
CARD = (16, 8)
CARD_DEEP, CARD_CUT, CARD_PX = 5, 2.5, 4


def card():
    w, h = CARD[0] * CARD_PX, CARD[1] * CARD_PX
    a, b = 0.5, CARD[0] - 0.5
    poly = [(a, 0), (a + CARD_CUT, CARD_DEEP), (b - CARD_CUT, CARD_DEEP), (b, 0)]   # v up from the edge
    rows = []
    for py in range(h):
        row = []
        for px in range(w):
            line = fill = arr = n = 0
            for sy in range(SAMPLES):
                for sx in range(SAMPLES):
                    u = (px + (sx + .5) / SAMPLES) / CARD_PX
                    v = CARD[1] - (py + (sy + .5) / SAMPLES) / CARD_PX - 1      # the edge 1 unit above the file's foot
                    n += 1
                    if -1 <= v <= CARD_DEEP + 0.5 and min(seg(u, v, *poly[i], *poly[i + 1]) for i in range(3)) < 0.55:
                        line += 1
                    elif 0 <= v <= CARD_DEEP and inside_poly(u, v, poly):
                        # the arrow: pointing down, out of the window, at the tabs
                        cx, top, bot, half = CARD[0] / 2, CARD_DEEP - 1.2, 1.0, 2.4
                        if bot <= v <= top and abs(u - cx) <= half * (v - bot) / (top - bot):
                            arr += 1
                        else:
                            fill += 1
            lit = line + arr
            alpha = round(255 * (lit + fill * 0.85) / n)
            v_ = round(255 * lit / (lit + fill)) if (lit + fill) else 0
            row.append((v_, v_, v_, alpha))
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
    for skin in EDGE:
        for way in ('out', 'in'):
            rows = render(skin, way)
            write_tga(MEDIA / f'ui-tabhandle-{skin}-{way}-h.tga', rows)
            write_tga(MEDIA / f'ui-tabhandle-{skin}-{way}-v.tga', turn(rows))
    write_tga(MEDIA / 'ui-tabhandle-arrow-down.tga', arrow('down'))
    write_tga(MEDIA / 'ui-tabhandle-arrow-right.tga', arrow('right'))
    c = card()
    write_tga(MEDIA / 'ui-tabhandle-card-h.tga', c)
    write_tga(MEDIA / 'ui-tabhandle-card-v.tga', turn(c))


if __name__ == '__main__':
    generate()
