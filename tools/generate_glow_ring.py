"""Generate the soft ring of light the bags and bank windows' top-left icon shows when pointed at (32-bit TGA).

(2.1.0-beta2, Shweep on beta1: "the ring around the top left bagsmith icon in classic has no soft glow on hover"; "the
modern bag icon in top left would be nice to see that soft glow with the accent color on hover") A ring, not a disc:
its centre is clear, so the icon under it stays as it is and only the ring round it lights. Its brightest at RING of
the image's half-width, fading inward over IN and outward, further, over OUT (a glow spills outward), each a soft
bell, never a hard edge. White everywhere, so a tint is its colour (warm gold in Classic, the accent in Modern); only
the alpha changes. Drawn with ADD.

In Classic it is drawn 100 px across over the 58 px portrait, so its brightest circle, 62 px across, sits on the
portrait's ring and the glow spills a little past it; in Modern 36 px across, its brightest circle 22 px across, round
the 16 px icon.
"""
from pathlib import Path
import math
import struct

SIZE = 128
RING, IN, OUT = 0.62, 0.08, 0.12   # as parts of the half-width; faded to nothing before the image's edge
SAMPLES = 4
MEDIA = Path(__file__).resolve().parents[1] / 'BagSmith' / 'Media'
NAME = 'ui-glow-ring.tga'


def alpha(x, y):
    """The ring's light at texel (x, y), averaged over SAMPLES by SAMPLES points."""
    half = SIZE / 2
    total = 0.0
    for sy in range(SAMPLES):
        for sx in range(SAMPLES):
            dx = (x + (sx + .5) / SAMPLES - half) / half
            dy = (y + (sy + .5) / SAMPLES - half) / half
            r = math.sqrt(dx * dx + dy * dy)
            w = IN if r < RING else OUT
            total += math.exp(-0.5 * ((r - RING) / w) ** 2)
    a = total / SAMPLES ** 2
    return 0 if a < 0.004 else a   # (the far corners: nothing, not a faint square)


def encode():
    data = bytearray()
    for y in range(SIZE):
        for x in range(SIZE):
            data.extend((255, 255, 255, round(255 * alpha(x, y))))
    header = struct.pack('<BBBHHBHHHHBB', 0, 0, 10, 0, 0, 0, 0, 0, SIZE, SIZE, 32, 8)
    encoded = bytearray()
    for row in range(SIZE):
        pos, end = row * SIZE * 4, (row + 1) * SIZE * 4
        while pos < end:
            pixel = data[pos:pos + 4]
            count = 1
            while pos + count * 4 < end and count < 128 and data[pos + count * 4:pos + count * 4 + 4] == pixel:
                count += 1
            encoded.append(127 + count)
            encoded.extend(pixel)
            pos += count * 4
    return header + encoded


def generate():
    (MEDIA / NAME).write_bytes(encode())


if __name__ == '__main__':
    generate()
