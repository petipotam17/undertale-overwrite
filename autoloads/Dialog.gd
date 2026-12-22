extends Node
## Dialog manager autoload. The active DialogBox registers itself in `box`.
## Any scene can `await Dialog.say([...])`.

var box: Node = null
var active := false
# Ticket numbers give every `say()` call a strict turn: later calls wait for earlier ones,
# and only the current owner may clear `active` (an old coroutine finishing late cannot
# release the gate for a queued dialog).
var _owner := 0
var _next_ticket := 0
var history: Array = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 12345


## lines: Array of (String | Dictionary{text, portrait, speaker, effect}).
## opts: {speed: float, auto: bool}
func say(lines: Array, opts: Dictionary = {}) -> void:
	# Never overlap two dialogs: a second request waits for the active one to end.
	_next_ticket += 1
	var me := _next_ticket
	while _owner != 0 and _owner < me:
		await get_tree().process_frame
	_owner = me
	active = true
	if box != null and is_instance_valid(box) and box.has_method("play"):
		await box.play(lines, opts)
	else:
		for l in lines:
			history.append(l)
			await get_tree().process_frame
	if _owner == me:
		_owner = 0
		active = false


## Drop any in-flight say(). Call it when the node that owns the dialog box is
## about to be freed (scene swap, return to title): its box.play() will never
## return, so the ticket must be released or every later say() waits forever.
func abort() -> void:
	_owner = 0
	active = false
	if box != null and is_instance_valid(box) and box.has_method("force_close"):
		box.force_close()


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
