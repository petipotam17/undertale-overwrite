extends Node2D
## Final choice after Frisk is beaten (not killed):
##   ERASE HIS SAVE (free the timeline)  or  RESET EVERYTHING (risky).
## Then the epilogue and a summary screen.

signal finished

var stage := "choice"  # choice -> epilogue -> summary
# Short input lock when the summary appears: the key press that closes the last
# epilogue line must not also dismiss the summary (the player reads their LV/EXP).
var _summary_guard := 0.0
var selected := 0
var options := ["ERASE HIS SAVE", "RESET EVERYTHING"]
var time := 0.0
var dialog_box: Control
var ui_layer: CanvasLayer
var chosen := ""
var _busy := false
var _t_finish := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	Audio.stop_music()
	Audio.play_music("title")
	GameState.time_running = false
	# The finale reads clearly: the corruption belongs to the fight, not the choice.
	Glitch.base_override = 0.06
	_rng.seed = 991
	ui_layer = CanvasLayer.new()
	ui_layer.layer = 20
	add_child(ui_layer)
	dialog_box = load("res://scripts/dialog_box.gd").new()
	ui_layer.add_child(dialog_box)
	Dialog.box = dialog_box
	# Small stars for the epilogue background.
	_rng.seed = 4242


func _process(delta: float) -> void:
	time += delta
	if stage == "choice" and not _busy:
		if Input.is_action_just_pressed("move_left") or Input.is_action_just_pressed("move_up"):
			selected = 0
			Audio.play_sfx("select")
		if Input.is_action_just_pressed("move_right") or Input.is_action_just_pressed("move_down"):
			selected = 1
			Audio.play_sfx("select")
		if Input.is_action_just_pressed("interact"):
			Audio.play_sfx("confirm")
			_choose(selected)
	elif stage == "summary" and not _busy:
		if _summary_guard > 0.0:
			_summary_guard -= delta
		elif Input.is_action_just_pressed("interact"):
			Audio.play_sfx("confirm")
			finished.emit()
	queue_redraw()


func _choose(index: int) -> void:
	_busy = true
	chosen = "erase" if index == 0 else "reset"
	stage = "epilogue"
	if chosen == "erase":
		SaveConflict.erase_frisk_save()
		GameState.ending = "erase"
		Audio.play_music("ending")
		Audio.play_sfx("save")
		Glitch.pulse(0.9, 1.2)
		await Dialog.say(Story.ENDING_ERASE_LINES, {"speed": 34.0})
	else:
		SaveConflict.risky_reset()
		GameState.ending = "reset"
		Audio.play_music("title")
		Glitch.pulse(1.0, 1.2)
		Audio.play_sfx("glitch")
		await Dialog.say(Story.ENDING_RESET_LINES, {"speed": 34.0})
	# Persist the final state after the dialogue.
	SaveConflict.sync_from_state()
	SaveConflict.write_player_save()
	stage = "summary"
	_summary_guard = 0.35
	_busy = false
	_t_finish = 0.0


func _draw() -> void:
	if stage == "summary":
		_draw_summary()
		return
	# Background: something is changing.
	if chosen == "erase":
		var t := clampf(time * 0.2, 0.0, 1.0)
		draw_rect(Rect2(0, 0, 640, 480), Color(0.04 + 0.06 * t, 0.04 + 0.04 * t, 0.08 + 0.06 * t))
		# The Throne Room capture (ending_hall.png) returns as the colours come back.
		var hall := UiKit.tex("res://assets/backgrounds/ending_hall.png")
		if hall != null:
			draw_texture_rect(hall, Rect2(0, 0, 640, 480), false, Color(0.78, 0.82, 0.9, 0.2 + 0.28 * t))
			draw_rect(Rect2(0, 0, 640, 480), Color(0.02, 0.03, 0.06, 0.28))
		for i in 40:
			var sx := fmod(sin(float(i) * 12.9898) * 43758.5453, 640.0)
			var sy := fmod(sin(float(i) * 78.233) * 43758.5453, 480.0)
			if sx < 0:
				sx = -sx
			if sy < 0:
				sy = -sy
			var tw := 0.4 + 0.6 * absf(sin(time * 2.0 + i))
			draw_circle(Vector2(sx, sy), 1.4, Color(1.0, 0.95, 0.7, 0.6 * tw))
	else:
		draw_rect(Rect2(0, 0, 640, 480), Color(0.03, 0.01, 0.01))
		for k in 8:
			var by := fmod(sin(float(k) * 21.9898 + floor(time * 12.0)) * 43758.5453, 1.0)
			draw_rect(Rect2(0, absf(by) * 480.0, 640, 2), Color(1.0, 0.1, 0.1, 0.18))

	if stage == "choice":
		UiKit.draw_text_center(self, Vector2(320, 90), "THE TIMELINE HOLDS ITS BREATH", 24, UiKit.WHITE)
		UiKit.draw_text_center(self, Vector2(320, 118), "Frisk is beaten — not killed. Their SAVE file flickers under your soul.", 13, UiKit.GREY)
		var y := 176.0
		for l in Story.ENDING_FIGHT_LINES:
			y = _draw_wrapped_center(str(l.get("text", "")), y, 16, Color(0.92, 0.92, 0.92), 640.0 - 120.0)
			y += 8.0
		# Options.
		var oy := 372.0
		for i in options.size():
			var cx := 180.0 + i * 280.0
			var active := i == selected
			var col := UiKit.YELLOW if active else UiKit.WHITE
			var boxr := Rect2(cx - 128, oy - 26, 256, 76)
			draw_rect(boxr, Color(1, 1, 1, 0.04 if active else 0.015))
			draw_rect(Rect2(boxr.position.x, boxr.position.y, boxr.size.x, 3), col if active else UiKit.DIM)
			draw_rect(Rect2(boxr.position.x, boxr.end.y - 3, boxr.size.x, 3), col if active else UiKit.DIM)
			UiKit.draw_text_center(self, Vector2(cx, oy + 4), str(options[i]), 19, col)
			var desc := "Free the timeline. Real hope." if i == 0 else "Start over. Frisk stays."
			UiKit.draw_text_center(self, Vector2(cx, oy + 28), desc, 12, UiKit.GREY)
			if active:
				UiKit.draw_heart(self, Vector2(cx - 118, oy - 2), UiKit.RED, 2)
		UiKit.draw_text_center(self, Vector2(320, 448), "LEFT / RIGHT: choose    Z / ENTER: confirm", 12, UiKit.DIM)

	if stage == "epilogue" and chosen != "":
		pass


func _draw_wrapped_center(text: String, y: float, size: int, color: Color, width: float) -> float:
	var f := UiKit.font()
	if f == null:
		return y + size
	var max_chars := int(width / (size * 0.58))
	var words := text.split(" ")
	var cur := ""
	var lines: Array = []
	for w in words:
		if cur == "":
			cur = w
		elif cur.length() + 1 + w.length() <= max_chars:
			cur += " " + w
		else:
			lines.append(cur)
			cur = w
	lines.append(cur)
	var ly := y
	for l in lines:
		UiKit.draw_text_center(self, Vector2(320, ly), str(l), size, color)
		ly += size + 6.0
	return ly


func _draw_summary() -> void:
	if chosen == "erase":
		draw_rect(Rect2(0, 0, 640, 480), Color(0.05, 0.07, 0.11))
		var hall2 := UiKit.tex("res://assets/backgrounds/ending_hall.png")
		if hall2 != null:
			draw_texture_rect(hall2, Rect2(0, 0, 640, 480), false, Color(0.8, 0.84, 0.92, 0.42))
			draw_rect(Rect2(0, 0, 640, 480), Color(0.02, 0.03, 0.06, 0.34))
		for i in 60:
			var sx := absf(fmod(sin(float(i) * 12.9898) * 43758.5453, 1.0)) * 640.0
			var sy := absf(fmod(sin(float(i) * 78.233) * 43758.5453, 1.0)) * 480.0
			draw_circle(Vector2(sx, sy), 1.5, Color(1.0, 0.95, 0.75, 0.35 + 0.45 * absf(sin(time * 1.7 + i))))
		UiKit.draw_text_center(self, Vector2(320, 100), "THE TIMELINE IS FREE", 30, UiKit.YELLOW)
		UiKit.draw_text_center(self, Vector2(320, 132), "frisk_save.json — ERASED", 15, UiKit.CYAN)
	else:
		draw_rect(Rect2(0, 0, 640, 480), Color(0.05, 0.01, 0.01))
		UiKit.draw_text_center(self, Vector2(320, 100), "THE RISKY RESET", 30, Color(1.0, 0.35, 0.35))
		UiKit.draw_text_center(self, Vector2(320, 132), "frisk_save.json — still corrupted, still there", 15, UiKit.GREY)

	UiKit.draw_text_center(self, Vector2(320, 196), "UNDERTALE: OVERWRITE", 22, UiKit.WHITE)
	UiKit.draw_text_center(self, Vector2(320, 220), "(alternative title: CONFLICT)", 12, UiKit.GREY)
	var lines := [
		"Chapters cleared: %d / 5" % GameState.chapter,
		"LOVE: LV %d    EXP %d" % [GameState.lv, GameState.xp],
		"Monsters helped: %d" % GameState.helped.size(),
		"Timeline echoes watched: %d" % GameState.echoes_found.size(),
		"Reality stability: %d%%" % int(round(SaveConflict.determination_stability)),
		"Deaths: %d" % GameState.deaths,
		"Time: %s" % GameState.format_time(),
	]
	var y := 248.0
	for l in lines:
		UiKit.draw_text_center(self, Vector2(320, y), str(l), 15, Color(0.9, 0.9, 0.9))
		y += 20.0
	UiKit.draw_text_center(self, Vector2(320, 378), "CREDITS", 11, UiKit.YELLOW)
	UiKit.draw_text_center(self, Vector2(320, 390), "A non-commercial Undertale fan game. UNDERTALE (c) Toby Fox.", 10, UiKit.GREY)
	UiKit.draw_text_center(self, Vector2(320, 401), "Sprites, portraits & captures: Undertale wiki, Octave's Assets.", 10, UiKit.GREY)
	UiKit.draw_text_center(self, Vector2(320, 412), "Music: LMMS 1.2.2 + UNDERTALE SoundFont (local). Engine: Godot 4.6.", 10, UiKit.GREY)
	UiKit.draw_text_center(self, Vector2(320, 424), "Scenario, level design, code & tests: Octave and Freebuff.", 10, UiKit.GREY)
	UiKit.draw_text_center(self, Vector2(320, 436), "Thank you for playing. Stay determined.", 11, Color(0.96, 0.9, 0.7))
	UiKit.draw_text_center(self, Vector2(320, 448), "Build " + str(ProjectSettings.get_setting("application/config/version", "1.0.0")) + " (2026)", 10, UiKit.DIM)
	UiKit.draw_text_center(self, Vector2(320, 462), "Z / ENTER: return to title", 12, UiKit.DIM if int(time * 2.0) % 3 != 0 else UiKit.WHITE)
