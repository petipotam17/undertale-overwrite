#!/usr/bin/env python3
"""Pass 8 background touch-up (coherence between chapters, readability).

Rules applied to the processed 1280x960 backgrounds (no new art, no sprite change):
- Snowdin must stay cold but readable: dark rooms are lifted to a mean luminance
  of about 78/255 with a gamma curve (blacks stay black, colours stay cold).
- Hotland / CORE must be clear: dark rooms are lifted to about 78/255.
- Waterfall stays dark but playable: only the two darkest rooms (echo path,
  echo save) and the raft are lifted to about 60/255.
- Two Waterfall ponds (box_2, quiet_area) had a glaring near-white cyan pond
  (5% of pixels above 225): those highlights are compressed to 55%.
Run from the project root: python3 tools/touchup_backgrounds_p8.py [--check]
"""
import os
import sys
import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BG = os.path.join(ROOT, "assets", "backgrounds")

# room -> target mean luminance (255 scale)
TARGETS = {
    # Snowdin, cold and readable
    "snowdin_brothers_int": 78, "snowdin_brothers_kitchen": 78, "snowdin_north_river": 78,
    "snowdin_papyrus_room": 78, "snowdin_ruins_door": 78, "snowdin_sans_room": 78,
    "snowdin_sculptures": 78, "snowdin_workshop": 78,
    # Hotland and the CORE, clear
    "hotland_bad_opinion": 78, "hotland_core_view": 78, "hotland_magma": 78,
    "hotland_shoot1_left": 78, "hotland_shoot1_right": 78, "hotland_shoot2_north": 78,
    "hotland_shoot2_south": 78, "hotland_spider": 78,
    "core": 78, "core_entrance": 78, "core_sages_path": 78, "core_lobby": 78, "core_branch": 78,
    # Waterfall, dark but playable
    "waterfall_echo_path": 60, "waterfall_echo_save": 60, "waterfall_raft": 60,
}
POND_FIX = {"waterfall_box_2", "waterfall_quiet_area"}
POND_LEVEL = 0.55


def mean_lum(arr):
    return float(arr.mean())


def solve_gamma(arr, target):
    """Find gamma so that mean(255*(arr/255)^gamma) ~= target."""
    if target <= mean_lum(arr):
        return 1.0
    lo, hi = 0.25, 1.0
    for _ in range(28):
        mid = (lo + hi) * 0.5
        m = mean_lum(255.0 * np.power(arr / 255.0, mid))
        if m < target:
            hi = mid
        else:
            lo = mid
    return (lo + hi) * 0.5


def process_arr(arr, name, check=False):
    a = arr.copy()
    if name in POND_FIX:
        lum = a.mean(axis=2)
        mask = lum > 200.0
        if mask.any():
            a[mask] = a[mask] * POND_LEVEL
    if name in TARGETS:
        g = solve_gamma(a, float(TARGETS[name]))
        if g < 0.999:
            a = 255.0 * np.power(np.clip(a, 0.0, 255.0) / 255.0, g)
    return np.clip(a, 0, 255)


def main():
    check = "--check" in sys.argv
    names = sorted(set(TARGETS) | POND_FIX)
    for name in names:
        p = os.path.join(BG, name + ".png")
        if not os.path.exists(p):
            print("MISSING", p)
            continue
        im = Image.open(p).convert("RGB")
        arr = np.asarray(im, dtype=np.float32)
        before = mean_lum(arr)
        out = process_arr(arr, name)
        after = mean_lum(out)
        if check:
            print("%-26s mean %5.1f -> %5.1f" % (name, before, after))
        else:
            Image.fromarray(out.astype(np.uint8)).save(p)
            print("%-26s mean %5.1f -> %5.1f" % (name, before, after))


if __name__ == "__main__":
    main()
