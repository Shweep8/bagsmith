"""Generate two small white icons (32-bit TGA, 64 x 64) for the bank window's link button. 2.6.0-beta4.

ui-link.tga: two chain links joined by a bar: the bank window shows the same character as your bags. ui-link-off.tga:
the two links with a little break between them: the bank window picks its own (Shweep: "a toggle beside the alt dropdown
in bank to have it follow main bag or toggle independently ... an icon button could work like a link icon that is
together or broken"). Drawn as the other icons are (tools/generate_controller_icons.py): bold white shapes and 5-texel
outlines, rounded, with a soft edge of one texel (8 by 8 samples a texel), white everywhere so a tint is the whole color.

    python3 tools/generate_link_icons.py
"""
from pathlib import Path
import math
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
from generate_controller_icons import MEDIA, STROKE, render, write_tga   # noqa: E402

R = 9.5   # a link's half width


def capsule(px, py, ax, ay, bx, by, r):
    """signed distance to a capsule: the segment a-b grown by r (negative inside)"""
    vx, vy = bx - ax, by - ay
    t = max(0.0, min(1.0, ((px - ax) * vx + (py - ay) * vy) / (vx * vx + vy * vy)))
    return math.hypot(px - (ax + t * vx), py - (ay + t * vy)) - r


def band(d):
    return -STROKE <= d <= 0


def stroke(px, py, ax, ay, bx, by, half):
    return capsule(px, py, ax, ay, bx, by, half) <= 0


def linked(px, py):
    # two links along the diagonal, joined by a bar between them
    if band(capsule(px, py, 11, 53, 24, 40, R)) or band(capsule(px, py, 40, 24, 53, 11, R)):
        return True
    return stroke(px, py, 23, 41, 41, 23, 2.6)


def broken(px, py):
    # the same two links, shorter and apart, and two short strokes where they broke
    if band(capsule(px, py, 11, 53, 24, 40, R)) or band(capsule(px, py, 40, 24, 53, 11, R)):
        return True
    return stroke(px, py, 25, 25, 19, 19, 2.6) or stroke(px, py, 39, 39, 45, 45, 2.6)


if __name__ == '__main__':
    write_tga(MEDIA / 'ui-link.tga', render(linked))
    write_tga(MEDIA / 'ui-link-off.tga', render(broken))
