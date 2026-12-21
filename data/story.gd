class_name Story
extends RefCounted
## Chapter metadata, intro/ending narration and misc story text.

const CHAPTERS := {
	1: {"roman": "I", "title": "THE RUINS", "subtitle": "THE SILENCE", "music": "ruins"},
	2: {"roman": "II", "title": "SNOWDIN", "subtitle": "THE PARANOIA", "music": "snowdin"},
	3: {"roman": "III", "title": "WATERFALL", "subtitle": "THE TRUTH", "music": "waterfall"},
	4: {"roman": "IV", "title": "HOTLAND & THE CORE", "subtitle": "THE LAST WITNESS", "music": "hotland"},
	5: {"roman": "V", "title": "NEW HOME & THE LAST CORRIDOR", "subtitle": "THE CLASH", "music": "corridor"},
}

const OPENING_LINES := [
	{"text": "The Underground is quiet. Too quiet.", "effect": "none"},
	{"text": "Dust settles on a world that forgot how to breathe.", "effect": "glitch"},
	{"text": "You are Nova. You woke up after the story was already written. A child named Frisk cut through every chapter and left his SAVE file over the ruins of it.", "effect": "none"},
	{"text": "You did not come to hurt anyone. You have the same red soul, all the same. You just want to understand, and maybe give everyone a second chance.", "effect": "none"},
]

const ENDING_FIGHT_LINES := [
	{"text": "Frisk's knife lowers. Their HP is gone. Their SAVE file is still there, flickering under your soul.", "effect": "none"},
	{"text": "They do not look angry anymore. They look like a child who has been alone for a very long time.", "effect": "none"},
	{"text": "The Underground holds its breath. Whatever happens next is your choice.", "effect": "none"},
]

const ENDING_ERASE_LINES := [
	{"text": "You reach into the file marked FRISK and you press down.", "effect": "glitch"},
	{"text": "The timeline shivers. Then, slowly, the colour comes back.", "effect": "none"},
	{"text": "In Snowdin, a red scarf is still warm. In Waterfall, the echo flowers stop screaming.", "effect": "none"},
	{"text": "Frisk sits in the golden hall, empty. They will not be loading anything anymore.", "effect": "none"},
	{"text": "You did not kill them. You gave the Underground something better than revenge. A chance.", "effect": "none"},
	{"text": "...", "effect": "none"},
	{"text": "UNDERTALE: OVERWRITE — ENDING: THE TIMELINE IS FREE.", "effect": "none"},
]

const ENDING_RESET_LINES := [
	{"text": "You hesitate. Then you let the timeline fold back on itself.", "effect": "glitch"},
	{"text": "Everything resets. The grass turns green for a heartbeat.", "effect": "none"},
	{"text": "But his file was never overwritten. Somewhere, a knife is still in the dark.", "effect": "none"},
	{"text": "The world begins again, with both of you in it.", "effect": "glitch"},
	{"text": "...", "effect": "none"},
	{"text": "UNDERTALE: OVERWRITE — ENDING: THE RISKY RESET.", "effect": "none"},
]

const SANS_LINES := [
	{"text": "you're still here, huh.", "portrait": "sans_neutral", "speaker": "SANS", "effect": "none"},
	{"text": "i've seen that look before.", "portrait": "sans_blink", "speaker": "SANS", "effect": "none"},
	{"text": "someone else wore it better.", "portrait": "sans_neutral", "speaker": "SANS", "effect": "none"},
	{"text": "he took everything. toriel. papyrus. undyne. mettaton. asgore.", "portrait": "sans_neutral", "speaker": "SANS", "effect": "none"},
	{"text": "and i'm still here. funny how that works.", "portrait": "sans_blink", "speaker": "SANS", "effect": "none"},
	{"text": "i'm too tired to fight you. i'm too tired to fight anyone.", "portrait": "sans_neutral", "speaker": "SANS", "effect": "none"},
	{"text": "two people who refuse to die in the same room... it always ends badly.", "portrait": "sans_empty", "speaker": "SANS", "effect": "glitch"},
	{"text": "you're the second one now. he'll feel you saving. he'll come back to erase you.", "portrait": "sans_neutral", "speaker": "SANS", "effect": "none"},
	{"text": "listen. he fights like you do. the same menus. the same save.", "portrait": "sans_neutral", "speaker": "SANS", "effect": "none"},
	{"text": "when his hp gets low, he eats from his own item menu. when you hit him hard, he'll go for the load button.", "portrait": "sans_blink", "speaker": "SANS", "effect": "none"},
	{"text": "don't let him click it. and when the box breaks... reach the save button before he does.", "portrait": "sans_neutral", "speaker": "SANS", "effect": "none"},
	{"text": "overwrite is in your act menu. it's the only thing he can't read.", "portrait": "sans_neutral", "speaker": "SANS", "effect": "none"},
	{"text": "don't make me regret staying.", "portrait": "sans_empty", "speaker": "SANS", "effect": "none"},
]

const CORRIDOR_LINES := [
	{"text": "He is here.", "effect": "none"},
	{"text": "The one who took everything. The one whose save you keep pressing against.", "effect": "none"},
	{"text": "His determination presses into yours like a hand on a wound.", "effect": "glitch"},
]

const FRISK_BOSS_LINES := [
	{"text": "[FRISK] you are not supposed to be here.", "effect": "glitch"},
	{"text": "[FRISK] i earned this ending. i walked every room. i did not stop.", "effect": "glitch"},
	{"text": "[FRISK] you keep giving them hope. you keep writing over me.", "effect": "glitch"},
	{"text": "[FRISK] you are a bug in my file. i am going to delete you.", "effect": "glitch"},
]

const BOSS_PHASE2_LINES := [
	{"text": "Frisk's eyes flick to the corners of the screen. To your buttons.", "effect": "none"},
	{"text": "He is not fighting your body anymore. He is fighting your interface.", "effect": "glitch"},
]

const BOSS_PHASE3_LINES := [
	{"text": "The battle box cracks. Pieces of it fall away like glass.", "effect": "glitch"},
	{"text": "A SAVE button burns in the middle of the room. Two souls lunge for it.", "effect": "none"},
	{"text": "MOVE: ARROWS / ZQSD — WRITE: Z on the SAVE button — OVERWRITE BURST: X when DETERMINATION is full.", "effect": "none"},
]

const BOSS_VICTORY_LINES := [
	{"text": "[FRISK] ...why won't you just let me win...", "effect": "glitch"},
	{"text": "[FRISK] i did everything. i was determined. what is one more save...", "effect": "none"},
	{"text": "His soul settles. The SAVE file stops fighting.", "effect": "none"},
]
