#!/usr/bin/env python3
"""Generate data/world_rooms.gd: the full Undertale route (pass 4).

Every room uses an authentic Undertale capture (assets/backgrounds/raw/<raw>.png,
processed into assets/backgrounds/<id>.png by tools/process_backgrounds.py).
The rooms are a single walkable chain: each room's right exit leads to the next
room of ROOM_ORDER and its left exit leads back to the previous one. The 7 rooms
of passes 1-3 are hand-written in data/rooms.gd and kept untouched; WORLD_ORDER
lists the new rooms between them.
"""
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "data", "world_rooms.gd")

PAL = {
    "ruins": '{"bg": "1b1322", "floor": "453461", "floor2": "3c2c56", "wall": "2b2140", "accent": "c4a8e8", "detail": "ffe066"}',
    "snow": '{"bg": "0a101c", "floor": "c3cedd", "floor2": "b3c0d2", "wall": "1a2436", "accent": "8fa3bf", "detail": "ffffff"}',
    "water": '{"bg": "041017", "floor": "0d2b33", "floor2": "0a2229", "wall": "031015", "accent": "3fd6d6", "detail": "6ef2ff"}',
    "hot": '{"bg": "180906", "floor": "3a1a10", "floor2": "31150d", "wall": "120604", "accent": "ff7f27", "detail": "ffd166"}',
    "core": '{"bg": "02040a", "floor": "1d3f8a", "floor2": "16336f", "wall": "05070f", "accent": "4fc3ff", "detail": "bfe9ff"}',
    "gold": '{"bg": "0a0803", "floor": "c9a227", "floor2": "b08a1e", "wall": "1a1408", "accent": "ffe066", "detail": "ffffff"}',
}

# Full ordered route (existing 7 rooms are marked with a leading '@').
ORDER = [
    "@ruins_entry",
    "ruins_entrance", "ruins_leaf_pile", "ruins_middle_road", "ruins_candy",
    "ruins_rock_1", "ruins_rock_2", "ruins_switch", "ruins_mousehole", "ruins_toriel_home",
    "@snowdin",
    "snowdin_forest_doghouse", "snowdin_sculptures", "snowdin_sentry", "snowdin_xoxo_1", "snowdin_xoxo_2",
    "snowdin_xoxo_3", "snowdin_wordsearch", "snowdin_snow_puzzle", "snowdin_spaghetti", "snowdin_ruins_door",
    "snowdin_forest", "snowdin_ice_field", "snowdin_north_river", "snowdin_library_ext", "snowdin_library_int",
    "waterfall_rain_room", "waterfall_box_puzzle", "waterfall_echo_path", "waterfall_echo_save", "waterfall_bridge",
    "waterfall_bridge_seed", "waterfall_telescope", "waterfall_quiet_area", "waterfall_box_1", "waterfall_box_2",
    "waterfall_undyne", "waterfall_hallway", "waterfall_shyren", "waterfall_raft", "waterfall_music_box",
    "waterfall_checkpoint", "waterfall_gerson",
    "@waterfall",
    "@hotland",
    "hotland_spider", "hotland_bad_opinion", "hotland_magma", "hotland_shoot1_left", "hotland_shoot1_right",
    "hotland_shoot2_north", "hotland_shoot2_south", "hotland_core_view",
    "@core",
    "core_lobby", "core_entrance", "core_sages_path", "core_branch",
    "newhome_gate", "newhome_elevator", "newhome_living", "newhome_the_end", "newhome_throne_entrance",
    "@throne",
    "corridor_box",
    "@corridor",
]

# id -> (title, palette key, chapter, particle style, spawn when arriving from the previous room)
ROOMS = {
    "ruins_entrance": ("Ruins — The Door", "ruins", 1, "", (70, 330)),
    "ruins_leaf_pile": ("Ruins — The Leaf Pile", "ruins", 1, "", (70, 330)),
    "ruins_middle_road": ("Ruins — The Long Road", "ruins", 1, "", (70, 330)),
    "ruins_candy": ("Ruins — The Candy Bowl", "ruins", 1, "", (70, 330)),
    "ruins_rock_1": ("Ruins — Rock Puzzle I", "ruins", 1, "", (70, 330)),
    "ruins_rock_2": ("Ruins — Rock Puzzle II", "ruins", 1, "", (70, 330)),
    "ruins_switch": ("Ruins — The Switch Room", "ruins", 1, "", (70, 330)),
    "ruins_mousehole": ("Ruins — The Mouse Hole", "ruins", 1, "", (70, 330)),
    "ruins_toriel_home": ("Ruins — Toriel's House", "ruins", 1, "", (70, 330)),
    "snowdin_forest_doghouse": ("Snowdin — The Dog House", "snow", 2, "", (70, 330)),
    "snowdin_sculptures": ("Snowdin — The Sculptures", "snow", 2, "", (70, 330)),
    "snowdin_sentry": ("Snowdin — Papyrus' Sentry Station", "snow", 2, "", (70, 330)),
    "snowdin_xoxo_1": ("Snowdin — The XOXO Puzzle I", "snow", 2, "", (70, 330)),
    "snowdin_xoxo_2": ("Snowdin — The XOXO Puzzle II", "snow", 2, "", (70, 330)),
    "snowdin_xoxo_3": ("Snowdin — The XOXO Puzzle III", "snow", 2, "", (70, 330)),
    "snowdin_wordsearch": ("Snowdin — The Word Search", "snow", 2, "", (70, 330)),
    "snowdin_snow_puzzle": ("Snowdin — The Snow Puzzle", "snow", 2, "", (70, 330)),
    "snowdin_spaghetti": ("Snowdin — The Spaghetti", "snow", 2, "", (70, 330)),
    "snowdin_ruins_door": ("Snowdin — The Ruins Door", "snow", 2, "", (70, 330)),
    "snowdin_forest": ("Snowdin — The Forest", "snow", 2, "", (70, 330)),
    "snowdin_ice_field": ("Snowdin — The Ice Field", "snow", 2, "", (70, 330)),
    "snowdin_north_river": ("Snowdin — The North River", "snow", 2, "", (70, 330)),
    "snowdin_library_ext": ("Snowdin — The Library, Outside", "snow", 2, "", (70, 330)),
    "snowdin_library_int": ("Snowdin — The Library, Inside", "snow", 2, "", (70, 330)),
    "waterfall_rain_room": ("Waterfall — The Rain Room", "water", 3, "", (70, 330)),
    "waterfall_box_puzzle": ("Waterfall — The Box Puzzle", "water", 3, "", (70, 330)),
    "waterfall_echo_path": ("Waterfall — The Echo Flower Path", "water", 3, "", (70, 330)),
    "waterfall_echo_save": ("Waterfall — The Echo Flower Save", "water", 3, "", (70, 330)),
    "waterfall_bridge": ("Waterfall — The Bridge", "water", 3, "", (70, 330)),
    "waterfall_bridge_seed": ("Waterfall — The Bridge Seed Room", "water", 3, "", (70, 330)),
    "waterfall_telescope": ("Waterfall — The Telescope", "water", 3, "", (70, 330)),
    "waterfall_quiet_area": ("Waterfall — The Quiet Area", "water", 3, "", (70, 330)),
    "waterfall_box_1": ("Waterfall — The First Box", "water", 3, "", (70, 330)),
    "waterfall_box_2": ("Waterfall — The Second Box", "water", 3, "", (70, 330)),
    "waterfall_undyne": ("Waterfall — The Arena", "water", 3, "", (70, 330)),
    "waterfall_hallway": ("Waterfall — The Hallway", "water", 3, "", (70, 330)),
    "waterfall_shyren": ("Waterfall — Shyren's Room", "water", 3, "", (70, 330)),
    "waterfall_raft": ("Waterfall — The Raft Room", "water", 3, "", (70, 330)),
    "waterfall_music_box": ("Waterfall — The Music Box", "water", 3, "", (70, 330)),
    "waterfall_checkpoint": ("Waterfall — The Checkpoint", "water", 3, "", (70, 330)),
    "waterfall_gerson": ("Waterfall — Gerson's Shop", "water", 3, "", (70, 330)),
    "hotland_spider": ("Hotland — The Spider Entrance", "hot", 4, "", (70, 330)),
    "hotland_bad_opinion": ("Hotland — The Bad Opinion Zone", "hot", 4, "", (70, 330)),
    "hotland_magma": ("Hotland — The Magma Chamber", "hot", 4, "", (70, 330)),
    "hotland_shoot1_left": ("Hotland — The Shooting Puzzle I (Left)", "hot", 4, "", (70, 330)),
    "hotland_shoot1_right": ("Hotland — The Shooting Puzzle I (Right)", "hot", 4, "", (70, 330)),
    "hotland_shoot2_north": ("Hotland — The Shooting Puzzle II (North)", "hot", 4, "", (70, 330)),
    "hotland_shoot2_south": ("Hotland — The Shooting Puzzle II (South)", "hot", 4, "", (70, 330)),
    "hotland_core_view": ("Hotland — The CORE View", "hot", 4, "", (70, 330)),
    "core_lobby": ("The CORE — The Lobby", "core", 4, "core", (70, 330)),
    "core_entrance": ("The CORE — The Entrance", "core", 4, "core", (70, 330)),
    "core_sages_path": ("The CORE — The Sage's Path", "core", 4, "core", (70, 330)),
    "core_branch": ("The CORE — The Branch", "core", 4, "core", (70, 330)),
    "newhome_gate": ("New Home — The Gate", "gold", 5, "gold", (70, 330)),
    "newhome_elevator": ("New Home — The Castle Elevator", "gold", 5, "gold", (70, 330)),
    "newhome_living": ("New Home — The Living Room", "gold", 5, "gold", (70, 330)),
    "newhome_the_end": ("New Home — The End", "gold", 5, "gold", (70, 330)),
    "newhome_throne_entrance": ("New Home — The Throne Entrance", "gold", 5, "gold", (70, 330)),
    "corridor_box": ("The Last Corridor — The Dimensional Box", "gold", 5, "gold", (70, 330)),
}

SAVES = {
    "ruins_entrance": ("save_ruins_entrance", (470, 380)),
    "ruins_rock_2": ("save_ruins_rock2", (500, 380)),
    "snowdin_forest": ("save_snowdin_forest", (430, 390)),
    "snowdin_north_river": ("save_snowdin_river", (480, 380)),
    "waterfall_echo_save": ("save_waterfall_echo", (390, 380)),
    "waterfall_music_box": ("save_waterfall_musicbox", (430, 390)),
    "hotland_core_view": ("save_hotland_core_view", (430, 380)),
    "core_lobby": ("save_core_lobby", (320, 400)),
    "newhome_the_end": ("save_newhome_end", (400, 380)),
    "corridor_box": ("save_corridor_box", (450, 380)),
}


def gp(s):
    return 'Vector2(%s, %s)' % (s[0], s[1])


def lines(items):
    out = []
    for text, eff in items:
        out.append('{"text": %s, "effect": "%s"}' % (gdl(text), eff))
    return "[" + ", ".join(out) + "]"


def gdl(s):
    return '"' + s.replace('\\', '\\\\').replace('"', '\\"') + '"'


NPCS = {
    "ruins_entrance": [{
        "id": "flowey_first", "name": "Flowey", "pos": (420, 355), "texture": "res://assets/overworld/chars/flowey.png", "size": [50, 50],
        "speaker": "FLOWEY", "portrait": "flowey_neutral", "stability": 4.0,
        "lines": [
            ("Howdy! I'm FLOWEY. FLOWEY the FLOWER. You're new to the Underground, aren't you?", "none"),
            ("Usually I'd teach you how things work around here. But today... the Ruins are empty. Somebody already cleaned house.", "glitch"),
            ("Frisk took the souls, took the dust, took everything. His SAVE file is still sitting on top of the world. Weird, huh?", "glitch"),
            ("Friendship rule, just this once: don't touch his save. Or do. I'm a flower, not a cop.", "none"),
        ],
    }],
    "ruins_toriel_home": [{
        "id": "toriel_home", "name": "Toriel", "pos": (520, 250), "texture": "res://assets/overworld/chars/toriel.png", "size": [64, 116],
        "speaker": "TORIEL", "portrait": "toriel_neutral", "stability": 5.0,
        "lines": [
            ("Oh! A visitor. Come in, come in. The house is empty only because I could not bear to leave it alone.", "none"),
            ("There is still a pie in the oven, if you are hungry enough to go looking for it. Be careful of the stairs.", "none"),
            ("The Ruins belong to nobody now. Still, someone has to keep the fires lit. Go on, my child. The snow is past the door.", "none"),
        ],
    }],
    "snowdin_sculptures": [{
        "id": "sans_forest", "name": "Sans", "pos": (440, 355), "texture": "res://assets/overworld/chars/sans.png", "size": [50, 64],
        "speaker": "SANS", "portrait": "sans_neutral", "stability": 5.0,
        "lines": [
            ("heh. you found the statues. papyrus and me made them when the snow was still fun.", "none"),
            ("now the forest's quiet. no puzzles, no puzzles that work anyway. nobody to laugh at my brother's.", "none"),
            ("rumor says the kid's save sits right under the throne. if you make it that far, don't give him the satisfaction of watching you give up.", "none"),
        ],
    }],
    "snowdin_sentry": [{
        "id": "papyrus_sentry", "name": "Papyrus", "pos": (450, 355), "texture": "res://assets/overworld/chars/papyrus.png", "size": [54, 88],
        "speaker": "PAPYRUS", "portrait": "papyrus_neutral", "stability": 6.0,
        "lines": [
            ("NYEH? A HUMAN! AT MY SENTRY STATION! THIS IS THE BEST DAY OF MY LIFE... AGAIN!", "none"),
            ("WAIT. YOU ARE NOT THE KNIFE HUMAN. YOU DO NOT SMELL LIKE DETERMINATION AND BAD DECISIONS.", "none"),
            ("SANS SAYS THE HUMAN WHO CAME BEFORE WAS... UNFRIENDLY. I HOPE HE FINDS HIS WAY BACK TO THE LIGHT! AFTER THE BOSS FIGHT, OBVIOUSLY.", "none"),
        ],
    }],
    "waterfall_telescope": [{
        "id": "sans_telescope", "name": "Sans", "pos": (430, 340), "texture": "res://assets/overworld/chars/sans.png", "size": [50, 64],
        "speaker": "SANS", "portrait": "sans_blink", "stability": 5.0,
        "lines": [
            ("you ever look through one of these? the stars don't move. the waterfall does.", "none"),
            ("i used to come here to think. now i come here so i don't have to think about the town.", "none"),
            ("undyne's arena is past the bridge. it's empty. she's... yeah. keep walking, kid.", "none"),
        ],
    }],
    "corridor_box": [{
        "id": "sans_box", "name": "Sans", "pos": (400, 360), "texture": "res://assets/overworld/chars/sans.png", "size": [50, 64],
        "speaker": "SANS", "portrait": "sans_neutral", "stability": 6.0,
        "lines": [
            ("last hallway. i'd tell you to take a shortcut, but i think you want the long way.", "none"),
            ("there's a hot dog in that box. it's been in there a while. it's fine. probably.", "none"),
            ("he's waiting ahead. he doesn't have the courage to finish you, just the determination to keep trying. don't let him write over you.", "none"),
        ],
    }],
}

ITEMS = {
    "ruins_candy": [{
        "id": "candy_pickup", "name": "Monster Candy", "pos": (335, 350), "texture": "",
        "lines": [
            ("A pedestal with a bowl of candy. A sign says: \"Take one.\"", "none"),
            ("Someone took all of them already, except one. It is wrapped in faded paper.", "none"),
            ("You take the Monster Candy.", "none"),
        ],
    }],
}

ECHOES = {
    "waterfall_echo_path": [{
        "id": "echo_path", "pos": (380, 330), "kind": "flower",
        "lines": [
            ("[ECHO] ...did you hear something?", "glitch"),
            ("[ECHO] The echo flowers repeat every word the humans ever said here.", "none"),
            ("[ECHO] The last thing they heard from Frisk: \"It's just a game. I can reset you.\"", "glitch"),
            ("Hint found: Frisk's LOAD grab can be torn away by mashing Z / ENTER.", "none"),
        ],
        "hint": "Frisk's LOAD grab: mash Z / ENTER.",
        "ghost": {"pos": (340, 322), "slash": False},
    }],
}

# Explicit arrival points for transitions touching the 7 hand-written rooms.
SPAWN_OVERRIDE = {
    ("ruins_entrance", "ruins_entry"): (320, 432),
    ("snowdin_forest_doghouse", "snowdin"): (320, 300),
    ("waterfall_rain_room", "waterfall"): (320, 250),
    ("newhome_throne_entrance", "throne"): (320, 150),
    ("corridor_box", "corridor"): (244, 352),
    ("ruins_entry", "ruins_entrance"): (70, 330),
    ("throne", "corridor_box"): (70, 330),
    ("waterfall_gerson", "waterfall"): (80, 300),
    ("hotland_spider", "hotland"): (320, 170),
    ("hotland_core_view", "core"): (322, 440),
    ("core_lobby", "core"): (322, 440),
    ("ruins_toriel_home", "snowdin"): (320, 300),
}

FLOOR = (24, 132, 592, 336)
BLOCKERS = [
    "Rect2(0, 0, 640, 132)", "Rect2(0, 0, 24, 480)", "Rect2(616, 0, 24, 480)", "Rect2(0, 468, 640, 12)",
]
LBL = {
    "ruins": ("← RUINS", "→ RUINS"), "snow": ("← SNOWDIN", "→ SNOWDIN"), "water": ("← WATERFALL", "→ WATERFALL"),
    "hot": ("← HOTLAND", "→ HOTLAND"), "core": ("← CORE", "→ CORE"), "gold": ("← NEW HOME", "→ NEW HOME"),
}


def build():
    out = ['class_name WorldRooms', 'extends RefCounted',
           '## Pass 4: the full Undertale route, generated by tools/build_world_rooms.py.',
           '## Every room points at its authentic capture in assets/backgrounds/raw/.', '',
           'const ORDER := [']
    for rid in ORDER:
        out.append('\t"%s",' % rid.lstrip("@"))
    out.append(']')
    out.append('')
    out.append('const ROOMS := {')
    ids = [r.lstrip("@") for r in ORDER]
    for i, rid in enumerate(ids):
        if rid not in ROOMS:
            continue  # hand-written room in data/rooms.gd
        title, pal, ch, pstyle, _sp = ROOMS[rid]
        prev_id = order_prev(ids, i, rid)
        next_id = order_next(ids, i, rid)
        out.append('\t"%s": {' % rid)
        out.append('\t\t"id": "%s", "chapter": %d, "name": %s,' % (rid, ch, gdl(title)))
        out.append('\t\t"bg": "res://assets/backgrounds/%s.png",' % rid)
        out.append('\t\t"palette": %s,' % PAL[pal])
        out.append('\t\t"floor_rect": Rect2(%d, %d, %d, %d),' % FLOOR)
        out.append('\t\t"walls": [%s],' % ", ".join(BLOCKERS))
        out.append('\t\t"blockers": [%s],' % ", ".join(BLOCKERS))
        out.append('\t\t"spawn": Vector2(70, 330),')
        out.append('\t\t"props": [],')
        if pstyle:
            out.append('\t\t"particle_style": "%s",' % pstyle)
        sv = SAVES.get(rid)
        if sv:
            out.append('\t\t"saves": [{"id": "%s", "pos": Vector2(%d, %d)}],' % (sv[0], sv[1][0], sv[1][1]))
        else:
            out.append('\t\t"saves": [],')
        ec = ECHOES.get(rid)
        if ec:
            out.append('\t\t"echoes": [')
            for e in ec:
                gh = '{"pos": (%d, %d), "slash": %s}' % (e["ghost"]["pos"][0], e["ghost"]["pos"][1], "true" if e["ghost"]["slash"] else "false")
                out.append('\t\t\t{"id": "%s", "pos": (%d, %d), "kind": "%s", "lines": %s, "hint": %s, "ghost": %s},' % (
                    e["id"], e["pos"][0], e["pos"][1], e["kind"], lines(e["lines"]), gdl(e["hint"]), gh))
            out.append('\t\t],')
        else:
            out.append('\t\t"echoes": [],')
        npcs = NPCS.get(rid, [])
        if npcs:
            out.append('\t\t"npcs": [')
            for n in npcs:
                dlg = "[" + ", ".join('{"text": %s, "effect": "%s", "speaker": %s, "portrait": %s}' % (
                    gdl(t), e, gdl(n["speaker"]), gdl(n["portrait"])) for t, e in n["lines"]) + "]"
                out.append('\t\t\t{"id": "%s", "name": "%s", "pos": (%d, %d), "texture": "%s", "size": [%d, %d], "speaker": "%s", "portrait": "%s", "stability": %.1f, "dialog": %s},' % (
                    n["id"], n["name"], n["pos"][0], n["pos"][1], n["texture"], n["size"][0], n["size"][1], n["speaker"], n["portrait"], n["stability"], dlg))
            out.append('\t\t],')
        else:
            out.append('\t\t"npcs": [],')
        its = ITEMS.get(rid, [])
        if its:
            out.append('\t\t"items": [')
            for it in its:
                out.append('\t\t\t{"id": "%s", "pos": (%d, %d), "name": %s, "texture": "", "lines": %s},' % (
                    it["id"], it["pos"][0], it["pos"][1], gdl(it["name"]), lines(it["lines"])))
            out.append('\t\t],')
        else:
            out.append('\t\t"items": [],')
        ex = []
        if prev_id != "" and prev_id != "@prev":
            sp = SPAWN_OVERRIDE.get((rid, prev_id), (570, 330))
            ex.append('{"rect": Rect2(24, 300, 28, 64), "to": "%s", "spawn": Vector2(%d, %d), "label": "%s"}' % (prev_id, sp[0], sp[1], LBL[pal][0]))
        if next_id != "" and next_id != "@next":
            sp = SPAWN_OVERRIDE.get((rid, next_id), (70, 330))
            ex.append('{"rect": Rect2(588, 300, 28, 64), "to": "%s", "spawn": Vector2(%d, %d), "label": "%s"}' % (next_id, sp[0], sp[1], LBL[pal][1]))
        out.append('\t\t"exits": [%s],' % ", ".join(ex))
        out.append('\t},')
    out.append('}')
    out.append('')
    text = "\n".join(out).replace('"pos": (', '"pos": Vector2(')
    open(OUT, "w").write(text)
    print("wrote", OUT, len(ROOMS), "world rooms,", len(ids), "rooms in route")


def order_prev(ids, i, rid):
    if i == 0:
        return ""
    p = ids[i - 1]
    return p


def order_next(ids, i, rid):
    if i == len(ids) - 1:
        return ""
    return ids[i + 1]


if __name__ == "__main__":
    build()
