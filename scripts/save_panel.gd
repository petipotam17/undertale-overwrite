extends Control
## Unstable SAVE panel. The save text flickers to Frisk's stats for a fraction
## of a second, and writing the file can trigger Frisk's interference.

signal closed

var is_open := false
var selected := 0
var _options: Array = ["SAVE", "RETURN"]
var _status := ""
var _flicker_time := 0.0
var _flicker_total := 0.0
var _flicker_cooldown := 0.0
var _interference_shown := 0.0
var _time := 0.0
var _saved_once := false
var _pos := Vector2.ZERO
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2.ZERO
	size = Vector2(640, 480)
	visible = false
	_rng.seed = 777


func open(pos: Vector2) -> void:
	_pos = pos
	is_open = true
	visible = true
	selected = 0
	_saved_once = false
	_status = ""
	_flicker_time = 0.0
	_flicker_total = 0.45
	_flicker_cooldown = 0.35
	Audio.play_sfx("save")
	SaveConflict.frisk_interference.connect(_on_interference)
	while is_open:
		await get_tree().process_frame
	if SaveConflict.frisk_interference.is_connected(_on_interference):
		SaveConflict.frisk_interference.disconnect(_on_interference)
	visible = false
	closed.emit()


func _on_interference() -> void:
	_interference_shown = 0.5
	_flicker_time = _flicker_total
	Glitch.pulse(0.9, 0.5)
	Audio.play_sfx("glitch")


func close() -> void:
	is_open = false


## Programmatic selection (also used by tests).
func select_option() -> void:
	if not is_open:
		return
	if selected == 0:
		_do_save()
	else:
		Audio.play_sfx("cancel")
		close()


func _do_save() -> void:
	var res := SaveConflict.save_player(_pos, true)
	_saved_once = true
	if bool(res.get("interfered", false)):
		_status = "The file was written... by someone else too."
		Audio.play_sfx("glitch")
		Glitch.pulse(0.9, 0.5)
	else:
		_status = "File saved. The reality steadies a little."
		SaveConflict.stability_add(2.0)
		Audio.play_sfx("save")
	SaveConflict.update_checkpoint("overworld", GameState.current_room, _pos)
	# Make sure the ink override (stability etc.) stays on disk.
	SaveConflict.sync_from_state(_pos)
	SaveConflict.write_player_save()


func _process(delta: float) -> void:
	if not is_open:
		return
	_time += delta
	if _flicker_time > 0.0:
		_flicker_time = maxf(0.0, _flicker_time - delta)
	if _interference_shown > 0.0:
		_interference_shown = maxf(0.0, _interference_shown - delta)
	if Input.is_action_just_pressed("move_up"):
		selected = (selected - 1 + _options.size()) % _options.size()
		Audio.play_sfx("select")
	if Input.is_action_just_pressed("move_down"):
		selected = (selected + 1) % _options.size()
		Audio.play_sfx("select")
	if Input.is_action_just_pressed("interact"):
		select_option()
	if Input.is_action_just_pressed("cancel"):
		Audio.play_sfx("cancel")
		close()
	queue_redraw()


func _draw() -> void:
	if not is_open:
		return
	draw_rect(Rect2(0, 0, 640, 480), Color(0, 0, 0, 0.78))
	var panel := Rect2(64, 120, 512, 270)
	draw_rect(panel, Color(0, 0, 0, 0.96))
	draw_rect(Rect2(panel.position.x, panel.position.y, panel.size.x, 4), UiKit.WHITE)
	draw_rect(Rect2(panel.position.x, panel.end.y - 4, panel.size.x, 4), UiKit.WHITE)
	draw_rect(Rect2(panel.position.x, panel.position.y, 4, panel.size.y), UiKit.WHITE)
	draw_rect(Rect2(panel.end.x - 4, panel.position.y, 4, panel.size.y), UiKit.WHITE)

	UiKit.draw_text(self, Vector2(90, 158), "UNDERTALE: OVERWRITE", 16, UiKit.YELLOW)
	UiKit.draw_text(self, Vector2(90, 184), "Name: %s    LV %d    %s" % [GameState.player_name, GameState.lv, GameState.format_time()], 16, UiKit.WHITE)
	var room_title: String = str(Story.CHAPTERS.get(GameState.chapter, {}).get("title", ""))
	UiKit.draw_text(self, Vector2(90, 208), "Room: %s" % room_title, 15, UiKit.GREY)

	# The unstable save text: normally your save, sometimes Frisk's stats.
	var hijacked := _flicker_time > 0.0 or _interference_shown > 0.0
	var jitter := 0.0
	if hijacked:
		jitter = sin(_time * 40.0) * 1.5
	if hijacked:
		UiKit.draw_text(self, Vector2(90 + jitter, 244), "FRISK   %s" % SaveConflict.frisk_stats_line(), 18, Color(1.0, 0.25, 0.25))
		UiKit.draw_text(self, Vector2(90, 266), "his save is still written over this area", 13, Color(0.85, 0.35, 0.35))
	else:
		UiKit.draw_text(self, Vector2(90, 244), "You    LV %d    EXP %d    %s" % [GameState.lv, GameState.xp, GameState.format_time()], 17, UiKit.WHITE)
		UiKit.draw_text(self, Vector2(90, 266), "Reality stability: %d%%" % int(round(SaveConflict.determination_stability)), 13, UiKit.GREY)

	if _status != "":
		UiKit.draw_text(self, Vector2(90, 292), _status, 14, UiKit.CYAN)

	for i in _options.size():
		var y := 322.0 + i * 26.0
		var col := UiKit.YELLOW if i == selected else UiKit.WHITE
		UiKit.draw_text(self, Vector2(122, y), _options[i], 17, col)
		if i == selected:
			UiKit.draw_heart(self, Vector2(103, y - 6), UiKit.RED, 2)

	UiKit.draw_text(self, Vector2(440, 374), "Z / ENTER / X", 12, UiKit.DIM)
