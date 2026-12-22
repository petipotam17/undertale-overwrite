extends Node
## Global player state for one run of UNDERTALE: OVERWRITE.
## The persisted copy of this state lives in SaveConflict.player_save.

signal state_changed

const START_MAX_HP := 20
const ITEM_DEFS := {
	"Monster Candy": {"heal": 10, "desc": "It's a candy. Heals 10 HP."},
	"Butterscotch Pie": {"heal": 99, "desc": "Heals all HP."},
	"Instant Noodles": {"heal": 15, "desc": "Heals 15 HP."},
	"Sea Tea": {"heal": 8, "desc": "Heals 8 HP."},
	"Burnt Pie": {"heal": 6, "desc": "It tastes like ash. Heals 6 HP."},
}

var player_name := "You"
var lv := 1
## EXP thresholds per LV: LV 2 at 10 EXP, LV 3 at 30, LV 4 at 60, LV 5 at 100...
const XP_TABLE := [0, 10, 30, 60, 100, 150, 210, 280, 360, 450, 550, 660, 780, 910, 1050, 1200]
var xp := 0
var hp := 20
var max_hp := 20
var items: Array = []
var chapter := 1
var current_room := "ruins_entry"
var helped: Array = []       # ids of monsters helped / spared
var echoes_found: Array = [] # ids of timeline echoes watched
var flags: Dictionary = {}
var play_time := 0.0
var time_running := false
var deaths := 0
var boss_phase := 1
var ending := ""
## Pass P2: random encounters. kills_total is the global kill counter (all
## zones), kills_zones the count per zone. Both are persisted in the save file
## and drive the spawn rate (see Encounters and docs/ENCOUNTERS.md).
var kills_total := 0
var kills_zones: Dictionary = {}
## Monsters met recently: [{"id": String, "rooms": int}] - a monster cannot come
## back before this many rooms and before Encounters.RECENT other encounters.
var enc_recent: Array = []
## Random encounters can be switched off (walktest, playtest tour, --no-encounters).
var encounters_enabled := true
## Where the game restarts after a death.
## {"mode": "overworld", "room": String, "spawn": Vector2, "boss_phase": int}
var checkpoint: Dictionary = {}


func _ready() -> void:
	checkpoint = _default_checkpoint()


func _process(delta: float) -> void:
	if time_running:
		play_time += delta


func _default_checkpoint() -> Dictionary:
	return {"mode": "overworld", "room": "ruins_entry", "spawn": Vector2(320, 92), "boss_phase": 1}


func new_run() -> void:
	player_name = "You"
	lv = 1
	xp = 0
	max_hp = START_MAX_HP
	hp = max_hp
	items = ["Monster Candy", "Monster Candy", "Sea Tea"]
	chapter = 1
	current_room = "ruins_entry"
	helped = []
	echoes_found = []
	flags = {}
	play_time = 0.0
	deaths = 0
	boss_phase = 1
	ending = ""
	kills_total = 0
	kills_zones = {}
	enc_recent = []
	checkpoint = _default_checkpoint()
	SaveConflict.reset_for_new_game()
	SaveConflict.sync_from_state(Vector2(320, 92))
	SaveConflict.write_player_save()
	state_changed.emit()


func to_save_dict(pos: Vector2 = Vector2.ZERO) -> Dictionary:
	return {
		"name": player_name,
		"lv": lv,
		"xp": xp,
		"hp": hp,
		"max_hp": max_hp,
		"items": items.duplicate(),
		"chapter": chapter,
		"room": current_room,
		"pos": [pos.x, pos.y],
		"helped": helped.duplicate(),
		"echoes": echoes_found.duplicate(),
		"flags": flags.duplicate(true),
		"play_time": play_time,
		"deaths": deaths,
		"checkpoint": {
			"mode": checkpoint.get("mode", "overworld"),
			"room": checkpoint.get("room", "ruins_entry"),
			"spawn": [checkpoint.get("spawn", Vector2(320, 92)).x, checkpoint.get("spawn", Vector2(320, 92)).y],
			"boss_phase": int(checkpoint.get("boss_phase", 1)),
		},
		"ending": ending,
		"kills_total": kills_total,
		"kills_zones": kills_zones.duplicate(true),
		"enc_recent": enc_recent.duplicate(true),
	}


func apply_save_dict(d: Dictionary) -> void:
	player_name = str(d.get("name", "You"))
	lv = int(d.get("lv", 1))
	xp = int(d.get("xp", 0))
	max_hp = int(d.get("max_hp", START_MAX_HP))
	hp = clampi(int(d.get("hp", max_hp)), 1, max_hp)
	items = Array(d.get("items", ["Monster Candy", "Monster Candy", "Sea Tea"])).duplicate()
	chapter = int(d.get("chapter", 1))
	current_room = str(d.get("room", "ruins_entry"))
	helped = Array(d.get("helped", [])).duplicate()
	echoes_found = Array(d.get("echoes", [])).duplicate()
	flags = Dictionary(d.get("flags", {})).duplicate(true)
	play_time = float(d.get("play_time", 0.0))
	deaths = int(d.get("deaths", 0))
	ending = str(d.get("ending", ""))
	kills_total = int(d.get("kills_total", 0))
	kills_zones = Dictionary(d.get("kills_zones", {})).duplicate(true)
	enc_recent = Array(d.get("enc_recent", [])).duplicate(true)
	var cp: Dictionary = d.get("checkpoint", {})
	var sp = cp.get("spawn", [320.0, 92.0])
	var spawn := Vector2(float(sp[0]), float(sp[1])) if sp is Array and sp.size() >= 2 else Vector2(320, 92)
	checkpoint = {
		"mode": str(cp.get("mode", "overworld")),
		"room": str(cp.get("room", current_room)),
		"spawn": spawn,
		"boss_phase": int(cp.get("boss_phase", 1)),
	}
	boss_phase = int(cp.get("boss_phase", 1))
	state_changed.emit()


func xp_to_next() -> int:
	return int(XP_TABLE[clampi(lv, 1, XP_TABLE.size())]) if lv < XP_TABLE.size() else 0


func xp_floor() -> int:
	return int(XP_TABLE[clampi(lv - 1, 0, XP_TABLE.size() - 1)])


## Gain EXP (from a defeated monster). Returns {"xp": int, "levels": int, "lv": int}.
## Each LV gained raises max HP by 4 and heals that amount, like Undertale's LV.
func add_xp(amount: int) -> Dictionary:
	var gain := maxi(0, amount)
	xp += gain
	var levels := 0
	while lv < XP_TABLE.size() and xp >= int(XP_TABLE[lv]):
		lv += 1
		levels += 1
		max_hp += 4
		hp = mini(max_hp, hp + 4)
	if gain > 0 or levels > 0:
		state_changed.emit()
	return {"xp": gain, "levels": levels, "lv": lv}


func heal(amount: int) -> int:
	var before := hp
	hp = clampi(hp + amount, 0, max_hp)
	state_changed.emit()
	return hp - before


func damage(amount: int) -> bool:
	hp = clampi(hp - amount, 0, max_hp)
	state_changed.emit()
	return hp <= 0


func full_heal() -> void:
	hp = max_hp
	state_changed.emit()


func add_item(item_name: String) -> void:
	if not ITEM_DEFS.has(item_name):
		return
	if items.size() >= 8:
		return
	items.append(item_name)
	state_changed.emit()


func item_heal(item_name: String) -> int:
	return int(ITEM_DEFS.get(item_name, {}).get("heal", 0))


func use_item(index: int) -> Dictionary:
	if index < 0 or index >= items.size():
		return {"ok": false, "item": "", "healed": 0}
	var item_name: String = items[index]
	var heal_amount := item_heal(item_name)
	if item_name == "Butterscotch Pie":
		heal_amount = max_hp
	items.remove_at(index)
	var healed := heal(heal_amount)
	state_changed.emit()
	return {"ok": true, "item": item_name, "healed": healed}


## Pass P2: one monster killed in `zone`. Only kills lower the spawn rate;
## sparing never calls this. The global counter is kills_total.
func add_kill(zone: String) -> void:
	kills_total += 1
	kills_zones[zone] = int(kills_zones.get(zone, 0)) + 1
	state_changed.emit()


func kills_in(zone: String) -> int:
	return int(kills_zones.get(zone, 0))


## Remember the monster met in `room_id` so it does not come back right away.
func note_encounter(room_id: String, enemy_id: String) -> void:
	enc_recent.append({"id": enemy_id, "rooms": 2})
	while enc_recent.size() > Encounters.RECENT:
		enc_recent.pop_front()


## Called when a new room is entered: old monsters become available again.
func tick_encounter_rooms() -> void:
	var kept: Array = []
	for e in enc_recent:
		var d: Dictionary = e
		d["rooms"] = int(d.get("rooms", 0)) - 1
		if int(d["rooms"]) > 0:
			kept.append(d)
	enc_recent = kept


func recent_monsters() -> Array:
	var ids: Array = []
	for e in enc_recent:
		ids.append(str(Dictionary(e).get("id", "")))
	return ids


func has_helped(id: String) -> bool:
	return helped.has(id)


func mark_helped(id: String) -> void:
	if not helped.has(id):
		helped.append(id)
	state_changed.emit()


func has_echo(id: String) -> bool:
	return echoes_found.has(id)


func mark_echo(id: String) -> void:
	if not echoes_found.has(id):
		echoes_found.append(id)
	state_changed.emit()


func set_flag(key: String, value: Variant = true) -> void:
	flags[key] = value
	state_changed.emit()


func get_flag(key: String, default_value: Variant = false) -> Variant:
	return flags.get(key, default_value)


func format_time() -> String:
	var total := int(play_time)
	return "%d:%02d" % [total / 60, total % 60]
