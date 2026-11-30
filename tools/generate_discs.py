"""Generate the round pieces of Settings' round toggles: a white disc at two sizes (32-bit TGA).

A disc fills its image edge to edge, so a piece drawn N pixels wide is a circle N pixels wide, and its rim is one
texel of soft edge (8 by 8 samples a texel) and no more. The game's own round mask, used before these, has a wider,
softer rim, which is what made a thin ring look blurred. Two sizes because the game shrinks an image without
smoothing it much: each is close to the size its piece is drawn at (a pill's end, about 30 to 64 pixels; its dot,
about 12 to 32).
"""
from pathlib import Path
import struct

SAMPLES = 8
MEDIA = Path(__file__).resolve().parents[1] / 'BagSmith' / 'Media'
DISCS = {'ui-disc.tga': 64, 'ui-disc-small.tga': 32}


def coverage(x, y, size):
    """How much of texel (x, y) lies inside the circle that touches all four sides of the image."""
    r = size / 2
    inside = 0
    for sy in range(SAMPLES):
        for sx in range(SAMPLES):
            dx = x + (sx + .5) / SAMPLES - r
            dy = y + (sy + .5) / SAMPLES - r
            inside += dx * dx + dy * dy <= r * r
    return inside / SAMPLES**2


def encode(size):
    # white everywhere, so a tint is the whole color and the soft rim has no dark fringe; only the alpha changes
    data = bytearray()
    for y in range(size):
        for x in range(size):
            data.extend((255, 255, 255, round(255 * coverage(x, y, size))))
    header = struct.pack('<BBBHHBHHHHBB', 0, 0, 10, 0, 0, 0, 0, 0, size, size, 32, 8)
    encoded = bytearray()
    for row in range(size):
        pos, end = row * size * 4, (row + 1) * size * 4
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
    for name, size in DISCS.items():
        (MEDIA / name).write_bytes(encode(size))


if __name__ == '__main__':
    generate()
