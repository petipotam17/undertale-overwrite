extends Node
## Tiny audio manager: plays synthesized SFX and looping music from res://assets/audio.

const SFX_DIR := "res://assets/audio/"
const MUSIC_NAMES := ["title", "ruins", "snowdin", "waterfall", "hotland", "boss_mirror", "boss_interface", "boss_save", "ending"]

var music_player: AudioStreamPlayer
var music_name := ""
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_index := 0
var _cache: Dictionary = {}
var muted := false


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
	var path := SFX_DIR + name + ".wav"
	var s: AudioStream = null
	if ResourceLoader.exists(path):
		s = load(path)
	_cache[name] = s
	return s


func play_sfx(name: String, volume_db: float = -4.0) -> void:
	if muted:
		return
	var s := _load_stream(name)
	if s == null:
		return
	var p := _sfx_players[_sfx_index]
	_sfx_index = (_sfx_index + 1) % _sfx_players.size()
	p.stream = s
	p.volume_db = volume_db
	p.play()


func play_music(name: String) -> void:
	if muted:
		return
	if music_name == name and music_player.playing:
		return
	var s := _load_stream(name)
	if s == null:
		return
	music_name = name
	music_player.stream = s
	music_player.play()


func stop_music() -> void:
	music_name = ""
	if music_player != null:
		music_player.stop()


func _on_music_finished() -> void:
	# Loop the current track as long as it is still the active one.
	if music_name != "" and not muted and music_player != null and music_player.stream != null:
		music_player.play()
