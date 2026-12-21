#!/usr/bin/env python3
"""Turn the authentic Undertale room captures in assets/backgrounds/raw/ into
aged, broken, glitched 1280x960 backgrounds (nearest-neighbour x2) for the
"After-Neutral" world.

The raw 640x480 PNGs come from undertale.wiki (see docs/ASSETS.md) and are
never modified. Each room gets a deterministic static decay pass:
  desaturation, lower contrast, cold tint, film grain, scanlines, dirty
  vignette, burnt corners, torn horizontal slices, black "missing" blocks,
  magenta/red glitch slivers and small RGB channel splits.
The living corruption (growing tears, grain, chromatic shift, extra missing
tiles) is added at runtime by shaders/room_bg.gdshader from the stability and
Frisk-pressure values.

Output: assets/backgrounds/<room>.png (1280x960).
"""
import os
import random
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RAW = os.path.join(ROOT, "assets", "backgrounds", "raw")
OUT = os.path.join(ROOT, "assets", "backgrounds")

# room -> raw capture picked for it, seed, and brightness lift (dark captures need more)
# each entry: (raw capture, seed, brightness, crop (x, y, w, h) or None, warm tint 0..1 or None)
ROOMS = {
    "ruins_entry": ("Ruins_location_Home.png", 101, 1.08, None, None),
    "snowdin": ("Snowdin_Town_location.png", 202, 1.06, None, None),
    "waterfall": ("Waterfall_location_crystal.png", 303, 1.22, None, None),
    "hotland": ("Hotland_location.png", 404, 1.06, None, None),
    "core": ("CORE_location.png", 808, 0.92, None, None),
    # The playable throne room uses the real Throne Room capture (640x1200): the
    # 640x480 slice that holds the arch, the SAVE star, the throne and the flowers.
    "throne": ("New_Home_location_Throne_Room.png", 606, 1.02, (0, 200, 640, 480), None),
    "corridor": ("Last_Corridor_location.png", 505, 1.38, None, None),
}
# Optional extra art (title / epilogue screens). The epilogue shows New Home from
# outside, warmed up as the colours come back, so it no longer shares the throne room art.
EXTRA = {
    "title_ruins": ("Ruins_location_beginning.png", 606, 1.05, None, None),
    "ending_hall": ("New_Home_location.png", 707, 1.12, None, 0.55),
}


def decay(im: Image.Image, seed: int, strength: float = 1.0, bright: float = 1.0, warm: float = 0.0) -> Image.Image:
    rnd = random.Random(seed)
    w, h = im.size
    im = im.convert("RGB")

    # 1. Old, drained colours (or warmed up when colours are coming back: epilogue).
    im = ImageEnhance.Color(im).enhance(0.64)
    im = ImageEnhance.Contrast(im).enhance(0.90)
    im = ImageEnhance.Brightness(im).enhance(0.86 * bright)
    if warm > 0.0:
        wr, wg, wb = im.split()
        wr = wr.point(lambda v: min(255, int(v * (1.0 + 0.55 * warm))))
        wg = wg.point(lambda v: min(255, int(v * (1.0 + 0.30 * warm))))
        wb = wb.point(lambda v: min(255, int(v * (1.0 - 0.30 * warm))))
        im = Image.merge("RGB", (wr, wg, wb))

    px = im.load()

    # 2. Cold tint + film grain (per pixel, deterministic).
    for y in range(h):
        row_flicker = rnd.randint(-7, 7)
        for x in range(w):
            r, g, b = px[x, y]
            n = rnd.randint(-9, 9) + row_flicker
            r = max(0, min(255, int(r * 0.94 * bright + n)))
            g = max(0, min(255, int(g * 0.95 * bright + n)))
            b = max(0, min(255, int(b * 1.03 * bright + n + 4)))
            px[x, y] = (r, g, b)

    # 3. Scanlines and VHS tracking noise rows.
    for y in range(0, h, 3):
        for x in range(w):
            r, g, b = px[x, y]
            px[x, y] = (int(r * 0.90), int(g * 0.90), int(b * 0.92))
    for _ in range(int(7 * strength)):
        y0 = rnd.randint(0, h - 2)
        rr, gg, bb = rnd.randint(0, 40), rnd.randint(0, 40), rnd.randint(0, 45)
        for y in (y0, y0 + 1):
            for x in range(w):
                r, g, b = px[x, y]
                px[x, y] = (max(0, r - rr), max(0, g - gg), max(0, b - bb))

    # 4. Torn horizontal slices: rows shifted sideways with wrap-around.
    for _ in range(int(4 * strength)):
        y0 = rnd.randint(0, h - 12)
        sh = rnd.randint(2, 10)
        dx = rnd.choice([-1, 1]) * rnd.randint(10, 46)
        band = im.crop((0, y0, w, y0 + sh))
        im.paste(band.transform(band.size, Image.AFFINE, (1, 0, dx, 0, 1, 0)), (0, y0))
        # coloured ghost edge of the tear
        d = ImageDraw.Draw(im)
        col = rnd.choice([(255, 40, 60), (200, 60, 255), (0, 220, 255)])
        d.line((0, y0, w, y0), fill=col, width=1)

    # 5. Missing blocks and red glitch slivers.
    d = ImageDraw.Draw(im)
    for _ in range(int(8 * strength)):
        bw = rnd.randint(10, 64)
        bh = rnd.randint(4, 18)
        bx = rnd.randint(0, w - bw)
        by = rnd.randint(0, h - bh)
        if rnd.random() < 0.72:
            d.rectangle((bx, by, bx + bw, by + bh), fill=(4, 4, 7))
        else:
            for yy in range(by, by + bh, 2):
                d.line((bx, yy, bx + bw, yy), fill=(150, 12, 28))
            d.rectangle((bx, by, bx + bw, by), fill=(255, 70, 90))
    for _ in range(int(16 * strength)):
        sx = rnd.randint(0, w - 6)
        sy = rnd.randint(0, h - 1)
        sl = rnd.randint(6, 34)
        col = rnd.choice([(255, 50, 80), (190, 70, 255), (255, 255, 255), (0, 230, 255)])
        d.line((sx, sy, min(w - 1, sx + sl), sy), fill=col, width=1)

    # 6. Small chromatic splits on a few bands.
    for _ in range(int(4 * strength)):
        y0 = rnd.randint(0, h - 30)
        bh = rnd.randint(6, 24)
        band = im.crop((0, y0, w, y0 + bh))
        r, g, b = band.split()
        r = r.transform(band.size, Image.AFFINE, (1, 0, -3, 0, 1, 0))
        b = b.transform(band.size, Image.AFFINE, (1, 0, 3, 0, 1, 0))
        im.paste(Image.merge("RGB", (r, g, b)), (0, y0))

    # 7. Dirty vignette + burnt corners.
    vig = Image.new("L", (w, h), 0)
    dv = ImageDraw.Draw(vig)
    dv.ellipse((-w * 0.18, -h * 0.20, w * 1.18, h * 1.20), fill=255)
    vig = vig.filter(ImageFilter.GaussianBlur(38))
    dark = Image.new("RGB", (w, h), (3, 3, 6))
    im = Image.composite(im, dark, vig.point(lambda v: int(255 - (255 - v) * 0.62)))
    d = ImageDraw.Draw(im)
    for cx, cy in ((0, 0), (w, 0), (0, h), (w, h)):
        d.rectangle((min(cx, cx + (60 if cx == 0 else -60)), min(cy, cy + (34 if cy == 0 else -34)),
                     max(cx, cx + (60 if cx == 0 else -60)), max(cy, cy + (34 if cy == 0 else -34))),
                    fill=(2, 2, 4))
    # broken frame border
    d.rectangle((0, 0, w - 1, h - 1), outline=(5, 5, 9), width=4)
    for _ in range(26):
        side = rnd.randint(0, 3)
        if side == 0:
            x = rnd.randint(20, w - 40); d.rectangle((x, 0, x + rnd.randint(6, 26), rnd.randint(3, 9)), fill=(5, 5, 9))
        elif side == 1:
            x = rnd.randint(20, w - 40); d.rectangle((x, h - rnd.randint(3, 9), x + rnd.randint(6, 26), h), fill=(5, 5, 9))
        elif side == 2:
            y = rnd.randint(20, h - 40); d.rectangle((0, y, rnd.randint(3, 9), y + rnd.randint(6, 26)), fill=(5, 5, 9))
        else:
            y = rnd.randint(20, h - 40); d.rectangle((w - rnd.randint(3, 9), y, w, y + rnd.randint(6, 26)), fill=(5, 5, 9))
    return im


def main():
    os.makedirs(OUT, exist_ok=True)
    jobs = {**ROOMS, **EXTRA}
    for room, (raw_name, seed, bright, crop, warm) in jobs.items():
        path = os.path.join(RAW, raw_name)
        if not os.path.exists(path):
            print("missing raw", raw_name)
            continue
        im = Image.open(path).convert("RGB")
        if crop is not None:
            cx, cy, cw, ch = crop
            im = im.crop((cx, cy, cx + cw, cy + ch))
        out = decay(im, seed, 1.0, bright, warm or 0.0)
        out = out.resize((out.width * 2, out.height * 2), Image.NEAREST)
        dst = os.path.join(OUT, room + ".png")
        out.save(dst)
        print("wrote", dst, out.size)


if __name__ == "__main__":
    main()
