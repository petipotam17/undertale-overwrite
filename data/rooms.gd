class_name Rooms
extends RefCounted
## World data for the five chapters: the 7 hand-written rooms of passes 1-3 plus the full
## route generated in data/world_rooms.gd (64 rooms in total, one walkable chain).
## Positions are "feet" positions for characters (like the player).
## Every room now uses an authentic Undertale capture (assets/backgrounds/raw/)
## that was aged/glitched by tools/process_backgrounds.py into assets/backgrounds/<id>.png.
## `blockers` are the solid rectangles aligned on the art of that capture; the old
## procedural `props`/`palette` stay as a safety fallback.

const ROOM_ORDER := [
	"ruins_entry",
	"ruins_entrance",
	"ruins_leaf_pile",
	"ruins_middle_road",
	"ruins_candy",
	"ruins_rock_1",
	"ruins_rock_2",
	"ruins_switch",
	"ruins_mousehole",
	"ruins_toriel_home",
	"ruins_toriel_hall",
	"ruins_toriel_kitchen",
	"ruins_toriel_room",
	"snowdin",
	"snowdin_forest_doghouse",
	"snowdin_sculptures",
	"snowdin_sentry",
	"snowdin_xoxo_1",
	"snowdin_xoxo_2",
	"snowdin_xoxo_3",
	"snowdin_wordsearch",
	"snowdin_snow_puzzle",
	"snowdin_spaghetti",
	"snowdin_ruins_door",
	"snowdin_forest",
	"snowdin_ice_field",
	"snowdin_north_river",
	"snowdin_library_ext",
	"snowdin_library_int",
	"snowdin_brothers_ext",
	"snowdin_brothers_int",
	"snowdin_brothers_kitchen",
	"snowdin_papyrus_room",
	"snowdin_sans_room",
	"snowdin_workshop",
	"waterfall_rain_room",
	"waterfall_box_puzzle",
	"waterfall_echo_path",
	"waterfall_echo_save",
	"waterfall_bridge",
	"waterfall_bridge_seed",
	"waterfall_telescope",
	"waterfall_quiet_area",
	"waterfall_box_1",
	"waterfall_box_2",
	"waterfall_undyne",
	"waterfall_hallway",
	"waterfall_shyren",
	"waterfall_raft",
	"waterfall_music_box",
	"waterfall_checkpoint",
	"waterfall_gerson",
	"waterfall",
	"hotland",
	"hotland_spider",
	"hotland_bad_opinion",
	"hotland_magma",
	"hotland_shoot1_left",
	"hotland_shoot1_right",
	"hotland_shoot2_north",
	"hotland_shoot2_south",
	"hotland_lab",
	"hotland_core_view",
	"core",
	"core_lobby",
	"core_entrance",
	"core_sages_path",
	"core_branch",
	"newhome_gate",
	"newhome_foyer",
	"newhome_hallway",
	"newhome_living",
	"newhome_asgore_room",
	"newhome_elevator",
	"newhome_the_end",
	"newhome_throne_entrance",
	"throne",
	"corridor_box",
	"corridor",
]

const ROOMS := {
	"ruins_entry": {
		"id": "ruins_entry",
		"chapter": 1,
		"name": "Ruins - Home",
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
			{"id": "froggit_ruins", "name": "Froggit Survivor", "pos": Vector2(400, 372), "texture": "res://assets/battle/enemies/survivors/surv_froggit_0.png", "size": [112, 112],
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
		"exits": [{"rect": Rect2(284, 452, 72, 28), "to": "ruins_entrance", "spawn": Vector2(70, 330), "label": "→ THE RUINS", "gate": "puzzle_ruins"}],
	},

	"snowdin": {
		"id": "snowdin",
		"chapter": 2,
		"name": "Snowdin Town",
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
				"dialog": [{"text": "W-wait... you're not... you're not him, right?", "effect": "none"}],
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
			{"id": "migosp_snowdin", "name": "Migosp Survivor", "pos": Vector2(70, 316), "texture": "res://assets/battle/enemies/survivors/surv_migosp_0.png", "size": [104, 104],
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
		"exits": [{"rect": Rect2(24, 180, 32, 70), "to": "ruins_toriel_room", "spawn": Vector2(500, 330), "label": "← RUINS"}, {"rect": Rect2(284, 358, 72, 16), "to": "snowdin_forest_doghouse", "spawn": Vector2(70, 330), "label": "→ THE FOREST", "gate": "puzzle_snowdin"}],
	},

	"waterfall": {
		"id": "waterfall",
		"chapter": 3,
		"name": "Waterfall - Crystals",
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
			{"id": "frisk_will", "name": "Flickering Shape", "pos": Vector2(570, 100), "texture": "", "size": [40, 60], "drawn": "frisk_will",
				"dialog": [
					{"text": "A red shape flickers where nobody stands. Frisk's will is still anchored here.", "effect": "glitch"},
					{"text": "He keeps the timeline shut so that nobody can RESET what he did.", "effect": "glitch"},
				],
				"speaker": "", "portrait": "",
			},
			{"id": "loox_waterfall", "name": "Loox Survivor", "pos": Vector2(128, 258), "texture": "res://assets/battle/enemies/survivors/surv_loox_0.png", "size": [104, 120],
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
		"exits": [{"rect": Rect2(20, 180, 30, 70), "to": "waterfall_gerson", "spawn": Vector2(570, 330), "label": "← WATERFALL"}, {"rect": Rect2(600, 170, 40, 96), "to": "hotland", "spawn": Vector2(320, 100), "label": "→ HOTLAND", "gate": "puzzle_waterfall"}],
	},

	"hotland": {
		"id": "hotland",
		"chapter": 4,
		"name": "Hotland",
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
			{"id": "vegetoid_hotland", "name": "Vegetoid Survivor", "pos": Vector2(402, 336), "texture": "res://assets/battle/enemies/survivors/surv_vegetoid_0.png", "size": [104, 120],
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
		"exits": [{"rect": Rect2(16, 370, 34, 80), "to": "waterfall", "spawn": Vector2(540, 230), "label": "← WATERFALL"}, {"rect": Rect2(280, 448, 48, 32), "to": "hotland_spider", "spawn": Vector2(70, 330), "label": "→ HOTLAND", "gate": "puzzle_hotland"}],
	},

	"core": {
		"id": "core",
		"chapter": 4,
		"name": "CORE",
		"bg": "res://assets/backgrounds/core.png",
		"palette": {"bg": "02040a", "floor": "1d3f8a", "floor2": "16336f", "wall": "05070f", "accent": "4fc3ff", "detail": "bfe9ff"},
		# CORE_location.png: the blue central platform (x 204..440, y 200..470), machine at the top.
		"floor_rect": Rect2(204, 200, 236, 270),
		"walls": [Rect2(0, 0, 204, 480), Rect2(440, 0, 200, 480), Rect2(204, 0, 236, 200)],
		"blockers": [Rect2(0, 0, 204, 480), Rect2(440, 0, 200, 480), Rect2(204, 0, 236, 200)],
		"spawn": Vector2(322, 446),
		"props": [],
		"particle_style": "core",
		"saves": [{"id": "save_core", "pos": Vector2(232, 438)}],
		"echoes": [{
			"id": "echo_core", "pos": Vector2(408, 252),
			"lines": [
				{"text": "[LOG] CORE COOLANT: 12% — NO TECHNICIAN ON SITE", "effect": "glitch"},
				{"text": "[GHOST] He walked through the CORE like it was a corridor. He never read a single panel.", "effect": "glitch"},
				{"text": "Hint found: When the box breaks, move first. The SAVE button is the only thing he wants.", "effect": "none"},
			],
			"hint": "Reach the SAVE button before Frisk.",
			"ghost": {"pos": Vector2(376, 262), "slash": true},
		}],
		"npcs": [
			{"id": "flowey_core", "name": "Flowey", "pos": Vector2(394, 360), "texture": "res://assets/overworld/chars/flowey.png", "size": [50, 50],
				"speaker": "FLOWEY", "portrait": "", "stability": 5.0,
				"dialog": [
					{"text": "Howdy. Don't look so surprised. Even I got bored of watching the same hallway.", "effect": "none", "speaker": "FLOWEY", "portrait": "flowey_neutral"},
					{"text": "The kid with the knife emptied the Ruins, Snowdin, Waterfall... then he got to the CORE and started deleting names off the panels.", "effect": "glitch", "speaker": "FLOWEY", "portrait": "flowey_neutral"},
					{"text": "Rumor says his SAVE file is sitting right under the throne. Asgore's chair. Real poetic.", "effect": "none", "speaker": "FLOWEY", "portrait": "flowey_neutral"},
					{"text": "The old goat lady is up there, you know. She came back for the flowers. She thinks nobody deserves to be alone. Tch.", "effect": "none", "speaker": "FLOWEY", "portrait": "flowey_neutral"},
					{"text": "Go on. Walk down the hall. I'll be watching. I'm always watching.", "effect": "glitch", "speaker": "FLOWEY", "portrait": "flowey_neutral"},
				]},
			{"id": "moldsmal_core", "name": "Moldsmal Survivor", "pos": Vector2(268, 322), "texture": "res://assets/battle/enemies/survivors/surv_moldsmal_0.png", "size": [102, 84],
				"dialog": [
					{"text": "A Moldsmal clings to the cold edge of the platform. Its back is scarred.", "effect": "none"},
					{"text": "It oozes slowly toward you. It is not sure if you are him.", "effect": "none"},
				],
				"battle": "moldsmal_survivor", "speaker": "", "portrait": "",
				"helped_offset": Vector2(0, -78),
				"helped_dialog": [{"text": "Moldsmal wobbles happily against the warm vent. \"...warm. warm.\"", "effect": "none"}]},
		],
		"items": [
			{"id": "sea_tea", "pos": Vector2(222, 366), "name": "Sea Tea", "texture": "",
				"lines": [
					{"text": "A cup of Sea Tea sits on a console. It is still lukewarm.", "effect": "none"},
					{"text": "Someone left it for the night shift at the CORE. The night shift never came.", "effect": "none"},
					{"text": "You take the Sea Tea. It tastes like the sea, if the sea were afraid.", "effect": "none"},
				]},
		],
		"exits": [{"rect": Rect2(204, 240, 30, 90), "to": "hotland_core_view", "spawn": Vector2(570, 330), "label": "← HOTLAND"}, {"rect": Rect2(286, 186, 68, 30), "to": "core_lobby", "spawn": Vector2(70, 330), "label": "→ CORE"}],
	},

	"throne": {
		"id": "throne",
		"chapter": 5,
		"name": "New Home - Throne Room",
		"bg": "res://assets/backgrounds/throne.png",
		"palette": {"bg": "0a0803", "floor": "c9a227", "floor2": "b08a1e", "wall": "1a1408", "accent": "ffe066", "detail": "ffffff"},
		# New_Home_location_Throne_Room.png cropped: arch wall at the top (y<84), flowers below,
		# the throne in the middle (blocker), SAVE star at the top centre.
		"floor_rect": Rect2(26, 86, 588, 376),
		"walls": [Rect2(0, 0, 640, 86), Rect2(0, 0, 26, 480), Rect2(612, 0, 28, 480), Rect2(0, 462, 288, 18), Rect2(352, 462, 288, 18)],
		"blockers": [Rect2(0, 0, 640, 86), Rect2(0, 0, 26, 480), Rect2(612, 0, 28, 480), Rect2(0, 462, 288, 18), Rect2(352, 462, 288, 18), Rect2(300, 250, 64, 86)],
		"spawn": Vector2(320, 150),
		"props": [],
		"particle_style": "gold",
		"saves": [{"id": "save_throne", "pos": Vector2(318, 118)}],
		"echoes": [],
		"npcs": [
			{"id": "toriel_throne", "name": "Toriel", "pos": Vector2(150, 330), "texture": "res://assets/overworld/chars/toriel.png", "size": [64, 116],
				"speaker": "TORIEL", "portrait": "toriel_neutral", "stability": 8.0,
				"dialog": [
					{"text": "Oh. You are not him. Forgive me, I had to be sure.", "effect": "none", "speaker": "TORIEL", "portrait": "toriel_neutral"},
					{"text": "I came back when the hall went quiet. The flowers were dying of thirst. I could not leave them.", "effect": "none", "speaker": "TORIEL", "portrait": "toriel_neutral"},
					{"text": "He took my child's soul. My students. My husband. And yet the flowers still bloom. Do you see? They do not ask who deserves it.", "effect": "none", "speaker": "TORIEL", "portrait": "toriel_neutral"},
					{"text": "I do not know what you will do when you reach him. But I know you have not hurt anyone in this room.", "effect": "none", "speaker": "TORIEL", "portrait": "toriel_neutral"},
					{"text": "If you can, bring him back to us. Not in a file. In the hall. Where I can read him a lesson.", "effect": "none", "speaker": "TORIEL", "portrait": "toriel_neutral"},
				]},
			{"id": "dummy_throne", "name": "Training Dummy", "pos": Vector2(486, 246), "texture": "res://assets/overworld/chars/dummy.png", "size": [40, 60],
				"speaker": "", "portrait": "", "stability": 3.0,
				"dialog": [
					{"text": "The training dummy stands beside the throne. Nobody trains on it anymore.", "effect": "none"},
					{"text": "Someone has tucked a fresh golden flower into the cotton at its chest.", "effect": "none"},
				]},
			{"id": "whimsun_throne", "name": "Whimsun Survivor", "pos": Vector2(530, 320), "texture": "res://assets/battle/enemies/survivors/surv_whimsun_0.png", "size": [104, 104],
				"dialog": [
					{"text": "Whimsun hides behind the flowers. \"i'm sorry... i hid...\"", "effect": "none"},
				],
				"battle": "whimsun_survivor", "speaker": "", "portrait": "",
				"helped_offset": Vector2(-104, 0),
				"helped_dialog": [{"text": "Whimsun lands gently on the petals. \"thank you... for not being him.\"", "effect": "none"}]},
		],
		"items": [],
		"exits": [{"rect": Rect2(26, 240, 30, 90), "to": "newhome_throne_entrance", "spawn": Vector2(570, 330), "label": "← NEW HOME"}, {"rect": Rect2(286, 448, 68, 30), "to": "corridor_box", "spawn": Vector2(70, 330), "label": "→ LAST CORRIDOR"}],
	},

	"corridor": {
		"id": "corridor",
		"chapter": 5,
		"name": "Last Corridor",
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
		"exits": [{"rect": Rect2(20, 250, 34, 80), "to": "corridor_box", "spawn": Vector2(570, 330), "label": "← LAST CORRIDOR"}],
	},
}


static func get_room(id: String) -> Dictionary:
	var r: Dictionary = {}
	if ROOMS.has(id):
		r = ROOMS[id].duplicate(true)
	elif WorldRooms.ROOMS.has(id):
		r = WorldRooms.ROOMS[id].duplicate(true)
	else:
		return {}
	# Pass 7: story pickups and one moved item, merged from Extras.
	if not r.has("items"):
		r["items"] = []
	for it in r["items"]:
		if Extras.ITEM_POS.has(str(it.get("id", ""))):
			it["pos"] = Extras.ITEM_POS[str(it.get("id", ""))]
	for ex_it in Extras.ITEMS.get(id, []):
		r["items"].append((ex_it as Dictionary).duplicate(true))
	# Pass 11: living zones (NPCs, echo flowers, zone events) for chapters 3-5.
	for ex_npc in Extras.NPCS.get(id, []):
		r["npcs"].append((ex_npc as Dictionary).duplicate(true))
	for ex_echo in Extras.ECHOES.get(id, []):
		r["echoes"].append((ex_echo as Dictionary).duplicate(true))
	return r


static func room_exists(id: String) -> bool:
	return ROOMS.has(id) or WorldRooms.ROOMS.has(id)


static func next_room(id: String) -> String:
	var i := ROOM_ORDER.find(id)
	if i >= 0 and i + 1 < ROOM_ORDER.size():
		return ROOM_ORDER[i + 1]
	return ""
