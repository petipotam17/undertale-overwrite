#!/usr/bin/env python3
"""Pass P3: real per-room collisions built from the room art.

For each of the 79 rooms the tool reads the logical background (assets/backgrounds,
1280x960 -> 640x480 logical), finds the walkable floor and writes the blocked
shape as rectangles (4 px cells merged into greedy rectangles) in
data/collisions.gd (class_name Collisions).

Floor detection:
  - anchors: spawn, interior of each exit, SAVE points, item / NPC / echo /
    puzzle positions (all on walkable ground);
  - colour model: colours sampled around the spawn and the exit interiors;
  - void: near-black untouched pixels (outside the room) are always blocked;
  - exit lanes: a lane from every exit into the room is forced walkable so the
    exit opening of the art stays usable;
  - cleanup: closing bridges floor texture, tiny blocked islands on the floor
    become walkable, only the component connected to the spawn is kept, and every
    exit is connected to it.
Per-room overrides (OVERRIDES) add floor samples, tolerances, forced walkable or
forced blocked rectangles for the rooms whose art needs it.

`--sheets DIR` writes review overlays (green = walk, red = blocked, yellow =
anchors, cyan = exits) for every room plus a JSON summary.
`--check` runs the grid sweep (walkable samples free, blocked samples blocked,
every exit connected to the spawn) and exits non-zero on failure.
"""
import json
import os
import re
import sys
from collections import Counter, deque

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

import process_backgrounds as pb
from clean_backgrounds_p1 import clean_image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
BG = os.path.join(ROOT, "assets", "backgrounds")
DATA = os.path.join(ROOT, "data")
CELL = 4

# ---------------------------------------------------------------- overrides
# rid -> {
#   "tol": int,                      colour tolerance (default 34)
#   "floor": [(x, y), ...],          extra floor sample points
#   "walk": [(x, y, w, h), ...],     forced walkable rects (logical px)
#   "block": [(x, y, w, h), ...],    forced blocked rects
#   "close": int,                    closing radius (default 2)
# }
OVERRIDES = {
    # --- Ruins: brick walls and floors share the same colours -> hand-analysed floor
    "ruins_entrance": {"manual": [(85, 240, 130, 180), (405, 240, 150, 180), (120, 240, 400, 45), (215, 315, 190, 105)],
                       "block": [(235, 280, 170, 35)]},
    "ruins_leaf_pile": {"manual": [(30, 150, 580, 270)]},
    # Monster Candy room: purple floor x160..482 / y156..400 (the two pale-blue
    # waterfall strips are walkable shallow water), full-width lower step
    # y400..421, bottom corridor x262..378, side doorways at y300..364 (the two
    # exits), and the candy pedestal in the top middle (the leaf ring is decor).
    "ruins_candy": {"manual": [(160, 156, 322, 246), (144, 400, 340, 22), (262, 420, 116, 60),
                               (142, 300, 24, 64), (474, 300, 24, 64)],
                    "block": [(287, 190, 58, 62)]},
    "ruins_toriel_kitchen": {"manual": [(165, 230, 310, 150), (205, 375, 60, 35)]},
    "ruins_toriel_room": {"manual": [(95, 125, 395, 330), (245, 455, 70, 25)],
                          "block": [(118, 142, 124, 100), (212, 205, 34, 40), (108, 278, 78, 88),
                                    (212, 302, 40, 42), (438, 328, 58, 80), (388, 118, 80, 60),
                                    (328, 62, 112, 62)]},
    "waterfall": {"walk": [(520, 296, 120, 60)]},
    # --- Snowdin houses / interiors
    "snowdin_brothers_kitchen": {"manual": [(48, 300, 525, 170), (408, 155, 122, 175), (345, 285, 70, 40)],
                                 "block": [(225, 238, 108, 80), (160, 340, 140, 62), (50, 365, 55, 58),
                                           (522, 322, 60, 95), (498, 238, 35, 32), (350, 150, 55, 80)]},
    "snowdin_papyrus_room": {"manual": [(78, 150, 442, 315), (215, 465, 85, 15)],
                             "block": [(78, 152, 60, 88), (82, 328, 150, 70), (487, 338, 48, 48)]},
    "snowdin_workshop": {"manual": [(15, 232, 420, 92)]},
    "snowdin_north_river": {"manual": [(225, 320, 165, 160), (390, 330, 60, 60)]},
    "snowdin_brothers_int": {"manual": [(45, 145, 555, 340), (205, 470, 70, 10), (415, 470, 70, 10)],
                             "block": [(45, 150, 95, 95), (238, 178, 95, 60)]},
    # Sans's room: purple floor x78..392 / y162..398, bottom corridor x138..218
    # down to the hall door, workshop doorway on the right wall; furniture
    # (desk, bed, couch, machine, pink box) blocks, scattered papers do not.
    "snowdin_sans_room": {"manual": [(78, 162, 314, 236), (138, 398, 80, 82), (380, 298, 24, 64)],
                          "block": [(94, 170, 94, 64), (320, 170, 72, 86), (176, 266, 80, 32),
                                    (240, 238, 28, 50), (322, 300, 24, 30)]},
    # --- Hotland
    "hotland_magma": {"manual": [(480, 45, 135, 135), (160, 180, 480, 120), (160, 300, 480, 115)]},
    "hotland_lab": {"manual": [(0, 160, 240, 255), (240, 240, 120, 175), (360, 270, 120, 145),
                               (480, 290, 160, 125), (300, 205, 50, 40)]},
    "hotland_shoot1_left": {"manual": [(160, 350, 320, 45), (295, 395, 50, 85)]},
    "hotland_shoot1_right": {"manual": [(160, 350, 320, 45), (295, 395, 50, 85)]},
    "hotland_shoot2_north": {"manual": [(160, 350, 320, 45), (295, 395, 50, 85)]},
    "hotland_shoot2_south": {"manual": [(160, 350, 320, 45), (295, 395, 50, 85)]},
    # --- CORE
    "core": {"manual": [(235, 0, 170, 160), (235, 225, 170, 255)]},
    "core_branch": {"manual": [(0, 80, 240, 325), (240, 0, 80, 480), (320, 80, 320, 325), (0, 405, 640, 60)]},
    "core_sages_path": {"manual": [(200, 345, 280, 50), (295, 395, 50, 85)]},
    "hotland_bad_opinion": {"walk": [(380, 225, 60, 35)]},
    # --- New Home / Last Corridor
    "newhome_living": {"manual": [(40, 120, 560, 350)],
                       "block": [(265, 55, 95, 95), (565, 35, 45, 90)]},
    "newhome_elevator": {"manual": [(70, 30, 420, 110), (235, 140, 165, 130), (30, 270, 580, 120)]},
    "newhome_asgore_room": {"manual": [(75, 135, 445, 345), (65, 400, 220, 80), (275, 445, 85, 35)],
                            "block": [(113, 188, 100, 50), (238, 143, 58, 98), (370, 168, 122, 95),
                                      (338, 225, 32, 42), (362, 288, 38, 48), (405, 308, 92, 95),
                                      (100, 318, 62, 78)]},
    # corridor_box: floor A (x205..385) and lit hall B (x510..640); the dark
    # "invisible maze" strip below Sans's collider (x384..516, y362..394) links
    # them (Sans stands at (400,360), bottom 360), so the path passes under him.
    "corridor_box": {"manual": [(205, 240, 180, 170), (510, 180, 130, 220), (384, 362, 132, 32)]},
    "corridor": {"manual": [(205, 240, 180, 170), (505, 180, 135, 300)]},
    # throne: the whole garden is golden flowers you walk on (Undertale's throne
    # room has no flowerbed obstacles); the colour mask kept the beds and cut the
    # ground between them, which sealed the alcove and the top exit. Layout:
    # garden x82..552 / y250..1020, bottom stone path x282..384 / y1010..1200
    # (covers the arrival point), alcove floor around the save x100..552 /
    # y183..253, and the lane over the window up to the top exit x358..418 /
    # y0..186. Outer void, walls, top trees, window sides and the throne stay solid.
    "throne": {"manual": [(82, 250, 470, 770), (282, 1010, 102, 190), (100, 183, 452, 70), (358, 0, 60, 186)]},
}


# ---------------------------------------------------------------- parsing
def read_rooms():
    world = open(os.path.join(DATA, "world_rooms.gd")).read()
    hand = open(os.path.join(DATA, "rooms.gd")).read()
    blocks = {}
    for txt in (world, hand):
        blocks.update(dict(re.findall(r'^\t"([a-z0-9_]+)": \{\n(.*?)^\t\},\n', txt, re.M | re.S)))
    order_txt = re.search(r"const ORDER := \[(.*?)\]", world, re.S).group(1)
    order = re.findall(r'"([a-z0-9_]+)"', order_txt)
    route_txt = re.search(r"const WALK_ROUTE := \[(.*?)\]", world, re.S).group(1)
    route = re.findall(r'"([a-z0-9_]+)"', route_txt)
    return order, route, blocks


def field(block, name):
    m = re.search(r'^\t\t"%s": (.*)$' % name, block, re.M)
    return m.group(1) if m else None


def parse_exits(block):
    line = field(block, "exits") or "[]"
    out = []
    for m in re.finditer(
            r'\{"rect": Rect2\((-?\d+), (-?\d+), (-?\d+), (-?\d+)\), "to": "([a-z0-9_]+)", "spawn": Vector2\((-?\d+), (-?\d+)\)',
            line):
        x, y, w, h, to, sx, sy = m.groups()
        out.append({"rect": (int(x), int(y), int(w), int(h)), "to": to, "spawn": (int(sx), int(sy))})
    return out


def parse_points(block, key):
    line = field(block, key) or "[]"
    return [(int(a), int(b)) for a, b in re.findall(r'"pos": Vector2\((-?\d+), (-?\d+)\)', line)]


def parse_room(rid, block):
    W, H = 0, 0
    sp = re.search(r'"spawn": Vector2\((-?\d+), (-?\d+)\)', block)
    spawn = (int(sp.group(1)), int(sp.group(2))) if sp else (70, 330)
    exits = parse_exits(block)
    pts = {
        "saves": parse_points(block, "saves"),
        "items": parse_points(block, "items"),
        "echoes": parse_points(block, "echoes"),
        "npcs": [(x, y) for x, y in parse_points(block, "npcs") if (x, y) != (0, 0)],
    }
    pl = field(block, "puzzle") or ""
    plates = [(int(a), int(b)) for a, b in re.findall(r"Vector2\((-?\d+), (-?\d+)\)", pl)]
    out = {"id": rid, "spawn": spawn, "exits": exits, "pts": pts, "plates": plates,
           "chapter": int((re.search(r'"chapter": (\d+)', block) or [0, 1])[1])}
    return out


# ---------------------------------------------------------------- geometry
DOOR_KEYS = {
    ("snowdin_library_ext", "snowdin_library_int"),
    ("snowdin_brothers_ext", "snowdin_brothers_int"),
    ("snowdin_papyrus_room", "snowdin_brothers_int"),
    ("snowdin_sans_room", "snowdin_brothers_int"),
}


def exit_interior(rect, W, H, rid=None, to=None, depth=30):
    x, y, w, h = rect
    cx, cy = x + w * 0.5, y + h * 0.5
    if x <= 8:
        return (min(x + depth, cx), cy)
    if x + w >= W - 8:
        return (max(x + w - depth, cx), cy)
    if y <= 8:
        return (cx, min(y + depth, cy))
    if y + h >= H - 8:
        return (cx, max(y + h - depth, cy))
    if rid is not None and (rid, to) in DOOR_KEYS:
        return (cx, y + h - 4)   # a drawn door in a facade: stand in the doorway
    # art-edge opening of a room drawn smaller than the screen: side openings are
    # tall rectangles (24x64), top/bottom openings are wide ones (64x20/30).
    if h > w:
        if x < W - (x + w):
            return (x + w - 4, cy)
        return (x + 4, cy)
    if y < H - (y + h):
        return (cx, y + h - 4)
    return (cx, y + 4)


def exit_lane(rect, W, H, depth=44):
    """Rect from the exit boundary `depth` px into the room, across the exit width."""
    x, y, w, h = rect
    if x <= 8:
        return (0, y, depth, h)
    if x + w >= W - 8:
        return (W - depth, y, depth, h)
    if y <= 8:
        return (x, 0, w, depth)
    return (x, H - depth, w, depth)


def rect_mask(shape, rect, val=True):
    H, W = shape
    x, y, w, h = [int(round(v)) for v in rect]
    x0, y0, x1, y1 = max(0, x), max(0, y), min(W, x + w), min(H, y + h)
    if x1 > x0 and y1 > y0:
        pass
    return x0, y0, x1, y1


def set_rect(mask, rect, val=True):
    H, W = mask.shape
    x0, y0, x1, y1 = rect_mask(mask.shape, rect)
    if x1 > x0 and y1 > y0:
        mask[y0:y1, x0:x1] = val


def carve_link(main, x, y, half=13):
    """Carve a short lane from (x, y) to the nearest main pixel if needed."""
    H, W = main.shape
    x, y = int(x), int(y)
    if not (0 <= x < W and 0 <= y < H):
        return
    if main[y, x]:
        return
    ys, xs = np.nonzero(main)
    if len(xs) == 0:
        return
    k = int(((xs - x) ** 2 + (ys - y) ** 2).argmin())
    tx, ty = int(xs[k]), int(ys[k])
    steps = max(abs(tx - x), abs(ty - y), 1)
    for i in range(steps + 1):
        cx = int(round(x + (tx - x) * i / steps))
        cy = int(round(y + (ty - y) * i / steps))
        main[max(0, cy - half):cy + half + 1, max(0, cx - half):cx + half + 1] = True
    main[y, x] = True


def exit_anchor(mask, room, W, H, rid=None, below=False):
    """Make the spot where the player stands at each exit walkable."""
    for ex in room.get("exits", []):
        ix, iy = [int(v) for v in exit_interior(ex["rect"], W, H, rid, ex.get("to"))]
        set_rect(mask, (ix - 9, iy - 12, 18, 16))


def floor_samples(W, H, spawn, room, ov, rid=None):
    pts = [spawn]
    W, H = room.get("size", (640, 480))
    for ex in room.get("exits", []):
        ix, iy = exit_interior(ex["rect"], W, H, rid, ex.get("to"))
        pts.append((int(ix), int(iy)))
    pts.extend([(int(x), int(y)) for x, y in room["pts"]["saves"]])
    pts.extend([(int(x), int(y)) for x, y in ov.get("floor", [])])
    return pts


def link_lane(main, ex, W, H, rid=None):
    """Open a lane from the exit boundary inward until it reaches the floor."""
    ix, iy = exit_interior(ex["rect"], W, H, rid, ex.get("to"))
    ix, iy = int(ix), int(iy)
    x, y, w, h = ex["rect"]
    cx, cy = int(x + w * 0.5), int(y + h * 0.5)
    if x > 8 and x + w < W - 8 and y > 8 and y + h < H - 8:
        return  # a door inside the room: reached by the anchor lane
    base = main.copy()
    if x <= 8:  # left
        stop = W
        for px in range(0, W):
            if base[max(0, cy - 2):cy + 3, max(0, px - 2):px + 3].any():
                stop = px
                break
        main[max(0, y - 4):min(H, y + h + 4), 0:min(W, stop + 4)] = True
    elif x + w >= W - 8:  # right
        stop = 0
        for px in range(W - 1, -1, -1):
            if base[max(0, cy - 2):cy + 3, max(0, px - 2):min(W, px + 3)].any():
                stop = px
                break
        main[max(0, y - 4):min(H, y + h + 4), max(0, stop - 3):W] = True
    elif y <= 8:  # up
        stop = H
        for py in range(0, H):
            if base[max(0, py - 2):py + 3, max(0, cx - 2):cx + 3].any():
                stop = py
                break
        main[0:min(H, stop + 4), max(0, x - 4):min(W, x + w + 4)] = True
    else:  # down
        stop = 0
        for py in range(H - 1, -1, -1):
            if base[max(0, py - 2):min(H, py + 3), max(0, cx - 2):cx + 3].any():
                stop = py
                break
        main[max(0, stop - 3):H, max(0, x - 4):min(W, x + w + 4)] = True
    main[iy, ix] = True


def repair(main, W, H, spawn, anchors, half=16):
    """Carve the shortest lane from each anchor that the player box cannot reach.

    The box is padded to the 4 px cell grid (x-12..x+12, y-12..y+4) so that a
    rectangle merged from blocked cells can never overlap the anchor box."""
    def cellbox(x, y):
        # full 4 px cells touched by the player box [x-9, x+9) x [y-12, y)
        x0 = ((x - 9) // 4) * 4
        x1 = ((x + 9 + 3) // 4) * 4
        y0 = ((y - 12) // 4) * 4
        y1 = ((y + 3) // 4) * 4
        return max(0, x0), max(0, y0), min(W, x1), min(H, y1)

    def boxfree(x, y):
        if x < 9 or x >= W - 9 or y < 12 or y >= H:
            return False
        x0, y0, x1, y1 = cellbox(x, y)
        return main[y0:y1, x0:x1].all()

    def reach():
        seen = np.zeros((H, W), dtype=bool)
        q = deque()
        sx, sy = int(spawn[0]), int(spawn[1])
        for oy in range(-10, 11, 2):
            for ox in range(-10, 11, 2):
                x, y = sx + ox, sy + oy
                if boxfree(x, y) and not seen[y, x]:
                    seen[y, x] = True
                    q.append((x, y))
        while q:
            x, y = q.popleft()
            for dx, dy in ((3, 0), (-3, 0), (0, 3), (0, -3)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < W and 0 <= ny < H and not seen[ny, nx] and boxfree(nx, ny):
                    seen[ny, nx] = True
                    q.append((nx, ny))
        return seen

    seen = reach()
    for (ax, ay) in anchors:
        ax, ay = int(ax), int(ay)
        for _try in range(6):
            near = seen[max(0, ay - 12):ay + 13, max(0, ax - 12):ax + 13].any()
            if boxfree(ax, ay) and near:
                break
            prev = {}
            q = deque([(ax, ay)])
            prev[(ax, ay)] = None
            hit = None
            while q:
                x, y = q.popleft()
                if 0 <= x < W and 0 <= y < H and seen[y, x]:
                    hit = (x, y)
                    break
                for dx, dy in ((3, 0), (-3, 0), (0, 3), (0, -3)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < W and 0 <= ny < H and (nx, ny) not in prev:
                        prev[(nx, ny)] = (x, y)
                        q.append((nx, ny))
            if hit is None:
                break
            cell = hit
            pts = []
            while cell is not None:
                pts.append(cell)
                cell = prev[cell]
            for (cx, cy) in pts:
                main[max(0, cy - half):cy + half + 1, max(0, cx - half):cx + half + 1] = True
            bx0, by0, bx1, by1 = cellbox(ax, ay)
            main[by0:by1, bx0:bx1] = True
            seen = reach()


def build_mask(rid, room, img, ov):
    W, H = img.size
    a = np.asarray(img).astype(np.int16)
    tol = int(ov.get("tol", 34))
    close_r = int(ov.get("close", 2))
    spawn = room["spawn"]
    exits = room["exits"]

    if ov.get("manual"):
        # Hand-analysed floor (rectangles) for rooms whose art cannot be split by
        # colour: walls and floor share the same brick/pattern.
        main = np.zeros((H, W), dtype=bool)
        for r in ov.get("manual"):
            set_rect(main, r, True)
        for r in ov.get("block", []):
            set_rect(main, r, False)
        for ex in exits:
            link_lane(main, ex, W, H, rid)
        anchors = [(spawn[0], spawn[1])] + [exit_interior(ex["rect"], W, H, rid, ex.get("to")) for ex in exits]
        anchors += [(x, y) for (x, y) in room["pts"]["saves"] + room["pts"]["items"] + room["plates"]
                    if 2 <= x < W - 2 and 2 <= y < H - 2]
        anchors += [(int(x), int(y)) for (x, y) in room.get("arrivals", [])]
        set_rect(main, (spawn[0] - 14, spawn[1] - 16, 28, 22))
        repair(main, W, H, spawn, anchors)
        return main

    # --- void: near-black untouched pixels are outside the room
    void = a.max(axis=2) < 24

    # --- floor colour model from the spawn, the SAVE points and floor samples
    samples = []
    for (x, y) in floor_samples(W, H, spawn, room, ov, rid):
        x, y = int(x), int(y)
        patch = a[max(0, y - 7):min(H, y + 8), max(0, x - 7):min(W, x + 8)].reshape(-1, 3)
        if patch.size:
            samples.append(patch)
    fp = np.concatenate(samples, 0)
    keep = fp.max(axis=1) >= 28
    fp = fp[keep] if keep.any() else fp
    q = fp // 10
    cnt = Counter(map(tuple, q))
    refs = []
    for k, v in cnt.most_common(10):
        if v >= max(4, len(fp) // 120):
            refs.append((np.array(k) * 10 + 5).astype(np.int16))
    if not refs:
        refs = [np.median(fp, axis=0).astype(np.int16)]
    d = np.full((H, W), 10 ** 6, dtype=np.int32)
    for r in refs:
        dd = ((a - r) ** 2).sum(axis=2)
        d = np.minimum(d, dd)
    walk = (d <= tol * tol) & ~void

    # --- forced walkable zones: exit lanes, exit interiors, spawn, anchors, overrides
    forced = np.zeros((H, W), dtype=bool)
    anchor_patches = np.zeros((H, W), dtype=bool)
    set_rect(anchor_patches, (spawn[0] - 14, spawn[1] - 16, 28, 22))
    for (x, y) in room["pts"]["saves"] + room["pts"]["items"] + room["plates"]:
        if 2 <= x < W - 2 and 2 <= y < H - 2:
            set_rect(anchor_patches, (x - 4, y - 4, 8, 8))
    exit_anchor(anchor_patches, room, W, H, rid)
    for r in ov.get("walk", []):
        set_rect(forced, r, True)

    # --- cleanup of the colour mask
    if close_r > 0:
        st = ndimage.generate_binary_structure(2, 2)
        walk = ndimage.binary_closing(walk, structure=st, iterations=close_r)
    lab, n = ndimage.label(~walk)
    if n > 0:
        sizes = ndimage.sum(np.ones_like(lab), lab, range(1, n + 1))
        for i, sz in enumerate(sizes, 1):
            if sz < 120:
                walk[lab == i] = True
    lab, n = ndimage.label(walk)
    if n > 0:
        sizes = ndimage.sum(np.ones_like(lab), lab, range(1, n + 1))
        for i, sz in enumerate(sizes, 1):
            if sz < 90:
                walk[lab == i] = False

    # --- main floor: the largest colour component, plus the forced zones
    lab, n = ndimage.label(walk)
    if n == 0:
        main = forced.copy()
    else:
        sizes = ndimage.sum(np.ones_like(lab), lab, range(1, n + 1))
        main = (lab == (int(np.argmax(sizes)) + 1)) | forced
    for ex in exits:
        link_lane(main, ex, W, H)

    main |= anchor_patches

    # --- forced blocked rects
    for r in ov.get("block", []):
        set_rect(main, r, False)
    anchors = [(spawn[0], spawn[1])] + [exit_interior(ex["rect"], W, H, rid, ex.get("to")) for ex in exits]
    anchors += [(x, y) for (x, y) in room["pts"]["saves"] + room["pts"]["items"] + room["plates"]
                if 2 <= x < W - 2 and 2 <= y < H - 2]
    anchors += [(int(x), int(y)) for (x, y) in room.get("arrivals", [])]
    repair(main, W, H, spawn, anchors)
    return main


def mask_to_rects(walk, cell=CELL):
    """Blocked cells (4px) merged into greedy rectangles."""
    H, W = walk.shape
    cols, rows = (W + cell - 1) // cell, (H + cell - 1) // cell
    blocked = np.zeros((rows, cols), dtype=bool)
    frac = np.zeros((rows, cols), dtype=np.float32)
    for r in range(rows):
        for c in range(cols):
            blk = walk[r * cell:(r + 1) * cell, c * cell:(c + 1) * cell]
            f = 1.0 - blk.mean() if blk.size else 0.0
            frac[r, c] = f
            blocked[r, c] = f >= 0.34
    used = np.zeros_like(blocked)
    rects = []
    for r in range(rows):
        for c in range(cols):
            if not blocked[r, c] or used[r, c]:
                continue
            c1 = c
            while c1 < cols and blocked[r, c1] and not used[r, c1]:
                c1 += 1
            r1 = r + 1
            while r1 < rows and blocked[r1, c:c1].all() and not used[r1, c:c1].any():
                r1 += 1
            used[r:r1, c:c1] = True
            rects.append((c * cell, r * cell, (c1 - c) * cell, (r1 - r) * cell))
    return rects


def blocked_at(rects, x, y, half=(9, 12)):
    """True if the player's box (x-9..x+9, y-12..y) hits a collision rect."""
    x0, y0, x1, y1 = x - half[0], y - half[1], x + half[0], y
    for (rx, ry, rw, rh) in rects:
        if rx < x1 and rx + rw > x0 and ry < y1 and ry + rh > y0:
            return True
    return False


def reachable(rects, W, H, start, goals, step=4):
    """BFS of the player box centre on a 4px grid, keeping 1-cell clearance."""
    def free(x, y):
        if x < 2 or y < 2 or x > W - 2 or y > H - 2:
            return False
        return not blocked_at(rects, x, y)

    sx, sy = int(start[0]), int(start[1])
    if not free(sx, sy):
        return {g: False for g in goals}, False
    seen = set()
    q = deque()
    for oy in range(-12, 13, 3):
        for ox in range(-12, 13, 3):
            if free(sx + ox, sy + oy):
                k = ((sx + ox) // step, (sy + oy) // step)
                if k not in seen:
                    seen.add(k)
                    q.append((sx + ox, sy + oy))
    found = {g: False for g in goals}
    while q:
        x, y = q.popleft()
        for g, (gx, gy) in goals.items():
            if not found[g] and abs(x - gx) <= 10 and abs(y - gy) <= 10:
                found[g] = True
        for dx, dy in ((step, 0), (-step, 0), (0, step), (0, -step)):
            nx, ny = x + dx, y + dy
            k = (nx // step, ny // step)
            if k in seen or not free(nx, ny) or not free((x + nx) // 2, (y + ny) // 2):
                continue
            seen.add(k)
            q.append((nx, ny))
    return found, True


# ---------------------------------------------------------------- main
def raw_logical(rid):
    """Authentic capture, painted characters/stars cleaned, logical room pixels."""
    job = pb.ROOMS.get(rid) or pb.WORLD.get(rid)
    im = Image.open(os.path.join(pb.RAW, job[0])).convert("RGB")
    crop = job[3]
    if crop is not None:
        cx, cy, cw, ch = crop
        im = im.crop((cx, cy, cx + cw, cy + ch))
    im, _stars = clean_image(rid, job[0], im)
    w, h = im.size
    if w < 480:
        k = max(1, 640 // w)
        im = im.resize((w * k, h * k), Image.NEAREST)
    return im


def analyze_room(rid, block, ov, arrivals=None):
    img = Image.open(os.path.join(BG, rid + ".png")).convert("RGB")
    W, H = img.size[0] // 2, img.size[1] // 2
    img = img.resize((W, H), Image.NEAREST)
    room = parse_room(rid, block)
    room["size"] = (W, H)
    room["arrivals"] = list(arrivals or [])
    walk = build_mask(rid, room, img, ov)
    rects = mask_to_rects(walk)
    return room, img, walk, rects


def fmt_rects(rects):
    return ", ".join("Rect2(%d, %d, %d, %d)" % r for r in rects)


def main():
    order, route, blocks = read_rooms()
    mode_sheets = None
    do_write = False
    do_check = "--check" in sys.argv
    if "--sheets" in sys.argv:
        mode_sheets = sys.argv[sys.argv.index("--sheets") + 1]
        os.makedirs(mode_sheets, exist_ok=True)
    if "--write" in sys.argv:
        do_write = True

    out = {}
    probe_data = {}
    problems = []
    parsed = {rid: parse_room(rid, blocks[rid]) for rid in order}
    arrivals = {rid: [] for rid in order}
    for rid in order:
        for ex in parsed[rid]["exits"]:
            tgt = str(ex["to"])
            if tgt in arrivals:
                arrivals[tgt].append((int(ex["spawn"][0]), int(ex["spawn"][1])))
    for rid in order:
        ov = OVERRIDES.get(rid, {})
        room, img, walk, rects = analyze_room(rid, blocks[rid], ov, arrivals.get(rid, []))
        W, H = room["size"]
        out[rid] = rects
        # --- verification: grid sweep samples
        floor_probes = []
        wall_probes = []
        step = 16
        for y in range(10, H - 4, step):
            for x in range(8, W - 4, step):
                if blocked_at(rects, x, y):
                    if len(wall_probes) < 400:
                        wall_probes.append((x, y))
                else:
                    if len(floor_probes) < 400:
                        floor_probes.append((x, y))
        # reachability of every exit from the spawn
        goals = {}
        for ex in room["exits"]:
            ix, iy = exit_interior(ex["rect"], W, H, rid, ex.get("to"))
            goals[ex["to"]] = (int(ix), int(iy))
        gates = {}
        for ex in room["exits"]:
            if ex["to"] not in goals:
                ix, iy = exit_interior(ex["rect"], W, H, rid, ex.get("to"))
                goals[ex["to"]] = (int(ix), int(iy))
        found, ok_start = reachable(rects, W, H, room["spawn"], goals)
        bad_exits = [k for k, v in found.items() if not v]
        # anchors (saves etc.) free?
        bad_pts = []
        if blocked_at(rects, room["spawn"][0], room["spawn"][1]):
            bad_pts.append(tuple(room["spawn"]))
        for ex in room["exits"]:
            ix, iy = exit_interior(ex["rect"], W, H, rid, ex.get("to"))
            if blocked_at(rects, ix, iy):
                bad_pts.append((int(ix), int(iy)))
        for x, y in room["pts"]["saves"] + room["pts"]["items"] + room["plates"]:
            if 2 <= x < W - 2 and 2 <= y < H - 2 and blocked_at(rects, x, y):
                bad_pts.append((x, y))
        for (x, y) in room.get("arrivals", []):
            if blocked_at(rects, x, y):
                bad_pts.append((int(x), int(y)))
        if bad_exits or bad_pts or not ok_start:
            problems.append((rid, ok_start, bad_exits, bad_pts))
        probe_data[rid] = {"size": [W, H], "floor": floor_probes, "wall": wall_probes}

        if mode_sheets:
            ov_img = np.asarray(img).copy()
            ov_img[~walk] = (ov_img[~walk] * 0.35 + np.array([190, 20, 20]) * 0.65).astype(np.uint8)
            ov_img[walk] = (ov_img[walk] * 0.65 + np.array([0, 150, 0]) * 0.35).astype(np.uint8)
            o = Image.fromarray(ov_img)
            dr = ImageDraw.Draw(o)
            for ex in room["exits"]:
                x, y, w, h = ex["rect"]
                dr.rectangle((x, y, x + w - 1, y + h - 1), outline=(0, 255, 255))
            for x, y in [(room["spawn"])] + room["pts"]["saves"] + room["pts"]["items"]:
                dr.ellipse((x - 3, y - 3, x + 3, y + 3), fill=(255, 255, 0))
            o.thumbnail((520, 640))
            o.save(os.path.join(mode_sheets, rid + ".jpg"), quality=78)

        print("%-28s %4dx%-4d n=%-4d cov=%.2f exits=%d bad=%s" % (
            rid, W, H, len(rects), 1.0 - walk.mean(), len(room["exits"]), bad_exits or "-"))

    print("\nproblems: %d" % len(problems))
    for p in problems:
        print("  ", p)

    if do_write:
        lines = ["class_name Collisions",
                 "extends RefCounted",
                 "## Pass P3: per-room collisions analysed from the room art by",
                 "## tools/build_collisions_p3.py. Rectangles are blocked cells (4 px grid,",
                 "## merged); the player box is 18x12 at the feet. Every room keeps its",
                 "## floor walkable and its walls, trees, water, furniture, pits, pillars",
                 "## and buildings solid.",
                 "",
                 "const ROOMS := {"]
        for rid in order:
            lines.append('\t"%s": [%s],' % (rid, fmt_rects(out[rid])))
        lines.append("}")
        lines.append("")
        lines.append("# Grid sweep probes: floor points must be free, wall points blocked.")
        lines.append("const PROBES := {")
        for rid in order:
            p = probe_data[rid]
            fl = ", ".join("Vector2(%d, %d)" % q for q in p["floor"][::7])
            wl = ", ".join("Vector2(%d, %d)" % q for q in p["wall"][::7])
            lines.append('\t"%s": {"floor": [%s], "wall": [%s]},' % (rid, fl, wl))
        lines.append("}")
        lines.append("")
        lines.append("const EXIT_LANES := {")
        for rid in order:
            room = parse_room(rid, blocks[rid])
            W, H = [int(v) for v in probe_data[rid]["size"]]
            lanes = [exit_interior(ex["rect"], W, H, rid, ex.get("to")) for ex in room["exits"]]
            lines.append('\t"%s": [%s],' % (rid, ", ".join("Vector2(%d, %d)" % (int(x), int(y)) for x, y in lanes)))
        lines.append("}")
        lines.append("")
        lines.append("const SPAWN_POINTS := {")
        for rid in order:
            sp = parse_room(rid, blocks[rid])["spawn"]
            lines.append('\t"%s": Vector2(%d, %d),' % (rid, sp[0], sp[1]))
        lines.append("}")
        lines.append("")
        lines.append("static func blocks(rid: String) -> Array:")
        lines.append('\treturn ROOMS.get(rid, [])')
        lines.append("")
        with open(os.path.join(DATA, "collisions.gd"), "w") as f:
            f.write("\n".join(lines))
        print("wrote data/collisions.gd")

    if do_check and problems:
        sys.exit(1)


if __name__ == "__main__":
    main()
