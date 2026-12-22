class_name Enemies
extends RefCounted
## Secondary monsters (survivors of Frisk's run) and their attack patterns.
## Attacks: every survivor has his own pair of patterns.
## "wobble" (erratic memory bullets), "tears" (falling memory rain),
## "slash_memory" (memory of Frisk's knife slash), "flutter" (fast zigzag fall),
## "flies" (Froggit: small darts from the edges), "hop" (Froggit: green arcs across
## the floor), "steps" (Migosp: marching lane wall with one gap), "roots"
## (Vegetoid: slow columns rising from the floor), "bubbles" (Moldsmal: big slow
## bubbles drifting up).

const KILL_WORDS := {"toriel": "TORIEL", "papyrus": "PAPYRUS", "undyne": "UNDYNE", "mettaton": "METTATON", "asgore": "ASGORE"}

const ENEMIES := {
	"froggit_survivor": {
		"name": "FROGGIT",
		"sprite": "res://assets/battle/enemies/survivors/surv_froggit_0.png",
		"sprite2": "res://assets/battle/enemies/survivors/surv_froggit_1.png",
		"hp": 40, "atk": 3, "def": 0, "xp": 10,
		"intro": "* FROGGIT blocks the way, trembling.",
		"check": "* FROGGIT — ATK 3 DEF 0. It keeps glancing at the exit.",
		"talk": ["Froggit is shaking. It will not meet your eyes."],
		"overwrite_line": "* You reach into the memory and overwrite the pain. Froggit stops shaking.",
				"spares_needed": 2, "acts": ["Compliment"],
		"act_lines": {"Compliment": "* You tell Froggit it is brave for standing here. It stops shaking a little."},
		"attack_lines": [
			"Froggit remembers a knife. It does not want to remember.",
			"Memories fly out of Froggit like startled flies.",
		],
		"attacks": ["flies", "hop"],
		"attack_duration": 7.0,
		"spare_line": "* You spared FROGGIT. It breathes again.",
		"kill_line": "* You cut FROGGIT down. Its dust joins the rest.",
		"helped_id": "froggit_ruins",
	},
	"migosp_survivor": {
		"name": "MIGOSP",
		"sprite": "res://assets/battle/enemies/survivors/surv_migosp_0.png",
		"sprite2": "res://assets/battle/enemies/survivors/surv_migosp_0.png",
		"hp": 45, "atk": 4, "def": 0, "xp": 12,
		"intro": "* MIGOSP heard your footsteps and froze.",
		"check": "* MIGOSP — ATK 4 DEF 0. It thinks every step is the first human coming back.",
		"talk": ["Migosp whispers: \"not him not him not him\""],
		"overwrite_line": "* You overwrite the sound of footsteps in its head. Migosp opens its eyes.",
				"spares_needed": 2, "acts": ["Hum"],
		"act_lines": {"Hum": "* You hum a slow tune. Migosp's marching footsteps stop."},
		"attack_lines": [
			"Migosp panics. Its memories swarm erratically.",
			"Migosp hears a knife being drawn.",
		],
		"attacks": ["steps", "slash_memory"],
		"attack_duration": 7.5,
		"spare_line": "* You spared MIGOSP. It stops hiding.",
		"kill_line": "* You cut MIGOSP down. The footsteps go quiet.",
		"helped_id": "migosp_snowdin",
	},
	"loox_survivor": {
		"name": "LOOX",
		"sprite": "res://assets/battle/enemies/survivors/surv_loox_0.png",
		"sprite2": "res://assets/battle/enemies/survivors/surv_loox_1.png",
		"hp": 55, "atk": 4, "def": 0, "xp": 14,
		"intro": "* LOOX will not look at you.",
		"check": "* LOOX — ATK 4 DEF 0. It saw what happened to everyone. It does not want to see anything again.",
		"talk": ["Loox: \"don't look at me. i saw it. i saw all of it.\""],
		"overwrite_line": "* You overwrite the image burned into Loox's eye. It finally looks at you.",
				"spares_needed": 2, "acts": ["Don't Look"],
		"act_lines": {"Don't Look": "* You look at the ceiling instead. Loox peeks at you, relieved."},
		"attack_lines": [
			"Loox weeps. Its memories fall like rain.",
			"Loox remembers the hall. The knife marks the walls.",
		],
		"attacks": ["tears", "slash_memory"],
		"attack_duration": 7.8,
		"spare_line": "* You spared LOOX. It finally looks at you.",
		"kill_line": "* You cut LOOX down. It did not look away in the end.",
		"helped_id": "loox_waterfall",
	},
	"vegetoid_survivor": {
		"name": "VEGETOID",
		"sprite": "res://assets/battle/enemies/survivors/surv_vegetoid_0.png",
		"sprite2": "res://assets/battle/enemies/survivors/surv_vegetoid_1.png",
		"hp": 50, "atk": 4, "def": 0, "xp": 14,
		"intro": "* VEGETOID grew around the CORE door and refuses to move.",
		"check": "* VEGETOID — ATK 4 DEF 0. It feeds on the heat. It is still hungry for a kinder world.",
		"talk": ["Vegetoid: \"dinner...? no. no more dinner.\""],
		"overwrite_line": "* You overwrite the hunger. Vegetoid's roots loosen.",
				"spares_needed": 3, "acts": ["Feed"],
		"act_lines": {"Feed": "* You offer Vegetoid a memory of sunlight. It chews slowly."},
		"attack_lines": [
			"Vegetoid spits out memories of being eaten alive.",
			"Vegetoid remembers the knife. Sharp. Fast.",
		],
		"attacks": ["roots", "wobble"],
		"attack_duration": 7.2,
		"spare_line": "* You spared VEGETOID. It lets the CORE door open.",
		"kill_line": "* You cut VEGETOID down. Its roots curl up in the heat.",
		"helped_id": "vegetoid_hotland",
	},
	"moldsmal_survivor": {
		"name": "MOLDSMAL",
		"sprite": "res://assets/battle/enemies/survivors/surv_moldsmal_0.png",
		"sprite2": "res://assets/battle/enemies/survivors/surv_moldsmal_1.png",
		"hp": 60, "atk": 4, "def": 0, "xp": 16,
		"intro": "* MOLDSMAL oozes out of the CORE vent, leaving a green trail.",
		"check": "* MOLDSMAL — ATK 4 DEF 0. It hid in the cooling pipes when the hall went quiet. The heat scarred it.",
		"talk": ["Moldsmal wobbles. A scar runs across its back where a blade touched it.", "Moldsmal: \"...not dinner. not dust. just... warm.\""],
		"overwrite_line": "* You overwrite the scar in its memory. Moldsmal jiggles, almost like a laugh.",
				"spares_needed": 2, "acts": ["Flirt"],
		"act_lines": {"Flirt": "* You wiggle at Moldsmal. It wiggles back, glowing."},
		"attack_lines": [
			"Moldsmal remembers being cut. It throws the memory back at you.",
			"Drops of memory rain down from the pipes above.",
		],
		"attacks": ["bubbles", "tears"],
		"attack_duration": 8.0,
		"spare_line": "* You spared MOLDSMAL. It oozes back toward the warm pipes.",
		"kill_line": "* You cut MOLDSMAL down. Green dust mixes with the steam.",
		"helped_id": "moldsmal_core",
	},
	"whimsun_survivor": {
		"name": "WHIMSUN",
		"sprite": "res://assets/battle/enemies/survivors/surv_whimsun_0.png",
		"sprite2": "res://assets/battle/enemies/survivors/surv_whimsun_1.png",
		"hp": 45, "atk": 4, "def": 0, "xp": 14,
		"intro": "* WHIMSUN flutters above the golden flowers, too scared to land.",
		"check": "* WHIMSUN — ATK 4 DEF 0. It survived because it hid behind the throne. It cries when it flies.",
		"talk": ["Whimsun: \"i'm sorry... i'm sorry i hid... i should have helped...\"", "Whimsun's wings fold. It waits for a blow that does not come."],
		"overwrite_line": "* You overwrite the guilt. Whimsun's wings open, light as paper.",
				"spares_needed": 2, "acts": ["Reassure"],
		"act_lines": {"Reassure": "* You tell Whimsun it is okay to land. Its wings slow down."},
		"attack_lines": [
			"Whimsun panics. Its memories flutter down like torn paper.",
			"A memory of the knife flickers between its wings.",
		],
		"attacks": ["flutter", "flies"],
		"attack_duration": 8.5,
		"spare_line": "* You spared WHIMSUN. It lands on the flowers, finally breathing.",
		"kill_line": "* You cut WHIMSUN down. Pale dust settles on the petals.",
		"helped_id": "whimsun_throne",
	},
}


static func get_enemy(id: String) -> Dictionary:
	# Pass P2: the random-encounter roster (scared monsters) lives in data/roster.gd.
	if Roster.SCARED.has(id):
		return Roster.get_scared(id)
	if not ENEMIES.has(id):
		return {}
	return ENEMIES[id].duplicate(true)


static func enemy_ids() -> Array:
	var ids: Array = ENEMIES.keys()
	for k in Roster.SCARED.keys():
		if not ids.has(k):
			ids.append(k)
	return ids


static func roster_ids() -> Array:
	return Roster.ids()
