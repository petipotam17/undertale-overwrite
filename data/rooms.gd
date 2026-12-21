class_name Rooms
extends RefCounted
## World data for the five chapters. All rooms are one 640x480 screen.
## Positions are "feet" positions for characters (like the player).
## Every room now uses an authentic Undertale capture (assets/backgrounds/raw/)
## that was aged/glitched by tools/process_backgrounds.py into assets/backgrounds/<id>.png.
## `blockers` are the solid rectangles aligned on the art of that capture; the old
## procedural `props`/`palette` stay as a safety fallback.

const ROOM_ORDER := ["ruins_entry", "snowdin", "waterfall", "hotland", "corridor"]

const ROOMS := {
	"ruins_entry": {
		"id": "ruins_entry",
		"chapter": 1,
		"name": "The Ruins — The Silence",
		"bg": "res://assets/backgrounds/ruins_entry.png",
		"palette": {"bg": "1b1322", "floor": "453461", "floor2": "3c2c56", "wall": "2b2140", "accent": "c4a8e8", "detail": "ffe066"},
		"floor_rect": Rect2(28, 166, 584, 300),
		"walls": [Rect2(0, 0, 640, 166), Rect2(0, 0, 28, 480), Rect2(612, 0, 28, 480), Rect2(0, 462, 284, 18), Rect2(356, 462, 284, 18)],
		"blockers": [Rect2(0, 0, 640, 166), Rect2(0, 0, 28, 480), Rect2(612, 0, 28, 480), Rect2(0, 462, 284, 18), Rect2(356, 462, 284, 18)],
		"spawn": Vector2(320, 280),
		"props": [
			{"type": "crack", "rect": Rect2(292, 26, 56, 26)},
			{"type": "crack", "rect": Rect2(60, 118, 30, 30)},
		],
		"saves": [{"id": "save_ruins", "pos": Vector2(186, 236)}],
		"echoes": [{
			"id": "echo_ruins", "pos": Vector2(486, 304),
			"lines": [
				{"text": "[GHOST] LV 15 — 0:42:18", "effect": "glitch"},
				{"text": "[GHOST] Seven humans fell in these ruins. One was enough to empty them.", "effect": "glitch"},
				{"text": "...they did not even look back.", "effect": "none"},
				{"text": "Hint found: Frisk strikes in straight lines. Watch the white flash, not the blade.", "effect": "none"},
			],
			"hint": "Frisk strikes in straight lines.",
			"ghost": {"pos": Vector2(452, 296), "slash": true},
		}],
		"npcs": [
			{"id": "froggit_ruins", "name": "Froggit Survivor", "pos": Vector2(400, 372), "texture": "res://assets/battle/enemies/mob_froggit.png", "size": [64, 64],
				"dialog": [
					{"text": "froggit...?", "effect": "none"},
					{"text": "Froggit is shaking. It remembers a knife.", "effect": "none"},
				],
				"battle": "froggit_survivor", "portrait": "", "speaker": "",
				"helped_dialog": [{"text": "Froggit breathes again. Softly, it says: \"ribbit.\"", "effect": "none"}],
			},
		],
		"items": [
			{"id": "burnt_pie", "pos": Vector2(320, 196), "name": "Burnt Pie", "texture": "res://assets/battle/items/icon_pie.png",
				"lines": [
					{"text": "A pie sits on the doorstep. It is burnt all the way through.", "effect": "none"},
					{"text": "Toriel used to bake these. The oven inside is still warm. Nobody came back to turn it off.", "effect": "none"},
					{"text": "You take the burnt pie.", "effect": "none"},
				]},
		],
		"puzzle": {
			"type": "runes", "flag": "puzzle_ruins", "title": "THE WAY IS SEALED",
			"hint": "Three runes sleep on the floor of the Ruins. Wake them all.",
			"plates": [Vector2(140, 390), Vector2(500, 390), Vector2(320, 430)],
			"solved_lines": [
				{"text": "The three runes burn violet at once. The vines over the doorway pull back.", "effect": "none"},
				{"text": "A path to Snowdin opens.", "effect": "none"},
			],
		},
		"exits": [{"rect": Rect2(284, 452, 72, 28), "to": "snowdin", "spawn": Vector2(320, 300), "label": "→ SNOWDIN", "gate": "puzzle_ruins"}],
	},

	"snowdin": {
		"id": "snowdin",
		"chapter": 2,
		"name": "Snowdin — The Paranoia",
		"bg": "res://assets/backgrounds/snowdin.png",
		"palette": {"bg": "0a101c", "floor": "c3cedd", "floor2": "b3c0d2", "wall": "1a2436", "accent": "8fa3bf", "detail": "ffffff"},
		"floor_rect": Rect2(16, 205, 608, 158),
		"walls": [Rect2(0, 0, 484, 262), Rect2(484, 0, 156, 205), Rect2(0, 364, 284, 116), Rect2(356, 364, 284, 116)],
		"blockers": [Rect2(0, 0, 484, 262), Rect2(484, 0, 156, 205), Rect2(0, 364, 284, 116), Rect2(356, 364, 284, 116)],
		"spawn": Vector2(320, 300),
		"props": [
			{"type": "crack", "rect": Rect2(250, 40, 90, 42)},
		],
		"saves": [{"id": "save_snowdin", "pos": Vector2(598, 250)}],
		"echoes": [{
			"id": "echo_snowdin", "pos": Vector2(250, 300),
			"lines": [
				{"text": "[GHOST] The tall skeleton blocks the way. \"NYEH HEH HEH!\"", "effect": "glitch"},
				{"text": "[GHOST] He never learned to dodge. He only learned to believe.", "effect": "glitch"},
				{"text": "...the scarf is all that is left.", "effect": "none"},
				{"text": "Hint found: Some attacks come in patterns. Stand still and read them before you move.", "effect": "none"},
			],
			"hint": "Patterns can be read.",
			"ghost": {"pos": Vector2(250, 262), "slash": false, "ghost_char": "res://assets/overworld/chars/papyrus.png"},
		}],
		"npcs": [
			{"id": "mk_flee", "name": "Monster Kid", "pos": Vector2(452, 330), "texture": "res://assets/overworld/chars/monster_kid.png", "size": [44, 58],
				"dialog": [{"text": "W-wait... you're not... you're not them, right?", "effect": "none"}],
				"flee": true, "speaker": "MONSTER KID", "portrait": "",
			},
			{"id": "scarf", "name": "Red Scarf", "pos": Vector2(180, 330), "texture": "res://assets/overworld/chars/papyrus_scarf.png", "size": [54, 88],
				"dialog": [
					{"text": "A red scarf lies in the snow. It is still warm. It should not be warm.", "effect": "none"},
					{"text": "When you touch it, the snow repeats one word: \"NYEH\"", "effect": "glitch"},
				],
				"once": true, "save_echo": false, "speaker": "", "portrait": "",
				"repeat_ambient": [{"text": "...don't hurt me. don't hurt me. don't hurt me.", "effect": "glitch"}],
			},
			{"id": "migosp_snowdin", "name": "Migosp Survivor", "pos": Vector2(70, 316), "texture": "res://assets/battle/enemies/mob_migosp.png", "size": [64, 64],
				"dialog": [
					{"text": "Migosp heard footsteps. Migosp remembers the dust.", "effect": "none"},
				],
				"battle": "migosp_survivor", "speaker": "", "portrait": "",
				"helped_dialog": [{"text": "Migosp peeks out from behind the tree. It waves.", "effect": "none"}],
			},
		],
		"items": [],
		"puzzle": {
			"type": "lanterns", "flag": "puzzle_snowdin", "title": "THE WAY IS SEALED",
			"hint": "Three frozen lanterns stand in the snow before the banner. Light them all.",
			"items": [Vector2(104, 288), Vector2(330, 286), Vector2(560, 330)],
			"start": [0, 1, 0], "target": [1, 1, 1],
			"solved_lines": [
				{"text": "The three lanterns flare gold. The snow ahead stops falling sideways.", "effect": "none"},
				{"text": "A path to Waterfall opens.", "effect": "none"},
			],
		},
		"exits": [{"rect": Rect2(284, 358, 72, 16), "to": "waterfall", "spawn": Vector2(320, 250), "label": "→ WATERFALL", "gate": "puzzle_snowdin"}],
	},

	"waterfall": {
		"id": "waterfall",
		"chapter": 3,
		"name": "Waterfall — The Truth",
		"bg": "res://assets/backgrounds/waterfall.png",
		"palette": {"bg": "041017", "floor": "0d2b33", "floor2": "0a2229", "wall": "031015", "accent": "3fd6d6", "detail": "6ef2ff"},
		"floor_rect": Rect2(20, 66, 600, 232),
		"walls": [Rect2(0, 0, 640, 64), Rect2(0, 0, 18, 480), Rect2(622, 0, 18, 480), Rect2(0, 300, 640, 180)],
		"blockers": [Rect2(0, 0, 640, 64), Rect2(0, 0, 18, 480), Rect2(622, 0, 18, 480), Rect2(0, 300, 640, 180)],
		"spawn": Vector2(320, 250),
		"props": [],
		"saves": [{"id": "save_waterfall", "pos": Vector2(447, 226)}],
		"echoes": [
			{"id": "echo_flower_1", "pos": Vector2(246, 222), "kind": "flower",
				"lines": [
					{"text": "[TORIEL'S ECHO] my child... i know you want to go home... but please... stay...", "effect": "glitch"},
					{"text": "[TORIEL'S ECHO] ...why did you stop listening.", "effect": "glitch"},
				],
				"ghost": {"pos": Vector2(214, 214), "slash": false}, "hint": ""},
			{"id": "echo_flower_2", "pos": Vector2(352, 158), "kind": "flower",
				"lines": [
					{"text": "[PAPYRUS'S ECHO] i still believe in you...", "effect": "glitch"},
					{"text": "[PAPYRUS'S ECHO] ...even now. even after the sound stopped.", "effect": "glitch"},
				],
				"ghost": {"pos": Vector2(330, 168), "slash": false, "ghost_char": "res://assets/overworld/chars/papyrus.png"}, "hint": ""},
			{"id": "echo_flower_3", "pos": Vector2(474, 186), "kind": "flower",
				"lines": [
					{"text": "[UNDYNE'S ECHO] this is for the humans...", "effect": "glitch"},
					{"text": "[UNDYNE'S ECHO] ...i won't lose... not like this...", "effect": "glitch"},
				],
				"ghost": {"pos": Vector2(454, 196), "slash": true}, "hint": ""},
		],
		"npcs": [
			{"id": "frisk_will", "name": "Flickering Shape", "pos": Vector2(570, 252), "texture": "", "size": [40, 60], "drawn": "frisk_will",
				"dialog": [
					{"text": "A red shape flickers where nobody stands. Frisk's will is still anchored here.", "effect": "glitch"},
					{"text": "He keeps the timeline shut so that nobody can RESET what he did.", "effect": "glitch"},
				],
				"speaker": "", "portrait": "",
			},
			{"id": "loox_waterfall", "name": "Loox Survivor", "pos": Vector2(128, 258), "texture": "res://assets/battle/enemies/mob_loox.png", "size": [64, 64],
				"dialog": [
					{"text": "loox... won't look at you...", "effect": "none"},
					{"text": "Loox saw what happened to everyone.", "effect": "none"},
				],
				"battle": "loox_survivor", "speaker": "", "portrait": "",
				"helped_dialog": [{"text": "Loox finally looks at you. \"...thanks.\"", "effect": "none"}],
			},
		],
		"items": [],
		"puzzle": {
			"type": "chimes", "flag": "puzzle_waterfall", "title": "THE WAY IS SEALED",
			"hint": "Three chimes hum on the cave floor. The pale one answers first, then the cyan, then the rose.",
			"items": [
				{"id": "cyan", "pos": Vector2(84, 270), "color": "3fd6d6"},
				{"id": "pale", "pos": Vector2(320, 214), "color": "f2f0ff"},
				{"id": "rose", "pos": Vector2(566, 258), "color": "ff9ad5"},
			],
			"order": ["pale", "cyan", "rose"],
			"solved_lines": [
				{"text": "The three chimes ring in the right order. The water on the walls stops running upward.", "effect": "none"},
				{"text": "A path to Hotland opens.", "effect": "none"},
			],
		},
		"exits": [{"rect": Rect2(600, 170, 40, 96), "to": "hotland", "spawn": Vector2(320, 100), "label": "→ HOTLAND", "gate": "puzzle_waterfall"}],
	},

	"hotland": {
		"id": "hotland",
		"chapter": 4,
		"name": "Hotland & the CORE — The Last Witness",
		"bg": "res://assets/backgrounds/hotland.png",
		"palette": {"bg": "180906", "floor": "3a1a10", "floor2": "31150d", "wall": "120604", "accent": "ff7f27", "detail": "ffd166"},
		"floor_rect": Rect2(16, 16, 608, 464),
		"walls": [Rect2(0, 0, 260, 214), Rect2(348, 0, 292, 170), Rect2(0, 262, 190, 218), Rect2(440, 262, 200, 218), Rect2(190, 408, 70, 72), Rect2(348, 408, 92, 72)],
		"blockers": [Rect2(0, 0, 260, 214), Rect2(348, 0, 292, 170), Rect2(0, 262, 190, 218), Rect2(440, 262, 200, 218), Rect2(190, 408, 70, 72), Rect2(348, 408, 92, 72)],
		"spawn": Vector2(320, 100),
		"props": [],
		"saves": [{"id": "save_hotland", "pos": Vector2(313, 244)}],
		"echoes": [],
		"npcs": [
			{"id": "sans", "name": "Sans", "pos": Vector2(66, 248), "texture": "res://assets/overworld/chars/sans_dark.png", "size": [50, 64],
				"dialog": [],
				"special": "sans", "speaker": "SANS", "portrait": "sans_neutral", "helped_dialog": []},
			{"id": "vegetoid_hotland", "name": "Vegetoid Survivor", "pos": Vector2(320, 396), "texture": "res://assets/battle/enemies/mob_vegetoid.png", "size": [64, 64],
				"dialog": [{"text": "Vegetoid blocks the stairs to the CORE. Its roots are wrapped around the keypad.", "effect": "none"}],
				"battle": "vegetoid_survivor", "speaker": "", "portrait": "",
				"helped_offset": Vector2(-104, 0),
				"helped_dialog": [{"text": "Vegetoid's roots loosen. It shuffles aside, and the keypad hums.", "effect": "none"}],
			},
		],
		"items": [
			{"id": "noodles", "pos": Vector2(408, 352), "name": "Instant Noodles", "texture": "res://assets/battle/items/icon_noodles.png",
				"lines": [
					{"text": "A cup of instant noodles sits on the warm floor of the plaza. It is cold.", "effect": "none"},
					{"text": "Someone left it here for a break that never came. You take it.", "effect": "none"},
				]},
		],
		"puzzle": {
			"type": "code", "flag": "puzzle_hotland", "title": "THE WAY IS SEALED",
			"hint": "The CORE keypad wants three digits. He never stopped counting: three, then one, then five.",
			"pos": Vector2(376, 404), "code": [3, 1, 5], "digits": 6,
			"locked_line": "Vegetoid's roots cover the keypad. Deal with it first.",
			"solved_lines": [
				{"text": "3 - 1 - 5. The keypad turns green. The stairs to the CORE unlock.", "effect": "none"},
			],
		},
		"exits": [{"rect": Rect2(280, 448, 48, 32), "to": "corridor", "spawn": Vector2(244, 352), "label": "→ CORE", "gate": "puzzle_hotland"}],
	},

	"corridor": {
		"id": "corridor",
		"chapter": 5,
		"name": "The Last Corridor — The Clash",
		"bg": "res://assets/backgrounds/corridor.png",
		"palette": {"bg": "090704", "floor": "c9a227", "floor2": "b08a1e", "wall": "1a1408", "accent": "ffe066", "detail": "ffffff"},
		"floor_rect": Rect2(206, 244, 200, 152),
		"walls": [Rect2(0, 0, 640, 244), Rect2(0, 400, 640, 80), Rect2(0, 0, 200, 480), Rect2(412, 0, 228, 480)],
		"blockers": [Rect2(0, 0, 640, 244), Rect2(0, 400, 640, 80), Rect2(0, 0, 200, 480), Rect2(412, 0, 228, 480)],
		"spawn": Vector2(244, 352),
		"props": [],
		"saves": [{"id": "save_corridor", "pos": Vector2(236, 342)}],
		"echoes": [],
		"npcs": [],
		"items": [],
		"frisk": {"pos": Vector2(380, 336)},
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
