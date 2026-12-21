extends Node
## Root scene: switches between Title, Overworld, Battle, Boss and Ending,
## owns the global post-process layer and handles death / reload flows.

const TITLE_SCENE := preload("res://scenes/Title.tscn")
const OVERWORLD_SCENE := preload("res://scenes/Overworld.tscn")
const BATTLE_SCENE := preload("res://scenes/Battle.tscn")
const BOSS_SCENE := preload("res://scenes/BossFrisk.tscn")
const ENDING_SCENE := preload("res://scenes/Ending.tscn")

var current: Node = null
var glitch_layer: ColorRect
var game_over_node: Control
var _dying := false


func _ready() -> void:
	# Global VHS / glitch post-process layer, always on top.
	var layer := CanvasLayer.new()
	layer.name = "PostProcess"
	layer.layer = 100
	add_child(layer)
	glitch_layer = ColorRect.new()
	glitch_layer.name = "GlitchLayer"
	glitch_layer.set_script(load("res://scripts/glitch_layer.gd"))
	layer.add_child(glitch_layer)

	var args := OS.get_cmdline_user_args()
	if args.has("--tour"):
		_run_tour()
		return
	if args.has("--start-at"):
		var idx := args.find("--start-at")
		var target := "1"
		if idx + 1 < args.size():
			target = args[idx + 1]
		GameState.new_run()
		match target:
			"battle":
				start_battle("froggit_survivor", "froggit_ruins")
				return
			"boss":
				GameState.current_room = "corridor"
				SaveConflict.update_checkpoint("boss", "corridor", Vector2(540, 290), 1)
				start_boss(1)
				return
			"ending":
				show_ending()
				return
			_:
				start_overworld("ruins_entry", Vector2(320, 92))
				return
	show_title()


func _clear_current() -> void:
	Dialog.active = false
	if current != null and is_instance_valid(current):
		current.queue_free()
	current = null
	if Dialog.box != null and not is_instance_valid(Dialog.box):
		Dialog.box = null


func show_title() -> void:
	_clear_current()
	Audio.stop_music()
	GameState.time_running = false
	var t := TITLE_SCENE.instantiate()
	add_child(t)
	current = t
	t.start_new.connect(start_new_game)
	t.continue_game.connect(continue_game)
	t.quit_game.connect(func(): get_tree().quit())


func start_new_game() -> void:
	GameState.new_run()
	SaveConflict.frisk_pressure = 0.0
	start_overworld("ruins_entry", Vector2(320, 92))


func continue_game() -> void:
	if not SaveConflict.load_player_into_state():
		start_new_game()
		return
	GameState.full_heal()
	var cp: Dictionary = GameState.checkpoint
	var room: String = str(cp.get("room", GameState.current_room))
	if not Rooms.room_exists(room):
		room = "ruins_entry"
	var spawn: Vector2 = cp.get("spawn", Vector2(320, 92))
	if str(cp.get("mode", "overworld")) == "boss":
		start_boss(int(cp.get("boss_phase", 1)))
	else:
		start_overworld(room, spawn)


func start_overworld(room_id: String, spawn: Vector2) -> void:
	_clear_current()
	Audio.stop_music()
	var ow := OVERWORLD_SCENE.instantiate()
	ow.initial_room = room_id
	ow.initial_spawn = spawn
	add_child(ow)
	current = ow
	ow.battle_requested.connect(_on_battle_requested)
	ow.boss_requested.connect(_on_boss_requested)
	ow.title_requested.connect(show_title)
	GameState.time_running = true
	Audio.play_music(str(Story.CHAPTERS.get(int(Rooms.get_room(room_id).get("chapter", 1)), {}).get("music", "ruins")))


func _on_battle_requested(enemy_id: String, npc_id: String) -> void:
	start_battle(enemy_id, npc_id)


func start_battle(enemy_id: String, npc_id: String) -> void:
	_clear_current()
	var b := BATTLE_SCENE.instantiate()
	b.enemy_id = enemy_id
	b.npc_id = npc_id
	add_child(b)
	current = b
	b.finished.connect(_on_battle_finished)
	GameState.time_running = true


func _on_battle_finished(result: Dictionary) -> void:
	var outcome := str(result.get("outcome", "flee"))
	if outcome == "dead":
		_handle_death()
		return
	var enemy := Enemies.get_enemy(str(result.get("enemy", "")))
	if outcome == "spare":
		var helped_id := str(enemy.get("helped_id", result.get("npc_id", "")))
		if helped_id != "":
			GameState.mark_helped(helped_id)
		GameState.set_flag("spared_" + str(result.get("enemy", "")), true)
		SaveConflict.stability_add(15.0)
		Audio.play_sfx("save")
	elif outcome == "kill":
		GameState.set_flag("killed_" + str(result.get("enemy", "")), true)
		SaveConflict.stability_add(-10.0)
	GameState.set_flag("pending_battle_result", result)
	var cp: Dictionary = GameState.checkpoint
	var room := str(cp.get("room", GameState.current_room))
	var spawn: Vector2 = cp.get("spawn", Vector2(320, 92))
	start_overworld(room, spawn)


func _on_boss_requested() -> void:
	start_boss(1)


func start_boss(phase: int) -> void:
	_clear_current()
	var boss := BOSS_SCENE.instantiate()
	boss.start_phase = phase
	add_child(boss)
	current = boss
	boss.finished.connect(_on_boss_finished)
	GameState.time_running = true


func _on_boss_finished(result: Dictionary) -> void:
	if str(result.get("outcome", "")) == "dead":
		_handle_death()
		return
	show_ending()


func _handle_death() -> void:
	if _dying:
		return
	_dying = true
	GameState.time_running = false
	Audio.stop_music()
	var layer := CanvasLayer.new()
	layer.name = "GameOverLayer"
	layer.layer = 80
	add_child(layer)
	game_over_node = Control.new()
	game_over_node.set_script(load("res://scripts/game_over.gd"))
	layer.add_child(game_over_node)
	await game_over_node.done
	layer.queue_free()
	game_over_node = null
	# LOAD: reload the saved file and restart at the checkpoint.
	if SaveConflict.load_player_into_state():
		GameState.full_heal()
	else:
		GameState.full_heal()
	SaveConflict.frisk_pressure = 0.0
	GameState.deaths += 1
	var cp: Dictionary = GameState.checkpoint
	_dying = false
	Audio.play_sfx("confirm")
	if str(cp.get("mode", "overworld")) == "boss":
		start_boss(int(cp.get("boss_phase", 1)))
	else:
		start_overworld(str(cp.get("room", "ruins_entry")), cp.get("spawn", Vector2(320, 92)))


func show_ending() -> void:
	_clear_current()
	Audio.stop_music()
	GameState.time_running = false
	var e := ENDING_SCENE.instantiate()
	add_child(e)
	current = e
	e.finished.connect(show_title)


# ------------------------------------------------------------- screenshot tour

func _wait(seconds: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(seconds * 1000.0):
		await get_tree().process_frame


func _send_action(action: String, pressed: bool) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = pressed
	Input.parse_input_event(ev)


func _tap(action: String) -> void:
	_send_action(action, true)
	await get_tree().process_frame
	await get_tree().process_frame
	_send_action(action, false)
	await get_tree().process_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var dir := ProjectSettings.globalize_path("res://screenshots")
	DirAccess.make_dir_recursive_absolute(dir)
	img.save_png(dir.path_join(name + ".png"))
	print("[tour] screenshot ", name, " ", img.get_size())


## Automated visual tour: visits every key screen and saves PNG screenshots.
func _run_tour() -> void:
	print("[tour] start")
	await _wait(0.5)
	show_title()
	await _wait(0.8)
	await _shot("01_title")

	# New game: ruins + opening dialogue.
	GameState.new_run()
	start_overworld("ruins_entry", Vector2(320, 92))
	await _wait(2.2)
	await _shot("02_ruins_opening_dialog")
	# Advance all opening lines.
	for i in 4:
		await _tap("interact")
		await _wait(0.35)
		await _tap("interact")
		await _wait(0.35)
	await _wait(0.6)
	await _shot("03_ruins_room")

	# Echo (timeline tear) with ghost of Frisk.
	var ow: Node = current
	ow.debug_interact("echo_ruins")
	await _wait(1.6)
	await _shot("04_ruins_echo_ghost")
	for i in 4:
		await _tap("interact")
		await _wait(0.3)
		await _tap("interact")
		await _wait(0.3)
	await _wait(0.5)

	# Save point (unstable save panel: Frisk stats flicker).
	ow.debug_interact("save_ruins")
	await _wait(0.25)
	await _shot("05_save_panel_frisk_flicker")
	ow.save_panel.select_option()
	await _wait(0.5)
	await _shot("06_save_panel_saved")
	ow.save_panel.close()
	await _wait(0.4)

	# Froggit survivor dialogue + battle.
	ow.player.position = Vector2(330, 310)
	await _wait(0.2)
	ow.debug_interact("froggit_ruins")
	await _wait(1.2)
	await _shot("07_froggit_dialog_before_battle")
	await _tap("interact")
	await _wait(0.4)
	await _tap("interact")
	await _wait(1.5)
	# Battle scene should be active now.
	if current != null and current.has_method("_do_fight_minigame"):
		var b: Node = current
		b.debug_no_attacks = true
		await _wait(0.6)
		await _shot("08_battle_froggit_menu")
		await _tap("interact")  # FIGHT
		await _wait(0.48)
		await _tap("interact")  # strike near centre
		await _wait(0.6)
		await _shot("09_battle_fight_hit")
		await _wait(1.2)
		# ACT > OVERWRITE
		await _tap("move_right")
		await _tap("interact")
		await _wait(0.2)
		await _tap("move_down")
		await _tap("move_down")
		await _shot("10_battle_act_menu")
		await _tap("interact")
		await _wait(0.8)
		await _shot("11_battle_overwrite")
		await _tap("interact")
		await _wait(0.8)
		# MERCY > SPARE
		await _tap("move_right")
		await _tap("move_right")
		await _tap("interact")
		await _wait(0.2)
		await _shot("12_battle_mercy_spare")
		await _tap("interact")
		await _wait(1.0)
		await _shot("13_battle_spared")
		await _tap("interact")
		await _wait(1.2)

	# Other rooms.
	if current == null or not current.has_method("enter_room"):
		start_overworld("snowdin", Vector2(320, 120))
	ow = current
	await _wait(2.0)
	GameState.set_flag("intro_ruins")
	await _shot("14_snowdin")
	ow.debug_interact("echo_snowdin")
	await _wait(1.4)
	await _shot("15_snowdin_echo")
	for i in 4:
		await _tap("interact")
		await _wait(0.25)
		await _tap("interact")
		await _wait(0.25)
	await _wait(0.4)

	start_overworld("waterfall", Vector2(320, 100))
	await _wait(1.6)
	await _shot("16_waterfall")
	ow = current
	ow.debug_interact("echo_flower_2")
	await _wait(1.3)
	await _shot("17_waterfall_echo_flower")
	for i in 3:
		await _tap("interact")
		await _wait(0.25)
		await _tap("interact")
		await _wait(0.25)

	start_overworld("hotland", Vector2(320, 100))
	await _wait(1.6)
	await _shot("18_hotland")
	ow = current
	ow.player.position = Vector2(150, 310)
	ow.debug_interact("sans")
	await _wait(2.4)
	await _shot("19_sans_dialog")
	for i in 30:
		if Dialog.active:
			await _tap("interact")
			await _wait(0.12)
			await _tap("interact")
			await _wait(0.12)
		else:
			break
	await _wait(0.6)

	start_overworld("corridor", Vector2(90, 300))
	await _wait(2.0)
	await _shot("20_corridor_start")
	for i in 4:
		await _tap("interact")
		await _wait(0.25)
		await _tap("interact")
		await _wait(0.25)
	# Approach Frisk: corruption rises.
	ow = current
	ow.player.position = Vector2(430, 300)
	await _wait(1.2)
	await _shot("21_corridor_frisk_glitch")
	ow.player.position = Vector2(470, 300)
	await _wait(0.4)
	ow.debug_interact("frisk")
	await _wait(1.3)
	await _shot("22_frisk_dialog")
	for i in 10:
		if Dialog.active:
			await _tap("interact")
			await _wait(0.2)
			await _tap("interact")
			await _wait(0.2)
		else:
			break
	await _wait(1.2)

	# Boss: phase 1.
	if current != null and current.has_method("_phase3_loop"):
		var boss: Node = current
		boss.debug_no_attacks = true
		await _wait(0.6)
		await _shot("23_boss_intro")
		for i in 24:
			if boss.state == 0:
				await _tap("interact")
				await _wait(0.25)
			else:
				break
		await _wait(0.5)
		await _shot("24_boss_phase1_menu")
		# Do one FIGHT.
		await _tap("interact")
		await _wait(0.48)
		await _tap("interact")
		await _wait(0.6)
		await _shot("25_boss_phase1_slash")
		await _wait(1.0)
		# Jump to phase 2 via ACT OVERWRITE x3? Use direct calls for the tour.
		await _tap("move_right")
		await _tap("interact")
		await _wait(0.15)
		await _tap("move_down")
		await _tap("move_down")
		await _tap("interact")
		await _wait(0.6)
		await _shot("26_boss_act_overwrite")
		await _tap("interact")
		await _wait(0.8)
		await _tap("interact")
		await _wait(0.6)
		# Force phase 2 transition for the tour.
		boss._transition_to_phase(2)
		await _wait(1.6)
		await _shot("27_boss_phase2_transition_text")
		for i in 12:
			if boss.state == 12:
				await _tap("interact")
				await _wait(0.3)
			else:
				break
		await _wait(0.6)
		# Trigger enemy attack in phase 2 (with attacks for the visual, then no death risk).
		boss.debug_no_attacks = false
		boss.state = 9
		boss.attack_time = 0.0
		boss.attack_duration = 1.6
		boss.spawn_timer = 0.1
		boss.wave_index = 0
		boss.bullets.clear()
		boss.soul_pos = Vector2(320, 320)
		boss.soul_visible = true
		boss.invuln = 5.0
		await _wait(0.9)
		await _shot("28_boss_phase2_ui_chaos")
		await _wait(1.0)
		boss.debug_no_attacks = true
		boss.soul_visible = false
		# LOAD grab overlay.
		boss._load_grab()
		await _wait(0.8)
		await _shot("29_boss_load_grab")
		await _wait(2.2)
		await _tap("interact")
		await _wait(0.6)
		# Force phase 3.
		boss._transition_to_phase(3)
		await _wait(1.6)
		await _shot("30_boss_phase3_text")
		for i in 14:
			if boss.state == 12:
				await _tap("interact")
				await _wait(0.3)
			else:
				break
		await _wait(1.2)
		boss.debug_no_attacks = false
		boss.invuln = 6.0
		await _wait(1.2)
		boss.invuln = 6.0
		await _shot("31_boss_phase3_save_war")
		await _wait(0.3)

	# Ending screen.
	show_ending()
	await _wait(0.8)
	await _shot("32_ending_choice")
	await _tap("interact")
	await _wait(1.5)
	await _shot("33_ending_epilogue")
	for i in 30:
		if Dialog.active:
			await _tap("interact")
			await _wait(0.15)
			await _tap("interact")
			await _wait(0.15)
		else:
			break
	await _wait(0.6)
	await _shot("34_ending_summary")
	print("[tour] done")
	await _wait(0.2)
	get_tree().quit()
