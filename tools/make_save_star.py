#!/usr/bin/env python3
"""Pass P1: animated SAVE star (6 frames, 40x40 logical drawn at 2x = 80x80).

The painted SAVE stars of the raw captures were erased (clean_backgrounds_p1.py);
this sprite is the live one: same yellow 4-point star as Undertale's save point,
pulsing in size with two twinkles. Written to assets/overworld/save/star_N.png.
"""
import os
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "overworld", "save")
os.makedirs(OUT, exist_ok=True)
S = 40  # logical canvas
RADII = [10, 12, 14, 12, 10, 8]
TWINKLE = [(4, 6), (32, 4), (33, 30), (30, 33), (5, 31), (7, 5)]


def star_poly(cx, cy, ro, ri):
    pts = []
    for k in range(8):
        a = -3.14159265 / 2 + k * 3.14159265 / 4
        r = ro if k % 2 == 0 else ri
        pts.append((cx + r * __import__("math").cos(a), cy + r * __import__("math").sin(a)))
    return pts


for i, ro in enumerate(RADII):
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    cx, cy = 20, 20
    # dark outline then bright body then pale core
    d.polygon(star_poly(cx, cy, ro + 1.6, ro * 0.34 + 1.2), fill=(24, 18, 0, 255))
    d.polygon(star_poly(cx, cy, ro, ro * 0.34), fill=(255, 232, 40, 255))
    d.polygon(star_poly(cx, cy, ro * 0.52, ro * 0.18), fill=(255, 250, 150, 255))
    d.rectangle((cx - 1, cy - 1, cx, cy), fill=(255, 255, 255, 255))
    # twinkles (two pixels per frame, rotating)
    for k in range(2):
        tx, ty = TWINKLE[(i + k * 3) % len(TWINKLE)]
        col = (255, 246, 170, 230) if k == 0 else (255, 232, 90, 140)
        d.rectangle((tx, ty, tx + 1, ty + 1), fill=col)
    big = im.resize((S * 2, S * 2), Image.NEAREST)
    big.save(os.path.join(OUT, "star_%d.png" % i))
print("wrote", len(RADII), "frames to", OUT)
