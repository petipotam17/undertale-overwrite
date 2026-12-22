extends Control
## Overworld HUD: subtle reality-stability gauge, interaction prompt, chapter banner.

var prompt_text := ""
var hint_text := ""
var _stability_flash := 0.0
var _banner_t := 99.0
var _banner_duration := 3.0
var _banner_roman := ""
var _banner_title := ""
var _banner_subtitle := ""
var _banner_goal := ""
var _display_stability := 35.0
var _time := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2.ZERO
	size = Vector2(640, 480)
	if not SaveConflict.stability_changed.is_connected(_on_stability_changed):
		SaveConflict.stability_changed.connect(_on_stability_changed)


func _on_stability_changed(_value: float) -> void:
	_stability_flash = 4.0


func set_prompt(text: String) -> void:
	prompt_text = text


func set_hint(text: String) -> void:
	hint_text = text


func show_banner(roman: String, title: String, subtitle: String, goal: String = "") -> void:
	_banner_roman = roman
	_banner_title = title
	_banner_subtitle = subtitle
	_banner_goal = goal
	_banner_t = 0.0
	_banner_duration = 4.6 if goal != "" else 3.2


func banner_active() -> bool:
	return _banner_t < _banner_duration


func _process(delta: float) -> void:
	_time += delta
	if _stability_flash > 0.0:
		_stability_flash = maxf(0.0, _stability_flash - delta)
	_display_stability = lerpf(_display_stability, SaveConflict.determination_stability, clampf(delta * 4.0, 0.0, 1.0))
	# Hold the chapter banner while a dialogue box is open so they never overlap.
	if not Dialog.active:
		_banner_t += delta
	queue_redraw()


func _draw() -> void:
	# --- Subtle reality stability gauge (top-left) ---
	var alpha := 0.32
	if _stability_flash > 0.0:
		alpha = 0.32 + 0.68 * minf(1.0, _stability_flash)
	var gx := 14.0
	var gy := 12.0
	UiKit.draw_text(self, Vector2(gx, gy + 8), "REALITY STABILITY", 10, Color(1, 1, 1, alpha), true)
	var bar := Rect2(gx, gy + 13, 96, 7)
	draw_rect(bar, Color(0, 0, 0, 0.55 * alpha + 0.15))
	var ratio := clampf(_display_stability / 100.0, 0.0, 1.0)
	var col := Color(0.95, 0.9, 0.25)
	if ratio < 0.35:
		col = Color(0.95, 0.3, 0.3)
	elif ratio > 0.72:
		col = Color(0.35, 0.9, 0.55)
	draw_rect(Rect2(bar.position.x, bar.position.y, bar.size.x * ratio, bar.size.y), Color(col.r, col.g, col.b, alpha + 0.2))
	UiKit.draw_text(self, Vector2(gx + 102, gy + 20), "%d%%" % int(round(_display_stability)), 10, Color(1, 1, 1, alpha), true)
	# --- Player status (LV, HP, EXP) under the gauge, always readable ---
	var sx := gx
	var sy := gy + 28.0
	var a2 := 0.82
	draw_rect(Rect2(sx - 4, sy - 1, 168, 44), Color(0, 0, 0, 0.38))
	UiKit.draw_text(self, Vector2(sx, sy + 12), "LV %d" % GameState.lv, 11, Color(1, 1, 1, a2), true)
	UiKit.draw_text(self, Vector2(sx + 44, sy + 12), "HP %d/%d" % [GameState.hp, GameState.max_hp], 11, Color(1, 0.85, 0.85, a2), true)
	var hp_ratio := clampf(float(GameState.hp) / maxf(1.0, float(GameState.max_hp)), 0.0, 1.0)
	draw_rect(Rect2(sx, sy + 16, 150, 5), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(sx, sy + 16, 150 * hp_ratio, 5), Color(0.95, 0.9, 0.25, 0.9))
	var next_xp := GameState.xp_to_next()
	var exp_txt := "EXP %d" % GameState.xp if next_xp <= 0 else "EXP %d/%d" % [GameState.xp, next_xp]
	UiKit.draw_text(self, Vector2(sx + 92, sy + 31), exp_txt, 9, Color(0.75, 0.9, 1.0, 0.85), true)

	# --- Interaction prompt ---
	if prompt_text != "" and _banner_t >= _banner_duration:
		var w := UiKit.font().get_string_size(prompt_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x if UiKit.font() else 120.0
		var px := 320.0 - w * 0.5
		# Pixellab cracked plate as prompt backdrop, resized around the text.
		var plate := UiKit.tex("res://assets/battle/ui/cracked_button.png")
		if plate != null:
			var pw := ceilf((w + 44.0) / 32.0) * 32.0
			draw_texture_rect(plate, Rect2(roundf(320.0 - pw * 0.5), 445, pw, 32), false, Color(1, 1, 1, 0.92))
		else:
			draw_rect(Rect2(px - 10, 448, w + 20, 24), Color(0, 0, 0, 0.6))
		UiKit.draw_text(self, Vector2(px, 465), prompt_text, 15, UiKit.WHITE, true)

	# --- Discreet controls reminder (start of the game only) ---
	if hint_text != "" and not banner_active() and not Dialog.active:
		var hw := UiKit.font().get_string_size(hint_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x if UiKit.font() else 220.0
		draw_rect(Rect2(626.0 - hw - 8.0, 14.0, hw + 14.0, 20.0), Color(0, 0, 0, 0.4))
		UiKit.draw_text(self, Vector2(626.0 - hw, 29.0), hint_text, 10, Color(1, 1, 1, 0.72), true)

	# --- Chapter banner ---
	if _banner_t < _banner_duration and not Dialog.active:
		var t := _banner_t
		var a := 1.0
		if t < 0.45:
			a = t / 0.45
		elif t > _banner_duration - 0.7:
			a = clampf((_banner_duration - t) / 0.7, 0.0, 1.0)
		var jitter := 0.0
		if SaveConflict.get_corruption() > 0.3:
			jitter = sin(_time * 37.0) * 1.5
		draw_rect(Rect2(0, 152, 640, 142 if _banner_goal != "" else 116), Color(0, 0, 0, 0.62 * a))
		var accent := Color(0.96, 0.93, 0.75, a)
		UiKit.draw_text_center(self, Vector2(320 + jitter, 188), "CHAPTER %s" % _banner_roman, 15, accent)
		UiKit.draw_text_center(self, Vector2(320 + jitter, 222), _banner_title, 26, Color(1, 1, 1, a))
		UiKit.draw_text_center(self, Vector2(320 - jitter, 248), _banner_subtitle, 16, Color(0.96, 0.93, 0.75, a))
		if _banner_goal != "":
			UiKit.draw_text_center(self, Vector2(320, 276), _banner_goal, 13, Color(0.88, 0.9, 0.94, a))
