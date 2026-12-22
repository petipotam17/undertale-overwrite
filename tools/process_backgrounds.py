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
import math
import random
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from clean_backgrounds_p1 import clean_image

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
    "throne": ("New_Home_location_Throne_Room.png", 606, 1.02, None, None),
    "corridor": ("Last_Corridor_location.png", 505, 1.38, None, None),
}
# Optional extra art (title / epilogue screens). The epilogue shows New Home from
# outside, warmed up as the colours come back, so it no longer shares the throne room art.
EXTRA = {
    "title_ruins": ("Ruins_location_beginning.png", 606, 1.05, None, None),
    "ending_hall": ("New_Home_location.png", 707, 1.12, None, 0.55),
}


# Pass 4: the full Undertale route. room id -> (raw capture, seed, brightness, crop or None, warm or None).
# All raws are authentic room captures from undertale.wiki kept in assets/backgrounds/raw/.
WORLD = {
    # Ruins
    "ruins_entrance": ("Ruins_location_entrance.png", 1101, 1.05, None, None),
    "ruins_leaf_pile": ("Ruins_location_Leaf_Pile.png", 1102, 1.05, None, None),
    "ruins_middle_road": ("Ruins_location_middle_road_puzzle.png", 1103, 1.05, None, None),
    "ruins_candy": ("Ruins_location_Monster_Candy_pedestal.png", 1104, 1.05, None, None),
    "ruins_rock_1": ("Ruins_location_Rock_Puzzle_1.png", 1105, 1.05, None, None),
    "ruins_rock_2": ("Ruins_location_Rock_Puzzle_2.png", 1106, 1.05, None, None),
    "ruins_switch": ("Ruins_location_Switch_Room.png", 1107, 1.05, None, None),
    "ruins_mousehole": ("Ruins_location_Mouse_Hole.png", 1108, 1.05, None, None),
    # Toriel's house interior, from the project Assets/ folder (320x240 room bg, x4).
    "ruins_toriel_home": ("Mansion_bg_livingroom.png", 1109, 1.12, None, 0.12),
    "ruins_toriel_hall": ("Toriel_Home_location.png", 1110, 1.15, None, 0.10),
    "ruins_toriel_kitchen": ("Toriel_kitchen_bg.png", 1111, 1.15, None, 0.08),
    "ruins_toriel_room": ("Toriel_Home_location_toriel_room.png", 1112, 1.15, None, 0.10),
    # Snowdin
    "snowdin_forest_doghouse": ("Snowdin_Forest_location_Dog_House.png", 1201, 1.05, None, None),
    "snowdin_sculptures": ("Snowdin_Forest_location_Papyrus_and_Sans_sculptures.png", 1202, 1.05, None, None),
    "snowdin_sentry": ("Snowdin_Forest_location_Papyrus_sentry_station.png", 1203, 1.05, None, None),
    "snowdin_xoxo_1": ("Snowdin_Forest_location_XOXO_Puzzle_1.png", 1204, 1.05, None, None),
    "snowdin_xoxo_2": ("Snowdin_Forest_location_XOXO_Puzzle_2.png", 1205, 1.05, None, None),
    "snowdin_xoxo_3": ("Snowdin_Forest_location_XOXO_Puzzle_3.png", 1206, 1.05, None, None),
    "snowdin_wordsearch": ("Snowdin_Forest_location_word_search.png", 1207, 1.05, None, None),
    "snowdin_snow_puzzle": ("Snowdin_Forest_location_Snow_Puzzle.png", 1208, 1.05, None, None),
    "snowdin_spaghetti": ("Snowdin_Forest_location_Spaghetti.png", 1209, 1.05, None, None),
    "snowdin_ruins_door": ("Snowdin_Forest_location_Ruins_door.png", 1210, 1.05, None, None),
    "snowdin_forest": ("Snowdin_Forest_location.png", 1211, 1.05, None, None),
    "snowdin_ice_field": ("Snowdin_location_ice_field.png", 1212, 1.05, None, None),
    "snowdin_north_river": ("Snowdin_Town_location_north_river.png", 1213, 1.05, None, None),
    "snowdin_library_ext": ("Snowdin_Library_location_exterior.png", 1214, 1.05, None, None),
    "snowdin_brothers_ext": ("Papyrus_Sans_House_location.png", 1201, 1.08, None, None),
    "snowdin_brothers_int": ("Papyrus_Sans_House_location_interior.png", 1202, 1.12, None, None),
    "snowdin_brothers_kitchen": ("Papyrus_Sans_House_location_kitchen.png", 1203, 1.12, None, None),
    "snowdin_papyrus_room": ("Papyrus_Sans_House_location_papyrus_room.png", 1204, 1.12, None, None),
    "snowdin_sans_room": ("Papyrus_Sans_House_location_sans_room.png", 1205, 1.12, None, None),
    "snowdin_workshop": ("Papyrus_Sans_House_location_workshop.png", 1206, 1.15, None, None),
    "snowdin_library_int": ("Snowdin_Library_location_interior.png", 1215, 1.08, None, None),
    # Waterfall
    "waterfall_rain_room": ("Waterfall_location_rain_room.png", 1301, 1.22, None, None),
    "waterfall_box_puzzle": ("Waterfall_location_box_puzzle.png", 1302, 1.20, None, None),
    "waterfall_echo_path": ("Waterfall_location_Echo_Flower_path.png", 1303, 1.22, None, None),
    "waterfall_echo_save": ("Waterfall_location_Echo_Flower_path_SAVE_Point.png", 1304, 1.22, None, None),
    "waterfall_bridge": ("Waterfall_location_Bridge.png", 1305, 1.20, None, None),
    "waterfall_bridge_seed": ("Waterfall_location_Bridge_Seed_room.png", 1306, 1.20, None, None),
    "waterfall_telescope": ("Waterfall_location_Sans_telescope.png", 1307, 1.22, None, None),
    "waterfall_quiet_area": ("Waterfall_location_Quiet_Area.png", 1308, 1.22, None, None),
    "waterfall_box_1": ("Waterfall_location_box_1.png", 1309, 1.20, None, None),
    "waterfall_box_2": ("Waterfall_location_box_2.png", 1310, 1.20, None, None),
    "waterfall_undyne": ("Waterfall_location_Undyne_Arena.png", 1311, 1.22, None, None),
    "waterfall_hallway": ("Waterfall_location_Hallway.png", 1312, 1.22, None, None),
    "waterfall_shyren": ("Waterfall_location_Shyren_room.png", 1313, 1.22, None, None),
    "waterfall_raft": ("Waterfall_location_raft_room.png", 1314, 1.22, None, None),
    "waterfall_music_box": ("Waterfall_location_music_box.png", 1315, 1.22, None, None),
    "waterfall_checkpoint": ("Waterfall_location_Checkpoint.png", 1316, 1.20, None, None),
    "waterfall_gerson": ("Waterfall_location_Gerson_shop_entrance.png", 1317, 1.22, None, None),
    # Hotland
    "hotland_spider": ("Hotland_location_Spider_Entrance.png", 1401, 1.06, None, None),
    "hotland_bad_opinion": ("Hotland_location_Bad_Opinion_Zone.png", 1402, 1.06, None, None),
    "hotland_magma": ("Hotland_location_Magma_Chamber.png", 1403, 1.10, None, None),
    "hotland_shoot1_left": ("Hotland_location_shooting_puzzle_1_left.png", 1404, 1.06, None, None),
    "hotland_shoot1_right": ("Hotland_location_shooting_puzzle_1_right.png", 1405, 1.06, None, None),
    "hotland_shoot2_north": ("Hotland_location_shooting_puzzle_2_north.png", 1406, 1.06, None, None),
    "hotland_shoot2_south": ("Hotland_location_shooting_puzzle_2_south.png", 1407, 1.06, None, None),
    "hotland_lab": ("Lab_location.png", 1401, 1.05, None, None),
    "hotland_core_view": ("Hotland_location_Core_View_SAVE_Point.png", 1408, 1.06, None, None),
    # CORE
    "core_lobby": ("CORE_location_lobby.png", 1501, 0.95, None, None),
    "core_entrance": ("CORE_location_entrance.png", 1502, 0.95, None, None),
    "core_sages_path": ("CORE_location_sage's_path.png", 1503, 0.95, None, None),
    "core_branch": ("CORE_location_Branch.png", 1504, 0.95, None, None),
    # New Home
    "newhome_gate": ("New_Home_location.png", 1601, 1.08, None, None),
    "newhome_elevator": ("New_Home_location_Castle_Elevator.png", 1602, 1.08, None, None),
    # Asgore's (New Home) living room interior, from Assets/ (320x240 room bg, x4).
    "newhome_living": ("Mansion_bg_asgore_livingroom.png", 1603, 1.12, None, 0.08),
    "newhome_foyer": ("Asgore_Home_location_foyer.png", 1604, 1.12, None, None),
    "newhome_hallway": ("Asgore_Home_location_hallway.png", 1605, 1.12, None, None),
    "newhome_asgore_room": ("Asgore_Home_location_asgore_room.png", 1606, 1.12, None, None),
    "newhome_the_end": ("New_Home_location_The_End.png", 1603, 1.10, None, None),
    "newhome_throne_entrance": ("New_Home_location_Throne_Entrance.png", 1604, 1.08, None, None),
    # Last Corridor
    "corridor_box": ("Last_Corridor_location_Dimensional_Box.png", 1701, 1.25, None, None),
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


def lift_dark(im: Image.Image) -> Image.Image:
    """Brighten very dark captures (mean luminance < 55) with a gamma lift and
    a mild contrast/saturation touch, so floors and walls stay readable while
    keeping the room's colours and style. Bright rooms are returned unchanged."""
    import numpy as np
    arr = np.asarray(im.convert("RGB")).astype(np.float32)
    lum = 0.299 * arr[:, :, 0] + 0.587 * arr[:, :, 1] + 0.114 * arr[:, :, 2]
    mean = float(lum.mean())
    if mean >= 55.0:
        return im
    target = 68.0
    gamma = max(0.35, min(0.95, math.log(target / 255.0) / math.log(max(1.0, mean) / 255.0)))
    lut = [int(round(255.0 * ((i / 255.0) ** gamma))) for i in range(256)]
    out = im.point(lut * 3)
    out = ImageEnhance.Contrast(out).enhance(1.08)
    out = ImageEnhance.Color(out).enhance(1.10)
    return out


def main():
    os.makedirs(OUT, exist_ok=True)
    jobs = {**ROOMS, **EXTRA, **WORLD}
    for room, (raw_name, seed, bright, crop, warm) in jobs.items():
        path = os.path.join(RAW, raw_name)
        if not os.path.exists(path):
            print("missing raw", raw_name)
            continue
        im = Image.open(path).convert("RGB")
        if crop is not None:
            cx, cy, cw, ch = crop
            im = im.crop((cx, cy, cx + cw, cy + ch))
        im, _stars = clean_image(room, raw_name, im)
        out = decay(im, seed, 1.0, bright, warm or 0.0)
        out = lift_dark(out)
        # Logical room pixels: a 320x240 interior capture is a 640x480 room.
        lw, lh = out.width, out.height
        if lw < 480:
            k0 = max(1, 640 // lw)
            out = out.resize((lw * k0, lh * k0), Image.NEAREST)
        # Background PNGs are always 2x the logical room (nearest), like the 1280x960 originals.
        out = out.resize((out.width * 2, out.height * 2), Image.NEAREST)
        dst = os.path.join(OUT, room + ".png")
        out.save(dst)
        print("wrote", dst, out.size)


if __name__ == "__main__":
    main()
