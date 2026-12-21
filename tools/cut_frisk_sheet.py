#!/usr/bin/env python3
"""Cut the Frisk/Chara battle parts sheet into individual PNG parts.

Source: assets/battle/boss/frisk_parts_sheet_original.png (419x316, transparent bg).
Grid measured with connected components (see docs/ASSETS.md).
Output: assets/battle/boss/frisk_parts/*.png
Alignment offsets inside the 72x146 full body:
  head  -> (0, 0)
  torso -> (4, 52)
  legs  -> (6, 100) for legs_b (62x46), (10, 100) for legs_a (54x46)
"""
from PIL import Image
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SHEET = os.path.join(ROOT, "assets/battle/boss/frisk_parts_sheet_original.png")
OUT = os.path.join(ROOT, "assets/battle/boss/frisk_parts")
os.makedirs(OUT, exist_ok=True)

# name: (x, y, w, h)
PARTS = {
    # heads 72x62
    "head_smile_red":   (0, 0, 72, 62),
    "head_neutral_red": (72, 0, 72, 62),
    "head_happy":       (178, 0, 72, 62),
    "head_calm":        (250, 0, 72, 62),
    "head_blood_red":   (346, 8, 72, 62),
    "head_smile_red2":  (0, 64, 72, 62),
    "head_serious_red": (72, 64, 72, 62),
    "head_smirk":       (178, 64, 72, 62),
    "head_shock":       (250, 64, 72, 62),
    "head_blood_closed":(346, 113, 72, 62),
    "head_blood_smirk": (346, 204, 72, 62),
    # torsos 66x52
    "torso_wound":      (3, 150, 66, 52),
    "torso_plain":      (70, 150, 66, 52),
    "torso_knife":      (239, 145, 66, 52),
    # legs
    "legs_a":           (9, 237, 54, 46),
    "legs_b":           (71, 238, 62, 46),
    # full composite 72x146
    "full_body":        (146, 138, 72, 146),
}

def main():
    im = Image.open(SHEET).convert("RGBA")
    for name, (x, y, w, h) in PARTS.items():
        part = im.crop((x, y, x + w, y + h))
        part.save(os.path.join(OUT, name + ".png"))
    print("cut", len(PARTS), "parts into", OUT)

if __name__ == "__main__":
    main()
