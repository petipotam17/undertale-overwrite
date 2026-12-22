class_name Extras
extends RefCounted
## Pass 7 additions merged into rooms by Rooms.get_room(): two story pickups that
## existed in the text but had no object on screen, and one moved item so it no
## longer overlaps Vegetoid in Hotland. No new art: existing item icons only.

const ITEMS := {
	"ruins_toriel_kitchen": [
		{"id": "kitchen_pie", "pos": Vector2(250, 336), "name": "Butterscotch Pie", "texture": "res://assets/battle/items/icon_pie.png",
			"lines": [
				{"text": "A butterscotch-cinnamon pie cools on the counter. Still warm.", "effect": "none"},
				{"text": "Toriel baked it for a guest who never sat down to eat.", "effect": "none"},
				{"text": "You take the butterscotch pie.", "effect": "none"},
			]},
	],
	"snowdin_spaghetti": [
		{"id": "spaghetti_pickup", "pos": Vector2(320, 336), "name": "Instant Noodles", "texture": "res://assets/battle/items/icon_noodles.png",
			"lines": [
				{"text": "A plate of cold spaghetti sits on a small table. Papyrus made it.", "effect": "none"},
				{"text": "The note next to it reads: \"FOR A HUMAN FRIEND (OR ANYONE).\"", "effect": "none"},
				{"text": "You take the instant noodles.", "effect": "none"},
			]},
	],
}

## Noodles used to sit 19 px from Vegetoid, so the wrong target was selected.
const ITEM_POS := {
	"noodles": Vector2(246, 352),
}

## Pass 11: bring Waterfall, Hotland/CORE and New Home back to life. Only existing
## sprites and portraits (Flowey, Monster Kid, Sans, Papyrus, Toriel, dummy, the
## survivors, alphys_neutral) and text-only scenery (signs, screens, mirrors).
## Merged into each room by Rooms.get_room().
const NPCS := {
	# --- Chapter 3: Waterfall ---
	"waterfall_rain_room": [
		{"id": "mk_rain", "name": "Monster Kid", "pos": Vector2(430, 340), "texture": "res://assets/overworld/chars/monster_kid.png", "size": [44, 58],
			"speaker": "MONSTER KID",
			"dialog": [
				{"text": "Yo... you're not Frisk, right? ...Right?", "effect": "none", "speaker": "MONSTER KID"},
				{"text": "Undyne told me to hide here. She said the human was done playing nice.", "effect": "none", "speaker": "MONSTER KID"},
				{"text": "If you see her... tell her I'm okay. I'm gonna be a hero too, someday.", "effect": "none", "speaker": "MONSTER KID"},
			]},
	],
	"waterfall_bridge_seed": [
		{"id": "flowey_bridge", "name": "Flowey", "pos": Vector2(460, 332), "texture": "res://assets/overworld/chars/flowey.png", "size": [50, 50],
			"speaker": "FLOWEY", "portrait": "flowey_neutral",
			"dialog": [
				{"text": "Howdy! Funny place for a bridge, huh? It already grew once. Then someone cut it.", "effect": "none", "speaker": "FLOWEY", "portrait": "flowey_neutral"},
				{"text": "The echo flowers saw everything. They won't stop talking about the kid with the knife.", "effect": "glitch", "speaker": "FLOWEY", "portrait": "flowey_neutral"},
				{"text": "Go on. Listen to them. Maybe you'll learn something he never did.", "effect": "none", "speaker": "FLOWEY", "portrait": "flowey_neutral"},
			]},
	],
	"waterfall_undyne": [
		{"id": "mk_arena", "name": "Monster Kid", "pos": Vector2(450, 336), "texture": "res://assets/overworld/chars/monster_kid.png", "size": [44, 58],
			"speaker": "MONSTER KID",
			"dialog": [
				{"text": "This is where Undyne trains. Or... trained. She was always yelling. I liked it.", "effect": "none", "speaker": "MONSTER KID"},
				{"text": "She's not here now. Nobody is, except that red flicker over there.", "effect": "glitch", "speaker": "MONSTER KID"},
				{"text": "You're still walking right. That's what heroes do, right? ...Right?", "effect": "none", "speaker": "MONSTER KID"},
			]},
	],
	"waterfall_gerson": [
		{"id": "gerson_sign", "name": "Gerson's Sign", "pos": Vector2(400, 330), "texture": "", "size": [20, 30], "drawn": "scenery", "label": "READ", "speaker": "", "portrait": "", "stability": 2.0,
			"dialog": [
				{"text": "A crooked sign reads: GERSON'S SHOP — SHELLS, SWORDS, AND HONEST OPINIONS.", "effect": "none"},
				{"text": "\"SHOP CLOSED. OLD MAN GONE FISHIN'. NOTHING LEFT TO SELL TO A KID WITH A KNIFE.\"", "effect": "glitch"},
				{"text": "Under it, in smaller letters: \"You're not him. Browsing is free.\"", "effect": "none"},
			]},
	],
	"waterfall_shyren": [
		{"id": "shyren_spot", "name": "Quiet Corner", "pos": Vector2(380, 340), "texture": "", "size": [20, 30], "drawn": "scenery", "label": "LISTEN", "speaker": "", "portrait": "", "stability": 2.0,
			"dialog": [
				{"text": "The room is shaped for singing. A single flower by the water hums a shy scale.", "effect": "none"},
				{"text": "Shyren used to sing here, if someone hummed along. The water kept her voice, a little.", "effect": "none"},
				{"text": "You hum one note. The flower answers. Nothing more is needed.", "effect": "none"},
			]},
	],
	# --- Chapter 4: Hotland and the CORE ---
	"hotland_spider": [
		{"id": "spider_bakery", "name": "Spider Bake Sale", "pos": Vector2(410, 330), "texture": "", "size": [20, 30], "drawn": "scenery", "label": "READ", "speaker": "", "portrait": "", "stability": 2.0,
			"dialog": [
				{"text": "A tiny sign: SPIDER BAKE SALE — DONUTS, CROISSANTS, AND ONE LONELY CUP OF CIDER.", "effect": "none"},
				{"text": "The counter is clean. A family of little spiders keeps it open out of habit.", "effect": "none"},
				{"text": "As you leave, one of them tucks a warm croissant into your pocket.", "effect": "none"},
			]},
	],
	"hotland_bad_opinion": [
		{"id": "mk_hotland", "name": "Monster Kid", "pos": Vector2(440, 336), "texture": "res://assets/overworld/chars/monster_kid.png", "size": [44, 58],
			"speaker": "MONSTER KID",
			"dialog": [
				{"text": "Yo! Hotland's kinda scary, huh? The floor is literally lava.", "effect": "none", "speaker": "MONSTER KID"},
				{"text": "I saw a poster for Mettaton's show in the lab. He's still advertising. Nobody told him.", "effect": "none", "speaker": "MONSTER KID"},
				{"text": "I'm gonna wait here for the others. Someone has to tell them the story.", "effect": "none", "speaker": "MONSTER KID"},
			]},
	],
	"hotland_lab": [
		{"id": "alphys_monitor", "name": "Monitor", "pos": Vector2(420, 344), "texture": "", "size": [20, 30], "drawn": "scenery", "label": "TALK", "speaker": "ALPHYS", "portrait": "alphys_neutral", "stability": 4.0,
			"dialog": [
				{"text": "O-oh! The cameras... I mean, h-hi. S-sorry, I'm not really supposed to talk to the overworld.", "effect": "none", "speaker": "ALPHYS", "portrait": "alphys_neutral"},
				{"text": "I watched Frisk from here. Every room. I made a list. B-by the end the list only had one name on it.", "effect": "none", "speaker": "ALPHYS", "portrait": "alphys_neutral"},
				{"text": "I couldn't stop him. I just... saved the footage. That's what scientists do, right? Keep the data.", "effect": "none", "speaker": "ALPHYS", "portrait": "alphys_neutral"},
				{"text": "You're different. You keep stopping to look at things. ...Thank you for looking.", "effect": "none", "speaker": "ALPHYS", "portrait": "alphys_neutral"},
			]},
	],
	"hotland_core_view": [
		{"id": "mettaton_poster", "name": "Poster", "pos": Vector2(400, 330), "texture": "", "size": [20, 30], "drawn": "scenery", "label": "READ", "speaker": "", "portrait": "", "stability": 2.0,
			"dialog": [
				{"text": "An enormous poster: METTATON, LIVE FROM THE CORE! LIGHTS. CAMERA. DETERMINATION!", "effect": "none"},
				{"text": "Someone has crossed out LIVE and written CANCELLED in grey marker. The glitter is still on.", "effect": "none"},
				{"text": "\"A star does not stop shining just because the audience is gone.\" — M.", "effect": "none"},
			]},
	],
	"core_lobby": [
		{"id": "mettaton_screen", "name": "Screen", "pos": Vector2(440, 330), "texture": "", "size": [20, 30], "drawn": "scenery", "label": "TALK", "speaker": "METTATON", "portrait": "", "stability": 3.0,
			"dialog": [
				{"text": "MTT NEWS: BREAKING! The human has STILL not reached the top of the CORE! Stay tuned!", "effect": "none", "speaker": "METTATON"},
				{"text": "A pause. The screen flickers. \"...well, darling. The audience is awfully quiet tonight.\"", "effect": "none", "speaker": "METTATON"},
				{"text": "\"If you're out there, whoever you are: walk a little straighter. Nobody's watching. Be wonderful anyway.\"", "effect": "none", "speaker": "METTATON"},
			]},
	],
	# --- Chapter 5: New Home ---
	"newhome_foyer": [
		{"id": "flowey_newhome", "name": "Flowey", "pos": Vector2(450, 330), "texture": "res://assets/overworld/chars/flowey.png", "size": [50, 50],
			"speaker": "FLOWEY", "portrait": "flowey_neutral",
			"dialog": [
				{"text": "Howdy. Don't get comfortable. This house is a graveyard with good furniture.", "effect": "glitch", "speaker": "FLOWEY", "portrait": "flowey_neutral"},
				{"text": "The goat king is gone. The flowers are the only ones who stayed. Funny, huh?", "effect": "none", "speaker": "FLOWEY", "portrait": "flowey_neutral"},
				{"text": "The old lady's up in the throne room. She keeps watering them. She thinks it helps.", "effect": "none", "speaker": "FLOWEY", "portrait": "flowey_neutral"},
			]},
	],
	"newhome_living": [
		{"id": "family_photo", "name": "Family Photo", "pos": Vector2(330, 320), "texture": "", "size": [20, 30], "drawn": "scenery", "label": "READ", "speaker": "", "portrait": "", "stability": 2.0,
			"dialog": [
				{"text": "A frame on the mantel: two young humans and a tall figure with a kind face. The glass is cracked from the inside.", "effect": "none"},
				{"text": "Nobody dusted it. The room has been waiting a long time for someone to come home.", "effect": "none"},
			]},
	],
	"newhome_asgore_room": [
		{"id": "asgore_desk", "name": "Desk", "pos": Vector2(330, 330), "texture": "", "size": [20, 30], "drawn": "scenery", "label": "READ", "speaker": "", "portrait": "", "stability": 2.0,
			"dialog": [
				{"text": "A big chair, a desk, and a diary with the last page torn out.", "effect": "none"},
				{"text": "The desk still holds a cup of cold tea and a note: \"Forgive me. I will try to be better today.\"", "effect": "none"},
			]},
	],
	"newhome_elevator": [
		{"id": "elevator_panel", "name": "Elevator Panel", "pos": Vector2(390, 330), "texture": "", "size": [20, 30], "drawn": "scenery", "label": "READ", "speaker": "", "portrait": "", "stability": 1.0,
			"dialog": [
				{"text": "The elevator panel has one button still lit: THRONE ROOM.", "effect": "none"},
				{"text": "Someone pressed it so many times the lettering wore off.", "effect": "none"},
			]},
	],
	"newhome_the_end": [
		{"id": "newhome_mirror", "name": "Mirror", "pos": Vector2(330, 330), "texture": "", "size": [20, 30], "drawn": "scenery", "label": "READ", "speaker": "", "portrait": "", "stability": 2.0,
			"dialog": [
				{"text": "A tall mirror in the hall. It shows you, and only you.", "effect": "none"},
				{"text": "Frisk's reflection used to stand here too. It is not angry. It is just tired.", "effect": "none"},
			]},
	],
}

## Extra echo flowers (listen points) for chapters 3-5.
const ECHOES := {
	"waterfall_raft": [
		{"id": "echo_napstablook", "pos": Vector2(330, 300), "kind": "flower",
			"lines": [
				{"text": "[NAPBSTABLOOK'S ECHO] ...oh... you came to the water...", "effect": "glitch"},
				{"text": "[NAPBSTABLOOK'S ECHO] ...i'm not crying for the ones who are gone...", "effect": "glitch"},
				{"text": "[NAPBSTABLOOK'S ECHO] ...i'm crying because you stopped. ...that's all.", "effect": "none"},
			],
			"hint": "", "ghost": {"pos": Vector2(300, 292), "slash": false}},
	],
	"core_sages_path": [
		{"id": "echo_sages", "pos": Vector2(340, 320), "kind": "rift",
			"lines": [
				{"text": "[GHOST] The sages wrote the prophecy on this wall. Every name is crossed out but one.", "effect": "glitch"},
				{"text": "[GHOST] A human angel... the Underground's hope... it never said anything about him coming back.", "effect": "glitch"},
				{"text": "[GHOST] He walked past this glyph without reading it. Keep reading.", "effect": "none"},
			],
			"hint": "", "ghost": {"pos": Vector2(310, 312), "slash": false}},
	],
	"newhome_hallway": [
		{"id": "echo_hall", "pos": Vector2(360, 330), "kind": "flower",
			"lines": [
				{"text": "[GHOST] The hall remembers two children running down it. The echo runs the other way now.", "effect": "glitch"},
				{"text": "[GHOST] One of them made it out. The other made it everywhere.", "effect": "glitch"},
			],
			"hint": "", "ghost": {"pos": Vector2(330, 322), "slash": false}},
	],
}

## Pass 11: one scripted zone event per hollow chapter (3, 4, 5). Each fires once
## on room entry, sets a saved flag and is written to the checkpoint.
const ROOM_EVENTS := {
	"waterfall_bridge": {
		"flag": "ev_water_bridge", "stability": 3.0,
		"lines": [
			{"text": "The bridge of glowing seeds is gone. The planks under your feet are old stone.", "effect": "none"},
			{"text": "A ribbon drifts in the water toward the castle. The echo flowers on the bank turn their heads.", "effect": "none"},
			{"text": "Something down here is listening. For once, it does not sound angry.", "effect": "glitch"},
		]},
	"hotland_magma": {
		"flag": "ev_hot_magma", "stability": 3.0,
		"lines": [
			{"text": "The heat rolls over the walkway in waves.", "effect": "none"},
			{"text": "Far below, something in the lava blinks once — slow, patient, like an eye.", "effect": "glitch"},
			{"text": "Then the floor cools by one degree. A small kindness.", "effect": "none"},
		]},
	"newhome_hallway": {
		"flag": "ev_newhome_hall", "stability": 4.0,
		"lines": [
			{"text": "For one step, someone is standing at the end of the hall.", "effect": "glitch"},
			{"text": "A striped shirt. A knife. Frisk.", "effect": "glitch"},
			{"text": "You blink. The hall is empty. Only the carpet remembers his footsteps.", "effect": "none"},
		]},
}
