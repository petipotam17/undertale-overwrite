extends Node
## Tiny audio manager: plays synthesized SFX and looping music from res://assets/audio.

const SFX_DIR := "res://assets/audio/"
const MUSIC_NAMES := ["title", "ruins", "snowdin", "waterfall", "hotland", "corridor", "boss_mirror", "boss_interface", "boss_save", "ending", "gameover"]

var music_player: AudioStreamPlayer
var music_name := ""
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_index := 0
var _cache: Dictionary = {}
var muted := false
var _fade: Tween
var _stop_token := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	music_player = AudioStreamPlayer.new()
	music_player.name = "MusicPlayer"
	music_player.volume_db = -9.0
	add_child(music_player)
	music_player.finished.connect(_on_music_finished)
	for i in 6:
		var p := AudioStreamPlayer.new()
		p.name = "Sfx%d" % i
		p.volume_db = -4.0
		add_child(p)
		_sfx_players.append(p)


func _load_stream(name: String) -> AudioStream:
	if _cache.has(name):
		return _cache[name]
	# LMMS renders are .ogg (music); the old synthesized .wav files remain as SFX / fallback.
	var s: AudioStream = null
	for ext in [".ogg", ".wav"]:
		var path: String = SFX_DIR + name + ext
		if ResourceLoader.exists(path):
			s = load(path)
			break
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = true
	_cache[name] = s
	return s


func _vol_db(v: float) -> float:
	if v <= 0.001:
		return -80.0
	return linear_to_db(v)


func apply_volumes() -> void:
	if music_player != null:
		music_player.volume_db = -9.0 + _vol_db(Settings.music_volume)
		if Settings.music_volume <= 0.001:
			music_player.volume_db = -80.0


func play_sfx(name: String, volume_db: float = -4.0) -> void:
	if muted:
		return
	var s := _load_stream(name)
	if s == null:
		return
	var p := _sfx_players[_sfx_index]
	_sfx_index = (_sfx_index + 1) % _sfx_players.size()
	p.stream = s
	p.volume_db = volume_db + _vol_db(Settings.sfx_volume)
	p.play()


func play_music(name: String) -> void:
	if muted:
		return
	if music_name == name and music_player.playing:
		return
	var s := _load_stream(name)
	if s == null:
		return
	_stop_token += 1
	if _fade != null and _fade.is_valid():
		_fade.kill()
	music_name = name
	music_player.stream = s
	apply_volumes()
	music_player.play()
	# Short fade-in (0.12 s) so a new theme never starts with a hard click or jump.
	var target := music_player.volume_db
	if target > -70.0:
		music_player.volume_db = target - 16.0
		_fade = create_tween()
		_fade.tween_property(music_player, "volume_db", target, 0.12)


func stop_music() -> void:
	music_name = ""
	if music_player != null:
		if not music_player.playing:
			music_player.stop()
			return
		# Short fade-out (0.12 s) instead of a brutal cut; a new play_music() cancels it.
		_stop_token += 1
		var token := _stop_token
		if _fade != null and _fade.is_valid():
			_fade.kill()
		var from_db := music_player.volume_db
		_fade = create_tween()
		_fade.tween_property(music_player, "volume_db", -60.0, 0.12)
		_fade.tween_callback(func():
			if token == _stop_token and music_name == "" and music_player != null:
				music_player.stop()
				music_player.volume_db = from_db)


func shutdown() -> void:
	# Stop every stream before the engine exits: a playing stream at exit leaks
	# its playback instances and keeps its resource referenced.
	muted = true
	_stop_token += 1
	if _fade != null and _fade.is_valid():
		_fade.kill()
	_fade = null
	music_name = ""
	if music_player != null:
		music_player.stop()
		music_player.stream = null
	for p in _sfx_players:
		p.stop()
		p.stream = null
	_cache.clear()


func _exit_tree() -> void:
	shutdown()


func _on_music_finished() -> void:
	# Loop the current track as long as it is still the active one.
	if music_name != "" and not muted and music_player != null and music_player.stream != null:
		music_player.play()
