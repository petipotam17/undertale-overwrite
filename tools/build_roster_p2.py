#!/usr/bin/env python3
"""Pass P2: build the full "scared" random-encounter roster.

Every monster is the ORIGINAL Undertale battle sprite (Assets/Battle/Enemies/...)
recolored: cold, desaturated grade (blue-ish, darker) for a frightened monster.
Two idle frames per monster:
  - two different original frames when the game has them (Froggit, Whimsun, ...),
  - otherwise two copies of the single original full-body frame, the second one
    shifted by one art pixel (2 px on the 2x grid) for a scared tremble.
No new drawing, no Pixellab. Output: assets/battle/enemies/roster/<id>_0.png,
<id>_1.png (same pixel size as the source).
"""
import os
from PIL import Image, ImageChops

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(os.path.dirname(ROOT), "Assets", "Battle", "Enemies")
DST = os.path.join(ROOT, "assets", "battle", "enemies", "roster")

R = "01 - Ruins/"
S = "02 - Snowdin/"
W = "03 - Waterfall/"
H = "04 - Hotland/"
C = "05 - Core/"

# id -> list of 1 or 2 source files (relative to Assets/Battle/Enemies)
ROSTER = {
    "froggit_scared": [R + "Froggit/spr_froggit_0.png", R + "Froggit/spr_froggit_1.png"],
    "whimsun_scared": [R + "Whimsun/spr_whimsun_0.png", R + "Whimsun/spr_whimsun_1.png"],
    "moldsmal_scared": [R + "Moldsmal/spr_moldsmal_0.png", R + "Moldsmal/spr_moldsmal_1.png"],
    "vegetoid_scared": [R + "Vegetoid/spr_vegetoid_0.png", R + "Vegetoid/spr_vegetoid_1.png"],
    "napstablook_scared": [R + "Napstablook/spr_napstabattle_0.png", R + "Napstablook/spr_napstabattle_1.png"],
    "snowdrake_scared": [S + "Snowdrake/spr_snowdrake_0.png", S + "Snowdrake/spr_snowdrake_1.png"],
    "icecap_scared": [S + "Icecap/spr_icecap_0.png", S + "Icecap/spr_icecap_1.png"],
    "doggo_scared": [S + "Canine Unit/Doggo/spr_movedoge_0.png", S + "Canine Unit/Doggo/spr_movedoge_1.png"],
    "dogamy_dogaressa_scared": [S + "Canine Unit/Dogamy & Dogaressa/spr_mandoge_0.png", S + "Canine Unit/Dogamy & Dogaressa/spr_mandoge_1.png"],
    "lesserdog_scared": [S + "Canine Unit/Lesser Dog/spr_lesserdoge_0.png", S + "Canine Unit/Lesser Dog/spr_lesserdoge_1.png"],
    "greaterdog_scared": [S + "Canine Unit/Greater Dog/spr_greatdog_0.png", S + "Canine Unit/Greater Dog/spr_greatdog_1.png"],
    "gyftrot_scared": [S + "Gyftrot/spr_gyftrot_0.png", S + "Gyftrot/spr_gyftrot_1.png"],
    "aaron_scared": [W + "Aaron/spr_aaron_0.png", W + "Aaron/spr_aaron_1.png"],
    "woshua_scared": [W + "Woshua/spr_woshua_0.png", W + "Woshua/spr_woshua_1.png"],
    "moldbygg_scared": [W + "Moldbygg/spr_moldsmalx_up_0.png", W + "Moldbygg/spr_moldsmalx_up_1.png"],
    "temmie_scared": [W + "Temmie/spr_tembattle_0.png", W + "Temmie/spr_tembattle_1.png"],
    "madjick_scared": [C + "Madjick/Unused/spr_wizard_full_0.png"],
    "vulkin_scared": [H + "Vulkin/spr_vulkinhurt_0.png"],
    "tsunderplane_scared": [H + "Tsunderplane/spr_tsunderplane_0.png"],
    "pyrope_scared": [H + "Pyrope/spr_pyropehurt_0.png"],
    "muffet_scared": [H + "Muffet/spr_muffethurt_0.png"],
    "finalfroggit_scared": [C + "Final Froggit/spr_finalfroggithurt_0.png"],
    "whimsalot_scared": [C + "Whimsalot/spr_whimsalothurt_0.png"],
    "astigmatism_scared": [C + "Astigmatism/spr_astigmatismhurt_0.png"],
    "knightknight_scared": [C + "Knight Knight/spr_knighthurt_0.png"],
}

# cold, desaturated "scared" grade: rgb multiplier + desaturation 0..1 + brightness
GRADE = ((0.76, 0.88, 1.12), 0.45, 0.92)


def grade(im, mult, desat, bright):
    im = im.convert("RGBA")
    px = im.load()
    w, h = im.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            r, g, b = r * mult[0] * bright, g * mult[1] * bright, b * mult[2] * bright
            grey = 0.30 * r + 0.59 * g + 0.11 * b
            r = r * (1 - desat) + grey * desat
            g = g * (1 - desat) + grey * desat
            b = b * (1 - desat) + grey * desat
            px[x, y] = (int(max(0, min(255, r))), int(max(0, min(255, g))), int(max(0, min(255, b))), a)
    return im


def key_black(im):
    """Some dump sheets (Madjick) have an opaque black background: make it transparent."""
    im = im.convert("RGBA")
    px = im.load()
    if px[0, 0] != (0, 0, 0, 255):
        return im
    w, h = im.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a == 255 and r <= 24 and g <= 24 and b <= 24:
                px[x, y] = (0, 0, 0, 0)
    return im


def bbox(im):
    return im.split()[3].getbbox()


def shifted(im, dy):
    out = Image.new("RGBA", im.size, (0, 0, 0, 0))
    out.paste(im, (0, dy), im)
    return out


def main():
    os.makedirs(DST, exist_ok=True)
    n = 0
    for rid, files in ROSTER.items():
        paths = [os.path.join(SRC, f) for f in files]
        for p in paths:
            if not os.path.exists(p):
                raise SystemExit("missing source: " + p)
        mult, desat, bright = GRADE
        # Some Undertale sets ship an EMPTY first frame (Froggit, Snowdrake, Doggo,
        # Dogamy & Dogaressa, Greater Dog, Gyftrot, Aaron, Woshua, Temmie): that
        # frame would make the monster blink out. Drop it and keep the real frame.
        srcs = [grade(key_black(Image.open(p)), (1.0, 1.0, 1.0), 0.0, 1.0) for p in paths]
        srcs = [im for im in srcs if bbox(im) is not None]
        if not srcs:
            raise SystemExit("no visible frame: " + str(paths))
        if len(srcs) > 1 and bbox(srcs[0]) != bbox(srcs[1]) or (len(srcs) > 1 and ImageChops.difference(srcs[0], srcs[1]).getbbox() is not None):
            im0 = grade(srcs[0], mult, desat, bright)
            im1 = grade(srcs[1], mult, desat, bright)
        else:
            # scared tremble: same original frame moved by one art pixel (2 px),
            # down if the top row is occupied, up otherwise.
            im0 = grade(srcs[0], mult, desat, bright)
            bb = bbox(im0)
            dy = 2 if bb[1] < 2 else -2
            im1 = grade(shifted(im0, dy), (1.0, 1.0, 1.0), 0.0, 0.96)
        for i, im in enumerate((im0, im1)):
            out = os.path.join(DST, "%s_%d.png" % (rid, i))
            im.save(out)
        two_real = ImageChops.difference(srcs[0], srcs[1] if len(srcs) > 1 else srcs[0]).getbbox() is not None if len(srcs) > 1 else False
        print("%-26s %s  frames=%d  size=%s" % (rid, "orig x2" if two_real else "orig + tremble", 2, im0.size))
        n += 1
    print("roster sprites:", n, "monsters,", n * 2, "frames")


if __name__ == "__main__":
    main()
