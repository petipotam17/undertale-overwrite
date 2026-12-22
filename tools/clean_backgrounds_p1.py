#!/usr/bin/env python3
"""Pass P1: clean the authentic Undertale room captures before they are aged.

Two jobs, both on the untouched raw capture (assets/backgrounds/raw/):
  1. Painted SAVE stars. Every capture that shows a SAVE point carries the
     original 32x30 yellow star. We detect it (exact pixel signature), note its
     centre (the room then gets a REAL animated SAVE point there in the data)
     and erase the painted star, so the only star on screen is the live one.
  2. Characters that are dead or absent in OVERWRITE's story (Undyne, the
     painted Sans copies, Monster Kid, the library crowd, the umbrella kid of
     the rain room, ...) and painted objects that do nothing (the red
     Dimensional Boxes, loose crates). Each one is repainted from the
     surrounding art (`h` = repeat the pixel row from the left, `v` = repeat
     the pixel column from above, `clone` = copy a neighbouring rectangle).

The raw files are never modified; process_backgrounds.py calls clean_image().
"""
from PIL import Image
import numpy as np

# room id -> list of (x, y, w, h, mode, offset)
#   mode "h": each row is filled by repeating the pixel just left of the rect
#             (or just right when the rect touches the left edge).
#   mode "v": each column is filled by repeating the pixel just above the rect
#             (or just below when the rect touches the top edge).
#   mode "clone": copy the rect of the same size shifted by `offset` (dx, dy).
ERASE = {
    # room id -> list of (x, y, w, h, dx, dy): the rect is repainted by copying
    # the same-size rect shifted by (dx, dy) from a clean neighbouring area.
    # --- Waterfall -----------------------------------------------------------
    "waterfall_checkpoint": [
        (156, 96, 84, 118, -88, 0),        # Undyne (dead in this save file)
        (162, 274, 66, 80, -58, 0),        # Monster Kid copy standing in the room
        (486, 86, 142, 180, -165, 0),      # Sans's booth (with painted Sans inside)
    ],
    "waterfall_box_puzzle": [
        (156, 214, 82, 82, -120, 0),       # Monster Kid copy
        (430, 214, 54, 60, 66, 0),         # loose crate
    ],
    "waterfall_telescope": [
        (308, 130, 80, 94, -184, 0),       # painted Sans (Sans is a real NPC here)
        (372, 218, 54, 50, 90, 0),         # painted Dimensional Box
    ],
    "waterfall_box_1": [
        (292, 176, 56, 50, 60, 0),         # painted Dimensional Box
    ],
    "waterfall_box_2": [
        (192, 199, 58, 50, -60, 0),        # painted Dimensional Box
        (490, 126, 80, 78, -100, 0),       # umbrella kid copy
    ],
    "waterfall_gerson": [
        (452, 209, 56, 50, -64, 0),        # painted Dimensional Box
    ],
    "waterfall_rain_room": [
        (270, 176, 100, 140, 115, 0),      # umbrella kid (the statue has its own room)
    ],
    # --- Snowdin -------------------------------------------------------------
    "snowdin_forest": [
        (552, 189, 56, 50, -130, 0),       # painted Dimensional Box
    ],
    "snowdin_brothers_ext": [
        (0, 203, 94, 88, 110, 97),         # two painted figures left of the house
    ],
    "snowdin_brothers_int": [
        (344, 266, 36, 42, 40, 0),         # small painted figure by the TV
    ],
    "snowdin_library_int": [
        (376, 186, 66, 62, -70, 0),        # yellow monster at the desk
        (464, 176, 66, 68, -66, 0),        # purple editor at the desk
        (174, 274, 84, 88, 0, -88),        # Loox-like monster at the counter
        (460, 294, 68, 52, -70, 0),        # pink creature on the rug
    ],
}

# Hand-tuned fallbacks for painted stars whose colour deviates slightly.
EXTRA_STARS = {}


def _clusters(mask):
    """8-connected clusters of a boolean mask. Returns list of (x0, y0, x1, y1, count)."""
    ys, xs = np.where(mask)
    pts = set(zip(xs.tolist(), ys.tolist()))
    seen = set()
    out = []
    for p in list(pts):
        if p in seen:
            continue
        stack = [p]
        seen.add(p)
        c = []
        while stack:
            x, y = stack.pop()
            c.append((x, y))
            for dx in (-1, 0, 1):
                for dy in (-1, 0, 1):
                    q = (x + dx, y + dy)
                    if q in pts and q not in seen:
                        seen.add(q)
                        stack.append(q)
        xs2 = [q[0] for q in c]
        ys2 = [q[1] for q in c]
        out.append((min(xs2), min(ys2), max(xs2), max(ys2), len(c)))
    return out


def find_stars(im: Image.Image):
    """Painted Undertale SAVE stars: yellow cluster, 30..33 x 27..31 px, ~276 px."""
    a = np.array(im.convert("RGB")).astype(int)
    r, g, b = a[:, :, 0], a[:, :, 1], a[:, :, 2]
    mask = (r > 200) & (g > 200) & (b < 120)
    stars = []
    for x0, y0, x1, y1, n in _clusters(mask):
        w, h = x1 - x0 + 1, y1 - y0 + 1
        if 30 <= w <= 33 and 27 <= h <= 31 and 240 <= n <= 320:
            stars.append((x0, y0, x1, y1, n))
    return stars


def _erase(im: Image.Image, x, y, w, h, dx, dy) -> None:
    W, H = im.size
    sx, sy = x + dx, y + dy
    # clamp the source rect inside the image so we never read outside
    sx = max(0, min(W - w, sx))
    sy = max(0, min(H - h, sy))
    src = im.crop((sx, sy, sx + w, sy + h))
    im.paste(src, (x, y))


def clean_image(room: str, raw_name: str, im: Image.Image):
    """Return (cleaned_image, stars) where stars = list of (cx, cy) in raw pixels."""
    out = im.convert("RGB").copy()
    stars = [(x0 + (x1 - x0) // 2, y0 + (y1 - y0) // 2 + 1) for x0, y0, x1, y1, _ in find_stars(out)]
    if room in EXTRA_STARS:
        stars.append(EXTRA_STARS[room])
    # Erase the painted stars first (the real animated star is drawn by the game).
    W, H = out.size
    for x0, y0, x1, y1, _ in find_stars(out):
        rx, ry, rw, rh = x0 - 4, y0 - 4, x1 - x0 + 9, y1 - y0 + 9
        dx = -rw - 2 if rx + rw + 4 < W else -(rx + rw + 4)
        _erase(out, rx, ry, rw, rh, dx, 0)
    for x, y, w, h, dx, dy in ERASE.get(room, []):
        _erase(out, x, y, w, h, dx, dy)
    return out, stars


if __name__ == "__main__":
    import os, sys
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import process_backgrounds as pb
    jobs = {**pb.ROOMS, **pb.WORLD}
    for room, spec in sorted(jobs.items()):
        path = os.path.join(pb.RAW, spec[0])
        im = Image.open(path).convert("RGB")
        _, stars = clean_image(room, spec[0], im)
        if stars or room in ERASE:
            print("%-26s stars=%s erase=%d" % (room, stars, len(ERASE.get(room, []))))
