#!/usr/bin/env python3
"""Put the former Pixellab sprites on the Undertale 2x pixel grid (pass 4).

The rest of the game draws original Undertale art at 2x: one art pixel is a
2x2 screen pixel block (Frisk 20x30 -> 40x60, Flowey 25x25 -> 50x50, monster
battle sprites 104..112 px wide, buttons 110x42 drawn 1:1). These sprites were
drawn on a finer grid (Nova 64x64 at 1:1, soul 32x32, icons 32x32, cracked
plate 96x32), so their pixels were half the size. Each image is reduced to its
art grid (2x2 block majority vote) then expanded back with nearest neighbour:
the file keeps the same pixel size, but every pixel is now a 2x2 block.

Idempotent: an image already on the 2x grid (every 2x2 block uniform) is left
untouched.
"""
import glob
import os
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TARGETS = sorted(glob.glob(os.path.join(ROOT, "assets", "player", "nova", "*.png"))) + [
    os.path.join(ROOT, "assets", "battle", "ui", "soul_heart.png"),
    os.path.join(ROOT, "assets", "battle", "ui", "cracked_button.png"),
    os.path.join(ROOT, "assets", "battle", "items", "icon_pie.png"),
    os.path.join(ROOT, "assets", "battle", "items", "icon_noodles.png"),
]


def on_grid(im):
    px = im.load()
    w, h = im.size
    for y in range(0, h, 2):
        for x in range(0, w, 2):
            a = px[x, y]
            if px[x + 1, y] != a or px[x, y + 1] != a or px[x + 1, y + 1] != a:
                return False
    return True


def regrid(im):
    w, h = im.size
    assert w % 2 == 0 and h % 2 == 0, (w, h)
    src = im.load()
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    dst = out.load()
    for y in range(0, h, 2):
        for x in range(0, w, 2):
            cols = {}
            for dy in (0, 1):
                for dx in (0, 1):
                    c = src[x + dx, y + dy]
                    if c[3] < 128:
                        continue
                    cols[c[:3]] = cols.get(c[:3], 0) + 1
            if not cols:
                continue
            best = max(cols.items(), key=lambda kv: (kv[1], kv[0]))[0]
            c = (best[0], best[1], best[2], 255)
            for dy in (0, 1):
                for dx in (0, 1):
                    dst[x + dx, y + dy] = c
    return out


def main():
    done = 0
    skipped = 0
    for path in TARGETS:
        im = Image.open(path).convert("RGBA")
        if on_grid(im):
            skipped += 1
            continue
        regrid(im).save(path)
        done += 1
    print("regrid: %d images processed, %d already on grid" % (done, skipped))


if __name__ == "__main__":
    main()
