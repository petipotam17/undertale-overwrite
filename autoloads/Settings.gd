extends Node
## Player options: music volume, SFX volume and fullscreen. Persisted in user://settings.cfg.

const PATH := "user://settings.cfg"
const DEFAULTS := {"music_volume": 0.8, "sfx_volume": 0.8, "fullscreen": false}

var music_volume := 0.8
var sfx_volume := 0.8
var fullscreen := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_settings()


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		music_volume = clampf(float(cfg.get_value("audio", "music_volume", DEFAULTS.music_volume)), 0.0, 1.0)
		sfx_volume = clampf(float(cfg.get_value("audio", "sfx_volume", DEFAULTS.sfx_volume)), 0.0, 1.0)
		fullscreen = bool(cfg.get_value("video", "fullscreen", DEFAULTS.fullscreen))
	else:
		music_volume = float(DEFAULTS.music_volume)
		sfx_volume = float(DEFAULTS.sfx_volume)
		fullscreen = bool(DEFAULTS.fullscreen)
	apply()


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "music_volume", music_volume)
	cfg.set_value("audio", "sfx_volume", sfx_volume)
	cfg.set_value("video", "fullscreen", fullscreen)
	cfg.save(PATH)


func set_music_volume(v: float) -> void:
	music_volume = clampf(snappedf(v, 0.01), 0.0, 1.0)
	apply()
	save_settings()


func set_sfx_volume(v: float) -> void:
	sfx_volume = clampf(snappedf(v, 0.01), 0.0, 1.0)
	apply()
	save_settings()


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
