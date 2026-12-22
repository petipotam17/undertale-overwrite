#!/usr/bin/env python3
"""Build contact sheets from the screenshots (pass 8).

Usage (from the project root):
  python3 tools/contact_sheet.py --rooms      # docs/contact_sheet_rooms.png (79 rooms) + per chapter
  python3 tools/contact_sheet.py --all        # docs/contact_sheet_all.png (every capture)
  python3 tools/contact_sheet.py --reviews    # /tmp/ut_review/sheet_XX.png, 12 captures per sheet, for reading
  python3 tools/contact_sheet.py --rooms --tag before   # name the outputs with a tag (before/after)

Each tile shows the capture scaled down, with its name on a dark strip below it.
"""
import os
import re
import sys
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SHOTS = os.path.join(ROOT, "screenshots")
DOCS = os.path.join(ROOT, "docs")
REVIEW_DIR = "/tmp/ut_review"


# Seven chapters-open rooms are captured under a story name instead of 4_room_<id>.
CAPTURE_ALIAS = {
    "ruins_entry": "03_ruins_room",
    "snowdin": "14_snowdin",
    "waterfall": "16_waterfall",
    "hotland": "18_hotland",
    "core": "19e_core_room",
    "throne": "19j_throne_room",
    "corridor": "20_corridor_start",
}


def room_capture(rid):
    name = CAPTURE_ALIAS.get(rid, "4_room_" + rid)
    return os.path.join(SHOTS, name + ".png")


def room_order():
    src = open(os.path.join(ROOT, "data", "rooms.gd"), encoding="utf-8").read()
    m = re.search(r"const ROOM_ORDER := \[(.*?)\]", src, re.S)
    return re.findall(r'"([a-z_0-9]+)"', m.group(1))


def font(size):
    for p in ["/System/Library/Fonts/Supplemental/Arial Bold.ttf",
              "/System/Library/Fonts/Supplemental/Arial.ttf",
              "/System/Library/Fonts/Menlo.ttc"]:
        if os.path.exists(p):
            try:
                return ImageFont.truetype(p, size)
            except Exception:
                pass
    return ImageFont.load_default()


def sheet(tiles, cols, tile_w, tile_h, label_h, out, title=None, pad=8, bg=(18, 18, 22)):
    """tiles: list of (label, path). Missing files get a red placeholder tile."""
    rows = (len(tiles) + cols - 1) // cols
    head = 34 if title else 0
    cell_w = tile_w + pad
    cell_h = tile_h + label_h + pad
    width = cols * cell_w + pad
    height = head + rows * cell_h + pad
    img = Image.new("RGB", (width, height), bg)
    d = ImageDraw.Draw(img)
    f = font(max(11, label_h - 7))
    ft = font(20)
    if title:
        d.text((pad, 6), title, font=ft, fill=(255, 220, 120))
    for i, (label, path) in enumerate(tiles):
        cx = pad + (i % cols) * cell_w
        cy = head + pad + (i // cols) * cell_h
        if path and os.path.exists(path):
            im = Image.open(path).convert("RGB").resize((tile_w, tile_h), Image.LANCZOS)
            img.paste(im, (cx, cy))
        else:
            d.rectangle([cx, cy, cx + tile_w - 1, cy + tile_h - 1], fill=(70, 20, 20))
            d.text((cx + 8, cy + 8), "MISSING", font=f, fill=(255, 200, 200))
        d.rectangle([cx, cy + tile_h, cx + tile_w, cy + tile_h + label_h - 1], fill=(8, 8, 10))
        d.text((cx + 4, cy + tile_h + 3), label, font=f, fill=(240, 240, 240))
    img.save(out)
    print("wrote %s (%dx%d, %d tiles)" % (out, width, height, len(tiles)))


def do_rooms(tag=""):
    order = room_order()
    suffix = ("_" + tag) if tag else ""
    tiles = []
    missing = []
    for rid in order:
        p = room_capture(rid)
        if not os.path.exists(p):
            missing.append(rid)
        tiles.append((rid, p))
    sheet(tiles, cols=10, tile_w=256, tile_h=192, label_h=22,
          out=os.path.join(DOCS, "contact_sheet_rooms%s.png" % suffix),
          title="UNDERTALE: OVERWRITE - 79 rooms (pass 8%s)" % (", " + tag if tag else ""))
    # Per chapter (4 columns, bigger tiles: readable without zoom).
    chap_of = {}
    for f in ("rooms.gd", "world_rooms.gd"):
        src = open(os.path.join(ROOT, "data", f), encoding="utf-8").read()
        cur = None
        for line in src.splitlines():
            rid_m = re.match(r'^\t"([a-z_0-9]+)": \{', line)
            if rid_m:
                cur = rid_m.group(1)
            ch_m = re.search(r'"chapter": (\d+)', line)
            if cur and ch_m and cur not in chap_of:
                chap_of[cur] = int(ch_m.group(1))
    for c in range(1, 6):
        ct = [(rid, room_capture(rid)) for rid in order if chap_of.get(rid, 0) == c]
        if ct:
            sheet(ct, cols=4, tile_w=400, tile_h=300, label_h=24,
                  out=os.path.join(DOCS, "contact_sheet_chapter_%d%s.png" % (c, suffix)),
                  title="Chapter %d - %d rooms" % (c, len(ct)))
    if missing:
        print("MISSING room captures:", ", ".join(missing))


def all_pngs():
    names = sorted(n[:-4] for n in os.listdir(SHOTS) if n.endswith(".png"))
    return names


def do_all(tag=""):
    names = all_pngs()
    suffix = ("_" + tag) if tag else ""
    tiles = [(n, os.path.join(SHOTS, n + ".png")) for n in names]
    sheet(tiles, cols=6, tile_w=256, tile_h=192, label_h=20,
          out=os.path.join(DOCS, "contact_sheet_all%s.png" % suffix),
          title="UNDERTALE: OVERWRITE - %d captures (pass 8%s)" % (len(tiles), ", " + tag if tag else ""))


def do_reviews():
    os.makedirs(REVIEW_DIR, exist_ok=True)
    names = all_pngs()
    per = 12
    for i in range(0, len(names), per):
        chunk = names[i:i + per]
        tiles = [(n, os.path.join(SHOTS, n + ".png")) for n in chunk]
        out = os.path.join(REVIEW_DIR, "sheet_%02d.png" % (i // per + 1))
        sheet(tiles, cols=3, tile_w=400, tile_h=300, label_h=22, out=out,
              title="captures %d-%d / %d" % (i + 1, i + len(chunk), len(names)))
    print("review sheets in", REVIEW_DIR)


if __name__ == "__main__":
    args = sys.argv[1:]
    tag = ""
    if "--tag" in args:
        tag = args[args.index("--tag") + 1]
    if "--rooms" in args:
        do_rooms(tag)
    if "--all" in args:
        do_all(tag)
    if "--reviews" in args:
        do_reviews()
    if not any(a in args for a in ("--rooms", "--all", "--reviews")):
        do_rooms()
        do_all()
