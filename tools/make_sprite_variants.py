#!/usr/bin/env python3
"""Build the extra enemy variants and the glitch textures from existing assets.

No new Pixellab generation is used (daily budget was spent in the previous pass):
  * assets/battle/enemies/mob_moldsmal.png  <- recolour + shade + outline of spr_moldsmal_0.png
  * assets/battle/enemies/mob_whimsun.png   <- recolour + shade + outline of spr_whimsun_0.png
  * assets/fx/glitch_tile.png               <- 64x64 torn fragment composed from a raw capture
  * assets/fx/save_fragment.png             <- 72x28 torn save-file card drawn in code

The original sprites in assets/battle/enemies/ are only read, never modified.
"""
import os
import random

from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ENEMY = os.path.join(ROOT, "assets", "battle", "enemies")
RAW = os.path.join(ROOT, "assets", "backgrounds", "raw")
FX = os.path.join(ROOT, "assets", "fx")


def mix(a, b, t):
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(3))


def shade_silhouette(src, top_col, bot_col, outline_col, seed, scar_col=(255, 60, 80)):
    """Recolour a white silhouette with a vertical gradient, dark outline and a few scars."""
    im = Image.open(src).convert("RGBA")
    w, h = im.size
    px = im.load()
    solid = [[px[x, y][3] > 128 for x in range(w)] for y in range(h)]
    ys = [y for y in range(h) for x in range(w) if solid[y][x]]
    y0, y1 = min(ys), max(ys)
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    op = out.load()
    rnd = random.Random(seed)
    for y in range(h):
        t = (y - y0) / max(1, y1 - y0)
        col = mix(top_col, bot_col, t)
        for x in range(w):
            if not solid[y][x]:
                continue
            # Outline: an opaque pixel that touches the transparent background.
            edge = False
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if nx < 0 or ny < 0 or nx >= w or ny >= h or not solid[ny][nx]:
                    edge = True
                    break
            if edge:
                op[x, y] = outline_col + (255,)
            else:
                j = rnd.randint(-10, 10)
                op[x, y] = tuple(max(0, min(255, c + j)) for c in col) + (255,)
    d = ImageDraw.Draw(out)
    # A survivor scar (thin diagonal mark) + a couple of missing pixels and red glitch specks.
    cx = int((min(x for x in range(w) if solid[y0 + (y1 - y0) // 2][x]) +
              max(x for x in range(w) if solid[y0 + (y1 - y0) // 2][x])) * 0.5)
    sy = y0 + int((y1 - y0) * 0.55)
    d.line((cx - 9, sy - 5, cx + 8, sy + 7), fill=outline_col + (255,), width=2)
    d.line((cx - 8, sy - 6, cx + 9, sy + 6), fill=scar_col + (255,), width=1)
    # A few "torn" pixels on the right edge.
    for _ in range(14):
        yy = rnd.randint(y0, y1)
        xs = [x for x in range(w - 1, -1, -1) if solid[yy][x]]
        if xs:
            ex = xs[0]
            for k in range(rnd.randint(1, 4)):
                if ex - k >= 0:
                    op[ex - k, yy] = (0, 0, 0, 0)
    return out


def make_glitch_tile():
    rnd = random.Random(4242)
    src = Image.open(os.path.join(RAW, "Snowdin_Forest_location.png")).convert("RGB")
    crop = src.crop((120, 150, 120 + 64, 150 + 64))
    r, g, b = crop.split()
    tile = Image.merge("RGB", (b, g, r))  # inverted channels: cold, wrong colour
    px = tile.load()
    # Horizontal tears with wrapped shift.
    for _ in range(9):
        y = rnd.randint(0, 62)
        bh = rnd.randint(1, 5)
        dx = rnd.choice([-1, 1]) * rnd.randint(4, 26)
        band = tile.crop((0, y, 64, y + bh))
        band = band.transform(band.size, Image.AFFINE, (1, 0, dx, 0, 1, 0))
        tile.paste(band, (0, y))
    # Missing blocks + coloured slivers.
    d = ImageDraw.Draw(tile)
    for _ in range(6):
        bw, bh = rnd.randint(4, 20), rnd.randint(2, 7)
        bx, by = rnd.randint(0, 64 - bw), rnd.randint(0, 64 - bh)
        d.rectangle((bx, by, bx + bw, by + bh), fill=(4, 4, 8))
    for _ in range(14):
        y = rnd.randint(0, 63)
        x = rnd.randint(0, 50)
        col = rnd.choice([(255, 50, 80), (190, 70, 255), (0, 230, 255), (255, 255, 255)])
        d.line((x, y, min(63, x + rnd.randint(4, 22)), y), fill=col, width=1)
    px = tile.load()
    for y in range(0, 64, 3):
        for x in range(64):
            rr, gg, bb = px[x, y]
            px[x, y] = (int(rr * 0.82), int(gg * 0.82), int(bb * 0.85))
    return tile


def make_save_fragment():
    # 72x28 torn save-file card: dark body, coloured rails, fake text bars, a red heart pixel.
    im = Image.new("RGBA", (72, 28), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle((0, 3, 71, 24), fill=(8, 14, 20, 235))
    d.rectangle((0, 3, 71, 5), fill=(80, 220, 255, 255))
    d.rectangle((0, 22, 71, 24), fill=(80, 220, 255, 255))
    for i, wbar in enumerate((26, 34, 18)):
        y = 8 + i * 5
        d.rectangle((5, y, 5 + wbar, y + 2), fill=(210, 225, 235, 230))
    d.rectangle((52, 12, 58, 18), fill=(230, 40, 40, 255))
    d.point((55, 12), fill=(8, 14, 20, 255))
    # Torn right edge.
    rnd = random.Random(99)
    for y in range(3, 25):
        cut = rnd.randint(0, 7)
        for x in range(72 - cut, 72):
            im.putpixel((x, y), (0, 0, 0, 0))
    # A couple of corruption specks.
    for _ in range(8):
        x, y = rnd.randint(2, 60), rnd.randint(4, 23)
        col = rnd.choice([(255, 50, 80), (0, 230, 255), (0, 0, 0)])
        im.putpixel((x, y), col + (255,))
    return im


def main():
    os.makedirs(FX, exist_ok=True)
    a = shade_silhouette(os.path.join(ENEMY, "spr_moldsmal_0.png"), (150, 240, 195), (26, 96, 78), (7, 28, 24), 1717)
    a.save(os.path.join(ENEMY, "mob_moldsmal.png"))
    print("wrote mob_moldsmal.png", a.size)
    b = shade_silhouette(os.path.join(ENEMY, "spr_whimsun_0.png"), (232, 222, 255), (92, 74, 150), (24, 18, 46), 2727)
    b.save(os.path.join(ENEMY, "mob_whimsun.png"))
    print("wrote mob_whimsun.png", b.size)
    t = make_glitch_tile()
    t.save(os.path.join(FX, "glitch_tile.png"))
    print("wrote glitch_tile.png", t.size)
    f = make_save_fragment()
    f.save(os.path.join(FX, "save_fragment.png"))
    print("wrote save_fragment.png", f.size)


if __name__ == "__main__":
    main()
