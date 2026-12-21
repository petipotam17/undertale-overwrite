#!/usr/bin/env python3
"""Generate data/world_rooms.gd and docs/WORLD.md: the full Undertale route (pass 5).

Every room uses an authentic Undertale capture (assets/backgrounds/raw/<raw>.png,
processed into assets/backgrounds/<id>.png by tools/process_backgrounds.py).
The rooms are a single walkable chain: each room's right exit leads to the next
room of ROOM_ORDER and its left exit leads back to the previous one. The 7 rooms
of passes 1-3 are hand-written in data/rooms.gd and kept untouched; WORLD_ORDER
lists the new rooms between them.

Blockers: for each room the processed background is analysed on a 20x20 px grid.
Cells that are pure black (empty margin around the room in interior captures)
become blockers, merged into runs. Rooms with no black margin keep the standard
outer walls. Extra hand-placed blockers for furniture and scenery are listed in
EXTRA_BLOCKERS. Spawns and exit rectangles that fall in a black margin are moved
to the nearest walkable cell.
"""
import os
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "data", "world_rooms.gd")
DOCS = os.path.join(ROOT, "docs", "WORLD.md")
BG = os.path.join(ROOT, "assets", "backgrounds")

PAL = {
    "ruins": '{"bg": "1b1322", "floor": "453461", "floor2": "3c2c56", "wall": "2b2140", "accent": "c4a8e8", "detail": "ffe066"}',
    "snow": '{"bg": "0a101c", "floor": "c3cedd", "floor2": "b3c0d2", "wall": "1a2436", "accent": "8fa3bf", "detail": "ffffff"}',
    "water": '{"bg": "041017", "floor": "0d2b33", "floor2": "0a2229", "wall": "031015", "accent": "3fd6d6", "detail": "6ef2ff"}',
    "hot": '{"bg": "180906", "floor": "3a1a10", "floor2": "31150d", "wall": "120604", "accent": "ff7f27", "detail": "ffd166"}',
    "core": '{"bg": "02040a", "floor": "1d3f8a", "floor2": "16336f", "wall": "05070f", "accent": "4fc3ff", "detail": "bfe9ff"}',
    "gold": '{"bg": "0a0803", "floor": "c9a227", "floor2": "b08a1e", "wall": "1a1408", "accent": "ffe066", "detail": "ffffff"}',
}

# Full ordered route (existing 7 rooms are marked with a leading '@'); names follow Undertale.
ORDER = [
    "@ruins_entry",
    "ruins_entrance", "ruins_leaf_pile", "ruins_middle_road", "ruins_candy",
    "ruins_rock_1", "ruins_rock_2", "ruins_switch", "ruins_mousehole",
    "ruins_toriel_home", "ruins_toriel_hall", "ruins_toriel_kitchen", "ruins_toriel_room",
    "@snowdin",
    "snowdin_forest_doghouse", "snowdin_sculptures", "snowdin_sentry", "snowdin_xoxo_1", "snowdin_xoxo_2",
    "snowdin_xoxo_3", "snowdin_wordsearch", "snowdin_snow_puzzle", "snowdin_spaghetti", "snowdin_ruins_door",
    "snowdin_forest", "snowdin_ice_field", "snowdin_north_river", "snowdin_library_ext", "snowdin_library_int",
    "snowdin_brothers_ext", "snowdin_brothers_int", "snowdin_brothers_kitchen", "snowdin_papyrus_room",
    "snowdin_sans_room", "snowdin_workshop",
    "waterfall_rain_room", "waterfall_box_puzzle", "waterfall_echo_path", "waterfall_echo_save", "waterfall_bridge",
    "waterfall_bridge_seed", "waterfall_telescope", "waterfall_quiet_area", "waterfall_box_1", "waterfall_box_2",
    "waterfall_undyne", "waterfall_hallway", "waterfall_shyren", "waterfall_raft", "waterfall_music_box",
    "waterfall_checkpoint", "waterfall_gerson",
    "@waterfall",
    "@hotland",
    "hotland_spider", "hotland_bad_opinion", "hotland_magma", "hotland_shoot1_left", "hotland_shoot1_right",
    "hotland_shoot2_north", "hotland_shoot2_south", "hotland_lab", "hotland_core_view",
    "@core",
    "core_lobby", "core_entrance", "core_sages_path", "core_branch",
    "newhome_gate", "newhome_foyer", "newhome_hallway", "newhome_living", "newhome_asgore_room",
    "newhome_elevator", "newhome_the_end", "newhome_throne_entrance",
    "@throne",
    "corridor_box",
    "@corridor",
]

# Original Undertale names of the hand-written rooms (shown in docs/WORLD.md and banners).
EXISTING_NAMES = {
    "ruins_entry": "Ruins - Home",
    "snowdin": "Snowdin Town",
    "waterfall": "Waterfall - Crystals",
    "hotland": "Hotland",
    "core": "CORE",
    "throne": "New Home - Throne Room",
    "corridor": "Last Corridor",
}

# id -> (original room name, palette key, chapter, particle style, interior flag)
ROOMS = {
    "ruins_entrance": ("Ruins - Entrance", "ruins", 1, "", False),
    "ruins_leaf_pile": ("Ruins - Leaf Pile", "ruins", 1, "", False),
    "ruins_middle_road": ("Ruins - Middle Road", "ruins", 1, "", False),
    "ruins_candy": ("Ruins - Monster Candy Pedestal", "ruins", 1, "", False),
    "ruins_rock_1": ("Ruins - Rock Puzzle 1", "ruins", 1, "", False),
    "ruins_rock_2": ("Ruins - Rock Puzzle 2", "ruins", 1, "", False),
    "ruins_switch": ("Ruins - Switch Room", "ruins", 1, "", False),
    "ruins_mousehole": ("Ruins - Mouse Hole", "ruins", 1, "", False),
    "ruins_toriel_home": ("Ruins - Toriel's Living Room", "ruins", 1, "", True),
    "ruins_toriel_hall": ("Ruins - Toriel's Stairs", "ruins", 1, "", True),
    "ruins_toriel_kitchen": ("Ruins - Toriel's Kitchen", "ruins", 1, "", True),
    "ruins_toriel_room": ("Ruins - Toriel's Room", "ruins", 1, "", True),
    "snowdin_forest_doghouse": ("Snowdin Forest - Dog House", "snow", 2, "", False),
    "snowdin_sculptures": ("Snowdin Forest - Sculptures", "snow", 2, "", False),
    "snowdin_sentry": ("Snowdin Forest - Papyrus's Sentry Station", "snow", 2, "", False),
    "snowdin_xoxo_1": ("Snowdin Forest - XOXO Puzzle 1", "snow", 2, "", False),
    "snowdin_xoxo_2": ("Snowdin Forest - XOXO Puzzle 2", "snow", 2, "", False),
    "snowdin_xoxo_3": ("Snowdin Forest - XOXO Puzzle 3", "snow", 2, "", False),
    "snowdin_wordsearch": ("Snowdin Forest - Word Search", "snow", 2, "", False),
    "snowdin_snow_puzzle": ("Snowdin Forest - Snow Puzzle", "snow", 2, "", False),
    "snowdin_spaghetti": ("Snowdin Forest - Spaghetti", "snow", 2, "", False),
    "snowdin_ruins_door": ("Snowdin Forest - Ruins Door", "snow", 2, "", False),
    "snowdin_forest": ("Snowdin Forest", "snow", 2, "", False),
    "snowdin_ice_field": ("Snowdin - Ice Field", "snow", 2, "", False),
    "snowdin_north_river": ("Snowdin Town - North River", "snow", 2, "", False),
    "snowdin_library_ext": ("Snowdin Library - Exterior", "snow", 2, "", False),
    "snowdin_library_int": ("Snowdin Library - Interior", "snow", 2, "", True),
    "snowdin_brothers_ext": ("Snowdin Town - Papyrus & Sans's House", "snow", 2, "", False),
    "snowdin_brothers_int": ("Papyrus & Sans's House - Living Room", "snow", 2, "", True),
    "snowdin_brothers_kitchen": ("Papyrus & Sans's House - Kitchen", "snow", 2, "", True),
    "snowdin_papyrus_room": ("Papyrus & Sans's House - Papyrus's Room", "snow", 2, "", True),
    "snowdin_sans_room": ("Papyrus & Sans's House - Sans's Room", "snow", 2, "", True),
    "snowdin_workshop": ("Papyrus & Sans's House - Workshop", "snow", 2, "", True),
    "waterfall_rain_room": ("Waterfall - Rain Room", "water", 3, "", False),
    "waterfall_box_puzzle": ("Waterfall - Box Puzzle", "water", 3, "", False),
    "waterfall_echo_path": ("Waterfall - Echo Flower Path", "water", 3, "", False),
    "waterfall_echo_save": ("Waterfall - Echo Flower Path SAVE Point", "water", 3, "", False),
    "waterfall_bridge": ("Waterfall - Bridge", "water", 3, "", False),
    "waterfall_bridge_seed": ("Waterfall - Bridge Seed Room", "water", 3, "", False),
    "waterfall_telescope": ("Waterfall - Sans's Telescope", "water", 3, "", False),
    "waterfall_quiet_area": ("Waterfall - Quiet Area", "water", 3, "", False),
    "waterfall_box_1": ("Waterfall - Box 1", "water", 3, "", False),
    "waterfall_box_2": ("Waterfall - Box 2", "water", 3, "", False),
    "waterfall_undyne": ("Waterfall - Undyne Arena", "water", 3, "", False),
    "waterfall_hallway": ("Waterfall - The Marsh", "water", 3, "", False),
    "waterfall_shyren": ("Waterfall - Shyren's Room", "water", 3, "", False),
    "waterfall_raft": ("Waterfall - Raft Room", "water", 3, "", False),
    "waterfall_music_box": ("Waterfall - The Statue", "water", 3, "", False),
    "waterfall_checkpoint": ("Waterfall - Checkpoint", "water", 3, "", False),
    "waterfall_gerson": ("Waterfall - Gerson's Shop", "water", 3, "", False),
    "hotland_spider": ("Hotland - Spider Entrance", "hot", 4, "", False),
    "hotland_bad_opinion": ("Hotland - Bad Opinion Zone", "hot", 4, "", False),
    "hotland_magma": ("Hotland - Magma Chamber", "hot", 4, "", False),
    "hotland_shoot1_left": ("Hotland - Shooting Puzzle 1 (Left)", "hot", 4, "", False),
    "hotland_shoot1_right": ("Hotland - Shooting Puzzle 1 (Right)", "hot", 4, "", False),
    "hotland_shoot2_north": ("Hotland - Shooting Puzzle 2 (North)", "hot", 4, "", False),
    "hotland_shoot2_south": ("Hotland - Shooting Puzzle 2 (South)", "hot", 4, "", False),
    "hotland_core_view": ("Hotland - CORE View", "hot", 4, "", False),
    "hotland_lab": ("Hotland - Lab", "hot", 4, "", True),
    "core_lobby": ("CORE - Lobby", "core", 4, "core", False),
    "core_entrance": ("CORE - Entrance", "core", 4, "core", False),
    "core_sages_path": ("CORE - Sage's Path", "core", 4, "core", False),
    "core_branch": ("CORE - Branch", "core", 4, "core", False),
    "newhome_gate": ("New Home - Gate", "gold", 5, "gold", False),
    "newhome_foyer": ("New Home - Foyer", "gold", 5, "gold", True),
    "newhome_hallway": ("New Home - Hallway", "gold", 5, "gold", True),
    "newhome_living": ("New Home - Living Room", "gold", 5, "gold", True),
    "newhome_asgore_room": ("New Home - Asgore's Room", "gold", 5, "gold", True),
    "newhome_elevator": ("New Home - Castle Elevator", "gold", 5, "gold", False),
    "newhome_the_end": ("New Home - The End", "gold", 5, "gold", False),
    "newhome_throne_entrance": ("New Home - Throne Entrance", "gold", 5, "gold", False),
    "corridor_box": ("Last Corridor - Dimensional Box", "gold", 5, "gold", False),
}

SAVES = {
    "ruins_entrance": ("save_ruins_entrance", (470, 380)),
    "ruins_rock_2": ("save_ruins_rock2", (500, 380)),
    "ruins_toriel_room": ("save_ruins_toriel_room", (420, 380)),
    "snowdin_forest": ("save_snowdin_forest", (430, 390)),
    "snowdin_north_river": ("save_snowdin_river", (480, 380)),
    "snowdin_brothers_int": ("save_snowdin_house", (480, 380)),
    "waterfall_echo_save": ("save_waterfall_echo", (390, 380)),
    "waterfall_music_box": ("save_waterfall_musicbox", (430, 390)),
    "hotland_core_view": ("save_hotland_core_view", (430, 380)),
    "hotland_lab": ("save_hotland_lab", (430, 380)),
    "core_lobby": ("save_core_lobby", (320, 400)),
    "newhome_foyer": ("save_newhome_foyer", (400, 380)),
    "newhome_the_end": ("save_newhome_end", (400, 380)),
    "corridor_box": ("save_corridor_box", (450, 380)),
}


# Explicit arrival points for transitions touching the 7 hand-written rooms.
SPAWN_OVERRIDE = {
    ("ruins_entrance", "ruins_entry"): (320, 432),
    ("snowdin_forest_doghouse", "snowdin"): (320, 300),
    ("ruins_toriel_room", "snowdin"): (320, 300),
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
    "ruins_toriel_kitchen": [{
        "id": "toriel_kitchen", "name": "Toriel", "pos": (460, 250), "texture": "res://assets/overworld/chars/toriel.png", "size": [64, 116],
        "speaker": "TORIEL", "portrait": "toriel_neutral", "stability": 5.0,
        "lines": [
            ("Mind the oven, my child. Butterscotch and cinnamon. I have been baking for a guest who never sits down to eat.", "none"),
            ("The fridge is empty. The pie on the counter is for someone who comes back. I hope that is you.", "none"),
            ("Go and rest if you need to. The bedroom upstairs is yours for as long as you stay.", "none"),
        ],
    }],
    "ruins_toriel_room": [{
        "id": "toriel_room", "name": "Toriel", "pos": (300, 250), "texture": "res://assets/overworld/chars/toriel.png", "size": [64, 116],
        "speaker": "TORIEL", "portrait": "toriel_neutral", "stability": 5.0,
        "lines": [
            ("This was my room. I read in bed when the house was too quiet. There are books everywhere, I know.", "none"),
            ("You may rest here. But the Underground will not wait forever. When you are ready, the door to Snowdin is downstairs.", "none"),
            ("If you meet the one who wrote over everything... please, come back to me first.", "none"),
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
    "snowdin_brothers_ext": [{
        "id": "papyrus_door", "name": "Papyrus", "pos": (430, 350), "texture": "res://assets/overworld/chars/papyrus.png", "size": [54, 88],
        "speaker": "PAPYRUS", "portrait": "papyrus_neutral", "stability": 6.0,
        "lines": [
            ("WELCOME TO OUR HOUSE! WE HAVE A MAILBOX, A SHED, AND A ROCK THAT SANS SAYS IS A PET!", "none"),
            ("THE LIBRARY IS FULL OF BOOKS ABOUT HUMANS. I HAVE READ ALL OF THEM. MOST OF THEM WERE WRONG, BUT I DO NOT BLAME THE AUTHORS!", "none"),
            ("PLEASE COME IN! THE LIVING ROOM IS THIS WAY. MIND THE SOCK ON THE FLOOR.", "none"),
        ],
    }],
    "snowdin_brothers_int": [{
        "id": "papyrus_home", "name": "Papyrus", "pos": (440, 330), "texture": "res://assets/overworld/chars/papyrus.png", "size": [54, 88],
        "speaker": "PAPYRUS", "portrait": "papyrus_neutral", "stability": 6.0,
        "lines": [
            ("THIS IS THE LIVING ROOM! SANS'S SOCK IS STILL HERE. I HAVE FORMED A THEORY THAT IT LIVES HERE NOW.", "none"),
            ("MY ROOM IS UPSTAIRS. SANS'S ROOM IS ALSO UPSTAIRS. HIS ROOM IS... A SITUATION.", "none"),
            ("THE KITCHEN IS THROUGH THERE. I AM A TERRIBLE COOK, BUT I AM A TERRIBLE COOK WITH CONFIDENCE!", "none"),
        ],
    }],
    "snowdin_brothers_kitchen": [{
        "id": "sans_kitchen", "name": "Sans", "pos": (430, 320), "texture": "res://assets/overworld/chars/sans.png", "size": [50, 64],
        "speaker": "SANS", "portrait": "sans_neutral", "stability": 5.0,
        "lines": [
            ("kitchen. lot of spaghetti happens here. most of it doesn't survive.", "none"),
            ("papyrus keeps a plate of it under a cloth for the human. don't tell him i threw out the last one. that would break his heart. again.", "none"),
            ("help yourself to anything that's expired. it's a short list. not expired, i mean. the list is short.", "none"),
        ],
    }],
    "snowdin_sans_room": [{
        "id": "sans_room", "name": "Sans", "pos": (430, 320), "texture": "res://assets/overworld/chars/sans.png", "size": [50, 64],
        "speaker": "SANS", "portrait": "sans_blink", "stability": 5.0,
        "lines": [
            ("yep. this is my room. the bed's a mattress on the floor. the rest is recycling.", "none"),
            ("trophy's from the science fair. the rock's from the science fair too. the sock... let's not talk about the sock.", "none"),
            ("i used to work in a lab once. long story. short version: it's not a place you want to visit today, kid.", "none"),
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
    "waterfall_music_box": [{
        "id": "statue", "name": "Statue", "pos": (380, 330), "texture": "", "size": [20, 30], "drawn": "scenery",
        "dialog": [], "lines": [
            ("The statue holds a music box. It is raining on it, as always.", "none"),
            ("You put the umbrella back over the statue. The music box starts to play a slow, familiar tune.", "none"),
            ("For a moment, the rain sounds like applause.", "none"),
        ],
    }],
    "hotland_lab": [{
        "id": "lab_entry", "name": "Lab", "pos": (470, 320), "texture": "", "size": [20, 30], "drawn": "scenery",
        "dialog": [], "lines": [
            ("The laboratory is dark. Monitors flicker over a desk covered in cups and papers.", "none"),
            ("A sticky note reads: \"OUT FOR RAMEN. DO NOT LET METTATON IN.\"", "none"),
            ("A back door leads to a dark stairwell. It is locked from the other side.", "none"),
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

# Hand-placed blockers for furniture / scenery / water inside rooms, in 640x480 room space.
# These sit on top of the automatic black-margin blockers.
EXTRA_BLOCKERS = {
    # Snowdin Town: houses and the Christmas tree are solid; the road between them is open.
    "snowdin": [("house", "Rect2(520, 150, 120, 130)"), ("tree", "Rect2(90, 60, 190, 100)"), ("sign", "Rect2(110, 150, 120, 60)")],
    # Papyrus & Sans house exterior: house body and shed.
    "snowdin_brothers_ext": [("house", "Rect2(150, 60, 330, 210)"), ("shed", "Rect2(520, 120, 100, 150)")],
    # Living room: TV table (top), couch (bottom), dining table (right).
    "snowdin_brothers_int": [("tv", "Rect2(250, 220, 120, 70)"), ("couch", "Rect2(180, 380, 190, 90)"), ("table", "Rect2(520, 300, 90, 140)")],
    # Kitchen: counters (top right), table (bottom left), couch (bottom).
    "snowdin_brothers_kitchen": [("counter", "Rect2(390, 110, 190, 170)"), ("couch", "Rect2(180, 410, 190, 70)"), ("table", "Rect2(520, 300, 90, 140)")],
    # Papyrus's room: bed, desk, bookshelf.
    "snowdin_papyrus_room": [("bed", "Rect2(80, 180, 220, 170)"), ("desk", "Rect2(420, 130, 160, 110)"), ("shelf", "Rect2(280, 110, 110, 80)")],
    # Sans's room: bed, dresser, desk.
    "snowdin_sans_room": [("bed", "Rect2(250, 200, 190, 130)"), ("dresser", "Rect2(90, 130, 140, 90)"), ("desk", "Rect2(90, 280, 140, 90)")],
    # Workshop: workbench and curtain.
    "snowdin_workshop": [("bench", "Rect2(190, 190, 260, 90)"), ("curtain", "Rect2(560, 180, 70, 200)")],
    # Toriel's living room: fireplace, bookshelf, stairs.
    "ruins_toriel_home": [("fireplace", "Rect2(280, 70, 140, 160)"), ("shelf", "Rect2(430, 70, 110, 140)")],
    # Toriel's stairs: staircase.
    "ruins_toriel_hall": [("stairs", "Rect2(190, 170, 200, 130)"), ("plant", "Rect2(150, 110, 70, 80)")],
    # Toriel's kitchen: counters (top) and oven.
    "ruins_toriel_kitchen": [("counter", "Rect2(130, 60, 360, 120)")],
    # Toriel's bedroom: bed, desk, bookshelf, plant.
    "ruins_toriel_room": [("bed", "Rect2(120, 110, 160, 170)"), ("desk", "Rect2(450, 90, 120, 110)"), ("plant", "Rect2(470, 320, 90, 80)")],
    # Lab: desk with monitors and table.
    "hotland_lab": [("desk", "Rect2(300, 190, 250, 100)")],
    # New Home foyer: staircase.
    "newhome_foyer": [("stairs", "Rect2(180, 170, 220, 130)")],
    # New Home living room: fireplace and shelves.
    "newhome_living": [("fireplace", "Rect2(280, 70, 160, 160)")],
    # Asgore's room: bed, dresser, plant.
    "newhome_asgore_room": [("bed", "Rect2(330, 130, 190, 170)"), ("dresser", "Rect2(80, 150, 150, 100)")],
    # Waterfall statue: the statue itself (two blockers left/right leave the path open).
    "waterfall_music_box": [("statue", "Rect2(280, 170, 80, 110)")],
    # Waterfall marsh: reeds and dark water edge.
    "waterfall_hallway": [("reeds", "Rect2(40, 170, 130, 120)")],
}

FLOOR = (24, 132, 592, 336)
BLOCKERS = [
    "Rect2(0, 0, 640, 132)", "Rect2(0, 0, 24, 480)", "Rect2(616, 0, 24, 480)", "Rect2(0, 468, 640, 12)",
]
LBL = {
    "ruins": ("← RUINS", "→ RUINS"), "snow": ("← SNOWDIN", "→ SNOWDIN"), "water": ("← WATERFALL", "→ WATERFALL"),
    "hot": ("← HOTLAND", "→ HOTLAND"), "core": ("← CORE", "→ CORE"), "gold": ("← NEW HOME", "→ NEW HOME"),
}

CELL = 20
COLS, ROWS = 32, 24


def void_grid(rid):
    """Return 32x24 bool grid: True where the processed room background is empty black."""
    path = os.path.join(BG, rid + ".png")
    if not os.path.exists(path):
        return [[False] * COLS for _ in range(ROWS)]
    im = Image.open(path).convert("RGB").resize((640, 480), Image.NEAREST)
    px = im.load()
    grid = [[False] * COLS for _ in range(ROWS)]
    for r in range(ROWS):
        for c in range(COLS):
            s = 0
            mx = 0
            for y in range(r * CELL, r * CELL + CELL, 4):
                for x in range(c * CELL, c * CELL + CELL, 4):
                    v = px[x, y]
                    lum = (v[0] + v[1] + v[2]) / 3.0
                    s += lum
                    mx = max(mx, v[0], v[1], v[2])
            mean = s / 25.0
            grid[r][c] = mean < 9.0 and mx < 30
    return grid


def void_rects(grid, skip=()):
    """Merge void cells into vertical runs, then horizontal runs of equal spans."""
    rects = []
    active = {}
    for r in range(ROWS):
        runs = []
        c = 0
        while c < COLS:
            if grid[r][c]:
                c0 = c
                while c < COLS and grid[r][c]:
                    c += 1
                runs.append((c0, c - c0))
            else:
                c += 1
        new_active = {}
        for run in runs:
            x, w = run[0] * CELL, run[1] * CELL
            y, h = r * CELL, CELL
            if run in active:
                y0 = active[run]
                h = (r - y0 // CELL + 1) * CELL
            else:
                y0 = r * CELL
            new_active[run] = y0
            rect = (x, y0, w, h)
            if not any(_hit(rect, s, 6) for s in skip):
                rects.append(rect)
        active = new_active
    # drop rectangles contained in a larger one
    out = []
    for i, a in enumerate(rects):
        contained = False
        for j, b in enumerate(rects):
            if i != j and b[0] <= a[0] and b[1] <= a[1] and b[0] + b[2] >= a[0] + a[2] and b[1] + b[3] >= a[1] + a[3] and (b[2] * b[3] > a[2] * a[3] or j < i):
                contained = True
                break
        if not contained:
            out.append(a)
    return sorted(set(out), key=lambda q: (q[1], q[0]))


def _hit(rect, skip, pad=0):
    x, y, w, h = rect
    sx, sy, sw, sh = skip
    return not (x + w <= sx - pad or sx + sw + pad <= x or y + h <= sy - pad or sy + sh + pad <= y)


def cell_walk(grid, px, py):
    c, r = int(px // CELL), int(py // CELL)
    if 0 <= c < COLS and 0 <= r < ROWS:
        return not grid[r][c]
    return False


def walkable_at(grid, px, py, margin=1):
    c, r = int(px // CELL), int(py // CELL)
    for rr in range(r - margin, r + margin + 1):
        for cc in range(c - margin, c + margin + 1):
            if not (0 <= cc < COLS and 0 <= rr < ROWS) or grid[rr][cc]:
                return False
    return True


def nearest_walkable(grid, px, py, xlim=(40, 600), ylim=(150, 450)):
    if walkable_at(grid, px, py):
        return (px, py)
    best = None
    bestd = 1e9
    for y in range(ylim[0], ylim[1] + 1, 10):
        for x in range(xlim[0], xlim[1] + 1, 10):
            if walkable_at(grid, x, y):
                d = (x - px) ** 2 + (y - py) ** 2
                if d < bestd:
                    bestd = d
                    best = (x, y)
    return best if best else (px, py)


def build():
    out = ['class_name WorldRooms', 'extends RefCounted',
           '## Pass 5: the full Undertale route, generated by tools/build_world_rooms.py.',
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
        title, pal, ch, pstyle, interior = ROOMS[rid]
        prev_id = order_prev(ids, i, rid)
        next_id = order_next(ids, i, rid)
        grid = void_grid(rid)
        exits = []  # (side, rect, to, spawn, label)
        strips = []
        blockers = []
        if interior:
            # Interior capture: the room is the non-black area. Walk band = horizontal lane
            # between the left and right exits, near the bottom of the room.
            col_ok = [sum(1 for r in range(ROWS) if not grid[r][c]) >= ROWS * 0.12 for c in range(COLS)]
            row_ok = [sum(1 for c in range(COLS) if not grid[r][c]) >= COLS * 0.12 for r in range(ROWS)]
            cs = [c for c in range(COLS) if col_ok[c]] or [1, 30]
            rs = [r for r in range(ROWS) if row_ok[r]] or [4, 22]
            bx0, bx1 = cs[0] * CELL, (cs[-1] + 1) * CELL
            by0, by1 = rs[0] * CELL, (rs[-1] + 1) * CELL
            # Pick the widest fully walkable 3-row band of the room, lowest on ties.
            r0a, r0b = max(by0 // CELL, (by0 + by1) // 2 // CELL), by1 // CELL - 3
            best = (-1, r0a, 1, max(1, (bx1 - bx0) // CELL - 1))
            for r0 in range(r0a, max(r0a + 1, r0b + 1)):
                run = 0
                start = 0
                for c in range(bx0 // CELL, bx1 // CELL):
                    ok = not grid[r0][c] and not grid[r0 + 1][c] and not grid[r0 + 2][c]
                    if ok:
                        if run == 0:
                            start = c
                        run += 1
                        p = (0, r0, start, run)
                        if run > best[3] or (run == best[3] and r0 > best[1]):
                            best = p
                    else:
                        run = 0
            _, r0, c0, clen = best
            ey = r0 * CELL
            lx, rx = c0 * CELL, (c0 + clen) * CELL
            spawn = (min(bx0 + 60, lx + 60), ey + 34)
            for side, nid in (("left", prev_id), ("right", next_id)):
                if nid == "":
                    continue
                if side == "left":
                    rect = (lx, ey, 28, 64)
                    sp = SPAWN_OVERRIDE.get((rid, nid), (570, 330))
                    lab = LBL[pal][0]
                else:
                    rect = (rx - 28, ey, 28, 64)
                    sp = SPAWN_OVERRIDE.get((rid, nid), (70, 330))
                    lab = LBL[pal][1]
                exits.append((side, rect, nid, sp, lab))
            strips = [(lx - 10, ey - 6, rx - lx + 20, 76), (spawn[0] - 30, spawn[1] - 25, 60, 50)]
            skip = [(spawn[0] - 10, spawn[1] - 10, 20, 20)] + [(e[1][0], e[1][1], e[1][2], e[1][3]) for e in exits]
            for st in strips:
                skip_cells = st
                for r in range(ROWS):
                    for c in range(COLS):
                        if _hit((c * CELL, r * CELL, CELL, CELL), skip_cells):
                            grid[r][c] = False
            base = [(0, 0, 640, by0), (0, by1, 640, max(0, 480 - by1)),
                    (0, by0, bx0, by1 - by0), (bx1, by0, max(0, 640 - bx1), by1 - by0)]
            for q in base:
                if q[2] > 0 and q[3] > 0:
                    blockers.append("Rect2(%d, %d, %d, %d)" % q)
            for rect in void_rects(grid, skip):
                blockers.append("Rect2(%d, %d, %d, %d)" % rect)
        else:
            for side, nid in (("left", prev_id), ("right", next_id)):
                if nid == "":
                    continue
                if side == "left":
                    rect = (24, 300, 28, 64)
                    sp = SPAWN_OVERRIDE.get((rid, nid), (570, 330))
                    lab = LBL[pal][0]
                else:
                    rect = (588, 300, 28, 64)
                    sp = SPAWN_OVERRIDE.get((rid, nid), (70, 330))
                    lab = LBL[pal][1]
                exits.append((side, rect, nid, sp, lab))
            spawn = (70, 330)
            skip = [(spawn[0] - 10, spawn[1] - 10, 20, 20)] + [(e[1][0], e[1][1], e[1][2], e[1][3]) for e in exits]
            blockers = list(BLOCKERS)
            for rect in void_rects(grid, skip):
                blockers.append("Rect2(%d, %d, %d, %d)" % rect)
        for _, rect2 in EXTRA_BLOCKERS.get(rid, []):
            nums = [int(v) for v in rect2.replace("Rect2(", "").replace(")", "").split(",")]
            if any(_hit((nums[0], nums[1], nums[2], nums[3]), st, 0) for st in strips):
                continue
            blockers.append(rect2)
        if not blockers:
            blockers = list(BLOCKERS)
        out.append('\t"%s": {' % rid)
        out.append('\t\t"id": "%s", "chapter": %d, "name": %s,' % (rid, ch, gdl(title)))
        out.append('\t\t"bg": "res://assets/backgrounds/%s.png",' % rid)
        out.append('\t\t"palette": %s,' % PAL[pal])
        out.append('\t\t"floor_rect": Rect2(%d, %d, %d, %d),' % FLOOR)
        bt = ", ".join(blockers)
        out.append('\t\t"walls": [%s],' % bt)
        out.append('\t\t"blockers": [%s],' % bt)
        out.append('\t\t"spawn": Vector2(%d, %d),' % spawn)
        out.append('\t\t"props": [],')
        if pstyle:
            out.append('\t\t"particle_style": "%s",' % pstyle)
        sv = SAVES.get(rid)
        if sv:
            spx = nearest_walkable(grid, sv[1][0], sv[1][1]) if interior else sv[1]
            out.append('\t\t"saves": [{"id": "%s", "pos": Vector2(%d, %d)}],' % (sv[0], spx[0], spx[1]))
        else:
            out.append('\t\t"saves": [],')
        ec = ECHOES.get(rid)
        if ec:
            out.append('\t\t"echoes": [')
            for e in ec:
                gh = '{"pos": Vector2(%d, %d), "slash": %s}' % (e["ghost"]["pos"][0], e["ghost"]["pos"][1], "true" if e["ghost"]["slash"] else "false")
                out.append('\t\t\t{"id": "%s", "pos": Vector2(%d, %d), "kind": "%s", "lines": %s, "hint": %s, "ghost": %s},' % (
                    e["id"], e["pos"][0], e["pos"][1], e["kind"], lines(e["lines"]), gdl(e["hint"]), gh))
            out.append('\t\t],')
        else:
            out.append('\t\t"echoes": [],')
        npcs = NPCS.get(rid, [])
        if npcs:
            out.append('\t\t"npcs": [')
            for n in npcs:
                if n.get("drawn"):
                    dlg = "[" + ", ".join('{"text": %s, "effect": "%s"}' % (gdl(t), e) for t, e in n.get("lines", [])) + "]"
                    out.append('\t\t\t{"id": "%s", "name": "%s", "pos": Vector2(%d, %d), "texture": "", "size": [%d, %d], "drawn": "%s", "speaker": "", "portrait": "", "stability": 4.0, "dialog": %s},' % (
                        n["id"], n["name"], n["pos"][0], n["pos"][1], n["size"][0], n["size"][1], n["drawn"], dlg))
                    continue
                dlg = "[" + ", ".join('{"text": %s, "effect": "%s", "speaker": %s, "portrait": %s}' % (
                    gdl(t), e, gdl(n["speaker"]), gdl(n["portrait"])) for t, e in n["lines"]) + "]"
                out.append('\t\t\t{"id": "%s", "name": "%s", "pos": Vector2(%d, %d), "texture": "%s", "size": [%d, %d], "speaker": "%s", "portrait": "%s", "stability": %.1f, "dialog": %s},' % (
                    n["id"], n["name"], n["pos"][0], n["pos"][1], n["texture"], n["size"][0], n["size"][1], n["speaker"], n["portrait"], n["stability"], dlg))
            out.append('\t\t],')
        else:
            out.append('\t\t"npcs": [],')
        its = ITEMS.get(rid, [])
        if its:
            out.append('\t\t"items": [')
            for it in its:
                out.append('\t\t\t{"id": "%s", "pos": Vector2(%d, %d), "name": %s, "texture": "", "lines": %s},' % (
                    it["id"], it["pos"][0], it["pos"][1], gdl(it["name"]), lines(it["lines"])))
            out.append('\t\t],')
        else:
            out.append('\t\t"items": [],')
        ex = []
        for side, rect, nid2, sp, lab in exits:
            ex.append('{"rect": Rect2(%d, %d, %d, %d), "to": "%s", "spawn": Vector2(%d, %d), "label": "%s"}' % (
                rect[0], rect[1], rect[2], rect[3], nid2, sp[0], sp[1], lab))
        out.append('\t\t"exits": [%s],' % ", ".join(ex))
        out.append('\t},')
    out.append('}')
    out.append('')
    text = "\n".join(out).replace('"pos": (', '"pos": Vector2(')
    open(OUT, "w").write(text)
    write_docs(ids)
    print("wrote", OUT, len(ROOMS), "world rooms,", len(ids), "rooms in route")


def write_docs(ids):
    import importlib.util
    spec = importlib.util.spec_from_file_location("pb", os.path.join(ROOT, "tools", "process_backgrounds.py"))
    pb = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(pb)
    jobs = {**pb.ROOMS, **pb.EXTRA, **pb.WORLD}
    rows = ["# Parcours du monde — 79 rooms (passe 5)", "",
            "Ordre de jeu d'origine. Pour chaque room : nom d'origine, identifiant, chapitre, fichier de décor",
            "(`assets/backgrounds/<id>.png`) et capture source (`assets/backgrounds/raw/<raw>`).", "",
            "| # | Nom (Undertale) | id | Ch. | Décor | Source |", "| --- | --- | --- | --- | --- | --- |"]
    for i, rid in enumerate(ids):
        title = ROOMS[rid][0] if rid in ROOMS else EXISTING_NAMES.get(rid, rid)
        ch = ROOMS[rid][2] if rid in ROOMS else {"ruins_entry": 1, "snowdin": 2, "waterfall": 3, "hotland": 4, "core": 4, "throne": 5, "corridor": 5}.get(rid, 1)
        raw = jobs.get(rid, ("?",))[0]
        kind = "historique (rooms.gd)" if rid not in ROOMS else "monde (world_rooms.gd)"
        rows.append("| %d | %s | `%s` | %d | `%s.png` | `raw/%s` (%s) |" % (i + 1, title, rid, ch, rid, raw, kind))
    rows += ["", "## Raccords et limites connues (passe 6)", "",
             "- **Intérieurs** (maison des frères, labo d'Alphys, maison de Toriel, New Home) : les captures wiki ont des marges noires autour de la pièce. Le décor est centré tel quel ; les sorties sont posées sur les bords gauche/droite de la zone visible (bord noir assumé), avec une bande de marche horizontale dégagée entre elles. Le mobilier qui empiète sur cette bande n'est pas bloquant (il est traversé), les autres meubles bloquent.",
             "- **Cuisine de Toriel** (`ruins_toriel_kitchen`) : composée depuis `bg_kitchen.png` (392×326) posée sur un canevas noir 640×480 ; la pièce est donc plus petite que l'écran et le raccord au cadre est un bord noir, sans dessin à la main.",
             "- **Laboratoire** (`hotland_lab`) : la capture `Lab_location.png` montre le labo en haut à droite et l'extérieur (lave, rochers) autour. La zone de marche est la bande basse du décor ; Frisk y apparaît sur le rocher sombre à gauche du labo plutôt que dans une pièce encadrée.",
             "- **Extérieur de Snowdin Town** (`snowdin`) : le décor est la capture de la ville ; l'auberge et la boutique sont des éléments du décor, pas des pièces séparées. La sortie « ← RUINS » est sur le bord gauche, la sortie « → THE FOREST » en bas.",
             "- **Waterfall** : « Waterfall - The Marsh » réutilise la capture des roseaux/du couloir d'eau, « Waterfall - The Statue » la capture de la statue, « Waterfall - Crystals » la salle des cristaux. Ce sont trois captures distinctes, pas une seule carte continue.",
             "- **Rooms historiques** (`ruins_entry`, `snowdin`, `waterfall`, `hotland`, `core`, `throne`, `corridor`) : bloqueurs écrits à la main (rectangles) sur des décors recadrés/étirés en 1280×960 ; les murs sont droits, sans masque fin du décor.",
             "- **Transitions** : chaque room a une sortie gauche vers la précédente et une sortie droite vers la suivante (ou haut/bas), avec une animation de fondu ; les raccords entre deux décors de chapitres différents sont des coupures nettes (pas de continuité visuelle entre les deux images).",
             "- **Spawns** : placés sur la bande de marche de chaque room (vérifié par `--walktest` et `--speedrun`).",
             ""]
    open(DOCS, "w").write("\n".join(rows) + "\n")


def order_prev(ids, i, rid):
    if i == 0:
        return ""
    return ids[i - 1]


def order_next(ids, i, rid):
    if i == len(ids) - 1:
        return ""
    return ids[i + 1]


if __name__ == "__main__":
    build()
