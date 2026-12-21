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
				SaveConflict.update_checkpoint("boss", "corridor", Vector2(344, 340), 1)
				start_boss(1)
				return
			"ending":
				show_ending()
				return
			_:
				start_overworld("ruins_entry", Vector2(320, 280))
				return
	show_title()


func _clear_current() -> void:
	Dialog.active = false
	Glitch.base_override = -1.0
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
	start_overworld("ruins_entry", Vector2(320, 280))


func continue_game() -> void:
	if not SaveConflict.load_player_into_state():
		start_new_game()
		return
	GameState.full_heal()
	var cp: Dictionary = GameState.checkpoint
	var room: String = str(cp.get("room", GameState.current_room))
	if not Rooms.room_exists(room):
		room = "ruins_entry"
	var spawn: Vector2 = cp.get("spawn", Vector2(320, 280))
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
	var spawn: Vector2 = cp.get("spawn", Vector2(320, 280))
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
		start_overworld(str(cp.get("room", "ruins_entry")), cp.get("spawn", Vector2(320, 280)))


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
	# Wait for a freshly drawn frame, but never block forever (macOS App Nap
	# can delay rendering when the window is not in front).
	var done := [false]
	var cb := func(): done[0] = true
	RenderingServer.frame_post_draw.connect(cb, CONNECT_ONE_SHOT)
	var t0 := Time.get_ticks_msec()
	while not done[0] and Time.get_ticks_msec() - t0 < 900:
		await get_tree().process_frame
	if RenderingServer.frame_post_draw.is_connected(cb):
		RenderingServer.frame_post_draw.disconnect(cb)
	var img := get_viewport().get_texture().get_image()
	var dir := ProjectSettings.globalize_path("res://screenshots")
	DirAccess.make_dir_recursive_absolute(dir)
	img.save_png(dir.path_join(name + ".png"))
	print("[tour] screenshot ", name, " ", img.get_size())


## Automated visual tour: visits every key screen and saves PNG screenshots.
func _run_tour() -> void:
	print("[tour] start")
	# Keep the window in front so macOS does not throttle rendering (App Nap).
	DisplayServer.window_move_to_foreground()
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, true)
	await _wait(0.5)
	show_title()
	await _wait(0.8)
	await _shot("01_title")
	# Options overlay: music/SFX volume, fullscreen.
	if current != null and current.get("options") != null:
		current.options.open_menu()
		await _wait(0.3)
		current.options.debug_press("down")
		current.options.debug_press("right")
		await _wait(0.25)
		await _shot("01b_options_menu")
		current.options.close_menu()
		Settings.set_sfx_volume(0.8)
		await _wait(0.3)

	# New game: ruins + opening dialogue.
	GameState.new_run()
	start_overworld("ruins_entry", Vector2(320, 280))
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

	var ow: Node = current
	# Corruption at low stability (and Frisk pressure) vs high stability: same room, same shader.
	var st_keep: float = SaveConflict.determination_stability
	SaveConflict.determination_stability = 4.0
	SaveConflict.set_frisk_pressure(74.0)
	await _wait(0.7)
	await _shot("03a_ruins_corruption_low_stability")
	SaveConflict.determination_stability = 96.0
	SaveConflict.set_frisk_pressure(0.0)
	await _wait(0.7)
	await _shot("03b_ruins_high_stability")
	SaveConflict.determination_stability = st_keep
	await _wait(0.5)
	# Ruins puzzle: wake the three rune plates on the floor.
	ow.player.position = Vector2(140, 390)
	await _wait(0.35)
	ow.player.position = Vector2(500, 390)
	await _wait(0.35)
	await _shot("03b_ruins_runes_two_lit")
	ow.player.position = Vector2(320, 430)
	await _wait(0.5)
	await _tap("interact")
	await _wait(0.5)
	await _shot("03c_ruins_runes_solved")
	await _tour_dialog(30)
	await _wait(0.4)
	# Echo (timeline tear) with ghost of Frisk.
	ow.player.position = Vector2(486, 304)
	await _wait(0.2)
	ow.debug_interact("echo_ruins")
	await _wait(1.6)
	await _shot("04_ruins_echo_ghost")
	# Advance the whole echo dialogue and wait until the overworld is free again.
	await _tour_until(func(): return not ow.busy and not Dialog.active, 16.0, "interact")
	await _wait(0.4)

	# Save point (unstable save panel: Frisk stats flicker).
	ow.player.position = Vector2(186, 236)
	await _wait(0.2)
	ow.debug_interact("save_ruins")
	await _wait(0.25)
	await _shot("05_save_panel_frisk_flicker")
	ow.save_panel.select_option()
	await _wait(0.5)
	await _shot("06_save_panel_saved")
	ow.save_panel.close()
	await _wait(0.4)

	# Froggit survivor dialogue + battle.
	await _tour_until(func(): return not ow.busy and not Dialog.active, 8.0, "interact")
	ow.player.position = Vector2(400, 372)
	await _wait(0.2)
	ow.debug_interact("froggit_ruins")
	await _wait(1.0)
	await _tap("interact")
	await _wait(0.7)
	await _shot("07_froggit_dialog_before_battle")
	await _tour_dialog(30)
	await _wait(0.3)
	# Battle scene should be active now.
	if current != null and current.has_method("_do_fight_minigame"):
		var b: Node = current
		b.debug_no_attacks = true
		await _tour_until(func(): return b.state == 1, 6.0, "")
		await _wait(0.3)
		await _shot("08_battle_froggit_menu")
		await _tap("interact")  # FIGHT
		await _wait(0.50)
		await _tap("interact")  # strike near centre
		await _wait(0.30)
		await _shot("09_battle_fight_hit")
		await _tour_until(func(): return b.state == 9, 5.0, "")
		await _tap("interact")  # skip enemy talk
		await _tour_until(func(): return b.state == 1, 16.0, "")
		await _wait(0.25)
		# ACT > OVERWRITE
		await _tap("move_right")
		await _tap("interact")
		await _wait(0.2)
		await _tap("move_down")
		await _tap("move_down")
		await _wait(0.2)
		await _shot("10_battle_act_menu")
		await _tap("interact")
		await _wait(0.55)
		await _shot("11_battle_overwrite")
		await _tap("interact")  # skip result confirm
		await _tour_until(func(): return b.state == 9, 5.0, "")
		await _tap("interact")  # skip enemy talk
		await _tour_until(func(): return b.state == 1, 16.0, "")
		await _wait(0.25)
		# MERCY > SPARE
		await _tap("move_right")
		await _tap("move_right")
		await _tap("move_right")
		await _tap("interact")
		await _wait(0.25)
		await _shot("12_battle_mercy_spare")
		await _tap("interact")
		await _wait(0.75)
		await _shot("13_battle_spared")
		await _tap("interact")  # skip spare confirm
		await _tour_until(func(): return current == null or not current.has_method("_do_fight_minigame"), 6.0, "")
		await _wait(0.8)
		await _tour_dialog(30)  # pending battle result dialog in the overworld
		await _wait(0.4)

	# Other rooms.
	if current == null or not current.has_method("enter_room") or str(current.room.get("id", "")) != "snowdin":
		start_overworld("snowdin", Vector2(320, 300))
	ow = current
	GameState.set_flag("intro_ruins")
	await _wait(1.0)
	await _shot("14_snowdin")
	ow.debug_interact("echo_snowdin")
	await _wait(1.4)
	await _shot("15_snowdin_echo")
	await _tour_until(func(): return not ow.busy and not Dialog.active, 16.0, "interact")
	await _wait(0.4)
	# Snowdin puzzle: light the three frozen lanterns (each toggles its neighbours).
	ow.debug_interact("lantern_0")
	await _wait(0.35)
	ow.debug_interact("lantern_2")
	await _wait(0.5)
	await _tap("interact")
	await _wait(0.5)
	await _shot("15b_snowdin_lanterns_solved")
	await _tour_dialog(30)
	await _wait(0.4)

	start_overworld("waterfall", Vector2(320, 250))
	await _wait(1.2)
	await _shot("16_waterfall")
	ow = current
	ow.player.position = Vector2(300, 190)
	ow.debug_interact("echo_flower_2")
	await _wait(1.3)
	await _shot("17_waterfall_echo_flower")
	await _tour_until(func(): return not ow.busy and not Dialog.active, 16.0, "interact")
	await _wait(0.3)
	# Waterfall puzzle: ring the chimes in the right order (pale, cyan, rose).
	ow.player.position = Vector2(320, 230)
	ow.debug_interact("chime_pale")
	await _wait(0.35)
	ow.player.position = Vector2(84, 270)
	ow.debug_interact("chime_cyan")
	await _wait(0.35)
	await _shot("17b_waterfall_chimes_two")
	ow.player.position = Vector2(566, 258)
	ow.debug_interact("chime_rose")
	await _wait(0.5)
	await _tap("interact")
	await _wait(0.5)
	await _shot("17c_waterfall_chimes_solved")
	await _tour_until(func(): return not ow.busy and not Dialog.active, 16.0, "interact")
	await _wait(0.3)

	start_overworld("hotland", Vector2(320, 100))
	await _wait(1.2)
	await _shot("18_hotland")
	ow = current
	ow.player.position = Vector2(140, 250)
	ow.debug_interact("sans")
	await _wait(2.2)
	await _shot("19_sans_dialog")
	await _tour_dialog(60)
	await _wait(0.5)
	# Hotland puzzle: the CORE keypad (3-1-5).Vegetoid first has to be spared.
	GameState.mark_helped("vegetoid_hotland")
	ow.debug_rebuild()
	await _wait(0.4)
	await _shot("19a_hotland_vegetoid_aside")
	ow.player.position = Vector2(376, 404)
	await _wait(0.25)
	ow.debug_interact("keypad")
	await _wait(0.35)
	await _shot("19b_hotland_keypad")
	for act in ["up", "up", "up", "right", "up", "right", "up", "up", "up", "up", "up"]:
		ow.debug_press(act)
	await _wait(0.35)
	await _shot("19c_hotland_keypad_code")
	ow.debug_press("interact")
	await _wait(0.5)
	await _shot("19d_hotland_keypad_unlocked")
	await _tour_until(func(): return not ow.busy and not Dialog.active, 16.0, "interact")
	await _wait(0.3)

	# CORE: playable room (Flowey, echo, Sea Tea, Moldsmal survivor battle).
	start_overworld("core", Vector2(322, 446))
	await _wait(1.2)
	ow = current
	await _tour_until(func(): return not ow.busy and not Dialog.active, 16.0, "interact")
	await _wait(0.4)
	await _shot("19e_core_room")
	ow.player.position = Vector2(394, 360)
	await _wait(0.3)
	ow.debug_interact("flowey_core")
	await _wait(1.4)
	await _shot("19f_core_flowey_dialog")
	await _tour_dialog(60)
	await _wait(0.4)
	# New monster: Moldsmal survivor (menu, ACT > OVERWRITE line, MERCY > SPARE).
	ow.player.position = Vector2(268, 322)
	await _wait(0.3)
	ow.debug_interact("moldsmal_core")
	await _wait(1.0)
	await _tap("interact")
	await _wait(0.7)
	await _tour_dialog(30)
	await _wait(0.4)
	if current != null and current.has_method("_do_fight_minigame"):
		var bm: Node = current
		bm.debug_no_attacks = true
		await _tour_until(func(): return bm.state == 1, 6.0, "")
		await _wait(0.3)
		await _shot("19g_battle_moldsmal_menu")
		await _tap("move_right")
		await _tap("interact")
		await _wait(0.2)
		await _tap("move_down")
		await _tap("move_down")
		await _wait(0.2)
		await _tap("interact")
		await _wait(0.55)
		await _shot("19h_battle_moldsmal_overwrite")
		await _tap("interact")
		await _tour_until(func(): return bm.state == 9, 5.0, "")
		await _tap("interact")
		await _tour_until(func(): return bm.state == 1, 16.0, "")
		await _wait(0.25)
		await _tap("move_right")
		await _tap("move_right")
		await _tap("move_right")
		await _tap("interact")
		await _wait(0.25)
		await _tap("interact")
		await _wait(0.75)
		await _shot("19i_battle_moldsmal_spared")
		await _tap("interact")
		await _tour_until(func(): return current == null or not current.has_method("_do_fight_minigame"), 6.0, "")
		await _wait(0.8)
		await _tour_dialog(30)
		await _wait(0.4)

	# NEW HOME: the throne room (Toriel, dummy, Whimsun survivor, SAVE star, exit to the corridor).
	start_overworld("throne", Vector2(320, 150))
	await _wait(1.2)
	ow = current
	await _tour_until(func(): return not ow.busy and not Dialog.active, 16.0, "interact")
	await _wait(0.4)
	await _shot("19j_throne_room")
	ow.player.position = Vector2(150, 330)
	await _wait(0.3)
	ow.debug_interact("toriel_throne")
	await _wait(1.4)
	await _shot("19k_throne_toriel_dialog")
	await _tour_dialog(60)
	await _wait(0.4)
	ow.player.position = Vector2(530, 320)
	await _wait(0.3)
	ow.debug_interact("whimsun_throne")
	await _wait(1.0)
	await _tap("interact")
	await _wait(0.7)
	await _tour_dialog(30)
	await _wait(0.4)
	if current != null and current.has_method("_do_fight_minigame"):
		var bw: Node = current
		bw.debug_no_attacks = true
		await _tour_until(func(): return bw.state == 1, 6.0, "")
		await _wait(0.3)
		await _shot("19l_battle_whimsun_menu")
		bw.enemy_calmed = true
		await _tap("move_right")
		await _tap("move_right")
		await _tap("move_right")
		await _tap("interact")
		await _wait(0.25)
		await _tap("interact")
		await _wait(0.75)
		await _shot("19m_battle_whimsun_spared")
		await _tap("interact")
		await _tour_until(func(): return current == null or not current.has_method("_do_fight_minigame"), 6.0, "")
		await _wait(0.8)
		await _tour_dialog(30)
		await _wait(0.4)

	start_overworld("corridor", Vector2(244, 352))
	await _wait(1.2)
	ow = current
	await _tour_until(func(): return not ow.busy and not Dialog.active, 16.0, "interact")
	await _wait(0.4)
	await _shot("20_corridor_start")
	# Approach Frisk: corruption rises.
	ow.player.position = Vector2(330, 340)
	await _wait(1.3)
	await _shot("21_corridor_frisk_glitch")
	ow.player.position = Vector2(352, 340)
	await _wait(0.4)
	ow.debug_interact("frisk")
	await _wait(1.2)
	await _shot("22_frisk_dialog")
	await _tour_dialog(30)
	await _wait(0.9)

	# Boss: phase 1 (The Mirror). Boss states: 1 MENU, 5 AIM, 6 ATTACK_ANIM,
	# 8 ENEMY_TALK, 9 ENEMY_ATTACK, 10 LOAD_GRAB, 12 TRANSITION, 13 PHASE3.
	if current != null and current.has_method("_phase3_loop"):
		var boss: Node = current
		boss.debug_no_attacks = true
		await _wait(0.5)
		await _shot("23_boss_intro")
		await _tour_until(func(): return boss.state == 1, 16.0, "interact")
		boss.debug_no_attacks = true
		await _wait(0.4)
		await _shot("24_boss_phase1_menu")
		# Two successive idle frames of Frisk (~0.5 s apart) to show the limb animation:
		# breathing torso, bobbing head, swaying legs.
		await _wait(0.45)
		await _shot("24a_boss_idle_a")
		await _wait(0.5)
		await _shot("24b_boss_idle_b")
		# Phase 1: one critical FIGHT crosses the floor (166 - 28 = 138 <= 160).
		boss.boss_hp = 166
		await _tour_boss_fight(boss, "25_boss_phase1_slash")
		await _tour_until(func(): return boss.state == 12, 6.0, "")
		await _wait(0.55)
		await _shot("26_boss_phase2_text")
		await _tour_until(func(): return boss.state == 1, 18.0, "interact")
		boss.debug_no_attacks = true
		await _wait(0.4)
		await _shot("27_boss_phase2_menu")
		# Phase 2: a big hit makes Frisk lunge for LOAD (160 - 28 = 132 > 80).
		await _tour_boss_fight(boss, "")
		await _tour_until(func(): return boss.state == 10, 4.0, "")
		await _wait(0.45)
		await _shot("28_boss_phase2_load_grab")
		for i in 14:
			if boss.state == 10:
				await _tap("interact")
				await _wait(0.08)
			else:
				break
		await _wait(0.3)
		await _tap("interact")  # skip "You tore the cursor away from LOAD."
		await _tour_until(func(): return boss.state == 8, 4.0, "")
		boss.debug_no_attacks = false
		boss.invuln = 6.0
		await _tap("interact")  # skip the enemy talk → the phase 2 attack starts
		await _tour_until(func(): return boss.state == 9, 3.0, "")
		await _wait(1.6)
		await _shot("29_boss_phase2_attack")
		boss.debug_no_attacks = true
		boss.invuln = 6.0
		await _tour_until(func(): return boss.state == 1, 18.0, "interact")
		boss.debug_no_attacks = true
		await _wait(0.35)
		# Phase 3 trigger: another critical FIGHT at low HP (86 - 28 = 58 <= 80).
		boss.boss_hp = 86
		await _tour_boss_fight(boss, "")
		await _tour_until(func(): return boss.state == 12, 6.0, "")
		await _wait(0.55)
		await _shot("30_boss_phase3_text")
		await _tour_until(func(): return boss.state == 13, 18.0, "interact")
		boss.debug_no_attacks = false
		boss.invuln = 8.0
		await _wait(1.6)
		await _shot("31_boss_phase3_save_war")
		await _wait(0.3)

	# Death capture: a real enemy turn, the soul stays still, HP 1 -> GAME OVER,
	# timeline conflict, then "* But it refused." (Determination LOADs the save).
	await _tour_dialog(30)
	start_battle("froggit_survivor", "froggit_ruins")
	await _wait(0.6)
	if current != null and current.has_method("_do_fight_minigame"):
		var bd: Node = current
		bd.debug_no_attacks = true
		await _tour_until(func(): return bd.state == 1, 10.0, "")
		bd.debug_no_attacks = false
		await _tap("interact")  # FIGHT
		await _tour_until(func(): return bd.state == 5, 2.0, "")
		await _tap("interact")  # strike (not lethal)
		await _tour_until(func(): return bd.state == 8, 10.0, "")
		await _tap("interact")  # skip the enemy talk -> attack starts
		await _tour_until(func(): return bd.state == 9, 4.0, "")
		await _wait(0.6)
		GameState.hp = 1
		bd.debug_hurt(99)
		await _tour_until(func(): return game_over_node != null and game_over_node._t >= 1.35, 30.0, "")
		await _shot("35_death_timeline_conflict")
		await _tour_until(func(): return game_over_node != null and game_over_node._t >= 3.85, 30.0, "")
		await _shot("36_death_but_it_refused")
		await _tour_until(func(): return game_over_node == null and current != null, 25.0, "")
		await _wait(0.5)

	# Ending screen.
	show_ending()
	await _wait(0.8)
	await _shot("32_ending_choice")
	await _tap("interact")
	await _wait(1.2)
	await _shot("33_ending_epilogue")
	await _tour_dialog(60)
	await _wait(0.8)
	await _shot("34_ending_summary")
	print("[tour] done")
	await _wait(0.2)
	get_tree().quit()


## Boss FIGHT: choose FIGHT, wait for the aim bar to be near the centre, strike.
func _tour_boss_fight(boss: Node, shot_name: String) -> void:
	await _tap("interact")
	await _tour_until(func(): return boss.state == 5, 2.0, "")
	await _tour_until(func(): return boss.aim_x >= 306.0, 2.5, "")
	await _tap("interact")
	await _tour_until(func(): return boss.state == 6, 1.0, "")
	if shot_name != "":
		await _wait(0.12)
		await _shot(shot_name)


## Tap through the active dialogue box until it closes.
func _tour_dialog(max_iter: int) -> void:
	for i in max_iter:
		if not Dialog.active:
			break
		await _tap("interact")
		await _wait(0.10)


## Poll a condition (real time). Optionally taps `action` each iteration.
func _tour_until(cond: Callable, timeout: float, action: String) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(timeout * 1000.0):
		if cond.call():
			return true
		if action != "":
			await _tap(action)
		await _wait(0.08)
	return bool(cond.call())
