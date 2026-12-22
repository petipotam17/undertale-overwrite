extends Control
## Undertale-style dialog box with typewriter, portraits, per-letter sound and
## trembling glitch text for corrupted memories.

signal finished

var active := false
var speed := 38.0
var _lines: Array = []
var _line_index := 0
var _chars := 0.0
var _last_blip := 0
var _done := false
var _advance_requested := false
var _wrapped: Array = []
var _current_meta: Dictionary = {}
var _time := 0.0
var _rng := RandomNumberGenerator.new()

const BOX := Rect2(20, 338, 600, 130)
const PORTRAIT_RECT := Rect2(32, 356, 84, 84)
const TEXT_WRAP_CHARS := 50
const TEXT_WRAP_CHARS_PORTRAIT := 41


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2.ZERO
	size = Vector2(640, 480)
	visible = false
	_rng.seed = 4242


func _normalize(lines: Array) -> Array:
	var out: Array = []
	for l in lines:
		if l is Dictionary:
			out.append(l)
		else:
			out.append({"text": str(l), "effect": "none"})
	return out


func _wrap(text: String, max_chars: int) -> Array:
	var out: Array = []
	for raw in text.split("\n"):
		var words := raw.split(" ")
		var cur := ""
		for w in words:
			if cur == "":
				cur = w
			elif cur.length() + 1 + w.length() <= max_chars:
				cur += " " + w
			else:
				out.append(cur)
				cur = w
		out.append(cur)
	return out


func _load_line() -> void:
	_current_meta = _lines[_line_index]
	var text: String = str(_current_meta.get("text", ""))
	var has_portrait := str(_current_meta.get("portrait", "")) != ""
	_wrapped = _wrap(text, TEXT_WRAP_CHARS_PORTRAIT if has_portrait else TEXT_WRAP_CHARS)
	_chars = 0.0
	_last_blip = 0
	_advance_requested = false


func _total_chars() -> int:
	var n := 0
	for l in _wrapped:
		n += l.length()
	return n


## Show lines. Awaitable. Options: {"speed": float}
func play(lines: Array, opts: Dictionary = {}) -> void:
	_lines = _normalize(lines)
	if _lines.is_empty():
		return
	speed = float(opts.get("speed", 38.0)) * Settings.text_speed
	_line_index = 0
	_done = false
	active = true
	visible = true
	_load_line()
	Dialog.history.append(_lines[0])
	Dialog.box = self
	while not _done:
		await get_tree().process_frame
	active = false
	visible = false
	finished.emit()


## Ends the current dialog at once and lets `play()` return (used by Dialog.abort()).
func force_close() -> void:
	_done = true
	active = false
	visible = false


## Programmatic advance (also used by tests).
func advance() -> void:
	if active:
		_advance_requested = true


func _process(delta: float) -> void:
	if not active:
		return
	_time += delta
	var total := _total_chars()
	if _chars < float(total):
		_chars = minf(_chars + delta * speed, float(total))
		var ci := int(_chars)
		if ci > _last_blip:
			if ci - _last_blip >= 2:
				Audio.play_sfx("blip", -14.0)
				_last_blip = ci
	if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("cancel") or _advance_requested:
		_advance_requested = false
		if _chars < float(total):
			_chars = float(total)
		else:
			Audio.play_sfx("select", -10.0)
			_line_index += 1
			if _line_index >= _lines.size():
				_done = true
			else:
				_load_line()
				Dialog.history.append(_lines[_line_index])
				if Dialog.history.size() > 4000:
					Dialog.history = Dialog.history.slice(2000)
	queue_redraw()


func _draw() -> void:
	if not active:
		return
	var f := UiKit.font()
	# Box
	draw_rect(BOX, Color(0, 0, 0, 1))
	var border := Color(1, 1, 1, 1)
	draw_rect(Rect2(BOX.position.x, BOX.position.y, BOX.size.x, 4), border)
	draw_rect(Rect2(BOX.position.x, BOX.end.y - 4, BOX.size.x, 4), border)
	draw_rect(Rect2(BOX.position.x, BOX.position.y, 4, BOX.size.y), border)
	draw_rect(Rect2(BOX.end.x - 4, BOX.position.y, 4, BOX.size.y), border)

	var text_x := 44.0
	var portrait_name: String = str(_current_meta.get("portrait", ""))
	var speaker: String = str(_current_meta.get("speaker", ""))
	if portrait_name != "":
		var ptex := UiKit.tex("res://assets/portraits/%s.png" % portrait_name)
		draw_rect(PORTRAIT_RECT.grow(2), UiKit.WHITE)
		draw_rect(PORTRAIT_RECT, Color(0, 0, 0, 1))
		if ptex != null:
			var s := ptex.get_size()
			var scale_f := minf(80.0 / s.x, 80.0 / s.y)
			scale_f = maxf(scale_f, 1.0)
			var w := s.x * scale_f
			var h := s.y * scale_f
			draw_texture_rect(ptex, Rect2(PORTRAIT_RECT.position.x + (84 - w) * 0.5, PORTRAIT_RECT.position.y + (84 - h) * 0.5, w, h), false)
		text_x = 130.0
		if speaker != "":
			UiKit.draw_text(self, Vector2(130, 356), speaker, 13, UiKit.YELLOW)

	var effect: String = str(_current_meta.get("effect", "none"))
	var text_color := Color(1, 1, 1) if effect != "glitch" else Color(1.0, 0.78, 0.78)
	var y := 372.0 if speaker != "" and portrait_name != "" else 362.0
	var remaining := int(_chars)
	var line_h := 22.0
	var max_chars_line := 40
	for li in _wrapped.size():
		var line: String = _wrapped[li]
		if remaining <= 0:
			break
		var shown := line.substr(0, mini(remaining, line.length()))
		remaining -= line.length()
		if not f:
			continue
		if effect == "glitch":
			# Per-letter tremble.
			var x := text_x
			for ci in shown.length():
				var ch := shown[ci]
				var wob := 0.0
				if ch != " ":
					wob = sin(_time * 31.0 + ci * 1.7 + li) * 1.6 + _rng.randf_range(-0.6, 0.6)
				UiKit.draw_text(self, Vector2(x, y + wob), ch, 17, text_color, false)
				x += f.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		else:
			UiKit.draw_text(self, Vector2(text_x, y), shown, 17, text_color, false)
		y += line_h
	# Continue arrow
	if _chars >= float(_total_chars()):
		var bob := sin(_time * 6.0) * 2.0
		var ax := BOX.end.x - 26.0
		var ay := BOX.end.y - 20.0 + bob
		draw_colored_polygon(PackedVector2Array([Vector2(ax, ay), Vector2(ax + 12, ay), Vector2(ax + 6, ay + 8)]), UiKit.RED)
