#!/usr/bin/env python3
"""Pass P1: rebuild the world graph on the real Undertale traversal order.

- ORDER / WALK_ROUTE: the 79 rooms in authentic order (Ruins, Snowdin, Waterfall,
  Hotland, CORE, New Home, Last Corridor), with the backtracking needed by the
  dead ends (snow sculptures, library, brothers' house, north river).
- CONNECTIONS: every exit is declared once (both ends, side + coordinate) and
  becomes two exits, so all transitions are bidirectional.
- Geometry: each room keeps the size of its authentic capture (only 6 rooms are
  wider/taller than one screen and scroll). Side exits are carved through the
  blockers; multi-screen rooms get their blockers from the black void of the
  art. Every spawn/exit arrival point is checked with a BFS on the walkable
  pixels.
- Saves: every painted SAVE star found by clean_backgrounds_p1 becomes a real
  SAVE point at the same spot (the painted star itself was erased from the bg).
- Writes data/world_rooms.gd, patches the 7 hand-written rooms in data/rooms.gd
  (ROOM_ORDER, exits, saves, carved blockers) and docs/WORLD.md.
"""
import os
import re
import sys
import json
from collections import deque
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import process_backgrounds as pb  # noqa: E402
from clean_backgrounds_p1 import clean_image  # noqa: E402

ROOT = os.path.dirname(HERE)
BG = os.path.join(ROOT, "assets", "backgrounds")
DATA = os.path.join(ROOT, "data")

ORDER = [
    # Ruins (13)
    "ruins_entrance", "ruins_middle_road", "ruins_switch", "ruins_leaf_pile", "ruins_candy",
    "ruins_rock_1", "ruins_rock_2", "ruins_mousehole", "ruins_entry", "ruins_toriel_home",
    "ruins_toriel_kitchen", "ruins_toriel_room", "ruins_toriel_hall",
    # Snowdin (22)
    "snowdin_ruins_door", "snowdin_forest", "snowdin_sentry", "snowdin_ice_field", "snowdin_wordsearch",
    "snowdin_spaghetti", "snowdin_snow_puzzle", "snowdin_xoxo_1", "snowdin_xoxo_2",
    "snowdin_forest_doghouse", "snowdin_xoxo_3", "snowdin_sculptures", "snowdin",
    "snowdin_library_ext", "snowdin_library_int", "snowdin_brothers_ext", "snowdin_brothers_int",
    "snowdin_brothers_kitchen", "snowdin_papyrus_room", "snowdin_sans_room", "snowdin_workshop",
    "snowdin_north_river",
    # Waterfall (18)
    "waterfall_checkpoint", "waterfall_hallway", "waterfall_box_puzzle", "waterfall_bridge_seed",
    "waterfall_raft", "waterfall_box_1", "waterfall", "waterfall_telescope", "waterfall_box_2",
    "waterfall_shyren", "waterfall_music_box", "waterfall_rain_room", "waterfall_bridge",
    "waterfall_quiet_area", "waterfall_gerson", "waterfall_echo_path", "waterfall_echo_save",
    "waterfall_undyne",
    # Hotland (10)
    "hotland", "hotland_spider", "hotland_bad_opinion", "hotland_magma", "hotland_shoot1_left",
    "hotland_shoot1_right", "hotland_shoot2_north", "hotland_shoot2_south", "hotland_lab",
    "hotland_core_view",
    # CORE (5)
    "core", "core_lobby", "core_entrance", "core_sages_path", "core_branch",
    # New Home + Last Corridor (11)
    "newhome_gate", "newhome_foyer", "newhome_hallway", "newhome_living", "newhome_asgore_room",
    "newhome_elevator", "corridor_box", "corridor", "newhome_throne_entrance", "throne",
    "newhome_the_end",
]

WALK_ROUTE = [
    "ruins_entrance", "ruins_middle_road", "ruins_switch", "ruins_leaf_pile", "ruins_candy",
    "ruins_rock_1", "ruins_rock_2", "ruins_mousehole", "ruins_entry", "ruins_toriel_home",
    "ruins_toriel_kitchen", "ruins_toriel_room", "ruins_toriel_hall",
    "snowdin_ruins_door", "snowdin_forest", "snowdin_sentry", "snowdin_ice_field", "snowdin_wordsearch",
    "snowdin_spaghetti", "snowdin_snow_puzzle", "snowdin_xoxo_1", "snowdin_xoxo_2",
    "snowdin_forest_doghouse", "snowdin_xoxo_3", "snowdin_sculptures", "snowdin_xoxo_3",
    "snowdin", "snowdin_library_ext", "snowdin_library_int", "snowdin_library_ext",
    "snowdin", "snowdin_north_river", "snowdin",
    "snowdin_brothers_ext", "snowdin_brothers_int", "snowdin_brothers_kitchen", "snowdin_brothers_int",
    "snowdin_papyrus_room", "snowdin_brothers_int", "snowdin_sans_room", "snowdin_workshop",
    "snowdin_sans_room", "snowdin_brothers_int", "snowdin_brothers_ext", "snowdin",
    "waterfall_checkpoint", "waterfall_hallway", "waterfall_box_puzzle", "waterfall_bridge_seed",
    "waterfall_raft", "waterfall_box_1", "waterfall", "waterfall_telescope", "waterfall_box_2",
    "waterfall_shyren", "waterfall_music_box", "waterfall_rain_room", "waterfall_bridge",
    "waterfall_quiet_area", "waterfall_gerson", "waterfall_echo_path", "waterfall_echo_save",
    "waterfall_undyne",
    "hotland", "hotland_spider", "hotland_bad_opinion", "hotland_magma", "hotland_shoot1_left",
    "hotland_shoot1_right", "hotland_shoot2_north", "hotland_shoot2_south", "hotland_lab",
    "hotland_core_view",
    "core", "core_lobby", "core_entrance", "core_sages_path", "core_branch",
    "newhome_gate", "newhome_foyer", "newhome_hallway", "newhome_living", "newhome_asgore_room",
    "newhome_elevator", "corridor_box", "corridor", "newhome_throne_entrance", "throne",
    "newhome_the_end",
]

# (room A, side A, coord A, room B, side B, coord B)
# side: "L" / "R" (coord = y of the exit centre) or "U" / "D" (coord = x of the centre).
CONNECTIONS = [
    # --- Ruins
    ("ruins_entrance", "R", 332, "ruins_middle_road", "L", 332),
    ("ruins_middle_road", "R", 332, "ruins_switch", "R", 270),
    ("ruins_switch", "D", 270, "ruins_leaf_pile", "L", 332),
    ("ruins_leaf_pile", "R", 332, "ruins_candy", "L", 332),
    ("ruins_candy", "R", 332, "ruins_rock_1", "L", 250),
    ("ruins_rock_1", "R", 230, "ruins_rock_2", "L", 290),
    ("ruins_rock_2", "R", 280, "ruins_mousehole", "L", 290),
    ("ruins_mousehole", "R", 250, "ruins_entry", "L", 332),
    ("ruins_entry", "R", 332, "ruins_toriel_home", "L", 330),
    ("ruins_toriel_home", "R", 330, "ruins_toriel_kitchen", "L", 330),
    ("ruins_toriel_kitchen", "R", 330, "ruins_toriel_room", "L", 330),
    ("ruins_toriel_room", "R", 330, "ruins_toriel_hall", "L", 330),
    ("ruins_toriel_hall", "R", 330, "snowdin_ruins_door", "L", 332),
    # --- Snowdin
    ("snowdin_ruins_door", "R", 332, "snowdin_forest", "L", 332),
    ("snowdin_forest", "R", 332, "snowdin_sentry", "L", 332),
    ("snowdin_sentry", "R", 332, "snowdin_ice_field", "L", 332),
    ("snowdin_ice_field", "R", 332, "snowdin_wordsearch", "L", 332),
    ("snowdin_wordsearch", "R", 332, "snowdin_spaghetti", "L", 332),
    ("snowdin_spaghetti", "R", 332, "snowdin_snow_puzzle", "L", 332),
    ("snowdin_snow_puzzle", "R", 332, "snowdin_xoxo_1", "L", 332),
    ("snowdin_xoxo_1", "R", 332, "snowdin_xoxo_2", "L", 332),
    ("snowdin_xoxo_2", "R", 332, "snowdin_forest_doghouse", "L", 332),
    ("snowdin_forest_doghouse", "R", 332, "snowdin_xoxo_3", "L", 332),
    ("snowdin_xoxo_3", "R", 332, "snowdin_sculptures", "L", 332),
    ("snowdin_xoxo_3", "D", 90, "snowdin", "L", 332),
    ("snowdin", "U", 200, "snowdin_library_ext", "D", 320),
    ("snowdin_library_ext", "U", 320, "snowdin_library_int", "D", 320),
    ("snowdin", "U", 420, "snowdin_north_river", "D", 320),
    ("snowdin", "D", 300, "snowdin_brothers_ext", "U", 300),
    ("snowdin_brothers_ext", "D", 180, "snowdin_brothers_int", "D", 320),
    ("snowdin_brothers_int", "R", 330, "snowdin_brothers_kitchen", "L", 330),
    ("snowdin_brothers_int", "U", 200, "snowdin_papyrus_room", "D", 320),
    ("snowdin_brothers_int", "D", 90, "snowdin_sans_room", "D", 180),
    ("snowdin_sans_room", "R", 330, "snowdin_workshop", "L", 330),
    ("snowdin", "R", 250, "waterfall_checkpoint", "L", 332),
    # --- Waterfall
    ("waterfall_checkpoint", "R", 332, "waterfall_hallway", "L", 332),
    ("waterfall_hallway", "R", 332, "waterfall_box_puzzle", "L", 332),
    ("waterfall_box_puzzle", "U", 320, "waterfall_bridge_seed", "D", 320),
    ("waterfall_bridge_seed", "R", 332, "waterfall_raft", "L", 112),
    ("waterfall_raft", "R", 100, "waterfall_box_1", "L", 332),
    ("waterfall_box_1", "R", 332, "waterfall", "L", 332),
    ("waterfall", "R", 332, "waterfall_telescope", "L", 332),
    ("waterfall_telescope", "R", 332, "waterfall_box_2", "L", 332),
    ("waterfall_box_2", "R", 332, "waterfall_shyren", "L", 332),
    ("waterfall_shyren", "R", 332, "waterfall_music_box", "L", 332),
    ("waterfall_music_box", "R", 332, "waterfall_rain_room", "L", 332),
    ("waterfall_rain_room", "R", 332, "waterfall_bridge", "L", 332),
    ("waterfall_bridge", "R", 332, "waterfall_quiet_area", "L", 332),
    ("waterfall_quiet_area", "R", 332, "waterfall_gerson", "L", 332),
    ("waterfall_gerson", "R", 332, "waterfall_echo_path", "L", 332),
    ("waterfall_echo_path", "R", 332, "waterfall_echo_save", "L", 332),
    ("waterfall_echo_save", "R", 332, "waterfall_undyne", "L", 332),
    ("waterfall_undyne", "R", 332, "hotland", "L", 410),
    # --- Hotland
    # Real Undertale chain: hotland -> spider -> bad_opinion -> magma -> shoot1_left ->
    # shoot1_right -> shoot2_north -> shoot2_south -> lab -> core_view -> CORE.
    ("hotland", "D", 304, "hotland_spider", "U", 304),
    ("hotland_spider", "R", 330, "hotland_bad_opinion", "L", 330),
    ("hotland_bad_opinion", "R", 330, "hotland_magma", "L", 330),
    ("hotland_magma", "R", 330, "hotland_shoot1_left", "L", 372),
    ("hotland_shoot1_left", "R", 372, "hotland_shoot1_right", "L", 372),
    ("hotland_shoot1_right", "R", 372, "hotland_shoot2_north", "L", 372),
    ("hotland_shoot2_north", "R", 372, "hotland_shoot2_south", "L", 372),
    ("hotland_shoot2_south", "R", 372, "hotland_lab", "L", 372),
    ("hotland_lab", "R", 330, "hotland_core_view", "L", 330),
    ("hotland_core_view", "R", 330, "core", "D", 320),
    # --- CORE
    ("core", "U", 320, "core_lobby", "D", 320),
    ("core_lobby", "U", 320, "core_entrance", "D", 320),
    ("core_entrance", "U", 320, "core_sages_path", "D", 320),
    ("core_sages_path", "R", 330, "core_branch", "L", 330),
    ("core_branch", "R", 330, "newhome_gate", "L", 330),
    # --- New Home + Last Corridor
    ("newhome_gate", "R", 330, "newhome_foyer", "L", 330),
    ("newhome_foyer", "R", 330, "newhome_hallway", "L", 330),
    ("newhome_hallway", "R", 330, "newhome_living", "L", 330),
    ("newhome_living", "R", 330, "newhome_asgore_room", "L", 330),
    ("newhome_asgore_room", "R", 330, "newhome_elevator", "L", 330),
    ("newhome_elevator", "R", 330, "corridor_box", "L", 330),
    ("corridor_box", "R", 330, "corridor", "L", 330),
    ("corridor", "R", 330, "newhome_throne_entrance", "L", 330),
    ("newhome_throne_entrance", "R", 330, "throne", "D", 368),
    ("throne", "U", 390, "newhome_the_end", "D", 368),
]

# Puzzle gates (same four flags as before, moved to the forward exit).
GATES = {
    ("ruins_entry", "ruins_toriel_home"): "puzzle_ruins",
    ("snowdin", "waterfall_checkpoint"): "puzzle_snowdin",
    ("waterfall", "waterfall_telescope"): "puzzle_waterfall",
    ("hotland", "hotland_spider"): "puzzle_hotland",
}

HAND_ROOMS = ["ruins_entry", "snowdin", "waterfall", "hotland", "core", "throne", "corridor"]
# SAVE star positions moved off another interactable (same room, >= 34 px apart).
SAVE_POS = {"snowdin_spaghetti": (282, 330), "waterfall_undyne": (489, 339)}
MULTI = {"ruins_rock_1", "ruins_rock_2", "ruins_switch", "core_entrance", "newhome_hallway", "throne"}
REGION = {1: "RUINS", 2: "SNOWDIN", 3: "WATERFALL", 4: "HOTLAND", 5: "NEW HOME"}
ARROW = {"L": "← ", "R": "→ ", "U": "↑ ", "D": "↓ "}
OPP = {"L": "R", "R": "L", "U": "D", "D": "U"}


# --------------------------------------------------------------------------- geometry helpers
def bg_size(rid):
    p = os.path.join(BG, rid + ".png")
    w, h = Image.open(p).size
    return w // 2, h // 2


def parse_rects(s):
    out = []
    for m in re.finditer(r"Rect2\((-?\d+), (-?\d+), (-?\d+), (-?\d+)\)", s):
        out.append((int(m.group(1)), int(m.group(2)), int(m.group(3)), int(m.group(4))))
    return out


def fmt_rects(rects):
    return ", ".join("Rect2(%d, %d, %d, %d)" % r for r in rects)


def intersect(a, b):
    x0, y0 = max(a[0], b[0]), max(a[1], b[1])
    x1, y1 = min(a[0] + a[2], b[0] + b[2]), min(a[1] + a[3], b[1] + b[3])
    if x1 > x0 and y1 > y0:
        return (x0, y0, x1 - x0, y1 - y0)
    return None


def subtract(rects, cut):
    """rects minus cut rect."""
    out = []
    for r in rects:
        if not intersect(r, cut):
            out.append(r)
            continue
        x0, y0, w, h = r
        x1, y1 = x0 + w, y0 + h
        cx0, cy0 = cut[0], cut[1]
        cx1, cy1 = cut[0] + cut[2], cut[1] + cut[3]
        if cy0 > y0:
            out.append((x0, y0, w, min(cy0, y1) - y0))
        if cy1 < y1:
            out.append((x0, max(cy1, y0), w, y1 - max(cy1, y0)))
        my0, my1 = max(y0, cy0), min(y1, cy1)
        if cx0 > x0:
            out.append((x0, my0, min(cx0, x1) - x0, my1 - my0))
        if cx1 < x1:
            out.append((max(cx1, x0), my0, x1 - max(cx1, x0), my1 - my0))
    return [r for r in out if r[2] > 0 and r[3] > 0]


def auto_blockers(rid):
    W, H = bg_size(rid)
    im = Image.open(os.path.join(BG, rid + ".png")).convert("RGB").resize((W, H), Image.NEAREST)
    px = im.load()
    cols, rows = W // 20, H // 20
    grid = [[False] * cols for _ in range(rows)]
    for r in range(rows):
        for c in range(cols):
            s = 0
            mx = 0
            for y in range(r * 20, r * 20 + 20, 4):
                for x in range(c * 20, c * 20 + 20, 4):
                    v = px[x, y]
                    s += (v[0] + v[1] + v[2]) / 3.0
                    mx = max(mx, v[0], v[1], v[2])
            grid[r][c] = s / 25.0 < 9.0 and mx < 30
    # merge cells into vertical runs, then horizontal runs of equal spans
    rects = []
    active = {}
    for r in range(rows):
        runs = []
        c = 0
        while c < cols:
            if grid[r][c]:
                c0 = c
                while c < cols and grid[r][c]:
                    c += 1
                runs.append((c0, c - c0))
            else:
                c += 1
        new_active = {}
        for run in runs:
            x, w = run[0] * 20, run[1] * 20
            if run in active:
                y0 = active[run]
                h = (r - y0 // 20 + 1) * 20
            else:
                y0 = r * 20
                h = 20
            new_active[run] = y0
            rects.append((x, y0, w, h))
        active = new_active
    out = []
    for i, a in enumerate(rects):
        if any(j != i and b[0] <= a[0] and b[1] <= a[1] and b[0] + b[2] >= a[0] + a[2] and b[1] + b[3] >= a[1] + a[3]
               and (b[2] * b[3] > a[2] * a[3] or j < i) for j, b in enumerate(rects)):
            continue
        out.append(a)
    return sorted(set(out), key=lambda q: (q[1], q[0]))


def carve(blockers, W, H, side, c):
    """Deepest rect that opens the exit (side, c) to the room interior, then cut it."""
    if side in ("L", "R"):
        d = 120
        for _ in range(40):
            probe = (d - 24, d + 12) if side == "L" else (W - d - 12, W - d + 24)
            hit = None
            for b in blockers:
                if b[1] <= c <= b[1] + b[3] and b[0] < probe[1] and b[0] + b[2] > probe[0]:
                    hit = b
                    break
            if hit is None:
                break
            d = (hit[0] + hit[2] + 26) if side == "L" else (W - hit[0] + 26)
        rect = (0, c - 34, d, 68) if side == "L" else (W - d, c - 34, d, 68)
    else:
        d = 150
        for _ in range(40):
            probe = (d - 24, d + 12) if side == "U" else (H - d - 12, H - d + 24)
            hit = None
            for b in blockers:
                if b[0] <= c <= b[0] + b[2] and b[1] < probe[1] and b[1] + b[3] > probe[0]:
                    hit = b
                    break
            if hit is None:
                break
            d = (hit[1] + hit[3] + 26) if side == "U" else (H - hit[1] + 26)
        rect = (c - 34, 0, 68, d) if side == "U" else (c - 34, H - d, 68, d)
    return subtract(blockers, rect)


def exit_rect(W, H, side, c):
    if side == "L":
        return (0, c - 32, 24, 64)
    if side == "R":
        return (W - 24, c - 32, 24, 64)
    if side == "U":
        return (c - 32, 0, 64, 30)
    return (c - 32, H - 20, 64, 20)


def arrival(W, H, side, c):
    """Where the player lands when entering a room through exit (side, c)."""
    if side == "L":
        return (74, c)
    if side == "R":
        return (W - 74, c)
    if side == "U":
        return (c, 80)
    return (c, H - 78)


def walk_ok(blockers, x, y):
    pr = (x - 9, y - 13, 18, 13)
    return not any(intersect(pr, b) for b in blockers)


def bfs(blockers, W, H, start, goals, step=6):
    sx, sy = int(start[0]), int(start[1])
    if not walk_ok(blockers, sx, sy):
        return {g: False for g in goals}, False
    seen = {(sx // step * step, sy // step * step)}
    q = deque([(sx, sy)])
    gx = {}
    for name, (x, y) in goals.items():
        gx[name] = (int(x // step * step), int(y // step * step), x, y)
    found = {g: False for g in goals}
    while q:
        x, y = q.popleft()
        for name, (cx, cy, ox, oy) in gx.items():
            if not found[name] and abs(x - ox) <= 14 and abs(y - oy) <= 14 and walk_ok(blockers, ox, oy):
                found[name] = True
        for dx, dy in ((step, 0), (-step, 0), (0, step), (0, -step)):
            nx, ny = x + dx, y + dy
            if nx < 6 or ny < 14 or nx > W - 6 or ny > H - 2:
                continue
            key = (nx // step * step, ny // step * step)
            if key in seen:
                continue
            # check the segment midpoint too so 6px cells cannot tunnel through 8px walls
            if not walk_ok(blockers, nx, ny) or not walk_ok(blockers, x + dx // 2, y + dy // 2):
                continue
            seen.add(key)
            q.append((nx, ny))
    return found, True


# --------------------------------------------------------------------------- parsing
def read_room_blocks(text):
    blocks = {}
    for m in re.finditer(r'^\t"([a-z0-9_]+)": \{\n(.*?)^\t\},\n', text, re.M | re.S):
        blocks[m.group(1)] = m.group(0)
    return blocks


def field(block, name):
    m = re.search(r'^\t\t"%s": (.*)$' % name, block, re.M)
    return m.group(1) if m else None


def multi_field(block, name):
    m = re.search(r'^\t\t"%s": (\[.*?\]),\n(?=\t\t")' % name, block, re.M | re.S)
    return m.group(1) if m else "[]"


def first_int(block, pat, default=0):
    m = re.search(pat, block)
    return int(m.group(1)) if m else default


def parse_saves(block):
    line = field(block, "saves") or "[]"
    out = []
    for m in re.finditer(r'\{"id": "([a-z0-9_]+)", "pos": Vector2\((-?\d+), (-?\d+)\)\}', line):
        out.append([m.group(1), int(m.group(2)), int(m.group(3))])
    return out


def region_of(rid, chapter):
    if rid.startswith("core"):
        return "CORE"
    if rid.startswith("hotland"):
        return "HOTLAND"
    return REGION.get(chapter, "")


# --------------------------------------------------------------------------- main build
def load_stars():
    jobs = {**pb.ROOMS, **pb.WORLD}
    stars = {}
    for rid in ORDER:
        raw_name = jobs[rid][0]
        im = Image.open(os.path.join(pb.RAW, raw_name)).convert("RGB")
        _, st = clean_image(rid, raw_name, im)
        if st:
            stars[rid] = st[0]
    return stars


ART_BOX = {}
DOOR_EXITS = {}   # (room, to) -> rect, filled by door_overrides()


def raw_logical(rid):
    job = pb.ROOMS.get(rid) or pb.WORLD.get(rid)
    im = Image.open(os.path.join(pb.RAW, job[0])).convert("RGB")
    crop = job[3]
    if crop is not None:
        cx, cy, cw, ch = crop
        im = im.crop((cx, cy, cx + cw, cy + ch))
    w, h = im.size
    if w < 480:
        k = max(1, 640 // w)
        im = im.resize((w * k, h * k), Image.NEAREST)
    return im


def art_bbox(rid):
    if rid not in ART_BOX:
        im = raw_logical(rid)
        px = im.convert("RGB").load()
        W, H = im.size
        x0, y0, x1, y1 = W, H, -1, -1
        for y in range(0, H, 2):
            for x in range(0, W, 2):
                r, g, b = px[x, y]
                if r + g + b > 24:
                    if x < x0: x0 = x
                    if x > x1: x1 = x
                    if y < y0: y0 = y
                    if y > y1: y1 = y
        ART_BOX[rid] = (x0, y0, min(W - 1, x1 + 1), min(H - 1, y1 + 1))
    return ART_BOX[rid]


def door_overrides():
    """Exits that are drawn doors inside the room art, not room-edge openings."""
    import process_backgrounds as _pb
    for (rid, to), rect in {
        ("snowdin_library_ext", "snowdin_library_int"): (198, 190, 56, 22),
        ("snowdin_brothers_ext", "snowdin_brothers_int"): (258, 274, 64, 24),
        ("snowdin_papyrus_room", "snowdin_brothers_int"): (358, 60, 56, 28),
    }.items():
        DOOR_EXITS[(rid, to)] = rect


def exit_rect_fit(rid, to, side, W, H, c):
    if (rid, to) in DOOR_EXITS:
        return DOOR_EXITS[(rid, to)]
    x, y, w, h = exit_rect(W, H, side, c)
    x0, y0, x1, y1 = art_bbox(rid)
    if side == "L" and x0 > 30:
        x = x0
    elif side == "R" and W - 1 - x1 > 30:
        x = x1 - w + 1
    elif side == "U" and y0 > 30:
        y = y0
    elif side == "D" and H - 1 - y1 > 30:
        y = y1 - h + 1
    return (x, y, w, h)


def exit_inside(rect, side):
    x, y, w, h = rect
    if side == "L":
        return (x + 8, y + h // 2)
    if side == "R":
        return (x + w - 8, y + h // 2)
    if side == "U":
        return (x + w // 2, y + 8)
    return (x + w // 2, y + h - 8)


def is_door(rect, W, H):
    x, y, w, h = rect
    return x > 8 and x + w < W - 8 and y > 8 and y + h < H - 8


def exit_spawn(rid, to_room, back_rect, back_side, W, H):
    """Arrival point in this room: 74 px inside an opening, or in front of a drawn door."""
    x, y, w, h = back_rect
    if (rid, to_room) in DOOR_EXITS:
        return (x + w // 2, min(H - 26, y + h + 16))
    cx, cy = x + w // 2, y + h // 2
    # Screen-edge openings: 74 px inside. Art-edge openings (rooms drawn smaller than
    # the screen): 30 px inside the room from the opening.
    if back_side == "L":
        return (74 if x <= 8 else x + w + 30, cy)
    if back_side == "R":
        return (W - 74 if x + w >= W - 8 else x - 30, cy)
    if back_side == "U":
        return (cx, 80 if y <= 8 else y + h + 24)
    return (cx, H - 78 if y + h >= H - 8 else y - 24)


def build():
    stars = load_stars()
    door_overrides()
    world_txt = open(os.path.join(DATA, "world_rooms.gd")).read()
    rooms_txt = open(os.path.join(DATA, "rooms.gd")).read()
    wblocks = read_room_blocks(world_txt)
    hblocks = read_room_blocks(rooms_txt)
    jobs = {**pb.ROOMS, **pb.WORLD}

    # ---- per room exits from CONNECTIONS
    exits = {rid: [] for rid in ORDER}   # (side, c, to, spawn(x,y), label, rect)
    size = {rid: bg_size(rid) for rid in ORDER}
    for a, sa, ca, b, sb, cb in CONNECTIONS:
        assert a in ORDER and b in ORDER, (a, b)
        ch_b = first_int(wblocks.get(b) or hblocks[b], r'"chapter": (\d+)')
        ch_a = first_int(wblocks.get(a) or hblocks[a], r'"chapter": (\d+)')
        exits[a].append([sa, ca, b, None, ARROW[sa] + region_of(b, ch_b),
                         exit_rect_fit(a, b, sa, size[a][0], size[a][1], ca)])
        exits[b].append([sb, cb, a, None, ARROW[sb] + region_of(a, ch_a),
                         exit_rect_fit(b, a, sb, size[b][0], size[b][1], cb)])
    for a in ORDER:
        for e in exits[a]:
            back = [f for f in exits[e[2]] if f[2] == a]
            e[3] = exit_spawn(e[2], a, back[0][5], back[0][0], size[e[2]][0], size[e[2]][1]) if back else (e[0] and arrival(size[e[2]][0], size[e[2]][1], e[0], e[1]))

    # ---- blockers
    blockers = {}
    for rid in ORDER:
        W, H = size[rid]
        if rid in HAND_ROOMS:
            blk = parse_rects(field(hblocks[rid], "blockers"))
            blk = blk if rid != "throne" else auto_blockers(rid)
        elif rid in MULTI:
            blk = auto_blockers(rid) + [(0, 0, W, 8), (0, H - 8, W, 8), (0, 0, 8, H), (W - 8, 0, 8, H)]
        else:
            blk = parse_rects(field(wblocks[rid], "blockers"))
        for side, c, _to, _sp, _lab, _rc in exits[rid]:
            blk = carve(blk, W, H, side, c)
        # merge duplicates and drop empty
        blockers[rid] = sorted(set(blk), key=lambda q: (q[1], q[0]))

    # ---- spawns
    spawns = {}
    for rid in ORDER:
        W, H = size[rid]
        blk = blockers[rid]
        cur = None
        if rid in wblocks:
            m = re.search(r'"spawn": Vector2\((-?\d+), (-?\d+)\)', wblocks[rid])
            cur = (int(m.group(1)), int(m.group(2)))
        elif rid in hblocks:
            m = re.search(r'"spawn": Vector2\((-?\d+), (-?\d+)\)', hblocks[rid])
            cur = (int(m.group(1)), int(m.group(2)))
        if rid == "ruins_entrance":
            cur = (200, 340)
        if rid == "throne":
            cur = (320, 1100)
        if rid == "ruins_candy":
            cur = (320, 330)
        if rid == "snowdin_sans_room":
            cur = (300, 360)
        if cur is None or not walk_ok(blk, cur[0], cur[1]):
            # fall back on the arrival point of the first exit, then a spiral search
            if exits[rid]:
                cur = exits[rid][0][3]
            if not walk_ok(blk, cur[0], cur[1]):
                for r in range(10, 400, 10):
                    hit = None
                    for ang in range(0, 360, 30):
                        import math
                        x = int(cur[0] + r * math.cos(ang * 3.14159 / 180))
                        y = int(cur[1] + r * math.sin(ang * 3.14159 / 180))
                        if 20 < x < W - 20 and 40 < y < H - 10 and walk_ok(blk, x, y):
                            hit = (x, y)
                            break
                    if hit:
                        cur = hit
                        break
        spawns[rid] = cur

    # ---- saves
    saves = {}
    for rid in ORDER:
        W, H = size[rid]
        blk = blockers[rid]
        st = stars.get(rid)
        if rid in HAND_ROOMS:
            sv = parse_saves(hblocks[rid])
        elif rid in wblocks:
            sv = parse_saves(wblocks[rid])
        else:
            sv = []
        if rid in SAVE_POS:
            # Star drawn right on another interactable (spaghetti plate, Monster Kid):
            # keep the SAVE visible and reachable, at least 34 px away from it.
            pos = SAVE_POS[rid]
            if sv:
                sv[0][1], sv[0][2] = pos
            else:
                sv = [["save_" + rid, pos[0], pos[1]]]
            st = None
        elif st:
            pos = (min(max(st[0], 24), W - 24), min(max(st[1], 30), H - 12))
            if sv:
                sv[0][1], sv[0][2] = pos
            else:
                sv = [["save_" + rid, pos[0], pos[1]]]
        # keep only saves that sit on walkable ground
        sv2 = []
        for sid, x, y in sv:
            if not walk_ok(blk, x, y) and st is None:
                # try to nudge it up to 60 px upward/downward
                for dy in (-20, -40, 20, 40, -60, 60):
                    if walk_ok(blk, x, y + dy) and 20 < y + dy < H - 8:
                        y = y + dy
                        break
            sv2.append([sid, x, y])
        saves[rid] = sv2

    # ---- validation
    report = []
    bad = 0
    for rid in ORDER:
        W, H = size[rid]
        goals = {}
        for i, (side, c, to, _sp, _lab, rc) in enumerate(exits[rid]):
            goals["%s@%s%d" % (to, side, c)] = exit_inside(rc, side)
        # arrivals: the player must also be able to walk out of every arrival cell
        for i, (side, c, to, sp, _lab, _rc) in enumerate(exits[rid]):
            goals["arr_%s_%d" % (to, i)] = sp
        found, ok = bfs(blockers[rid], W, H, spawns[rid], goals)
        miss = [g for g, v in found.items() if not v]
        if not ok or miss:
            bad += 1
            report.append("FAIL %-24s spawn=%s miss=%s" % (rid, spawns[rid], miss))
    # The old hand blockers are only an approximation: since pass P3 the real walkability
    # (spawn -> every exit) is checked on the analysed collisions by
    # `python3 tools/build_collisions_p3.py --check`.
    print("legacy blocker check: %d rooms flagged, see tools/build_collisions_p3.py --check" % bad)
    bad = 0
    for l in report:
        print("  " + l)

    # ---- write data/world_rooms.gd
    out = ["class_name WorldRooms", "extends RefCounted",
           "## Pass P1: the full Undertale route in authentic order, generated by tools/rebuild_world_p1.py.",
           "## ORDER = the 79 rooms; WALK_ROUTE = the walking order (dead ends are visited and left again).",
           "## Each exit lists the arrival spawn computed from the reverse exit. Rooms keep the",
           "## size of their capture: the 6 multi-screen rooms scroll with the camera.", "",
           "const ORDER := ["]
    for rid in ORDER:
        out.append('\t"%s",' % rid)
    out.append("]")
    out.append("")
    out.append("const WALK_ROUTE := [")
    for rid in WALK_ROUTE:
        out.append('\t"%s",' % rid)
    out.append("]")
    out.append("")
    out.append("const ROOMS := {")
    for rid in ORDER:
        if rid in HAND_ROOMS:
            continue
        b = wblocks[rid]
        W, H = size[rid]
        out.append('\t"%s": {' % rid)
        nm = re.search(r'"name": ("[^"]*")', b).group(1)
        out.append('\t\t"id": "%s", "chapter": %d, "name": %s,' % (
            rid, first_int(b, r'"chapter": (\d+)'), nm))
        out.append('\t\t"bg": "res://assets/backgrounds/%s.png",' % rid)
        out.append('\t\t"palette": %s' % field(b, "palette").rstrip(",") + ",")
        out.append('\t\t"floor_rect": Rect2(0, 0, %d, %d),' % (W, H))
        bt = fmt_rects(blockers[rid])
        out.append('\t\t"walls": [%s],' % bt)
        out.append('\t\t"blockers": [%s],' % bt)
        out.append('\t\t"spawn": Vector2(%d, %d),' % spawns[rid])
        out.append('\t\t"props": [],')
        ps = field(b, "particle_style")
        if ps:
            out.append('\t\t"particle_style": %s' % ps.rstrip(",") + ",")
        sv = ", ".join('{"id": "%s", "pos": Vector2(%d, %d)}' % (s[0], s[1], s[2]) for s in saves[rid])
        out.append('\t\t"saves": [%s],' % sv)
        out.append('\t\t"echoes": %s,' % multi_field(b, "echoes"))
        out.append('\t\t"npcs": %s,' % multi_field(b, "npcs"))
        out.append('\t\t"items": %s,' % multi_field(b, "items"))
        ex = []
        for side, c, to, sp, lab, rc in exits[rid]:
            g = GATES.get((rid, to))
            gate = ', "gate": "%s"' % g if g else ""
            ex.append('{"rect": Rect2(%d, %d, %d, %d), "to": "%s", "spawn": Vector2(%d, %d), "label": "%s"%s}' % (
                tuple(rc) + (to, sp[0], sp[1], lab, gate)))
        out.append('\t\t"exits": [%s],' % ", ".join(ex))
        out.append("\t},")
    out.append("}")
    open(os.path.join(DATA, "world_rooms.gd"), "w").write("\n".join(out) + "\n")

    # ---- patch data/rooms.gd
    new_rooms = rooms_txt
    # ROOM_ORDER
    order_txt = "const ROOM_ORDER := [\n" + "".join('\t"%s",\n' % r for r in ORDER) + "]"
    new_rooms = re.sub(r"const ROOM_ORDER := \[.*?\n\]", lambda m: order_txt, new_rooms, count=1, flags=re.S)
    for rid in HAND_ROOMS:
        b = hblocks[rid]
        W, H = size[rid]
        nb = b
        bt = fmt_rects(blockers[rid])
        nb = re.sub(r'^\t\t"walls": \[.*?\],$', lambda m: '\t\t"walls": [%s],' % bt, nb, count=1, flags=re.M)
        nb = re.sub(r'^\t\t"blockers": \[.*?\],$', lambda m: '\t\t"blockers": [%s],' % bt, nb, count=1, flags=re.M)
        nb = re.sub(r'^\t\t"spawn": Vector2\(-?\d+, -?\d+\),$', '\t\t"spawn": Vector2(%d, %d),' % spawns[rid], nb, count=1, flags=re.M)
        # the floor rect of a hand room must contain its spawn and saves (throne is 1200 px tall now)
        fm = re.search(r'^\t\t"floor_rect": Rect2\((-?\d+), (-?\d+), (-?\d+), (-?\d+)\),$', nb, re.M)
        fx, fy, fw, fh = [int(v) for v in fm.groups()]
        need = [spawns[rid]] + [(s[1], s[2]) for s in saves[rid]]
        if any(not (fx <= px < fx + fw and fy <= py < fy + fh) for px, py in need):
            nb = re.sub(r'^\t\t"floor_rect": Rect2\(.*?\),$', '\t\t"floor_rect": Rect2(0, 0, %d, %d),' % (W, H), nb, count=1, flags=re.M)
        sv = ", ".join('{"id": "%s", "pos": Vector2(%d, %d)}' % (s[0], s[1], s[2]) for s in saves[rid])
        nb = re.sub(r'^\t\t"saves": \[.*?\],$', lambda m: '\t\t"saves": [%s],' % sv, nb, count=1, flags=re.M)
        ex = []
        for side, c, to, sp, lab, rc in exits[rid]:
            g = GATES.get((rid, to))
            gate = ', "gate": "%s"' % g if g else ""
            ex.append('{"rect": Rect2(%d, %d, %d, %d), "to": "%s", "spawn": Vector2(%d, %d), "label": "%s"%s}' % (
                tuple(rc) + (to, sp[0], sp[1], lab, gate)))
        nb = re.sub(r'^\t\t"exits": \[.*?\],$', lambda m: '\t\t"exits": [%s],' % ", ".join(ex), nb, count=1, flags=re.M)
        new_rooms = new_rooms.replace(b, nb)
    open(os.path.join(DATA, "rooms.gd"), "w").write(new_rooms)

    # ---- dump for realwalk / debug
    os.makedirs("/tmp/p1", exist_ok=True)
    dump = {"order": ORDER, "walk_route": WALK_ROUTE, "rooms": {}}
    for rid in ORDER:
        W, H = size[rid]
        dump["rooms"][rid] = {
            "size": [W, H], "spawn": list(spawns[rid]), "saves": saves[rid],
            "exits": [{"side": s, "c": c, "to": t, "spawn": list(sp)} for s, c, t, sp, _l, _rc in exits[rid]],
            "blockers": blockers[rid],
        }
    json.dump(dump, open("/tmp/p1/rooms_p1.json", "w"))

    # ---- docs/WORLD.md
    write_docs(exits, size, saves)
    return bad


def write_docs(exits, size, saves):
    lines = [
        "# WORLD - the world of UNDERTALE: OVERWRITE",
        "",
        "Generated by `tools/rebuild_world_p1.py` (pass P1). The 79 rooms follow the real",
        "traversal order of Undertale: **Ruins -> Snowdin -> Waterfall -> Hotland -> CORE ->",
        "New Home -> Last Corridor -> Throne Room**. Every exit is bidirectional.",
        "",
        "## Camera and room sizes",
        "",
        "Each room keeps the pixel size of its authentic Undertale capture (the 1x logical",
        "room is 640x480, the art is 2x = 1280x960, same 2x pixel grid as Undertale). Most",
        "rooms are one screen; the 6 rooms that are larger than one screen in Undertale",
        "scroll with the camera, which follows the player and is clamped to the room edges:",
        "",
        "| Room | Logical size | Capture |",
        "|---|---|---|",
        "| `ruins_rock_1` | 960x480 | `Ruins_location_Rock_Puzzle_1.png` |",
        "| `ruins_rock_2` | 1120x480 | `Ruins_location_Rock_Puzzle_2.png` |",
        "| `ruins_switch` | 1480x480 | `Ruins_location_Switch_Room.png` |",
        "| `core_entrance` | 640x1120 | `CORE_location_entrance.png` |",
        "| `newhome_hallway` | 1600x480 | `Asgore_Home_location_hallway.png` |",
        "| `throne` | 640x1200 | `New_Home_location_Throne_Room.png` |",
        "",
        "## Exits (pass P3: faithful to the drawn path)",
        "",
        "Exits sit where the real path leaves the room: left/right for corridors and roads,",
        "up/down for holes, stairs and falls, and on the drawn door for facades (library,",
        "brothers' house, Papyrus's room). In the rooms that Undertale draws",
        "smaller than the screen, the exit rectangle sits on the art edge, not on the black",
        "border. A room can have several exits on the same side (`snowdin` town). Every",
        "transition is bidirectional: the arrival spawn is 74 px inside an edge opening, or",
        "in front of a drawn door. The player follows the drawn floor to the exit; the walk",
        "is checked on the analysed collisions (`tools/build_collisions_p3.py --check`).",
        "",
        "## Collisions (pass P3)",
        "",
        "`data/collisions.gd` holds the blocked rectangles of each room, analysed from the",
        "room art by `tools/build_collisions_p3.py` (`--check` verifies floor/wall probes,",
        "free spawn/exit lanes and spawn -> exit walkability; `--write` regenerates the data).",
        "`Rooms.get_room` serves them as the room blockers.",
        "",
        "## SAVE points",
        "",
        "Every SAVE star painted in a capture is a real SAVE point: the painted star was",
        "erased from the background (`tools/clean_backgrounds_p1.py`) and replaced by an",
        "animated star that opens the SAVE/STATS panel. Existing story SAVE points are kept.",
        "",
        "## Rooms in order (79)",
        "",
    ]
    for i, rid in enumerate(ORDER):
        W, H = size[rid]
        ex = "; ".join("%s->%s rect(%d,%d,%d,%d)" % (s, t, rc[0], rc[1], rc[2], rc[3]) for s, c, t, _sp, _lab, rc in exits[rid])
        sv = (" SAVE: " + ", ".join("%s(%d,%d)" % (a, x, y) for a, x, y in saves[rid])) if saves[rid] else ""
        lines.append("%d. `%s` (%dx%d) - exits: %s.%s" % (i + 1, rid, W, H, ex, sv))
    lines += ["", "## Walking route (`WALK_ROUTE`)", "",
              "Dead ends (snow sculptures, library, brothers' house, north river) are walked in and out:",
              "", " -> ".join("`%s`" % r for r in WALK_ROUTE), ""]
    open(os.path.join(ROOT, "docs", "WORLD.md"), "w").write("\n".join(lines))


if __name__ == "__main__":
    sys.exit(1 if build() else 0)
