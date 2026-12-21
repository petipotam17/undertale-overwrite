extends Node
## Dialog manager autoload. The active DialogBox registers itself in `box`.
## Any scene can `await Dialog.say([...])`.

var box: Node = null
var active := false
var history: Array = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 12345


## lines: Array of (String | Dictionary{text, portrait, speaker, effect}).
## opts: {speed: float, auto: bool}
func say(lines: Array, opts: Dictionary = {}) -> void:
	if box != null and is_instance_valid(box) and box.has_method("play"):
		active = true
		await box.play(lines, opts)
		active = false
	else:
		for l in lines:
			history.append(l)
			await get_tree().process_frame


## Non-blocking variant used by tests and cutscenes that only need the log.
func log_only(lines: Array) -> void:
	for l in lines:
		history.append(l)


## Replace some characters with corrupted glyphs (used for Frisk's memories).
func corrupt_text(text: String, severity: float = 0.4) -> String:
	var glyphs := ["#", "%", "?", "!", "_", "0", "1", "x"]
	var out := ""
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(text)
	for ch in text:
		if ch != " " and rng.randf() < severity:
			out += glyphs[rng.randi() % glyphs.size()]
		else:
			out += ch
	return out


func clear_history() -> void:
	history.clear()
