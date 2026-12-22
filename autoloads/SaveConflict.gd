extends Node
## Dual-SAVE system: the player's save and Frisk's save fight over the same timeline.
## Replaces the GameMaker `scr_save_conflict` script.

signal stability_changed(value: float)
signal frisk_interference
signal frisk_pressure_changed(value: float)
signal timeline_conflict_started
signal timeline_conflict_finished
signal frisk_erased_signal
signal suppression_changed

const PLAYER_SAVE_PATH := "user://player_save.json"
const FRISK_SAVE_PATH := "user://frisk_save.json"

## In-memory copies of the two save files.
var player_save: Dictionary = {}
var frisk_save: Dictionary = {}

## 0..100 reality stability. Starts low (the Underground is broken) and rises
## when the player helps monsters, watches echoes and uses OVERWRITE.
var determination_stability: float = 35.0
## 0..100 corruption caused by Frisk's presence (proximity, echoes, boss).
var frisk_pressure: float = 0.0
## Seconds of temporary corruption suppression (ACT > OVERWRITE).
var suppression: float = 0.0
var suppression_max: float = 1.0
var in_conflict := false
var frisk_erased := false

var _rng := RandomNumberGenerator.new()
var _interference_count := 0


func _ready() -> void:
	_rng.randomize()
	ensure_saves()


func _process(delta: float) -> void:
	if suppression > 0.0:
		suppression = maxf(0.0, suppression - delta)
		if suppression == 0.0:
			suppression_changed.emit()


# ---------------------------------------------------------------- saves files

func default_frisk_save() -> Dictionary:
	return {
		"name": "FRISK",
		"lv": 15,
		"love": 15,
		"time": "0:42:18",
		"route": "after_neutral",
		"determination": 99,
		"corrupted": true,
		"kills": ["toriel", "papyrus", "undyne", "mettaton", "asgore"],
		"erased": false,
	}


func _default_player_save() -> Dictionary:
	return {
		"name": "You",
		"lv": 1,
		"hp": 20,
		"max_hp": 20,
		"items": ["Monster Candy", "Monster Candy", "Sea Tea"],
		"chapter": 1,
		"room": "ruins_entry",
		"pos": [320.0, 92.0],
		"helped": [],
		"echoes": [],
		"flags": {},
		"play_time": 0.0,
		"deaths": 0,
		"checkpoint": {"mode": "overworld", "room": "ruins_entry", "spawn": [320.0, 92.0], "boss_phase": 1},
		"ending": "",
		"stability": 35.0,
	}


func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var parsed = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		return parsed
	return {}


func _write_json(path: String, data: Dictionary) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_error("SaveConflict: cannot write %s" % path)
		return
	f.store_string(JSON.stringify(data, "\t"))
	f.close()


func ensure_saves() -> void:
	player_save = _read_json(PLAYER_SAVE_PATH)
	if player_save.is_empty():
		# First launch: keep the default in memory only. No player_save.json is
		# written until the player really starts and saves, so the title does not
		# offer CONTINUE to someone who never played.
		player_save = _default_player_save()
	frisk_save = _read_json(FRISK_SAVE_PATH)
	if frisk_save.is_empty():
		frisk_save = default_frisk_save()
		_write_json(FRISK_SAVE_PATH, frisk_save)
	frisk_erased = bool(frisk_save.get("erased", false))
	determination_stability = clampf(float(player_save.get("stability", 35.0)), 0.0, 100.0)


func has_player_save() -> bool:
	return FileAccess.file_exists(PLAYER_SAVE_PATH)


func has_continue_save() -> bool:
	if not has_player_save():
		return false
	var d := _read_json(PLAYER_SAVE_PATH)
	return not d.is_empty() and int(d.get("chapter", 1)) >= 1 and not bool(d.get("flags", {}).get("run_finished", false))


## Resets both files for a brand-new run (Frisk's save is re-corrupted).
func reset_for_new_game() -> void:
	frisk_save = default_frisk_save()
	frisk_erased = false
	_write_json(FRISK_SAVE_PATH, frisk_save)
	player_save = _default_player_save()
	determination_stability = 35.0
	frisk_pressure = 0.0
	suppression = 0.0
	_write_json(PLAYER_SAVE_PATH, player_save)
	stability_changed.emit(determination_stability)
	frisk_pressure_changed.emit(frisk_pressure)


## Copy current GameState fields into the in-memory player save.
func sync_from_state(pos: Vector2 = Vector2.ZERO) -> void:
	player_save = GameState.to_save_dict(pos)
	player_save["stability"] = determination_stability


func write_player_save() -> void:
	_write_json(PLAYER_SAVE_PATH, player_save)


## Full save used by SAVE points / chapter checkpoints.
func save_player(pos: Vector2 = Vector2.ZERO, with_interference_check: bool = true) -> Dictionary:
	sync_from_state(pos)
	write_player_save()
	var interfered := false
	if with_interference_check:
		interfered = maybe_interfere()
	return {"interfered": interfered, "stats_line": frisk_stats_line()}


func load_player_into_state() -> bool:
	var d := _read_json(PLAYER_SAVE_PATH)
	if d.is_empty():
		return false
	player_save = d
	determination_stability = clampf(float(d.get("stability", 35.0)), 0.0, 100.0)
	GameState.apply_save_dict(d)
	stability_changed.emit(determination_stability)
	return true


## Real player save on disk, shown on the title screen.
func player_save_summary() -> String:
	if not has_player_save():
		return ""
	var d := _read_json(PLAYER_SAVE_PATH)
	if d.is_empty():
		return ""
	var secs := int(float(d.get("play_time", 0.0)))
	var ch := int(d.get("chapter", 1))
	var roman := str(Story.CHAPTERS.get(ch, {}).get("roman", str(ch)))
	return "Ch. %s  LV %d  EXP %d  %d:%02d" % [roman, int(d.get("lv", 1)), int(d.get("xp", 0)), secs / 60, secs % 60]


func frisk_stats_line() -> String:
	return "LV %d — %s" % [int(frisk_save.get("lv", 15)), str(frisk_save.get("time", "0:42:18"))]


func frisk_kills() -> Array:
	return Array(frisk_save.get("kills", []))


# ------------------------------------------------------------ stability / fx

func stability_add(delta: float) -> float:
	var before := determination_stability
	determination_stability = clampf(determination_stability + delta, 0.0, 100.0)
	if not is_equal_approx(before, determination_stability):
		if player_save.size() > 0:
			player_save["stability"] = determination_stability
		stability_changed.emit(determination_stability)
	return determination_stability


func set_frisk_pressure(value: float) -> void:
	var v := clampf(value, 0.0, 100.0)
	if not is_equal_approx(v, frisk_pressure):
		frisk_pressure = v
		frisk_pressure_changed.emit(v)


func suppress(seconds: float) -> void:
	suppression = maxf(suppression, seconds)
	suppression_max = maxf(suppression, 0.001)
	suppression_changed.emit()


func get_corruption() -> float:
	## 0..1: drives the VHS shader and the overworld palette.
	## A fresh run is only slightly unstable; low stability and Frisk's presence
	## (frisk_pressure) make the glitches grow. The starting value is ~0.07.
	var from_stability := clampf((50.0 - determination_stability) / 50.0, 0.0, 1.0) * 0.22
	var from_pressure := frisk_pressure / 100.0 * 0.85
	var supp := 0.0
	if suppression > 0.0:
		supp = 0.20 * (suppression / suppression_max)
	return clampf(from_stability + from_pressure - supp, 0.0, 1.0)


## Roll Frisk's interference when the player writes a save. A corrupted save is
## more likely when stability is low and when Frisk's presence is strong.
func maybe_interfere() -> bool:
	var chance := clampf(0.50 - determination_stability / 220.0 + frisk_pressure / 300.0, 0.12, 0.85)
	if _rng.randf() <= chance:
		_interference_count += 1
		stability_add(-2.0)
		frisk_interference.emit()
		return true
	return false


func interference_count() -> int:
	return _interference_count


# ----------------------------------------------------------------- conflict

## Death effect: the two saves fight over the timeline before the LOAD.
## Awaitable: returns when the conflict animation time has elapsed.
func timeline_conflict() -> void:
	if in_conflict:
		return
	in_conflict = true
	timeline_conflict_started.emit()
	Audio.play_sfx("glitch")
	Glitch.pulse(1.0, 1.5)
	await get_tree().create_timer(0.45).timeout
	Audio.play_sfx("overwrite")
	Glitch.pulse(1.0, 1.1)
	await get_tree().create_timer(0.5).timeout
	Audio.play_sfx("refuse")
	Glitch.pulse(0.8, 0.8)
	await get_tree().create_timer(0.45).timeout
	in_conflict = false
	timeline_conflict_finished.emit()


## Called when the player reaches the save point / chapter start.
func update_checkpoint(mode: String, room: String, spawn: Vector2, boss_phase: int = 1) -> void:
	GameState.checkpoint = {"mode": mode, "room": room, "spawn": spawn, "boss_phase": boss_phase}
	sync_from_state(spawn)
	if mode == "boss":
		# Boss phase checkpoints are retry points: a LOAD restores full HP and a basic
		# three-item kit instead of the depleted values of the fight in progress.
		player_save["hp"] = int(GameState.max_hp)
		var it: Array = player_save.get("items", [])
		if it.size() < 3:
			player_save["items"] = ["Monster Candy", "Monster Candy", "Sea Tea"]
	write_player_save()


## Write progress to disk without moving the respawn point. Only SAVE points,
## chapter entries and boss phases move it, like in the real Undertale: death
## sends the player back to the last SAVE.
func persist_state(pos: Vector2 = Vector2.ZERO) -> void:
	sync_from_state(pos)
	write_player_save()


## Ending: overwrite Frisk's file for good.
func erase_frisk_save() -> void:
	frisk_save["erased"] = true
	frisk_save["corrupted"] = false
	frisk_save["determination"] = 0
	_write_json(FRISK_SAVE_PATH, frisk_save)
	frisk_erased = true
	frisk_pressure = 0.0
	frisk_pressure_changed.emit(0.0)
	stability_add(40.0)
	GameState.ending = "erase"
	GameState.set_flag("run_finished", true)
	sync_from_state()
	write_player_save()
	frisk_erased_signal.emit()


## Ending: risky RESET (the timeline restarts, Frisk's file is NOT erased).
func risky_reset() -> void:
	GameState.ending = "reset"
	GameState.set_flag("run_finished", true)
	sync_from_state()
	write_player_save()
	stability_add(-20.0)
	frisk_save["corrupted"] = true
	frisk_save["determination"] = 99
	_write_json(FRISK_SAVE_PATH, frisk_save)
