#!/usr/bin/env python3
"""Audit sprite pixel grid and scale conventions (pass 6, no new art).

Rules (established in pass 4, verified here):
- Nova player frames: 64x64, every 2x2 block is one art pixel (2x grid).
- 2x UI sprites (soul, icons, cracked button, regridded buttons): uniform 2x2 blocks.
- Battle enemy / survivor sprites: native Undertale art, drawn 1:1 in battle and at
  their declared size in the overworld (declared size == texture size).
- Humanoid overworld characters (Flowey, Toriel, Sans, Papyrus, Monster Kid, dummy):
  native art drawn at 2x (declared size == 2 * texture size).
- Items: 32x32 with 2x2 blocks.
Prints a report and exits 1 on any violation.
"""
import glob
import os
import re
import sys
import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def block_size(a):
    h, w = a.shape[:2]
    for k in (4, 3, 2):
        if h % k or w % k:
            continue
        b = a.reshape(h // k, k, w // k, k, -1)
        if (b == b[:, 0:1, :, 0:1]).all():
            return k
    return 1


def main():
    bad = []
    n = 0
    for f in sorted(glob.glob(os.path.join(ROOT, "assets/player/nova/*.png"))):
        a = np.asarray(Image.open(f).convert("RGBA"))
        n += 1
        if a.shape[:2] != (64, 64) or block_size(a) != 2:
            bad.append("nova %s: %s block %d (want 64x64 block 2)" % (os.path.basename(f), a.shape[:2], block_size(a)))
    for d in ("assets/battle/items/*.png", "assets/battle/ui/soul_heart.png", "assets/battle/ui/cracked_button.png"):
        for f in sorted(glob.glob(os.path.join(ROOT, d))):
            a = np.asarray(Image.open(f).convert("RGBA"))
            n += 1
            if block_size(a) != 2:
                bad.append("%s: block %d (want 2)" % (os.path.relpath(f, ROOT), block_size(a)))
    for d in ("assets/battle/enemies/*.png", "assets/battle/enemies/survivors/*.png"):
        for f in sorted(glob.glob(os.path.join(ROOT, d))):
            n += 1
            Image.open(f).verify()
    for data in ("data/rooms.gd", "data/world_rooms.gd"):
        s = open(os.path.join(ROOT, data)).read()
        for m in re.finditer(r'"texture": "(res://[^"]+)", "size": \[([0-9]+), ([0-9]+)\]', s):
            p = m.group(1).replace("res://", "")
            sw, sh = int(m.group(2)), int(m.group(3))
            if not os.path.exists(os.path.join(ROOT, p)):
                bad.append("missing texture %s" % p)
                continue
            w, h = Image.open(os.path.join(ROOT, p)).size
            n += 1
            if p.startswith("assets/overworld/chars/"):
                if (sw, sh) != (w * 2, h * 2):
                    bad.append("%s: declared %dx%d, want %dx%d (2x native)" % (p, sw, sh, w * 2, h * 2))
            else:
                if (sw, sh) != (w, h):
                    bad.append("%s: declared %dx%d, want %dx%d (native, same as battle)" % (p, sw, sh, w, h))
        for m in re.finditer(r'"texture": "(res://assets/battle/items[^"]+)"', s):
            p = m.group(1).replace("res://", "")
            n += 1
            if Image.open(os.path.join(ROOT, p)).size != (32, 32):
                bad.append("%s: want 32x32" % p)
    print("checked %d sprites/textures, %d problem(s)" % (n, len(bad)))
    for b in bad:
        print(" -", b)
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
