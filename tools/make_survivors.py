#!/usr/bin/env python3
"""Survivor variants (pass 4): recolored + scarred copies of the ORIGINAL
Undertale battle sprites (assets/battle/enemies/spr_<mob>_<frame>.png).
No new artwork is drawn: only a color grade and a diagonal scar band on the
existing opaque pixels. Output: assets/battle/enemies/survivors/surv_<mob>_<frame>.png
"""
import os
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "assets", "battle", "enemies")
DST = os.path.join(SRC, "survivors")

# mob -> (frames kept, rgb multiplier, desaturation, scar lanes)
VARIANTS = {
    "froggit": (["0", "1"], (0.82, 0.92, 1.05), 0.25, 2),
    "migosp": (["0"], (1.02, 0.84, 0.98), 0.22, 2),
    "loox": (["0", "1"], (0.78, 0.86, 1.08), 0.28, 2),
    "vegetoid": (["0", "1"], (0.92, 0.96, 0.80), 0.25, 2),
    "moldsmal": (["0", "1"], (0.86, 0.92, 0.86), 0.30, 2),
    "whimsun": (["0", "1"], (0.86, 0.86, 0.94), 0.30, 2),
}


def grade(im, mult, desat, scars):
    px = im.load()
    w, h = im.size
    xs = [x for y in range(h) for x in range(w) if px[x, y][3] > 128]
    ys = [y for y in range(h) for x in range(w) if px[x, y][3] > 128]
    if not xs:
        return im
    x0, x1, y0, y1 = min(xs), max(xs), min(ys), max(ys)
    span = max(1, x1 - x0)
    # scar lanes: dark diagonal bands crossing the upper-middle of the body
    lanes = [0.32 + 0.22 * i for i in range(scars)]
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            r, g, b = r * mult[0], g * mult[1], b * mult[2]
            grey = 0.30 * r + 0.59 * g + 0.11 * b
            r = r * (1 - desat) + grey * desat
            g = g * (1 - desat) + grey * desat
            b = b * (1 - desat) + grey * desat
            t = (x - x0) / span
            v = (y - y0) / max(1, y1 - y0)
            for li, lane in enumerate(lanes):
                d = abs((t + v * 0.55) - (lane + 0.55 * (0.35 + 0.2 * li)))
                if d < 0.022:
                    r, g, b = r * 0.42, g * 0.36, b * 0.36
            px[x, y] = (int(max(0, min(255, r))), int(max(0, min(255, g))), int(max(0, min(255, b))), a)
    return im


def main():
    os.makedirs(DST, exist_ok=True)
    n = 0
    for mob, (frames, mult, desat, scars) in VARIANTS.items():
        for fr in frames:
            src = os.path.join(SRC, "spr_%s_%s.png" % (mob, fr))
            im = Image.open(src).convert("RGBA")
            if im.getbbox() is None:
                # Some original sheets have a fully transparent first frame
                # (froggit_0). Reuse the visible frame so the survivor never blinks
                # out of existence; no new pixels are drawn.
                alt = os.path.join(SRC, "spr_%s_1.png" % mob)
                if os.path.exists(alt):
                    im = Image.open(alt).convert("RGBA")
            out = grade(im, mult, desat, scars)
            out.save(os.path.join(DST, "surv_%s_%s.png" % (mob, fr)))
            n += 1
    print("wrote %d survivor variants in %s" % (n, DST))


if __name__ == "__main__":
    main()
