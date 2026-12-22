class_name Story
extends RefCounted
## Chapter metadata, intro/ending narration and misc story text.

const CHAPTERS := {
	1: {"roman": "I", "title": "THE RUINS", "subtitle": "THE SILENCE", "music": "ruins", "goal": "Walk right, into the Ruins. The monsters here remember a knife."},
	2: {"roman": "II", "title": "SNOWDIN", "subtitle": "THE PARANOIA", "music": "snowdin", "goal": "Cross Snowdin. Someone is watching you from the trees."},
	3: {"roman": "III", "title": "WATERFALL", "subtitle": "THE TRUTH", "music": "waterfall", "goal": "Follow the echo flowers. They remember what Frisk did."},
	4: {"roman": "IV", "title": "HOTLAND & THE CORE", "subtitle": "THE LAST WITNESS", "music": "hotland", "goal": "Reach the CORE. The last witness is waiting at the top."},
	5: {"roman": "V", "title": "NEW HOME & THE LAST CORRIDOR", "subtitle": "THE CLASH", "music": "corridor", "goal": "Go to the Last Corridor. Frisk is waiting for you."},
}

const OPENING_LINES := [
	{"text": "The Underground is quiet. Too quiet.", "effect": "none"},
	{"text": "Dust settles on a world that forgot how to breathe.", "effect": "glitch"},
	{"text": "You are Nova. You woke up after the story was already written. A child named Frisk cut through every chapter and left his SAVE file over the ruins of it.", "effect": "none"},
	{"text": "You did not come to hurt anyone. You have the same red soul, all the same. You just want to understand, and maybe give everyone a second chance.", "effect": "none"},
	{"text": "Move with the ARROWS or WASD. Press Z / ENTER to talk, confirm and SAVE. Press X for OPTIONS. Walk right, into the Ruins.", "effect": "none"},
]

const ENDING_FIGHT_LINES := [
	{"text": "Frisk's knife lowers. His HP is gone. His SAVE file is still there, flickering under your soul.", "effect": "none"},
	{"text": "He does not look angry anymore. He looks like a child who has been alone for a very long time.", "effect": "none"},
	{"text": "The Underground holds its breath. Whatever happens next is your choice.", "effect": "none"},
]

const ENDING_ERASE_LINES := [
	{"text": "You reach into the file marked FRISK and you press down.", "effect": "glitch"},
	{"text": "The timeline shivers. Then, slowly, the colour comes back.", "effect": "none"},
	{"text": "In Snowdin, a red scarf is still warm. In Waterfall, the echo flowers stop screaming.", "effect": "none"},
	{"text": "Frisk sits in the golden hall, empty. He will not be loading anything anymore.", "effect": "none"},
	{"text": "You did not kill him. You gave the Underground something better than revenge. A chance.", "effect": "none"},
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

## Pass 7: what each NPC says when talked to again (no NPC repeats the same
## speech). Keyed by npc id; the first line of `dialog` is never shown twice.
const NPC_AGAIN := {
	"mk_rain": [
		{"text": "Monster Kid: \"I'm not scared. I'm just... practicing being scared. For later.\"", "effect": "none", "speaker": "MONSTER KID"},
	],
	"flowey_bridge": [
		{"text": "Flowey: \"Still here? The flowers aren't going anywhere. Neither am I, sadly.\"", "effect": "none", "speaker": "FLOWEY", "portrait": "flowey_neutral"},
	],
	"mk_arena": [
		{"text": "Monster Kid: \"Yo, you came back! Did you beat... no. You're just walking. That's cool too.\"", "effect": "none", "speaker": "MONSTER KID"},
	],
	"gerson_sign": [
		{"text": "The sign creaks in the damp air. \"STILL CLOSED. STILL BROWSING? GOOD.\"", "effect": "none"},
	],
	"shyren_spot": [
		{"text": "The quiet corner hums back, a little surer this time.", "effect": "none"},
	],
	"spider_bakery": [
		{"text": "The little spiders wave with four hands each. The counter is still warm.", "effect": "none"},
	],
	"mk_hotland": [
		{"text": "Monster Kid: \"Still waiting! The story can't start without someone to tell it, right?\"", "effect": "none", "speaker": "MONSTER KID"},
	],
	"alphys_monitor": [
		{"text": "Alphys: \"Still watching. S-sorry. It's nice to have something good on the screen.\"", "effect": "none", "speaker": "ALPHYS", "portrait": "alphys_neutral"},
	],
	"mettaton_poster": [
		{"text": "The poster glitters in the heat. CANCELLED, says the grey marker. LIVE, says the glitter.", "effect": "none"},
	],
	"mettaton_screen": [
		{"text": "METTATON: \"You again, darling? Wonderful! A rerun is still a show!\"", "effect": "none", "speaker": "METTATON"},
	],
	"flowey_newhome": [
		{"text": "Flowey: \"You keep coming back. It's almost like you care. Gross.\"", "effect": "none", "speaker": "FLOWEY", "portrait": "flowey_neutral"},
	],
	"family_photo": [
		{"text": "The cracked glass holds the picture together. Someone always comes back to look.", "effect": "none"},
	],
	"asgore_desk": [
		{"text": "The cold tea is still there. The note is still a promise someone meant to keep.", "effect": "none"},
	],
	"elevator_panel": [
		{"text": "The THRONE ROOM button glows, patient as ever.", "effect": "none"},
	],
	"newhome_mirror": [
		{"text": "The mirror shows the same tired, kind face. It stays.", "effect": "none"},
	],
	"sans": [
		{"text": "Sans: \"take care of yourself, kid. ...or don't.\"", "effect": "none", "speaker": "SANS", "portrait": "sans_blink"},
		{"text": "Sans: \"i'm not your brother. but i'm keeping the lights on anyway.\"", "effect": "none", "speaker": "SANS", "portrait": "sans_neutral"},
	],
	"flowey_core": [
		{"text": "Flowey: \"back again? the panels remember every name.\"", "effect": "none", "speaker": "FLOWEY", "portrait": "flowey_neutral"},
		{"text": "Flowey: \"the old lady is up there. she never learns.\"", "effect": "none", "speaker": "FLOWEY", "portrait": "flowey_neutral"},
		{"text": "\"go on. i want to see how this one ends.\"", "effect": "none", "speaker": "FLOWEY", "portrait": "flowey_neutral"},
	],
	"flowey_first": [
		{"text": "Flowey: \"you're walking the whole story again.\"", "effect": "none"},
		{"text": "Flowey: \"they all remember the knife. even the ones who hid.\"", "effect": "none"},
		{"text": "\"go on, then. second chances do not wait.\"", "effect": "none"},
	],
	"toriel_home": [
		{"text": "Toriel: \"You came back. The fire is still lit.\"", "effect": "none"},
		{"text": "\"Quiet is not the same as safe, my child.\"", "effect": "none"},
	],
	"toriel_kitchen": [
		{"text": "Toriel: \"Still hungry? Take something from the counter.\"", "effect": "none"},
		{"text": "\"I keep the oven warm for a guest who never comes down.\"", "effect": "none"},
	],
	"toriel_room": [
		{"text": "Toriel: \"Rest, if you need to. The bed is made.\"", "effect": "none"},
		{"text": "\"You have the same eyes as the last child.\"", "effect": "none"},
		{"text": "\"I did not stop them either. I am sorry.\"", "effect": "none"},
	],
	"toriel_throne": [
		{"text": "Toriel: \"This was his hall. I kept the flowers alive.\"", "effect": "none"},
		{"text": "\"When the corridor ends, he will be waiting.\"", "effect": "none"},
		{"text": "\"Choose with open eyes. A closed one started this.\"", "effect": "none"},
	],
	"sans_forest": [
		{"text": "sans: \"back already? snow is not warmer, pal.\"", "portrait": "sans_blink", "speaker": "SANS", "effect": "none"},
		{"text": "sans: \"papyrus still thinks a human can be a friend.\"", "portrait": "sans_neutral", "speaker": "SANS", "effect": "none"},
	],
	"papyrus_sentry": [
		{"text": "Papyrus: \"A HUMAN! STILL HERE! I HAVE NOT CAPTURED YOU!\"", "effect": "none"},
		{"text": "\"GOOD THINGS TAKE GREAT EFFORT! SO SANS TELLS ME!\"", "effect": "none"},
	],
	"papyrus_door": [
		{"text": "Papyrus: \"MY HOUSE IS CLEAN! THE SPAGHETTI IS HERE!\"", "effect": "none"},
		{"text": "\"A HUMAN WHO DOES NOT FIGHT IS VERY STRANGE!\"", "effect": "none"},
	],
	"papyrus_home": [
		{"text": "Papyrus: \"ONE DAY WE SHOULD MAKE SPAGHETTI TOGETHER.\"", "effect": "none"},
		{"text": "\"SANS SAYS YOU CANNOT SAVE EVERYONE. HE SAYS A LOT.\"", "effect": "none"},
	],
	"sans_kitchen": [
		{"text": "sans: \"i'm not much of a cook. neither is he.\"", "portrait": "sans_neutral", "speaker": "SANS", "effect": "none"},
		{"text": "sans: \"don't tell him i said that. it's a secret.\"", "portrait": "sans_blink", "speaker": "SANS", "effect": "none"},
	],
	"sans_room": [
		{"text": "sans: \"my room. the sock goes on the floor.\"", "portrait": "sans_blink", "speaker": "SANS", "effect": "none"},
		{"text": "sans: \"it's a system. don't judge me, kid.\"", "portrait": "sans_neutral", "speaker": "SANS", "effect": "none"},
	],
	"sans_telescope": [
		{"text": "sans: \"you can see the whole Underground from here.\"", "portrait": "sans_neutral", "speaker": "SANS", "effect": "none"},
		{"text": "sans: \"mostly it looks tired. stars, though.\"", "portrait": "sans_blink", "speaker": "SANS", "effect": "none"},
		{"text": "sans: \"he never stopped to look. maybe that's it.\"", "portrait": "sans_neutral", "speaker": "SANS", "effect": "none"},
	],
	"sans_box": [
		{"text": "sans: \"a box. it's closed. i'm a busy skeleton.\"", "portrait": "sans_blink", "speaker": "SANS", "effect": "none"},
		{"text": "sans: \"go on. he's down the hall. I'll keep the lights on.\"", "portrait": "sans_neutral", "speaker": "SANS", "effect": "none"},
	],
	"statue": [
		{"text": "The statue hums a tune you almost remember.", "effect": "none"},
		{"text": "A ribbon hangs on it. The name \"Shyren\" is carved below.", "effect": "none"},
	],
	"lab_entry": [
		{"text": "The lab is dark. Five names glow on the screens.", "effect": "none"},
		{"text": "Each name is crossed out. A note says: \"I'm sorry.\"", "effect": "none"},
	],
	"dummy_throne": [
		{"text": "The training dummy does not move.", "effect": "none"},
		{"text": "Someone practiced here for a fight that mattered.", "effect": "none"},
	],
	"frisk_will": [
		{"text": "Frisk's will: \"...you keep stopping to listen.\"", "effect": "glitch"},
		{"text": "Frisk's will: \"he never did. saving them is a start.\"", "effect": "none"},
	],
	"froggit_ruins": [
		{"text": "Froggit is calmer now. It hops aside to let you pass.", "effect": "none"},
	],
	"migosp_snowdin": [
		{"text": "Migosp smiles shyly. \"not him. you're not him.\"", "effect": "none"},
	],
	"loox_waterfall": [
		{"text": "Loox: \"you did not cut me. i did not expect that.\"", "effect": "none"},
	],
	"vegetoid_hotland": [
		{"text": "Vegetoid's roots sway happily. \"not dinner. good.\"", "effect": "none"},
	],
	"moldsmal_core": [
		{"text": "Moldsmal hums against the pipe. \"warm. good.\"", "effect": "none"},
	],
	"whimsun_throne": [
		{"text": "Whimsun: \"the flowers are soft. i can land here.\"", "effect": "none"},
	],
	"scarf": [
		{"text": "The red scarf is warm. It does not feel empty.", "effect": "none"},
		{"text": "It smells of snow and old courage.", "effect": "none"},
	],
}
