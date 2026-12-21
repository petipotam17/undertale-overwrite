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
