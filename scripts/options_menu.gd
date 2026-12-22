extends Control
## Simple options overlay: music volume, SFX volume, fullscreen, back.
## Used by the title screen and the overworld (X / Escape).

signal closed
signal quit_requested

var open := false
var selected := 0
var time := 0.0
var rows: Array = ["MUSIC VOLUME", "SFX VOLUME", "TEXT SPEED", "FULLSCREEN", "QUIT GAME", "BACK"]
var _last_vol_tick := 0.0
# The menu opens on a key press (Z on the title, X in the overworld). Without this
# guard, the same press would be read by _process on the opening frame and would
# immediately change a value or close the menu again.
var _skip_frame := false


func _ready() -> void:
	position = Vector2.ZERO
	size = Vector2(640, 480)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	set_process(true)


func open_menu() -> void:
	Audio.play_sfx("confirm", -6.0)
	open = true
	visible = true
	selected = 0
	_skip_frame = true
	queue_redraw()


func close_menu() -> void:
	if not open:
		return
	open = false
	visible = false
	Audio.play_sfx("confirm")
	closed.emit()


func _process(delta: float) -> void:
	if not open:
		return
	time += delta
	if _skip_frame:
		_skip_frame = false
		queue_redraw()
		return
	if Input.is_action_just_pressed("move_up"):
		selected = (selected - 1 + rows.size()) % rows.size()
		Audio.play_sfx("select")
	elif Input.is_action_just_pressed("move_down"):
		selected = (selected + 1) % rows.size()
		Audio.play_sfx("select")
	elif Input.is_action_just_pressed("move_left") or Input.is_action_just_pressed("move_right"):
		var dir := 1.0 if Input.is_action_just_pressed("move_right") else -1.0
		Audio.play_sfx("select")
		_adjust(selected, dir)
	elif Input.is_action_just_pressed("cancel"):
		close_menu()
		return
	elif Input.is_action_just_pressed("interact"):
		if selected == 3:
			Settings.set_fullscreen(not Settings.fullscreen)
			Audio.play_sfx("confirm")
		elif selected == 4:
			close_menu()
			quit_requested.emit()
			return
		elif selected == 5:
			close_menu()
			return
		elif selected == 0:
			_adjust(0, 1.0)
		elif selected == 1:
			_adjust(1, 1.0)
		elif selected == 2:
			_adjust(2, 1.0)
	queue_redraw()


func _adjust(row: int, dir: float) -> void:
	if row == 0:
		var before := Settings.music_volume
		Settings.set_music_volume(snappedf(Settings.music_volume + dir * 0.1, 0.1))
		if not is_equal_approx(before, Settings.music_volume):
			Audio.play_sfx("select")
	elif row == 1:
		var before2 := Settings.sfx_volume
		Settings.set_sfx_volume(snappedf(Settings.sfx_volume + dir * 0.1, 0.1))
		if not is_equal_approx(before2, Settings.sfx_volume):
			Audio.play_sfx("select")
	elif row == 2:
		var before3 := Settings.text_speed
		Settings.step_text_speed(dir)
		if not is_equal_approx(before3, Settings.text_speed):
			Audio.play_sfx("select")
	elif row == 3:
		Settings.set_fullscreen(not Settings.fullscreen)
		Audio.play_sfx("confirm")


func debug_press(action: String) -> void:
	# Test helper: emulate one menu input without the Input singleton.
	if not open:
		return
	match action:
		"up":
			selected = (selected - 1 + rows.size()) % rows.size()
		"down":
			selected = (selected + 1) % rows.size()
		"left":
			_adjust(selected, -1.0)
		"right":
			_adjust(selected, 1.0)
		"interact":
			if selected == 3:
				Settings.set_fullscreen(not Settings.fullscreen)
			elif selected == 4:
				open = false
				visible = false
				quit_requested.emit()
			elif selected == 5:
				open = false
				visible = false
				closed.emit()
			else:
				_adjust(selected, 1.0)
		"cancel":
			open = false
			visible = false
			closed.emit()


func _draw() -> void:
	if not open:
		return
	draw_rect(Rect2(0, 0, 640, 480), Color(0.0, 0.0, 0.02, 0.82))
	var bx := 140.0
	var by := 108.0
	var bw := 360.0
	var bh := 330.0
	draw_rect(Rect2(bx, by, bw, bh), Color(0.02, 0.02, 0.04, 0.96))
	draw_rect(Rect2(bx, by, bw, bh), UiKit.WHITE, false, 2.0)
	UiKit.draw_text_center(self, Vector2(320, by + 34), "OPTIONS", 24, UiKit.YELLOW)
	for i in rows.size():
		var y := by + 78.0 + i * 34.0
		var label := str(rows[i])
		var col := UiKit.YELLOW if i == selected else UiKit.WHITE
		var jx := (sin(time * 36.0) * 1.5) if i == selected else 0.0
		UiKit.draw_text(self, Vector2(bx + 40 + jx, y), label, 16, col)
		var val := ""
		if i == 0:
			val = _bar(Settings.music_volume)
		elif i == 1:
			val = _bar(Settings.sfx_volume)
		elif i == 2:
			val = Settings.text_speed_name()
		elif i == 3:
			val = "ON" if Settings.fullscreen else "OFF"
		if val != "":
			UiKit.draw_text(self, Vector2(bx + 214, y), val, 16, col)
		if i == selected:
			UiKit.draw_heart(self, Vector2(bx + 20, y - 7), UiKit.RED, 2)
	UiKit.draw_text_center(self, Vector2(320, by + bh - 16), "ARROWS: change    Z: confirm    X: back", 11, UiKit.GREY)


func _bar(v: float) -> String:
	var n := int(round(v * 10.0))
	var s := ""
	for k in 10:
		s += "■" if k < n else "□"
	return s + " %d%%" % int(round(v * 100.0))
