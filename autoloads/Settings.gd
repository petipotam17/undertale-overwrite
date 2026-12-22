extends Node
## Player options: music volume, SFX volume and fullscreen. Persisted in user://settings.cfg.

const PATH := "user://settings.cfg"
const DEFAULTS := {"music_volume": 0.8, "sfx_volume": 0.8, "fullscreen": false, "text_speed": 1.0}
const TEXT_SPEEDS := [0.65, 1.0, 1.6]
const TEXT_SPEED_NAMES := ["SLOW", "NORMAL", "FAST"]

var music_volume := 0.8
var sfx_volume := 0.8
var fullscreen := false
var text_speed := 1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_settings()


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		music_volume = clampf(float(cfg.get_value("audio", "music_volume", DEFAULTS.music_volume)), 0.0, 1.0)
		sfx_volume = clampf(float(cfg.get_value("audio", "sfx_volume", DEFAULTS.sfx_volume)), 0.0, 1.0)
		fullscreen = bool(cfg.get_value("video", "fullscreen", DEFAULTS.fullscreen))
		text_speed = float(cfg.get_value("game", "text_speed", DEFAULTS.text_speed))
	else:
		music_volume = float(DEFAULTS.music_volume)
		sfx_volume = float(DEFAULTS.sfx_volume)
		fullscreen = bool(DEFAULTS.fullscreen)
		text_speed = float(DEFAULTS.text_speed)
	if not TEXT_SPEEDS.has(text_speed):
		text_speed = float(DEFAULTS.text_speed)
	apply()


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "music_volume", music_volume)
	cfg.set_value("audio", "sfx_volume", sfx_volume)
	cfg.set_value("video", "fullscreen", fullscreen)
	cfg.set_value("game", "text_speed", text_speed)
	cfg.save(PATH)


func set_music_volume(v: float) -> void:
	music_volume = clampf(snappedf(v, 0.01), 0.0, 1.0)
	apply()
	save_settings()


func set_sfx_volume(v: float) -> void:
	sfx_volume = clampf(snappedf(v, 0.01), 0.0, 1.0)
	apply()
	save_settings()


func set_text_speed(v: float) -> void:
	var best := float(TEXT_SPEEDS[1])
	var bd := 99.0
	for s in TEXT_SPEEDS:
		if absf(float(s) - v) < bd:
			bd = absf(float(s) - v)
			best = float(s)
	text_speed = best
	save_settings()


func step_text_speed(dir: float) -> void:
	var idx := TEXT_SPEEDS.find(text_speed)
	if idx < 0:
		idx = 1
	idx = (idx + (1 if dir > 0.0 else -1) + TEXT_SPEEDS.size()) % TEXT_SPEEDS.size()
	set_text_speed(float(TEXT_SPEEDS[idx]))


func text_speed_name() -> String:
	var idx := TEXT_SPEEDS.find(text_speed)
	return str(TEXT_SPEED_NAMES[idx if idx >= 0 else 1])


func set_fullscreen(on: bool) -> void:
	fullscreen = on
	apply()
	save_settings()


func apply() -> void:
	if is_inside_tree() and get_tree().root.has_node("Audio"):
		var a := get_tree().root.get_node("Audio")
		if a.has_method("apply_volumes"):
			a.apply_volumes()
	# Headless (tests) has no real window; never touch the display server there.
	if DisplayServer.get_name() == "headless":
		return
	if not is_inside_tree():
		return
	var want := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != want:
		DisplayServer.window_set_mode(want)
