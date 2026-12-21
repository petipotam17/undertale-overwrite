class_name Rooms
extends RefCounted
## World data for the five chapters. All rooms are one 640x480 screen.
## Positions are "feet" positions for characters (like the player).

const ROOM_ORDER := ["ruins_entry", "snowdin", "waterfall", "hotland", "corridor"]

const ROOMS := {
	"ruins_entry": {
		"id": "ruins_entry",
		"chapter": 1,
		"name": "The Ruins — The Silence",
		"palette": {"bg": "120e0a", "floor": "3a2e24", "floor2": "33281f", "wall": "1d1611", "accent": "6b5a45", "detail": "8a7458"},
		"floor_rect": Rect2(24, 24, 592, 432),
		"walls": [Rect2(0, 0, 640, 24), Rect2(0, 0, 24, 480), Rect2(616, 0, 24, 480), Rect2(0, 456, 280, 24), Rect2(360, 456, 280, 24)],
		"spawn": Vector2(320, 92),
		"props": [
			{"type": "hole", "rect": Rect2(288, 26, 64, 44)},
			{"type": "grass", "rect": Rect2(40, 70, 150, 40)},
			{"type": "grass", "rect": Rect2(430, 330, 170, 90)},
			{"type": "grass", "rect": Rect2(70, 380, 150, 50)},
			{"type": "house", "rect": Rect2(56, 96, 150, 104), "body": "4a3a2c", "roof": "2c2119", "door": true, "windows": true, "burnt": true},
			{"type": "sign", "rect": Rect2(70, 206, 120, 18), "text": "HOME"},
			{"type": "table", "rect": Rect2(228, 196, 66, 28), "color": "4a3a2c"},
			{"type": "rock", "rect": Rect2(556, 130, 40, 30), "color": "2a211a"},
			{"type": "rock", "rect": Rect2(300, 380, 34, 24), "color": "2a211a"},
			{"type": "crack", "rect": Rect2(230, 58, 60, 24)},
		],
		"saves": [{"id": "save_ruins", "pos": Vector2(470, 150)}],
		"echoes": [{
			"id": "echo_ruins", "pos": Vector2(552, 250),
			"lines": [
				{"text": "[GHOST] LV 15 — 0:42:18", "effect": "glitch"},
				{"text": "[GHOST] Seven humans fell in these ruins. One was enough to empty them.", "effect": "glitch"},
				{"text": "...they did not even look back.", "effect": "none"},
				{"text": "Hint found: Frisk strikes in straight lines. Watch the white flash, not the blade.", "effect": "none"},
			],
			"hint": "Frisk strikes in straight lines.",
			"ghost": {"pos": Vector2(520, 250), "slash": true},
		}],
		"npcs": [
			{"id": "froggit_ruins", "name": "Froggit Survivor", "pos": Vector2(330, 350), "texture": "res://assets/battle/enemies/spr_froggit_0.png", "size": [64, 64],
				"dialog": [
					{"text": "froggit...?", "effect": "none"},
					{"text": "Froggit is shaking. It remembers a knife.", "effect": "none"},
				],
				"battle": "froggit_survivor", "portrait": "", "speaker": "",
				"helped_dialog": [{"text": "Froggit breathes again. Softly, it says: \"ribbit.\"", "effect": "none"}],
			},
		],
		"items": [
			{"id": "burnt_pie", "pos": Vector2(261, 204), "name": "Burnt Pie", "texture": "res://assets/battle/ui/pie_placeholder.png",
				"lines": [
					{"text": "A pie sits on the table. It is burnt all the way through.", "effect": "none"},
					{"text": "Toriel used to bake these. The oven is still warm. Nobody came back to turn it off.", "effect": "none"},
					{"text": "You take the burnt pie.", "effect": "none"},
				]},
		],
		"exits": [{"rect": Rect2(280, 448, 80, 32), "to": "snowdin", "spawn": Vector2(320, 86), "label": "→ SNOWDIN"}],
	},

	"snowdin": {
		"id": "snowdin",
		"chapter": 2,
		"name": "Snowdin — The Paranoia",
		"palette": {"bg": "0a101c", "floor": "c3cedd", "floor2": "b3c0d2", "wall": "1a2436", "accent": "8fa3bf", "detail": "ffffff"},
		"floor_rect": Rect2(24, 24, 592, 432),
		"walls": [Rect2(0, 0, 640, 24), Rect2(0, 0, 24, 480), Rect2(616, 0, 24, 480), Rect2(0, 456, 280, 24), Rect2(360, 456, 280, 24)],
		"spawn": Vector2(320, 86),
		"props": [
			{"type": "house", "rect": Rect2(40, 70, 130, 96), "body": "263449", "roof": "e3ebf5", "door": true, "windows": false, "burnt": false},
			{"type": "house", "rect": Rect2(470, 84, 130, 96), "body": "263449", "roof": "e3ebf5", "door": true, "windows": false, "burnt": true},
			{"type": "tree", "rect": Rect2(150, 130, 34, 70)},
			{"type": "tree", "rect": Rect2(440, 220, 34, 70)},
			{"type": "tree", "rect": Rect2(70, 330, 34, 70)},
			{"type": "crack", "rect": Rect2(250, 40, 90, 42)},
			{"type": "crack", "rect": Rect2(555, 290, 50, 60)},
			{"type": "sign", "rect": Rect2(110, 176, 150, 18), "text": "WELCOME TO SNOWDIN (CLOSED)"},
			{"type": "rock", "rect": Rect2(300, 190, 30, 22), "color": "aab8ca"},
		],
		"saves": [{"id": "save_snowdin", "pos": Vector2(560, 360)}],
		"echoes": [{
			"id": "echo_snowdin", "pos": Vector2(266, 62),
			"lines": [
				{"text": "[GHOST] The tall skeleton blocks the way. \"NYEH HEH HEH!\"", "effect": "glitch"},
				{"text": "[GHOST] He never learned to dodge. He only learned to believe.", "effect": "glitch"},
				{"text": "...the scarf is all that is left.", "effect": "none"},
				{"text": "Hint found: Some attacks come in patterns. Stand still and read them before you move.", "effect": "none"},
			],
			"hint": "Patterns can be read.",
			"ghost": {"pos": Vector2(236, 160), "slash": false, "ghost_char": "res://assets/overworld/chars/papyrus.png"},
		}],
		"npcs": [
			{"id": "mk_flee", "name": "Monster Kid", "pos": Vector2(400, 300), "texture": "res://assets/overworld/chars/monster_kid.png", "size": [22, 29],
				"dialog": [{"text": "W-wait... you're not... you're not them, right?", "effect": "none"}],
				"flee": true, "speaker": "MONSTER KID", "portrait": "",
			},
			{"id": "scarf", "name": "Red Scarf", "pos": Vector2(200, 230), "texture": "res://assets/overworld/chars/papyrus_scarf.png", "size": [27, 44],
				"dialog": [
					{"text": "A red scarf lies in the snow. It is still warm. It should not be warm.", "effect": "none"},
					{"text": "When you touch it, the snow repeats one word: \"NYEH\"", "effect": "glitch"},
				],
				"once": true, "save_echo": false, "speaker": "", "portrait": "",
				"repeat_ambient": [{"text": "...don't hurt me. don't hurt me. don't hurt me.", "effect": "glitch"}],
			},
			{"id": "migosp_snowdin", "name": "Migosp Survivor", "pos": Vector2(160, 360), "texture": "res://assets/battle/enemies/spr_migosp_0.png", "size": [52, 52],
				"dialog": [
					{"text": "Migosp heard footsteps. Migosp remembers the dust.", "effect": "none"},
				],
				"battle": "migosp_survivor", "speaker": "", "portrait": "",
				"helped_dialog": [{"text": "Migosp peeks out from behind the tree. It waves.", "effect": "none"}],
			},
		],
		"items": [],
		"exits": [{"rect": Rect2(280, 448, 80, 32), "to": "waterfall", "spawn": Vector2(320, 86), "label": "→ WATERFALL"}],
	},

	"waterfall": {
		"id": "waterfall",
		"chapter": 3,
		"name": "Waterfall — The Truth",
		"palette": {"bg": "041017", "floor": "0d2b33", "floor2": "0a2229", "wall": "031015", "accent": "3fd6d6", "detail": "6ef2ff"},
		"floor_rect": Rect2(24, 24, 592, 432),
		"walls": [Rect2(0, 0, 640, 24), Rect2(0, 0, 24, 480), Rect2(616, 0, 24, 480), Rect2(0, 456, 280, 24), Rect2(360, 456, 280, 24)],
		"spawn": Vector2(320, 86),
		"props": [
			{"type": "pool", "rect": Rect2(28, 200, 120, 100), "color": "0a3d5c"},
			{"type": "pool", "rect": Rect2(500, 200, 112, 120), "color": "0a3d5c"},
			{"type": "crystal", "rect": Rect2(90, 110, 26, 50)},
			{"type": "crystal", "rect": Rect2(540, 100, 26, 50)},
			{"type": "crystal", "rect": Rect2(195, 60, 20, 38)},
			{"type": "crystal", "rect": Rect2(440, 340, 20, 38)},
			{"type": "rock", "rect": Rect2(320, 140, 44, 28), "color": "0a2229"},
			{"type": "sign", "rect": Rect2(250, 380, 150, 18), "text": "ECHO FLOWERS BLOOM HERE"},
		],
		"saves": [{"id": "save_waterfall", "pos": Vector2(110, 390)}],
		"echoes": [
			{"id": "echo_flower_1", "pos": Vector2(230, 170), "kind": "flower",
				"lines": [
					{"text": "[TORIEL'S ECHO] my child... i know you want to go home... but please... stay...", "effect": "glitch"},
					{"text": "[TORIEL'S ECHO] ...why did you stop listening.", "effect": "glitch"},
				],
				"ghost": {"pos": Vector2(210, 180), "slash": false}, "hint": ""},
			{"id": "echo_flower_2", "pos": Vector2(420, 200), "kind": "flower",
				"lines": [
					{"text": "[PAPYRUS'S ECHO] i still believe in you...", "effect": "glitch"},
					{"text": "[PAPYRUS'S ECHO] ...even now. even after the sound stopped.", "effect": "glitch"},
				],
				"ghost": {"pos": Vector2(400, 210), "slash": false, "ghost_char": "res://assets/overworld/chars/papyrus.png"}, "hint": ""},
			{"id": "echo_flower_3", "pos": Vector2(320, 320), "kind": "flower",
				"lines": [
					{"text": "[UNDYNE'S ECHO] this is for the humans...", "effect": "glitch"},
					{"text": "[UNDYNE'S ECHO] ...i won't lose... not like this...", "effect": "glitch"},
				],
				"ghost": {"pos": Vector2(300, 330), "slash": true}, "hint": ""},
		],
		"npcs": [
			{"id": "frisk_will", "name": "Flickering Shape", "pos": Vector2(530, 160), "texture": "", "size": [20, 30], "drawn": "frisk_will",
				"dialog": [
					{"text": "A red shape flickers where nobody stands. Frisk's will is still anchored here.", "effect": "glitch"},
					{"text": "He keeps the timeline shut so that nobody can RESET what he did.", "effect": "glitch"},
				],
				"speaker": "", "portrait": "",
			},
			{"id": "loox_waterfall", "name": "Loox Survivor", "pos": Vector2(320, 250), "texture": "res://assets/battle/enemies/spr_loox_0.png", "size": [56, 64],
				"dialog": [
					{"text": "loox... won't look at you...", "effect": "none"},
					{"text": "Loox saw what happened to everyone.", "effect": "none"},
				],
				"battle": "loox_survivor", "speaker": "", "portrait": "",
				"helped_dialog": [{"text": "Loox finally looks at you. \"...thanks.\"", "effect": "none"}],
			},
		],
		"items": [],
		"exits": [{"rect": Rect2(280, 448, 80, 32), "to": "hotland", "spawn": Vector2(320, 86), "label": "→ HOTLAND"}],
	},

	"hotland": {
		"id": "hotland",
		"chapter": 4,
		"name": "Hotland & the CORE — The Last Witness",
		"palette": {"bg": "180906", "floor": "3a1a10", "floor2": "31150d", "wall": "120604", "accent": "ff7f27", "detail": "ffd166"},
		"floor_rect": Rect2(24, 24, 592, 432),
		"walls": [Rect2(0, 0, 640, 24), Rect2(0, 0, 24, 480), Rect2(616, 0, 24, 220), Rect2(616, 290, 24, 190)],
		"spawn": Vector2(320, 86),
		"props": [
			{"type": "lava", "rect": Rect2(28, 340, 140, 116), "color": "ff5a1f"},
			{"type": "lava", "rect": Rect2(470, 40, 110, 70), "color": "ff5a1f"},
			{"type": "rock", "rect": Rect2(200, 150, 50, 30), "color": "2a120c"},
			{"type": "rock", "rect": Rect2(380, 330, 44, 26), "color": "2a120c"},
			{"type": "core_door", "rect": Rect2(560, 220, 48, 70)},
			{"type": "table", "rect": Rect2(350, 250, 60, 24), "color": "2a120c"},
			{"type": "sign", "rect": Rect2(370, 276, 120, 16), "text": "CORE →"},
		],
		"saves": [{"id": "save_hotland", "pos": Vector2(280, 400)}],
		"echoes": [],
		"npcs": [
			{"id": "sans", "name": "Sans", "pos": Vector2(150, 280), "texture": "res://assets/overworld/chars/sans_dark.png", "size": [25, 32],
				"dialog": [],
				"special": "sans", "speaker": "SANS", "portrait": "sans_neutral", "helped_dialog": []},
			{"id": "vegetoid_hotland", "name": "Vegetoid Survivor", "pos": Vector2(460, 170), "texture": "res://assets/battle/enemies/spr_vegetoid_0.png", "size": [56, 64],
				"dialog": [{"text": "Vegetoid blocks the CORE door. Its roots are wrapped around the frame.", "effect": "none"}],
				"battle": "vegetoid_survivor", "speaker": "", "portrait": "",
				"helped_dialog": [{"text": "Vegetoid's roots loosen. The CORE door hums.", "effect": "none"}],
			},
		],
		"items": [
			{"id": "noodles", "pos": Vector2(380, 246), "name": "Instant Noodles", "texture": "",
				"lines": [
					{"text": "A cup of instant noodles sits on a crate. It is cold.", "effect": "none"},
					{"text": "Someone left it here for a break that never came. You take it.", "effect": "none"},
				]},
		],
		"exits": [{"rect": Rect2(596, 220, 44, 70), "to": "corridor", "spawn": Vector2(72, 300), "label": "→ CORE"}],
	},

	"corridor": {
		"id": "corridor",
		"chapter": 5,
		"name": "The Last Corridor — The Clash",
		"palette": {"bg": "090704", "floor": "c9a227", "floor2": "b08a1e", "wall": "1a1408", "accent": "ffe066", "detail": "ffffff"},
		"floor_rect": Rect2(24, 110, 592, 280),
		"walls": [Rect2(0, 0, 640, 110), Rect2(0, 390, 640, 90), Rect2(0, 0, 24, 480), Rect2(616, 0, 24, 480)],
		"spawn": Vector2(72, 300),
		"props": [
			{"type": "window", "rect": Rect2(120, 110, 46, 280)},
			{"type": "window", "rect": Rect2(250, 110, 46, 280)},
			{"type": "window", "rect": Rect2(380, 110, 46, 280)},
			{"type": "window", "rect": Rect2(510, 110, 46, 280)},
			{"type": "carpet", "rect": Rect2(24, 230, 592, 60), "color": "7a1420"},
			{"type": "pillar", "rect": Rect2(24, 110, 18, 280)},
			{"type": "pillar", "rect": Rect2(598, 110, 18, 280)},
		],
		"saves": [{"id": "save_corridor", "pos": Vector2(170, 290)}],
		"echoes": [],
		"npcs": [],
		"items": [],
		"frisk": {"pos": Vector2(540, 290)},
		"exits": [],
	},
}


static func get_room(id: String) -> Dictionary:
	if not ROOMS.has(id):
		return {}
	return ROOMS[id].duplicate(true)


static func room_exists(id: String) -> bool:
	return ROOMS.has(id)


static func next_room(id: String) -> String:
	var i := ROOM_ORDER.find(id)
	if i >= 0 and i + 1 < ROOM_ORDER.size():
		return ROOM_ORDER[i + 1]
	return ""
