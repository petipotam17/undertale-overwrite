#!/usr/bin/env python3
"""Extract the Pixellab "Nova" character (the new human / player) into the project.

Input : the ZIP downloaded from Pixellab MCP for character
        4ef5a3f0-2cac-4115-bfc0-995a9bc14d45 ("Nova", 64x64, 8 directions, v3),
        unzipped in a folder passed as argv[1] (default /tmp/nova/out).
Output: assets/player/nova/
          idle_<dir>_0..4.png   (5 frames, 64x64)
          walk_<dir>_0..7.png   (8 frames, 64x64)
          rotation_<dir>.png    (static, 64x64)
          nova_pixellab.zip     (raw download, kept for traceability)
        dir in south, north, east, west (west was mirrored from east by Pixellab).
Animation frames are stored by Pixellab on an 84x84 canvas (10 px padding all
around); cropping at (10, 10) puts them exactly on the 64x64 idle grid.
"""
import glob
import os
import shutil
import sys

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "player", "nova")
SRC = sys.argv[1] if len(sys.argv) > 1 else "/tmp/nova/out"
ZIP = sys.argv[2] if len(sys.argv) > 2 else "/tmp/nova/nova2.zip"
DIRS = ["south", "north", "east", "west"]
PAD = 10


def crop_frame(path):
    im = Image.open(path).convert("RGBA")
    if im.size == (84, 84):
        im = im.crop((PAD, PAD, PAD + 64, PAD + 64))
    return im


def main():
    os.makedirs(OUT, exist_ok=True)
    base = os.path.join(SRC, "Idle")
    for d in DIRS:
        rot = os.path.join(base, "rotations", d + ".png")
        im = Image.open(rot).convert("RGBA")
        if im.size != (64, 64):
            im = im.resize((64, 64), Image.NEAREST)
        im.save(os.path.join(OUT, "rotation_%s.png" % d))
    for anim, count, keep_from in (("idle", 5, 0), ("walk", 9, 1)):
        for d in DIRS:
            frames = sorted(glob.glob(os.path.join(base, "animations", anim, d, "*.png")))
            frames = [f for f in frames if os.path.basename(f).startswith("frame_")]
            if len(frames) < keep_from + 1:
                print("missing frames for", anim, d, len(frames))
                continue
            for i, f in enumerate(frames[keep_from:]):
                crop_frame(f).save(os.path.join(OUT, "%s_%s_%d.png" % (anim, d, i)))
    if os.path.exists(ZIP):
        shutil.copy(ZIP, os.path.join(OUT, "nova_pixellab.zip"))
    n = len([f for f in os.listdir(OUT) if f.endswith(".png")])
    print("wrote", n, "frames to", OUT)


if __name__ == "__main__":
    main()
