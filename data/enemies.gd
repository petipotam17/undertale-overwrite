class_name Enemies
extends RefCounted
## Secondary monsters (survivors of Frisk's run) and their attack patterns.
## Attacks: "wobble" (erratic memory bullets), "tears" (falling memory rain),
## "slash_memory" (memory of Frisk's knife slash).

const KILL_WORDS := {"toriel": "TORIEL", "papyrus": "PAPYRUS", "undyne": "UNDYNE", "mettaton": "METTATON", "asgore": "ASGORE"}

const ENEMIES := {
	"froggit_survivor": {
		"name": "FROGGIT",
		"sprite": "res://assets/battle/enemies/spr_froggit_0.png",
		"sprite2": "res://assets/battle/enemies/spr_froggit_1.png",
		"hp": 40, "atk": 3, "def": 0,
		"intro": "* FROGGIT blocks the way, trembling.",
		"check": "* FROGGIT — ATK 3 DEF 0. It keeps glancing at the exit.",
		"talk": ["Froggit is shaking. It will not meet your eyes."],
		"overwrite_line": "* You reach into the memory and overwrite the pain. Froggit stops shaking.",
		"attack_lines": [
			"Froggit remembers a knife. It does not want to remember.",
			"Memories fly out of Froggit like startled flies.",
		],
		"attacks": ["wobble", "tears"],
		"attack_duration": 7.0,
		"spare_line": "* You spared FROGGIT. It breathes again.",
		"kill_line": "* You cut FROGGIT down. Its dust joins the rest.",
		"helped_id": "froggit_ruins",
	},
	"migosp_survivor": {
		"name": "MIGOSP",
		"sprite": "res://assets/battle/enemies/spr_migosp_0.png",
		"sprite2": "res://assets/battle/enemies/spr_migosp_0.png",
		"hp": 45, "atk": 4, "def": 0,
		"intro": "* MIGOSP heard your footsteps and froze.",
		"check": "* MIGOSP — ATK 4 DEF 0. It thinks every step is the first human coming back.",
		"talk": ["Migosp whispers: \"not him not him not him\""],
		"overwrite_line": "* You overwrite the sound of footsteps in its head. Migosp opens its eyes.",
		"attack_lines": [
			"Migosp panics. Its memories swarm erratically.",
			"Migosp hears a knife being drawn.",
		],
		"attacks": ["wobble", "slash_memory"],
		"attack_duration": 7.5,
		"spare_line": "* You spared MIGOSP. It stops hiding.",
		"kill_line": "* You cut MIGOSP down. The footsteps go quiet.",
		"helped_id": "migosp_snowdin",
	},
	"loox_survivor": {
		"name": "LOOX",
		"sprite": "res://assets/battle/enemies/spr_loox_0.png",
		"sprite2": "res://assets/battle/enemies/spr_loox_1.png",
		"hp": 55, "atk": 4, "def": 0,
		"intro": "* LOOX will not look at you.",
		"check": "* LOOX — ATK 4 DEF 0. It saw what happened to everyone. It does not want to see anything again.",
		"talk": ["Loox: \"don't look at me. i saw it. i saw all of it.\""],
		"overwrite_line": "* You overwrite the image burned into Loox's eye. It finally looks at you.",
		"attack_lines": [
			"Loox weeps. Its memories fall like rain.",
			"Loox remembers the hall. The knife marks the walls.",
		],
		"attacks": ["tears", "slash_memory"],
		"attack_duration": 8.0,
		"spare_line": "* You spared LOOX. It finally looks at you.",
		"kill_line": "* You cut LOOX down. It did not look away in the end.",
		"helped_id": "loox_waterfall",
	},
	"vegetoid_survivor": {
		"name": "VEGETOID",
		"sprite": "res://assets/battle/enemies/spr_vegetoid_1.png",
		"sprite2": "res://assets/battle/enemies/spr_vegetoid_0.png",
		"hp": 50, "atk": 4, "def": 0,
		"intro": "* VEGETOID grew around the CORE door and refuses to move.",
		"check": "* VEGETOID — ATK 4 DEF 0. It feeds on the heat. It is still hungry for a kinder world.",
		"talk": ["Vegetoid: \"dinner...? no. no more dinner.\""],
		"overwrite_line": "* You overwrite the hunger. Vegetoid's roots loosen.",
		"attack_lines": [
			"Vegetoid spits out memories of being eaten alive.",
			"Vegetoid remembers the knife. Sharp. Fast.",
		],
		"attacks": ["tears", "wobble"],
		"attack_duration": 7.5,
		"spare_line": "* You spared VEGETOID. It lets the CORE door open.",
		"kill_line": "* You cut VEGETOID down. Its roots curl up in the heat.",
		"helped_id": "vegetoid_hotland",
	},
}


static func get_enemy(id: String) -> Dictionary:
	if not ENEMIES.has(id):
		return {}
	return ENEMIES[id].duplicate(true)


static func enemy_ids() -> Array:
	return ENEMIES.keys()
