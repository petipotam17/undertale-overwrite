extends Node2D
## Title screen: UNDERTALE: OVERWRITE (alternative title flickers to CONFLICT).

signal start_new
signal continue_game
signal quit_game

var menu_items: Array = []
var selected := 0
var time := 0.0
var _started := false
var options: Control
# The title is often reached by a key press (closing the ending summary or a fade).
# Ignore input briefly so that same press does not pick BEGIN immediately.
var _open_guard := 0.15


func _ready() -> void:
	Audio.play_music("title")
	GameState.time_running = false
	menu_items = ["BEGIN"]
	if SaveConflict.has_continue_save():
		menu_items.append("CONTINUE")
	menu_items.append("OPTIONS")
	menu_items.append("QUIT")
	selected = 0
	options = load("res://scripts/options_menu.gd").new()
	options.name = "Options"
	add_child(options)
	options.quit_requested.connect(func(): quit_game.emit())
	# The title screen stays almost clean; the corruption belongs to the world.
	Glitch.base_override = 0.05
	Glitch.pulse(0.3, 0.35)


func _exit_tree() -> void:
	Glitch.base_override = -1.0


func _process(delta: float) -> void:
	time += delta
	if _open_guard > 0.0:
		_open_guard -= delta
		queue_redraw()
		return
	if _started:
		return
	if options != null and options.open:
		return
	if Input.is_action_just_pressed("move_up"):
		selected = (selected - 1 + menu_items.size()) % menu_items.size()
		Audio.play_sfx("select")
	if Input.is_action_just_pressed("move_down"):
		selected = (selected + 1) % menu_items.size()
		Audio.play_sfx("select")
	if Input.is_action_just_pressed("interact"):
		_started = true
		Audio.play_sfx("confirm")
		match str(menu_items[selected]):
			"BEGIN":
				start_new.emit()
			"CONTINUE":
				continue_game.emit()
			"OPTIONS":
				_started = false
				options.open_menu()
			_:
				quit_game.emit()
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(0, 0, 640, 480), Color(0, 0, 0))
	# Real Ruins capture (raw -> title_ruins.png) as a dim, slow-burning backdrop.
	var back := UiKit.tex("res://assets/backgrounds/title_ruins.png")
	if back != null:
		draw_texture_rect(back, Rect2(0, 0, 640, 480), false, Color(0.6, 0.62, 0.72, 0.5))
	draw_rect(Rect2(0, 0, 640, 480), Color(0.0, 0.0, 0.02, 0.42))

	# Faint background grid, like a save file waiting to be written.
	for x in range(0, 640, 40):
		draw_line(Vector2(x, 0), Vector2(x, 480), Color(1, 1, 1, 0.025), 1.0)
	for y in range(0, 480, 40):
		draw_line(Vector2(0, y), Vector2(640, y), Color(1, 1, 1, 0.025), 1.0)

	# Original title logo from the assets, with occasional chromatic ghost.
	var logo := UiKit.tex("res://assets/battle/ui/undertale_title.png")
	var glitch_on := SaveConflict.get_corruption() > 0.25 and int(time * 7.0) % 9 == 0
	var jitter := Vector2(sin(time * 31.0) * 2.0, 0) if glitch_on else Vector2.ZERO
	if logo != null:
		if glitch_on:
			draw_texture_rect(logo, Rect2(160 - 4, 34, 320, 240), false, Color(1.0, 0.2, 0.2, 0.45))
			draw_texture_rect(logo, Rect2(160 + 4, 34, 320, 240), false, Color(0.2, 0.8, 1.0, 0.35))
		draw_texture_rect(logo, Rect2(160 + jitter.x, 34, 320, 240), false)
	else:
		UiKit.draw_text_center(self, Vector2(320, 140), "UNDERTALE", 46, UiKit.WHITE)

	# Subtitle flickers between OVERWRITE and the alternative title CONFLICT.
	var alt := int(time / 2.6) % 4 == 3
	var subtitle_text := "CONFLICT" if alt else "OVERWRITE"
	var sub_col := Color(1.0, 0.25, 0.25) if alt else UiKit.ORANGE
	var sub_x := 320.0 + (sin(time * 47.0) * 1.5 if alt else 0.0)
	UiKit.draw_text_center(self, Vector2(sub_x, 306), subtitle_text, 40, Color(0.5, 0.1, 0.1, 0.6))
	UiKit.draw_text_center(self, Vector2(320, 304), subtitle_text, 40, sub_col)
	UiKit.draw_text_center(self, Vector2(320, 330), "an UNDERTALE fangame  ·  after the neutral ending", 13, UiKit.GREY)

	# Menu.
	var base_y := 358.0
	for i in menu_items.size():
		var y := base_y + i * 26.0
		var col := UiKit.YELLOW if i == selected else UiKit.WHITE
		var jx := 0.0
		if i == selected and SaveConflict.get_corruption() > 0.3:
			jx = sin(time * 40.0) * 1.0
		UiKit.draw_text_center(self, Vector2(320 + jx, y), str(menu_items[i]), 19, col)
		if i == selected:
			var w := UiKit.font().get_string_size(str(menu_items[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x if UiKit.font() else 60.0
			UiKit.draw_heart(self, Vector2(320 - w * 0.5 - 22, y - 7), UiKit.RED, 2)

	UiKit.draw_text_center(self, Vector2(320, 458), "Z / ENTER: confirm    ARROWS / ZQSD (AZERTY) / WASD: move    X: back", 11, UiKit.DIM)
	var ver := "v" + str(ProjectSettings.get_setting("application/config/version", "1.0.0"))
	var vw := UiKit.font().get_string_size(ver, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x if UiKit.font() else 30.0
	UiKit.draw_text(self, Vector2(628 - vw, 458), ver, 11, UiKit.DIM)
	# Top-left: the real player save (written on disk), then Frisk's corrupted
	# file which is narrative decor and is labelled as such.
	var real_line := SaveConflict.player_save_summary()
	if real_line != "":
		UiKit.draw_text(self, Vector2(14, 18), "your save: %s" % real_line, 12, Color(0.75, 0.92, 1.0, 0.9))
	else:
		UiKit.draw_text(self, Vector2(14, 18), "your save: none yet", 12, Color(0.6, 0.65, 0.7, 0.8))
	if SaveConflict.frisk_erased:
		UiKit.draw_text(self, Vector2(14, 34), "frisk_save (story): ERASED", 12, UiKit.CYAN)
	else:
		var flick := 0.55 + 0.25 * absf(sin(time * 3.0))
		UiKit.draw_text(self, Vector2(14, 34), "frisk_save (story, corrupted): %s" % SaveConflict.frisk_stats_line(), 12, Color(1.0, 0.35, 0.35, flick))
