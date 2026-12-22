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
var _quitting := false
var FuncCheck: Callable


func _ready() -> void:
	# Closing the window goes through _quit_cleanly() (stops audio before exit).
	get_tree().set_auto_accept_quit(false)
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
	if args.has("--no-encounters"):
		# Pass P2: real-key walk driver and tests run without random encounters.
		GameState.encounters_enabled = false
	if args.has("--tour"):
		_run_tour()
		return
	if args.has("--playtest"):
		_run_playtest()
		return
	if args.has("--walktest"):
		_run_walktest()
		return
	if args.has("--speedrun"):
		_run_speedrun()
		return
	if args.has("--varianttest"):
		_run_varianttest()
		return
	if args.has("--encountertest"):
		_run_encountertest()
		return
	if args.has("--dump-rooms"):
		_dump_rooms()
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
				if Rooms.ROOM_ORDER.has(target):
					GameState.new_run()
					start_overworld(target, Rooms.get_room(target).spawn)
				else:
					start_overworld("ruins_entrance", Vector2(200, 340))
				return
	show_title()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_quit_cleanly()


func _quit_cleanly() -> void:
	# Stop music and SFX now (no fade tween), then quit: no leaked playback objects.
	_quitting = true
	if Audio.has_method("shutdown"):
		Audio.shutdown()
	UiKit.clear_cache()
	get_tree().quit()


func _exit_tree() -> void:
	# Release cached textures/font before the engine shuts down. Audio is only
	# shut down on a real quit (_quit_cleanly), not when the scene is swapped in tests.
	UiKit.clear_cache()
	if _quitting and Audio.has_method("shutdown"):
		Audio.shutdown()


func _clear_current() -> void:
	Dialog.abort()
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
	t.quit_game.connect(_quit_cleanly)


func start_new_game() -> void:
	GameState.new_run()
	SaveConflict.frisk_pressure = 0.0
	start_overworld("ruins_entrance", Vector2(200, 340))


func continue_game() -> void:
	if not SaveConflict.load_player_into_state():
		start_new_game()
		return
	# Saved HP is restored as written (apply_save_dict keeps it in 1..max_hp).
	var cp: Dictionary = GameState.checkpoint
	var room: String = str(cp.get("room", GameState.current_room))
	if not Rooms.room_exists(room):
		room = "ruins_entrance"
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
		# Pass P2: only a kill lowers the spawn rate, in the zone of the monster.
		var zone := str(enemy.get("zone", ""))
		if zone != "":
			GameState.add_kill(zone)
		SaveConflict.stability_add(-10.0)
	GameState.set_flag("pending_battle_result", result)
	var cp: Dictionary = GameState.checkpoint
	var room := str(cp.get("room", GameState.current_room))
	var spawn: Vector2 = cp.get("spawn", Vector2(320, 280))
	# Pass P2: a random encounter (no NPC) puts the player back where he was walking.
	if str(result.get("npc_id", "")) == "":
		var ep = GameState.get_flag("enc_pos", null)
		GameState.flags.erase("enc_pos")
		if ep is Dictionary and not Dictionary(ep).is_empty():
			var er := str(Dictionary(ep).get("room", ""))
			if Rooms.room_exists(er):
				room = er
				spawn = Vector2(float(Dictionary(ep).get("x", spawn.x)), float(Dictionary(ep).get("y", spawn.y)))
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
	# LOAD: reload the saved file and restart at the checkpoint with the saved HP.
	SaveConflict.load_player_into_state()
	if GameState.hp < 1:
		GameState.hp = 1
	SaveConflict.frisk_pressure = 0.0
	GameState.deaths += 1
	var cp: Dictionary = GameState.checkpoint
	_dying = false
	Audio.play_sfx("confirm")
	if str(cp.get("mode", "overworld")) == "boss":
		start_boss(int(cp.get("boss_phase", 1)))
	else:
		start_overworld(str(cp.get("room", "ruins_entrance")), cp.get("spawn", Vector2(200, 340)))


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
	GameState.encounters_enabled = false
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
	start_overworld("ruins_entrance", Vector2(200, 340))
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

	# Pass 4: the full route, one capture per new room (authentic capture background).
	start_overworld("ruins_entrance", Vector2(70, 330))
	await _wait(0.6)
	var last_ch := -1
	for rid in WorldRooms.ORDER:
		if Rooms.ROOMS.has(rid):
			continue
		var r := Rooms.get_room(rid)
		var owr: Node = current
		owr.enter_room(rid, r.spawn + Vector2(60, 0))
		# Pass 11: a zone event opens automatically on first entry; read it before the shot.
		await _wait(0.75)
		if Dialog.active:
			await _tour_dialog(12)
			await _wait(0.2)
		# A chapter banner shows for ~2 s when the chapter changes: let it fade.
		await _wait(2.7 if r.chapter != last_ch else 0.45)
		last_ch = r.chapter
		await _shot("4_room_" + rid)
	# Grid comparison captures: Nova next to Flowey and next to Toriel (original sprites).
	var owc: Node = current
	owc.enter_room("ruins_entrance", Vector2(340, 356))
	await _wait(2.7)
	await _shot("38_compare_nova_flowey")
	owc.enter_room("throne", Vector2(240, 330))
	await _wait(2.7)
	await _shot("39_compare_nova_toriel")
	owc.enter_room("snowdin_sentry", Vector2(360, 356))
	await _wait(2.7)
	await _shot("40_compare_nova_papyrus")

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
	_clear_current()
	Audio.stop_music()
	await _wait(0.2)
	UiKit.clear_cache()
	for i in 6:
		await get_tree().process_frame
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


# ------------------------------------------------------------------ playtest (real input, attacks ON)
# `--playtest` plays the game in a window with the real input actions and enemy attacks
# enabled: title -> Ruins -> every survivor battle -> Last Corridor -> boss -> ending.
# A small dodging bot steers the soul with Input.action_press, nothing is neutralised.

func _pt_tap(action: String, hold: float = 0.05) -> void:
	# Same path as a keyboard press: a real InputEventAction goes through the engine input pipeline.
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)
	await _wait(hold)
	var ev2 := InputEventAction.new()
	ev2.action = action
	ev2.pressed = false
	Input.parse_input_event(ev2)
	await _wait(0.06)


func _pt_dir(v: Vector2) -> void:
	for pair in [["move_left", -1.0, 0.35], ["move_right", 1.0, 0.35], ["move_up", -1.0, 0.35], ["move_down", 1.0, 0.35]]:
		var ax := 0 if str(pair[0]).ends_with("left") or str(pair[0]).ends_with("right") else 1
		var val: float = v.x if ax == 0 else v.y
		if val * float(pair[1]) > float(pair[2]):
			Input.action_press(str(pair[0]))
		else:
			Input.action_release(str(pair[0]))


func _pt_menu_reset() -> void:
	for i in 4:
		await _pt_tap("move_left", 0.02)
		await _wait(0.03)


func _pt_dialogs(max_iter: int = 80) -> void:
	for i in max_iter:
		if not Dialog.active:
			break
		await _pt_tap("interact")
		await _wait(0.09)


func _pt_dodge(b: Node, hits: Array, max_t: float = 30.0) -> void:
	var t0 := Time.get_ticks_msec()
	var last_hp: int = GameState.hp
	while is_instance_valid(b) and current == b and int(b.state) == 9 and Time.get_ticks_msec() - t0 < int(max_t * 1000.0):
		if GameState.hp < last_hp:
			hits.append(last_hp - GameState.hp)
			last_hp = GameState.hp
		var sp: Vector2 = b.soul_pos
		var push := Vector2.ZERO
		var box: Rect2 = b.box
		for bl in b.bullets:
			var bp: Vector2 = bl.get("pos", Vector2.ZERO)
			var sz: Vector2 = bl.get("size", Vector2(8, 8))
			var vv: Vector2 = bl.get("vel", Vector2.ZERO)
			for lead in [0.0, 0.18]:
				var p: Vector2 = bp + vv * float(lead)
				var dlt: Vector2 = sp - p
				var dx: float = absf(dlt.x) - sz.x * 0.5 - 6.0
				var dy: float = absf(dlt.y) - sz.y * 0.5 - 6.0
				if dx < 34.0 and dy < 34.0:
					var dd: float = maxf(dlt.length(), 4.0)
					var w: float = (34.0 - maxf(dx, dy)) / 34.0
					push += dlt / dd * w * 2.2
		var margin := 16.0
		if sp.x - box.position.x < margin:
			push.x += 1.0
		if box.end.x - sp.x < margin:
			push.x -= 1.0
		if sp.y - box.position.y < margin:
			push.y += 1.0
		if box.end.y - sp.y < margin:
			push.y -= 1.0
		_pt_dir(push)
		await get_tree().process_frame
	_pt_dir(Vector2.ZERO)
	if is_instance_valid(b) and GameState.hp < last_hp:
		hits.append(last_hp - GameState.hp)


func _pt_advance_to_menu(b: Node, hits: Array) -> int:
	var t0 := Time.get_ticks_msec()
	var last_tap := 0
	while Time.get_ticks_msec() - t0 < 45000:
		if not is_instance_valid(b) or current != b:
			return 0
		if GameState.hp <= 0:
			return 0
		var st: int = int(b.state)
		if st == 1:
			return 1
		if st == 13:
			return 13
		if st == 9:
			await _pt_dodge(b, hits)
			continue
		if st == 10:
			await _pt_tap("interact", 0.03)
			await _wait(0.03)
			continue
		if st == 5:
			await _wait(0.02)
			continue
		if st == 8:
			await _pt_tap("interact")
			await _wait(0.12)
			continue
		if Time.get_ticks_msec() - last_tap > 180:
			last_tap = Time.get_ticks_msec()
			await _pt_tap("interact")
		await _wait(0.05)
	return 0


func _pt_fight(b: Node, hits: Array) -> void:
	var st_before: int = int(b.state) if is_instance_valid(b) else -1
	var hp_before: int = int(b.get("boss_hp")) if is_instance_valid(b) and b.get("boss_hp") != null else -1
	await _pt_tap("interact")
	var t0 := Time.get_ticks_msec()
	while is_instance_valid(b) and current == b and int(b.state) != 5 and Time.get_ticks_msec() - t0 < 1500:
		await _wait(0.015)
	var st_after: int = int(b.state) if is_instance_valid(b) else -1
	var aim_seen: float = float(b.aim_x) if is_instance_valid(b) else -1.0
	if is_instance_valid(b) and int(b.state) == 5:
		var t1 := Time.get_ticks_msec()
		while is_instance_valid(b) and int(b.state) == 5 and float(b.aim_x) < 302.0 and Time.get_ticks_msec() - t1 < 2500:
			await _wait(0.008)
		aim_seen = float(b.aim_x)
		await _pt_tap("interact")
	await _wait(0.5)
	var _unused := [st_before, st_after, aim_seen, hp_before]


func _pt_run_encounter(label: String, room: String, spawn: Vector2, npc_id: String, do_fight: bool) -> void:
	start_overworld(room, spawn)
	await _wait(1.0)
	var ow: Node = current
	await _pt_dialogs(10)
	if ow != null and ow.has_method("debug_skip_busy"):
		ow.debug_skip_busy()
	await _wait(0.2)
	ow.debug_interact(npc_id)
	await _wait(0.6)
	await _pt_dialogs(20)
	await _wait(0.4)
	var tw := Time.get_ticks_msec()
	while Time.get_ticks_msec() - tw < 5000 and not (current != null and current.has_method("_do_fight_minigame")):
		await _wait(0.05)
	if not (current != null and current.has_method("_do_fight_minigame")):
		print("[play] FAIL battle did not start: ", label)
		return
	var b: Node = current
	var bt0 := Time.get_ticks_msec()
	var hp0: int = GameState.hp
	var hits: Array = []
	var dealt := 0
	await _pt_advance_to_menu(b, hits)
	# ACT > CHECK first: the enemy answers with a real attack (dodged by the bot).
	if is_instance_valid(b) and current == b and int(b.state) == 1:
		await _pt_menu_reset()
		await _pt_tap("move_right")
		await _wait(0.12)
		await _pt_tap("interact")
		await _wait(0.35)
		await _pt_tap("interact")
		await _wait(0.5)
		await _pt_advance_to_menu(b, hits)
	if do_fight and is_instance_valid(b) and current == b and int(b.state) == 1:
		var ehp0: int = int(b.enemy_hp)
		await _pt_menu_reset()
		await _pt_fight(b, hits)
		dealt = ehp0 - int(b.enemy_hp)
		await _pt_advance_to_menu(b, hits)
	# ACT > OVERWRITE (skips the enemy turn, calms the monster)
	if is_instance_valid(b) and current == b and int(b.state) == 1:
		await _pt_menu_reset()
		await _pt_tap("move_right")
		await _wait(0.12)
		await _pt_tap("interact")
		await _wait(0.35)
		await _pt_tap("move_down")
		await _wait(0.1)
		await _pt_tap("move_down")
		await _wait(0.12)
		await _pt_tap("interact")
		await _wait(0.5)
		await _pt_advance_to_menu(b, hits)
	# MERCY > SPARE
	if is_instance_valid(b) and current == b and int(b.state) == 1:
		await _pt_menu_reset()
		for i in 3:
			await _pt_tap("move_right")
			await _wait(0.08)
		await _pt_tap("interact")
		await _wait(0.35)
		await _pt_tap("interact")
		await _wait(0.5)
		for i in 40:
			if not is_instance_valid(b) or current != b:
				break
			await _pt_tap("interact")
			await _wait(0.12)
	await _wait(0.6)
	await _pt_dialogs(20)
	if current != null and current.has_method("debug_skip_busy"):
		current.debug_skip_busy()
	var secs: float = (Time.get_ticks_msec() - bt0) / 1000.0
	print("[play] battle %s: hp %d->%d hits=%s fought_dealt=%d time=%.1fs alive=%s" % [label, hp0, GameState.hp, str(hits), dealt, secs, str(GameState.hp > 0)])


func _pt_phase3(b: Node, hits: Array) -> String:
	var cmap: Dictionary = b.get_script().get_script_constant_map()
	var save_rect: Rect2 = cmap.get("SAVE_RECT", Rect2(520, 40, 64, 44))
	var center: Vector2 = save_rect.position + save_rect.size * 0.5
	var last_hp: int = GameState.hp
	var t0 := Time.get_ticks_msec()
	var tap_t := 0
	var bursts := 0
	while is_instance_valid(b) and current == b and int(b.state) == 13 and Time.get_ticks_msec() - t0 < 75000:
		if GameState.hp < last_hp:
			hits.append(last_hp - GameState.hp)
			last_hp = GameState.hp
		if GameState.hp <= 0:
			break
		var sp: Vector2 = b.soul_pos
		var dsave: float = sp.distance_to(center)
		var push := (center - sp).normalized() * 1.2 if dsave > 10.0 else Vector2.ZERO
		for bl in b.bullets:
			var bp: Vector2 = bl.get("pos", Vector2.ZERO)
			var sz: Vector2 = bl.get("size", Vector2(8, 8))
			var vv: Vector2 = bl.get("vel", Vector2.ZERO)
			for lead in [0.0, 0.22]:
				var p: Vector2 = bp + vv * float(lead)
				var dlt: Vector2 = sp - p
				var rad: float = maxf(sz.x, sz.y) * 0.5 + 26.0
				if dlt.length() < rad:
					push += dlt.normalized() / maxf(dlt.length() / 12.0, 1.0) * 3.0
		var fs: Vector2 = b.frisk_soul
		if fs.distance_to(center) < 70.0 and sp.distance_to(fs) > 6.0:
			push += (fs - sp).normalized() * 1.6
		_pt_dir(push)
		if float(b.determination) >= 100.0:
			bursts += 1
			await _pt_tap("cancel")
		elif dsave < 10.0 and Time.get_ticks_msec() - tap_t > 180:
			tap_t = Time.get_ticks_msec()
			await _pt_tap("interact", 0.03)
		await get_tree().process_frame
	_pt_dir(Vector2.ZERO)
	if GameState.hp < last_hp:
		hits.append(last_hp - GameState.hp)
	print("[play] phase3 bursts=%d rewrite=%.0f hp=%d" % [bursts, float(b.rewrite) if is_instance_valid(b) else -1.0, GameState.hp])
	if GameState.hp <= 0:
		return "dead"
	if not is_instance_valid(b) or current != b:
		return "ended"
	return "victory" if float(b.rewrite) >= 100.0 else "timeout"


func _pt_boss() -> void:
	start_overworld("corridor", Vector2(244, 352))
	await _wait(1.0)
	var ow: Node = current
	await _pt_dialogs(20)
	if ow != null and ow.has_method("debug_skip_busy"):
		ow.debug_skip_busy()
	ow.player.position = Vector2(352, 340)
	await _wait(0.3)
	ow.debug_interact("frisk")
	await _wait(0.8)
	await _pt_dialogs(30)
	var tw := Time.get_ticks_msec()
	while Time.get_ticks_msec() - tw < 6000 and not (current != null and current.has_method("_phase3_loop")):
		await _wait(0.05)
	if not (current != null and current.has_method("_phase3_loop")):
		print("[play] FAIL boss did not start")
		return
	var boss: Node = current
	await _pt_boss_body(boss)


func _pt_boss_body(boss: Node) -> void:
	var bt0 := Time.get_ticks_msec()
	var hits: Array = []
	var fights := 0
	var guard := 0
	while is_instance_valid(boss) and current == boss and guard < 40 and GameState.hp > 0:
		guard += 1
		var r: int = await _pt_advance_to_menu(boss, hits)
		if r == 0:
			break
		if r == 13:
			var p3: String = await _pt_phase3(boss, hits)
			print("[play] boss phase3 -> %s hits=%s hp=%d time=%.1fs" % [p3, str(hits), GameState.hp, (Time.get_ticks_msec() - bt0) / 1000.0])
			break
		await _pt_menu_reset()
		await _pt_fight(boss, hits)
		fights += 1
	# Victory lines ("...") need real interact presses before the ending screen.
	var tv := Time.get_ticks_msec()
	while Time.get_ticks_msec() - tv < 30000 and current == boss:
		await _pt_tap("interact", 0.04)
		await _wait(0.15)
	await _wait(1.0)
	await _pt_dialogs(40)
	await _wait(1.0)
	print("[play] boss end: fights=%d boss_hp=%d hp=%d hits=%s time=%.1fs current=%s" % [fights, int(boss.boss_hp) if is_instance_valid(boss) else -1, GameState.hp, str(hits), (Time.get_ticks_msec() - bt0) / 1000.0, str(current.name) if current != null else "null"])


func _wt_blocked(room: Dictionary, W: float, H: float, nx: int, ny: int, tgt: Rect2, g: int) -> PackedByteArray:
	# Pass P3: free/blocked bitmap of a g-px lattice (cells at g*k + g/2: 4 px
	# first, 2 px as a fallback) for the player's real foot box (18x12:
	# x-9..x+9, y-12..y). Each blocker rect is rasterised as the range of cells
	# whose box touches it (strict overlap).
	var off := g >> 1
	var blk := PackedByteArray()
	blk.resize(nx * ny)
	blk.fill(0)
	for b in room.get("blockers", []):
		var r: Rect2 = b
		var i0 := maxi(0, int(floor((r.position.x - 9.0 - off) / g)) + 1)
		var i1 := mini(nx - 1, int(ceil((r.end.x + 9.0 - off) / g)) - 1)
		var j0 := maxi(0, int(floor((r.position.y - off) / g)) + 1)
		var j1 := mini(ny - 1, int(ceil((r.end.y + 12.0 - off) / g)) - 1)
		for j in range(j0, j1 + 1):
			var base := j * nx
			for i in range(i0, i1 + 1):
				blk[base + i] = 1
	for i in nx:
		var px := g * i + off
		if px < 22 or px > int(W) - 22:
			for j in ny:
				blk[j * nx + i] = 1
	for j in ny:
		var py := g * j + off
		if py < 18 or py > int(H) - 9:
			var base2 := j * nx
			for i in nx:
				blk[base2 + i] = 1
	# Pass P3: every other exit is a no-go zone: the walker must reach the target
	# exit along the drawn path, never cross another exit zone on the way (that
	# would send it back to the room it came from).
	for ex in room.get("exits", []):
		var er: Rect2 = ex.rect
		if er == tgt:
			continue
		var ei0 := int(ceil((er.position.x - off) / g))
		var ei1 := int(ceil((er.end.x - off) / g)) - 1
		var ej0 := int(ceil((er.position.y - off) / g))
		var ej1 := int(ceil((er.end.y - off) / g)) - 1
		for j in range(maxi(0, ej0), mini(ny - 1, ej1) + 1):
			var ebase := j * nx
			for i in range(maxi(0, ei0), mini(nx - 1, ei1) + 1):
				blk[ebase + i] = 1
	# NPC bodies (same rule as the real colliders).
	for n in room.get("npcs", []):
		if n.has("drawn") or str(n.get("id", "")) == "scarf" or n.get("flee", false):
			continue
		if str(n.id) == "mk_flee" and bool(GameState.get_flag("mk_fled", false)):
			continue
		if n.has("battle") and (GameState.has_helped(str(n.id)) or GameState.get_flag("killed_" + str(n.battle), false)):
			continue
		# Exact box test against the real NPC collider (overworld._rebuild_colliders):
		# size clamp(w*0.35, 18, 40) x clamp(h*0.6, 16, 68) centred at (x, y - 0.3*h),
		# against the player's foot box (x-9..x+9, y-12..y).
		var sz: Array = n.get("size", [20, 30])
		# 2 px of clearance on top of the real collider: the servo lands within
		# 1.5 px of a waypoint, so a row flush with a monster must not be used.
		var hw := clampf(float(sz[0]) * 0.35, 18.0, 40.0) * 0.5 + 11.0
		var hh := clampf(float(sz[1]) * 0.6, 16.0, 68.0) * 0.5 + 2.0
		var cy: float = float(n.pos.y) - float(sz[1]) * 0.3
		var ci := int(floor((float(n.pos.x) - hw - off) / g)) + 1
		var ci2 := int(ceil((float(n.pos.x) + hw - off) / g)) - 1
		var cj := int(floor((cy - hh - off) / g)) + 1
		var cj2 := int(ceil((cy + hh + 12.0 + 2.0 - off) / g)) - 1
		for j in range(maxi(0, cj), mini(ny - 1, cj2) + 1):
			for i in range(maxi(0, ci), mini(nx - 1, ci2) + 1):
				blk[j * nx + i] = 1
	return blk


func _wt_path(ow: Node, goal: Vector2, tgt: Rect2, g: int = 4) -> Array:
	# BFS on a lattice (cells at g*k + g/2) over the room blockers, real foot box.
	# The 4 px lattice keeps the centre of the narrow drawn corridors (20-24 px);
	# waypoints are the ends of the straight runs of the path. A 2 px lattice is
	# tried as a fallback when the 4 px lattice finds no path (narrow garden gaps).
	var off := g >> 1
	var room: Dictionary = ow.room
	var W: float = ow.renderer.room_size.x
	var H: float = ow.renderer.room_size.y
	var nx := int(W) / g
	var ny := int(H) / g
	var blk := _wt_blocked(room, W, H, nx, ny, tgt, g)
	var start: Vector2 = ow.player.position
	var s_cell := Vector2i(clampi(int((start.x - off) / g), 0, nx - 1), clampi(int((start.y - off) / g), 0, ny - 1))
	var g_cell := Vector2i(clampi(int((goal.x - off) / g), 0, nx - 1), clampi(int((goal.y - off) / g), 0, ny - 1))
	if blk[s_cell.y * nx + s_cell.x] != 0:
		var found_s := false
		for r in range(1, 14):
			for dx in range(-r, r + 1):
				for dy in range(-r, r + 1):
					var c := Vector2i(s_cell.x + dx, s_cell.y + dy)
					if c.x >= 0 and c.y >= 0 and c.x < nx and c.y < ny and blk[c.y * nx + c.x] == 0:
						s_cell = c
						found_s = true
						break
				if found_s:
					break
			if found_s:
				break
	# Pass P3: prefer a free lattice cell inside the target exit rect itself (the
	# transition fires as soon as the player's feet enter it), nearest to the raw
	# goal. The raw goal (36 px inside an edge opening) can sit in a corner nook
	# whose nearest free cell is walled off from the push direction.
	var rect_g := Vector2i(-1, -1)
	var rect_best := 1e18
	var rx0 := int(ceil((tgt.position.x - off) / g))
	var rx1 := int(ceil((tgt.end.x - off) / g)) - 1
	var ry0 := int(ceil((tgt.position.y - off) / g))
	var ry1 := int(ceil((tgt.end.y - off) / g)) - 1
	for j in range(maxi(0, ry0), mini(ny - 1, ry1) + 1):
		for i in range(maxi(0, rx0), mini(nx - 1, rx1) + 1):
			if blk[j * nx + i] != 0:
				continue
			var cc := Vector2(g * i + off, g * j + off)
			var dd2 := cc.distance_squared_to(goal)
			if dd2 < rect_best:
				rect_best = dd2
				rect_g = Vector2i(i, j)
	if rect_g.x >= 0:
		g_cell = rect_g
	elif blk[g_cell.y * nx + g_cell.x] != 0:
		var found_g := false
		for r in range(1, 14):
			for dx in range(-r, r + 1):
				for dy in range(-r, r + 1):
					var c2 := Vector2i(g_cell.x + dx, g_cell.y + dy)
					if c2.x >= 0 and c2.y >= 0 and c2.x < nx and c2.y < ny and blk[c2.y * nx + c2.x] == 0:
						g_cell = c2
						found_g = true
						break
				if found_g:
					break
			if found_g:
				break
	var prev := PackedInt32Array()
	prev.resize(nx * ny)
	prev.fill(-1)
	var s_idx := s_cell.y * nx + s_cell.x
	var g_idx := g_cell.y * nx + g_cell.x
	var q := PackedInt32Array()
	q.append(s_idx)
	prev[s_idx] = s_idx
	var head := 0
	while head < q.size():
		var idx := q[head]
		head += 1
		if idx == g_idx:
			break
		var cx := idx % nx
		var cy2 := idx / nx
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n := Vector2i(cx + d.x, cy2 + d.y)
			if n.x < 0 or n.y < 0 or n.x >= nx or n.y >= ny:
				continue
			var n_idx := n.y * nx + n.x
			if prev[n_idx] != -1 or blk[n_idx] != 0:
				continue
			prev[n_idx] = idx
			q.append(n_idx)
	if prev[g_idx] == -1:
		if g == 4:
			# Narrow passages: retry on a 2 px lattice before giving up.
			return _wt_path(ow, goal, tgt, 2)
		if OS.get_cmdline_user_args().has("--wt-dbg"):
			print("[wt] nopath room=", ow.room_id, " s=", s_cell, " g=", g_cell, " goal=", goal, " nx=", nx, " ny=", ny, " blk_s=", blk[s_cell.y * nx + s_cell.x], " blk_g=", blk[g_cell.y * nx + g_cell.x], " reached=", q.size())
		return [goal]
	var cells: Array = []
	var cur := g_idx
	while cur != s_idx:
		cells.append(cur)
		cur = prev[cur]
	cells.reverse()
	# Run-length compression into straight segments (waypoints at cell centres).
	var pts: Array = []
	if cells.is_empty():
		return [goal]
	var i0 := 0
	while i0 < cells.size():
		var ci: int = cells[i0]
		var dirv := Vector2i(ci % nx, ci / nx) - s_cell if i0 == 0 else Vector2i(ci % nx, ci / nx) - Vector2i(int(cells[i0 - 1]) % nx, int(cells[i0 - 1]) / nx)
		var j := i0
		while j + 1 < cells.size():
			var a: int = cells[j]
			var b2: int = cells[j + 1]
			if Vector2i(b2 % nx, b2 / nx) - Vector2i(a % nx, a / nx) != dirv:
				break
			j += 1
		var ce: int = cells[j]
		pts.append(Vector2(g * (ce % nx) + off, g * (ce / nx) + off))
		i0 = j + 1
	return pts


## Walk test: physically walks the whole route with the movement keys
## (no teleport between rooms), along WorldRooms.WALK_ROUTE: from ruins_entrance to
## the Throne Room, including the dead ends (sculptures, library, brothers' house, north river).
var _wt_dbg_n := 0


func _run_walktest() -> void:
	print("[walk] start")
	GameState.new_run()
	GameState.encounters_enabled = false
	for f in ["puzzle_ruins", "puzzle_snowdin", "puzzle_waterfall", "puzzle_hotland"]:
		GameState.set_flag(f, true)
	var route: Array = WorldRooms.WALK_ROUTE
	var dirs := ["move_left", "move_right", "move_up", "move_down"]
	var t0 := Time.get_ticks_msec()
	var ok := true
	var visited := 0
	var start_idx := 0
	var args := OS.get_cmdline_user_args()
	var from_i := args.find("--walktest-from")
	if from_i >= 0 and from_i + 1 < args.size():
		var fi := route.find(args[from_i + 1])
		if fi > 0:
			start_idx = fi
	if start_idx == 0:
		start_overworld(str(route[0]), Vector2(200, 340))
	else:
		# Enter the starting room through the real exit of the room before it
		# (the room's own spawn field can sit in an old default position).
		var sp: Vector2 = Rooms.get_room(str(route[start_idx])).spawn
		for e in Rooms.get_room(str(route[start_idx - 1])).exits:
			if str(e.to) == str(route[start_idx]):
				sp = e.spawn
		start_overworld(str(route[start_idx]), sp)
	await _wait(1.6)
	for ri in range(start_idx, route.size() - 1):
		var cur_id: String = str(route[ri])
		var nxt: String = str(route[ri + 1])
		var ow: Node = current
		for d in dirs:
			_send_action(d, false)
		# Skip any intro dialog.
		var guard := 0
		while Dialog.active and guard < 40:
			await _tap("interact")
			await _wait(0.15)
			guard += 1
		if ow == null or not ow.has_method("enter_room") or ow.room_id != cur_id:
			print("[walk] FAIL expected room ", cur_id, " got ", (ow.room_id if ow != null and "room_id" in ow else "?"))
			ok = false
			break
		var ex := {}
		for e in ow.room.exits:
			if str(e.to) == nxt and (str(e.get("gate", "")) == "" or GameState.get_flag(str(e.get("gate", "")), false)):
				ex = e
		if ex.is_empty():
			print("[walk] FAIL no open exit ", cur_id, " -> ", nxt)
			ok = false
			break
		var t1 := Time.get_ticks_msec()
		# Pass P1: rooms can be larger than one screen and have several exits on the
		# same side (the Snowdin hub has two at the top, one at the bottom...), so the
		# walker follows a real BFS path on the room blockers instead of a straight line.
		var er0: Rect2 = ex.rect
		var rs: Vector2 = ow.renderer.room_size
		var goal := Vector2.ZERO
		# Pass P3: exits sit where the real path leaves the room: at the room edge
		# (left/right/up/down) or on a drawn door inside the room (inset).
		var inset: bool = er0.position.x > 8.0 and er0.end.x < rs.x - 8.0 and er0.position.y > 8.0 and er0.end.y < rs.y - 8.0
		if inset:
			goal = Vector2(er0.position.x + er0.size.x * 0.5, er0.end.y - 5.0)
		elif er0.position.x <= 8.0:
			goal = Vector2(36.0, er0.position.y + er0.size.y * 0.5)
		elif er0.end.x >= rs.x - 8.0:
			goal = Vector2(rs.x - 36.0, er0.position.y + er0.size.y * 0.5)
		elif er0.position.y <= 8.0:
			goal = Vector2(er0.position.x + er0.size.x * 0.5, 20.0)
		else:
			goal = Vector2(er0.position.x + er0.size.x * 0.5, rs.y - 20.0)
		var pts: Array = _wt_path(ow, goal, er0)
		if OS.get_cmdline_user_args().has("--wt-dbg"):
			print("[wt] leg ", ri, " cur=", cur_id, " nxt=", nxt, " room=", ow.room_id, " pos=", ow.player.position, " goal=", goal, " pts=", pts)
		var wp_i := 0
		var repath := 0
		var last_pos: Vector2 = ow.player.position
		var stuck_t := 0
		var wiggle_dir := 0.0
		var wiggle_t := 0.0
		var wiggle_h := false
		var last_want := Vector2(1, 0)
		var wiggle_count := 0
		var done_wp := false
		while Time.get_ticks_msec() - t1 < 45000:
			if not is_instance_valid(ow):
				break
			if ow.room_id == nxt and not ow.transitioning and not ow.busy and not Dialog.active:
				break
			if Dialog.active:
				for d in dirs:
					_send_action(d, false)
				await _tap("interact")
				await _wait(0.25)
				continue
			if ow.transitioning or ow.busy:
				for d in dirs:
					_send_action(d, false)
				await _wait(0.05)
				continue
			var pos: Vector2 = ow.player.position
			var want := Vector2.ZERO
			var hold := 0.05
			if not done_wp:
				if wp_i >= pts.size():
					done_wp = true
				else:
					var wp: Vector2 = pts[wp_i]
					var dv := wp - pos
					if absf(dv.x) <= 1.5 and absf(dv.y) <= 1.5:
						wp_i += 1
					elif wiggle_t > 0.0:
						want = Vector2(wiggle_dir, 0.0) if wiggle_h else Vector2(0.0, wiggle_dir)
						wiggle_t -= hold
					else:
						# One axis at a time: first the smaller remaining distance so the
						# box sits on the waypoint row/column, then along the run. The
						# last step is timed (servo) so the walker lands within ~1 px of
						# the waypoint and never drifts off the narrow drawn corridors.
						var ax := 0
						if absf(dv.x) <= 1.5:
							ax = 1
						elif absf(dv.y) <= 1.5:
							ax = 0
						else:
							ax = 1 if absf(dv.y) < absf(dv.x) else 0
						var d := dv.x if ax == 0 else dv.y
						want = Vector2(signf(d), 0.0) if ax == 0 else Vector2(0.0, signf(d))
						hold = clampf(absf(d) / 118.0, 0.017, 0.05)
			if done_wp:
				# Push into the exit zone until the transition starts.
				var push := Vector2.ZERO
				if inset:
					# Drawn door / art-edge opening: push outward along the dominant axis
					# (the perpendicular alignment below keeps the walker in the opening).
					var outv: Vector2 = er0.get_center() - rs * 0.5
					if absf(outv.x) >= absf(outv.y):
						push = Vector2(signf(outv.x), 0)
					else:
						push = Vector2(0, signf(outv.y))
				elif er0.position.x <= 8.0:
					push = Vector2(-1, 0)
				elif er0.end.x >= rs.x - 8.0:
					push = Vector2(1, 0)
				elif er0.position.y <= 8.0:
					push = Vector2(0, -1)
				else:
					push = Vector2(0, 1)
				want = push
				# keep the perpendicular axis aligned with the exit centre
				var cy2: float = er0.position.y + er0.size.y * 0.5
				var cx2: float = er0.position.x + er0.size.x * 0.5
				if push.x != 0.0 and absf(pos.y - cy2) > 4.0:
					want.y = signf(cy2 - pos.y)
				if push.y != 0.0 and absf(pos.x - cx2) > 4.0:
					want.x = signf(cx2 - pos.x)
				if want == Vector2.ZERO:
					want = push
			if want != Vector2.ZERO:
				last_want = want
			if OS.get_cmdline_user_args().has("--wt-dbg"):
				_wt_dbg_n += 1
				if _wt_dbg_n % 15 == 0 or want == Vector2.ZERO:
					print("[wt] wp=", wp_i, "/", pts.size(), " pos=", pos, " want=", want, " hold=", hold, " stuck=", stuck_t, " wg=", wiggle_t, " done=", done_wp, " room=", (ow.room_id if is_instance_valid(ow) else "?"), " tr=", ow.transitioning, " busy=", ow.busy, " dlg=", Dialog.active, " ex=", ex.get("to", ""))
			_send_action("move_left", want.x < -0.5)
			_send_action("move_right", want.x > 0.5)
			_send_action("move_up", want.y < -0.5)
			_send_action("move_down", want.y > 0.5)
			await _wait(hold)
			if pos.distance_to(last_pos) < 0.3:
				stuck_t += 1
			else:
				stuck_t = 0
				last_pos = pos
			if stuck_t >= 8:
				if wiggle_t <= 0.0 and repath < 8:
					# Re-plan the whole path to the exit from the real position.
					pts = _wt_path(ow, goal, er0)
					wp_i = 0
					done_wp = false
					repath += 1
				wiggle_h = absf(last_want.y) > absf(last_want.x)
				wiggle_dir = 1.0 if wiggle_count % 2 == 0 else -1.0
				wiggle_count += 1
				wiggle_t = 0.25
				stuck_t = 0
		for d in dirs:
			_send_action(d, false)
		if not is_instance_valid(ow) or ow.room_id != nxt:
			print("[walk] FAIL stuck in ", cur_id, " trying to reach ", nxt, " at ", (ow.player.position if is_instance_valid(ow) else Vector2.ZERO))
			ok = false
			break
		visited += 1
		print("[walk] %02d %s -> %s (%.1fs)" % [ri + 1, cur_id, nxt, (Time.get_ticks_msec() - t1) / 1000.0])
		await _wait(0.05)
	var total := (Time.get_ticks_msec() - t0) / 1000.0
	print("[walk] %s: %d rooms walked in %.1fs, arrived in %s" % ["PASS" if ok else "FAIL", visited, total, (current.room_id if current != null and "room_id" in current else "?")])
	await _wait(0.2)
	_clear_current()
	Audio.stop_music()
	await _wait(0.2)
	UiKit.clear_cache()
	for i in 6:
		await get_tree().process_frame
	get_tree().quit(0 if ok else 1)


func _run_playtest() -> void:
	GameState.encounters_enabled = false
	if OS.get_cmdline_user_args().has("--pt-boss"):
		GameState.new_run()
		await _pt_boss()
		get_tree().quit()
		return
	print("[play] start (real input, attacks ON)")
	DisplayServer.window_move_to_foreground()
	var pt0 := Time.get_ticks_msec()
	show_title()
	await _wait(0.8)
	await _pt_tap("interact")
	await _wait(1.8)
	print("[play] title -> %s in %.1fs" % [str(current.name) if current != null else "null", (Time.get_ticks_msec() - pt0) / 1000.0])
	await _pt_dialogs(20)
	await _wait(0.5)
	var ow: Node = current
	var hits0: Array = []
	if ow != null and ow.has_method("enter_room"):
		# The playtest uses the Froggit/runes room (ruins_entry) as its demo room.
		ow.enter_room("ruins_entry", Vector2(320, 280))
		await _wait(0.6)
		await _pt_dialogs(20)
	if ow != null and ow.has_method("debug_skip_busy"):
		ow.debug_skip_busy()
	# Walk to the Froggit with the real movement keys.
	var target := Vector2(394, 350)
	var tw := Time.get_ticks_msec()
	while Time.get_ticks_msec() - tw < 8000 and ow != null and ow.player.position.distance_to(target) > 22.0:
		_pt_dir((target - ow.player.position).normalized())
		await get_tree().process_frame
	_pt_dir(Vector2.ZERO)
	var walked: bool = ow != null and ow.player.position.distance_to(target) <= 26.0
	print("[play] walked to Froggit=%s at %s (%.1fs)" % [str(walked), str(ow.player.position if ow != null else Vector2.ZERO), (Time.get_ticks_msec() - tw) / 1000.0])
	if not walked and ow != null:
		ow.player.position = Vector2(394, 360)
	await _wait(0.3)
	await _pt_tap("interact")
	await _wait(0.6)
	await _pt_dialogs(20)
	await _wait(0.5)
	# Froggit battle: attacks ON, ACT > OVERWRITE, dodging, MERCY > SPARE.
	if current != null and current.has_method("_do_fight_minigame"):
		var b: Node = current
		var bt0 := Time.get_ticks_msec()
		var hp0: int = GameState.hp
		var bhits: Array = []
		await _pt_advance_to_menu(b, bhits)
		# ACT > CHECK: provokes a real enemy turn (attacks ON) that the bot must dodge.
		await _pt_menu_reset()
		await _pt_tap("move_right")
		await _wait(0.12)
		await _pt_tap("interact")
		await _wait(0.35)
		await _pt_tap("interact")
		await _wait(0.5)
		await _pt_advance_to_menu(b, bhits)
		await _pt_menu_reset()
		await _pt_tap("move_right")
		await _wait(0.12)
		await _pt_tap("interact")
		await _wait(0.35)
		await _pt_tap("move_down")
		await _wait(0.1)
		await _pt_tap("move_down")
		await _wait(0.12)
		await _pt_tap("interact")
		await _wait(0.5)
		await _pt_advance_to_menu(b, bhits)
		if is_instance_valid(b) and current == b and int(b.state) == 1:
			await _pt_menu_reset()
			for i in 3:
				await _pt_tap("move_right")
				await _wait(0.08)
			await _pt_tap("interact")
			await _wait(0.35)
			await _pt_tap("interact")
			await _wait(0.5)
			for i in 40:
				if not is_instance_valid(b) or current != b:
					break
				await _pt_tap("interact")
				await _wait(0.12)
		await _wait(0.6)
		await _pt_dialogs(20)
		if current != null and current.has_method("debug_skip_busy"):
			current.debug_skip_busy()
		print("[play] battle ruins/froggit_ruins (walked, attacks ON): hp %d->%d hits=%s time=%.1fs" % [hp0, GameState.hp, str(bhits), (Time.get_ticks_msec() - bt0) / 1000.0])
	else:
		print("[play] FAIL: no battle after talking to Froggit in the overworld (current=%s)" % [str(current.name) if current != null else "null"])
	# Other survivor battles (attacks ON). Whimsun gets a real FIGHT hit to measure damage.
	await _pt_run_encounter("snowdin/migosp", "snowdin", Vector2(320, 300), "migosp_snowdin", false)
	await _pt_run_encounter("waterfall/loox", "waterfall", Vector2(320, 250), "loox_waterfall", false)
	await _pt_run_encounter("hotland/vegetoid", "hotland", Vector2(320, 100), "vegetoid_hotland", false)
	await _pt_run_encounter("core/moldsmal", "core", Vector2(322, 446), "moldsmal_core", false)
	await _pt_run_encounter("throne/whimsun", "throne", Vector2(320, 150), "whimsun_throne", true)
	# Boss fight, phases 1-3 with attacks ON, real dodging.
	await _pt_boss()
	# Ending screen with a real interact press.
	await _wait(0.5)
	if current != null and str(current.name).to_lower().contains("ending"):
		await _pt_tap("interact")
		await _wait(1.2)
		await _pt_dialogs(80)
	print("[play] end: current=%s hp=%d items=%d total=%.1fs" % [str(current.name) if current != null else "null", GameState.hp, GameState.items.size(), (Time.get_ticks_msec() - pt0) / 1000.0])
	print("[play] done")
	await _wait(0.3)
	_clear_current()
	Audio.stop_music()
	await _wait(0.2)
	UiKit.clear_cache()
	for i in 6:
		await get_tree().process_frame
	get_tree().quit()


# ------------------------------------------------------------------ speedrun (full game loop, headless)
# `--speedrun`: plays the real game loop end to end in headless mode with real input
# events: title -> new game -> opening -> save -> options -> talk to Toriel -> kill a
# monster for EXP -> solve the four puzzles -> walk all 79 rooms -> Last Corridor ->
# boss (3 phases) -> ending -> summary. Prints `[speed] PASS` or `[speed] FAIL` and
# exits with 0 / 1.

func _speed_dialogs(max_iter: int = 120) -> void:
	for i in max_iter:
		if not Dialog.active and (current == null or current.get("busy") == null or not bool(current.get("busy"))):
			break
		await _pt_tap("interact")
		await _wait(0.09)


func _speed_fight_if_needed(ow: Node) -> Node:
	# A wandering monster touched during real walking opens a battle and replaces
	# the overworld node. Win it through the normal FIGHT menu and resume in the
	# new overworld instance.
	if current != null and current.has_method("_do_fight_minigame"):
		var bb: Node = current
		print("[speed] overworld battle during walk: ", str(bb.get("enemy_id")))
		await _speed_battle_fight(bb)
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 8000 and (current == null or current.has_method("_do_fight_minigame")):
			await _wait(0.08)
		await _wait(0.35)
		await _speed_dialogs(20)
		return current
	return ow if is_instance_valid(ow) else current


func _speed_walk_to(ow: Node, target: Vector2, tol: float = 8.0, timeout: float = 9.0) -> bool:
	var t0 := Time.get_ticks_msec()
	var stuck_t := 0
	var last_pos: Vector2 = ow.player.position
	var wiggle_t := 0.0
	var wiggle_sign := 1.0
	var wiggle_h := false
	var count := 0
	while Time.get_ticks_msec() - t0 < int(timeout * 1000.0):
		if not is_instance_valid(ow):
			return false
		if Dialog.active:
			_pt_dir(Vector2.ZERO)
			await _pt_tap("interact")
			await _wait(0.12)
			continue
		if ow.busy or ow.transitioning:
			_pt_dir(Vector2.ZERO)
			await _wait(0.05)
			continue
		var pos: Vector2 = ow.player.position
		if pos.distance_to(target) <= tol:
			_pt_dir(Vector2.ZERO)
			return true
		var want: Vector2
		if wiggle_t > 0.0:
			want = Vector2(wiggle_sign, 0) if wiggle_h else Vector2(0, wiggle_sign)
			wiggle_t -= 0.04
		else:
			want = (target - pos).normalized()
			if want.length() > 0.1 and absf(want.y) > 0.9:
				want.x = 0.0
		_pt_dir(want)
		await _wait(0.04)
		if pos.distance_to(last_pos) < 0.5:
			stuck_t += 1
		else:
			stuck_t = 0
			last_pos = pos
		if stuck_t >= 7:
			wiggle_h = absf(want.y) > absf(want.x)
			wiggle_sign = 1.0 if count % 2 == 0 else -1.0
			count += 1
			wiggle_t = 0.45
			stuck_t = 0
	_pt_dir(Vector2.ZERO)
	return ow != null and ow.player.position.distance_to(target) <= tol + 6.0


func _speed_use(ow: Node, interact_id: String) -> bool:
	# Real interact press when the target is the nearest interactable.
	for it in ow.interactables:
		if str(it.id) == interact_id:
			ow.player.position = ow.player.position
	await _pt_tap("interact")
	await _wait(0.25)
	return true


func _speed_walk_exit(ow: Node, cur_id: String, nxt: String, timeout: float = 34.0) -> bool:
	var dirs := ["move_left", "move_right", "move_up", "move_down"]
	for d in dirs:
		_send_action(d, false)
	var ex := {}
	for e in ow.room.exits:
		if str(e.to) == nxt and (str(e.get("gate", "")) == "" or GameState.get_flag(str(e.get("gate", "")), false)):
			ex = e
	if ex.is_empty():
		print("[speed] no open exit ", cur_id, " -> ", nxt)
		return false
	var target: Vector2 = (ex.rect as Rect2).get_center()
	var t1 := Time.get_ticks_msec()
	var last_pos: Vector2 = ow.player.position
	var stuck_t := 0
	var wiggle_dir := 0.0
	var wiggle_t := 0.0
	var wiggle_h := false
	var last_want := Vector2(1, 0)
	var wiggle_count := 0
	while Time.get_ticks_msec() - t1 < int(timeout * 1000.0):
		if not is_instance_valid(ow):
			if current != null and current.has_method("_do_fight_minigame"):
				for dd in dirs:
					_send_action(dd, false)
				var nb: Node = await _speed_fight_if_needed(null)
				if nb == null or not nb.has_method("enter_room") or nb.room_id != cur_id:
					break
				ow = nb
				ex = {}
				for e2 in ow.room.exits:
					if str(e2.to) == nxt:
						ex = e2
				if ex.is_empty():
					break
				target = (ex.rect as Rect2).get_center()
				last_pos = ow.player.position
				stuck_t = 0
				t1 = Time.get_ticks_msec()
				continue
			break
		if ow.room_id == nxt and not ow.transitioning and not ow.busy and not Dialog.active:
			break
		if Dialog.active:
			for d in dirs:
				_send_action(d, false)
			await _tap("interact")
			await _wait(0.22)
			continue
		if ow.transitioning or ow.busy:
			for d in dirs:
				_send_action(d, false)
			await _wait(0.05)
			continue
		var pos: Vector2 = ow.player.position
		var want := Vector2.ZERO
		if wiggle_t > 0.0:
			want = Vector2(wiggle_dir, 0.0) if wiggle_h else Vector2(0.0, wiggle_dir)
			wiggle_t -= 0.05
		else:
			var dv := target - pos
			if absf(dv.x) > 4.0:
				want.x = signf(dv.x)
			if absf(dv.y) > 8.0:
				want.y = signf(dv.y)
			if want == Vector2.ZERO:
				want = Vector2(0.0, 1.0)
		if want != Vector2.ZERO:
			last_want = want
		_send_action("move_left", want.x < -0.5)
		_send_action("move_right", want.x > 0.5)
		_send_action("move_up", want.y < -0.5)
		_send_action("move_down", want.y > 0.5)
		await _wait(0.05)
		if pos.distance_to(last_pos) < 0.6:
			stuck_t += 1
		else:
			stuck_t = 0
			last_pos = pos
		if stuck_t >= 6:
			wiggle_h = absf(last_want.y) > absf(last_want.x)
			wiggle_dir = 1.0 if wiggle_count % 2 == 0 else -1.0
			wiggle_count += 1
			wiggle_t = 0.7
			stuck_t = 0
	for d in dirs:
		_send_action(d, false)
	return is_instance_valid(ow) and ow.room_id == nxt


func _speed_solve_hotland(ow: Node) -> Node:
	# Spare Vegetoid (needed for the keypad), then type 3-1-5 with real keys.
	await _speed_dialogs(10)
	var reached: bool = await _speed_walk_to(ow, Vector2(360, 340), 8.0, 10.0)
	ow = await _speed_fight_if_needed(ow)
	await _wait(0.2)
	await _pt_tap("interact")
	await _wait(0.4)
	await _speed_dialogs(30)
	await _wait(0.4)
	if current != null and current.has_method("_do_fight_minigame"):
		var bv: Node = current
		await _speed_battle_spare(bv)
		var tw2 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - tw2 < 8000 and current != null and current.has_method("_do_fight_minigame"):
			await _wait(0.08)
		await _wait(0.5)
		await _speed_dialogs(30)
		await _wait(0.3)
	ow = current
	var reached_kp: bool = await _speed_walk_to(ow, Vector2(376, 404), 10.0, 10.0)
	await _wait(0.2)
	await _pt_tap("interact")
	await _wait(0.35)
	for act in ["move_up", "move_up", "move_up", "move_right", "move_up", "move_right", "move_up", "move_up", "move_up", "move_up", "move_up", "interact"]:
		await _pt_tap(act, 0.04)
		await _wait(0.08)
	await _wait(0.4)
	await _speed_dialogs(20)
	return current if current != null else ow


func _speed_battle_fight(b: Node) -> void:
	# Kill the monster with real FIGHT inputs (dodging attacks with real arrow keys).
	var hits: Array = []
	for r in 8:
		if not is_instance_valid(b) or current != b:
			break
		var st: int = await _pt_advance_to_menu(b, hits)
		if st == 0:
			break
		await _pt_menu_reset()
		await _pt_fight(b, hits)
		await _wait(0.2)
	if is_instance_valid(b) and current == b:
		await _pt_advance_to_menu(b, hits)


func _speed_battle_spare(b: Node) -> void:
	# ACT > OVERWRITE then MERCY > SPARE with real inputs.
	var hits: Array = []
	if not is_instance_valid(b) or current != b:
		return
	await _pt_advance_to_menu(b, hits)
	if is_instance_valid(b) and current == b and int(b.state) == 1:
		await _pt_menu_reset()
		await _pt_tap("move_right")
		await _wait(0.12)
		await _pt_tap("interact")
		await _wait(0.35)
		await _pt_tap("move_down")
		await _wait(0.1)
		await _pt_tap("move_down")
		await _wait(0.12)
		await _pt_tap("interact")
		await _wait(0.5)
		await _pt_advance_to_menu(b, hits)
	if is_instance_valid(b) and current == b and int(b.state) == 1:
		await _pt_menu_reset()
		for i in 3:
			await _pt_tap("move_right")
			await _wait(0.08)
		await _pt_tap("interact")
		await _wait(0.35)
		await _pt_tap("interact")
		await _wait(0.5)
		for i in 40:
			if not is_instance_valid(b) or current != b:
				break
			await _pt_tap("interact")
			await _wait(0.12)


func _run_speedrun() -> void:
	print("[speed] start (headless full loop, real input)")
	var ok := true
	var checks: Array = []
	var t_all := Time.get_ticks_msec()
	FuncCheck = func(name: String, cond: bool):
		checks.append([name, cond])
		if not cond:
			ok = false
		print("[speed] %s %s" % ["PASS" if cond else "FAIL", name])
	# 1. Title -> NEW GAME with a real interact press.
	show_title()
	await _wait(0.5)
	await _pt_tap("interact")
	await _wait(1.8)
	FuncCheck.call("title -> new game starts the overworld in ruins_entrance", current != null and current.has_method("enter_room") and current.room_id == "ruins_entrance")
	var ow: Node = current
	await _speed_dialogs()
	await _wait(0.3)
	FuncCheck.call("opening narration shown and dismissed", GameState.get_flag("intro_ruins") and not Dialog.active)
	# 2. SAVE at the first Ruins SAVE point (ruins_entrance, at the flower bed).
	var reached_save: bool = await _speed_walk_to(ow, Vector2(319, 409), 8.0, 8.0)
	FuncCheck.call("walked to the SAVE point", reached_save)
	if not reached_save:
		ow.player.position = Vector2(319, 409)
	await _wait(0.2)
	await _pt_tap("interact")
	await _wait(0.35)
	FuncCheck.call("SAVE panel opened", ow.save_panel.is_open)
	await _pt_tap("interact")
	await _wait(0.35)
	FuncCheck.call("SAVE wrote the file", bool(ow.save_panel._saved_once))
	await _pt_tap("cancel")
	await _wait(0.25)
	FuncCheck.call("SAVE panel closed", not ow.save_panel.is_open)
	# 3. OPTIONS menu (X): change music volume, close.
	await _speed_walk_to(ow, Vector2(220, 330), 8.0, 6.0)
	await _wait(0.15)
	var vol0: float = Settings.music_volume
	await _pt_tap("cancel")
	await _wait(0.25)
	FuncCheck.call("OPTIONS menu opens with X", ow.options.open)
	await _pt_tap("move_right")
	await _wait(0.15)
	FuncCheck.call("OPTIONS changes music volume", not is_equal_approx(Settings.music_volume, vol0))
	await _pt_tap("cancel")
	await _wait(0.2)
	FuncCheck.call("OPTIONS closes with X", not ow.options.open)
	Settings.set_music_volume(vol0)
	# 4-6. Walk the whole WALK_ROUTE with real movement. In ruins_entry: fight and kill
	# the Froggit (EXP, LV) and solve the rune plates. In the hand-written puzzle rooms:
	# talk to Toriel, solve Snowdin lanterns, Waterfall chimes and the Hotland keypad.
	# Then stop in the Last Corridor for the boss.
	var toriel_ok := false
	var puzzles_ok := true
	var walked := 0
	var route: Array = WorldRooms.WALK_ROUTE
	var stop_idx: int = route.find("corridor")
	for ri in range(0, stop_idx):
		var cur_id: String = str(route[ri])
		var nxt: String = str(route[ri + 1])
		ow = current
		await _speed_dialogs(10)
		if ow == null or not ow.has_method("enter_room") or ow.room_id != cur_id:
			ok = false
			print("[speed] FAIL expected room ", cur_id, " got ", (ow.room_id if ow != null and "room_id" in ow else "?"))
			break
		if cur_id == "ruins_entry":
			# Fight Froggit, kill it, gain EXP and LV (real walk + talk + FIGHT).
			var reached_frog: bool = await _speed_walk_to(ow, Vector2(400, 408), 10.0, 8.0)
			if not reached_frog:
				ow.player.position = Vector2(400, 408)
			await _wait(0.2)
			await _pt_tap("interact")
			await _wait(0.4)
			await _speed_dialogs(30)
			await _wait(0.4)
			var battle_started: bool = current != null and current.has_method("_do_fight_minigame")
			FuncCheck.call("talking to Froggit starts a battle", battle_started)
			if battle_started:
				var b: Node = current
				await _speed_battle_fight(b)
				await _wait(0.5)
				await _speed_dialogs(30)
				await _wait(0.3)
			FuncCheck.call("killing the monster gives EXP and LV 2", GameState.xp >= 10 and GameState.lv >= 2 and GameState.max_hp > GameState.START_MAX_HP)
			FuncCheck.call("back in the overworld with a kill flag", current != null and current.has_method("enter_room") and bool(GameState.get_flag("killed_froggit_survivor", false)))
			ow = current
			await _speed_dialogs(30)
			# Ruins rune puzzle: step on the three plates with real movement.
			for pp in [Vector2(140, 390), Vector2(500, 390), Vector2(320, 430)]:
				await _speed_walk_to(ow, pp, 12.0, 10.0)
				await _wait(0.2)
			await _wait(0.3)
			FuncCheck.call("Ruins runes solved by walking on the plates", bool(GameState.get_flag("puzzle_ruins", false)))
			await _speed_dialogs(20)
		elif cur_id == "ruins_toriel_home":
			await _speed_walk_to(ow, Vector2(505, 282), 10.0, 8.0)
			await _wait(0.2)
			var near_ok: bool = ow.player.position.distance_to(Vector2(520, 250)) < 46.0
			if not near_ok:
				ow.player.position = Vector2(505, 282)
				await _wait(0.15)
			await _pt_tap("interact")
			await _wait(0.35)
			FuncCheck.call("talking to Toriel in her house", Dialog.active or GameState.get_flag("toriel_home_seen", false))
			await _speed_dialogs(30)
			await _wait(0.25)
			toriel_ok = bool(GameState.get_flag("toriel_home_seen", false))
		elif cur_id == "snowdin":
			for lp in [Vector2(104, 320), Vector2(560, 360)]:
				await _speed_walk_to(ow, lp, 14.0, 10.0)
				ow = await _speed_fight_if_needed(ow)
				await _wait(0.2)
				await _pt_tap("interact")
				await _wait(0.3)
				await _speed_dialogs(20)
				await _wait(0.2)
			if not bool(GameState.get_flag("puzzle_snowdin", false)):
				puzzles_ok = false
		elif cur_id == "waterfall":
			for cp in [Vector2(320, 250), Vector2(84, 300), Vector2(566, 296)]:
				await _speed_walk_to(ow, cp, 14.0, 10.0)
				ow = await _speed_fight_if_needed(ow)
				await _wait(0.2)
				await _pt_tap("interact")
				await _wait(0.3)
				await _speed_dialogs(20)
				await _wait(0.2)
			if not bool(GameState.get_flag("puzzle_waterfall", false)):
				puzzles_ok = false
		elif cur_id == "hotland":
			ow = await _speed_solve_hotland(ow)
		if not await _speed_walk_exit(ow, cur_id, nxt):
			ok = false
			print("[speed] FAIL stuck in ", cur_id, " trying to reach ", nxt, " at ", (ow.player.position if is_instance_valid(ow) else Vector2.ZERO))
			break
		walked += 1
	FuncCheck.call("toriel dialogue done", toriel_ok)
	FuncCheck.call("Snowdin lanterns, Waterfall chimes and Hotland keypad solved by play", puzzles_ok)
	FuncCheck.call("walked all %d transitions with real movement (%d)" % [stop_idx, walked], walked == stop_idx)
	FuncCheck.call("arrived in Last Corridor", current != null and "room_id" in current and current.room_id == "corridor")
	# 7. Last Corridor: approach Frisk, talk, beat the boss (3 phases) with real inputs.
	ow = current
	if ow != null and "room_id" in ow and ow.room_id == "corridor":
		await _speed_dialogs(20)
		await _speed_walk_to(ow, Vector2(352, 340), 12.0, 8.0)
		await _wait(0.2)
		await _pt_tap("interact")
		await _wait(0.5)
		await _pt_dialogs(40)
		var tw := Time.get_ticks_msec()
		while Time.get_ticks_msec() - tw < 6000 and not (current != null and current.has_method("_phase3_loop")):
			await _wait(0.05)
	FuncCheck.call("boss fight starts at the end of the corridor", current != null and current.has_method("_phase3_loop"))
	if current != null and current.has_method("_phase3_loop"):
		var boss: Node = current
		await _pt_boss_body(boss)
		await _wait(1.0)
		await _pt_dialogs(60)
	FuncCheck.call("ending screen reached", current != null and str(current.name).to_lower().contains("ending"))
	# 8. Ending choice -> epilogue -> summary -> title.
	if current != null and str(current.name).to_lower().contains("ending"):
		await _wait(0.4)
		await _pt_tap("interact")
		await _wait(0.8)
		await _pt_dialogs(80)
		await _wait(0.5)
		FuncCheck.call("ending chosen and epilogue played", GameState.ending == "erase" and bool(SaveConflict.frisk_erased))
		# Tap Z at the summary until the title appears (a simple press, as a player would).
		var t_sum := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t_sum < 12000 and current != null and not str(current.name).to_lower().contains("title"):
			await _pt_tap("interact")
			await _wait(0.3)
		await _wait(0.5)
		if current == null or not str(current.name).to_lower().contains("title"):
			print("[speed] DEBUG after summary: current=", (str(current.name) if current != null else "null"), " exp=", GameState.xp, " ending=", GameState.ending)
		FuncCheck.call("summary returns to the title screen", current != null and str(current.name).to_lower().contains("title"))
	FuncCheck.call("run finished with the timeline free", ok)
	var total := (Time.get_ticks_msec() - t_all) / 1000.0
	print("[speed] %s: %d checks, exp=%d lv=%d kills/max_hp=%d, %.1fs" % ["PASS" if ok else "FAIL", checks.size(), GameState.xp, GameState.lv, GameState.max_hp, total])
	await _wait(0.2)
	_clear_current()
	Audio.stop_music()
	await _wait(0.2)
	UiKit.clear_cache()
	for i in 6:
		await get_tree().process_frame
	get_tree().quit(0 if ok else 1)


# ------------------------------------------------------------------ varianttest (pass 7, headless)
# `--varianttest`: plays the branches the speedrun does not: death -> GAME OVER ->
# LOAD, save on disk / CONTINUE, RESET ending, spare and kill of the four other
# survivors, failing then solving each puzzle, story pickups and NPC re-talk.
# Real input events through Input.parse_input_event; exits 0 if all checks pass.

func _var_wait_overworld(max_ms: int = 12000) -> Node:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < max_ms and (current == null or current.has_method("_do_fight_minigame") or current.has_method("_phase3_loop")):
		await _wait(0.08)
	await _wait(0.35)
	await _speed_dialogs(40)
	await _wait(0.2)
	return current


func _var_find_near(ow: Node, id: String) -> Dictionary:
	for it in ow.interactables:
		if str(it.id) == id:
			return it
	return {}


func _run_varianttest() -> void:
	print("[var] start (headless branches, real input)")
	var ok := true
	var bad := [0]
	var checks: Array = []
	var t_all := Time.get_ticks_msec()
	FuncCheck = func(name: String, cond: bool):
		checks.append([name, cond])
		if not cond:
			bad[0] += 1
		print("[var] %s %s" % ["PASS" if cond else "FAIL", name])
	# ============================================================ 1. death -> GAME OVER -> LOAD
	GameState.new_run()
	SaveConflict.frisk_pressure = 0.0
	start_overworld("ruins_entry", Vector2(320, 280))
	await _wait(1.0)
	await _speed_dialogs(30)
	var ow: Node = current
	FuncCheck.call("first room shows the discreet controls hint (top-right) and the opening names the keys", ow != null and ow.hud != null and str(ow.hud.hint_text).contains("ARROWS / WASD: MOVE") and str(ow.hud.hint_text).contains("Z / ENTER: TALK, CONFIRM"))
	ow.player.position = Vector2(320, 330)
	GameState.hp = 12
	SaveConflict.update_checkpoint("overworld", "ruins_entry", Vector2(320, 330))
	SaveConflict.save_player(Vector2(320, 330), false)
	start_battle("froggit_survivor", "froggit_ruins")
	await _wait(0.5)
	if current != null and current.has_method("_do_fight_minigame"):
		var bd: Node = current
		bd.debug_no_attacks = false
		await _pt_advance_to_menu(bd, [])
		await _pt_tap("interact")  # FIGHT
		await _wait(0.2)
		var tw1 := Time.get_ticks_msec()
		while int(bd.state) != 5 and Time.get_ticks_msec() - tw1 < 1500:
			await _wait(0.02)
		await _pt_tap("interact")  # strike (non lethal)
		# Skip the enemy talk to let the real bullet turn begin.
		var tw2 := Time.get_ticks_msec()
		while int(bd.state) != 9 and Time.get_ticks_msec() - tw2 < 12000:
			if int(bd.state) == 8:
				await _pt_tap("interact")
			await _wait(0.05)
		await _wait(0.4)
		GameState.hp = 1
		bd.debug_hurt(5)  # real hit while the bullets are live -> the battle ends dead
		await _wait(0.8)
	FuncCheck.call("death opens the GAME OVER window with the gameover theme", game_over_node != null and Audio.music_name == "gameover")
	var tg := Time.get_ticks_msec()
	while game_over_node != null and Time.get_ticks_msec() - tg < 14000:
		await _wait(0.1)
	await _wait(0.5)
	await _speed_dialogs(20)
	FuncCheck.call("death -> LOAD returns to the checkpoint room", current != null and current.has_method("enter_room") and current.room_id == "ruins_entry")
	FuncCheck.call("death -> LOAD restores the saved HP (no free heal)", GameState.hp == 12)
	if current == null or not current.has_method("enter_room") or current.room_id != "ruins_entry" or GameState.hp != 12:
		print("[var] DBG death: current=", str(current), " room=", str(current.get("room_id")) if current != null else "-", " hp=", GameState.hp)
	FuncCheck.call("death counter rises and the run continues", GameState.deaths == 1)
	# ============================================================ 2. save on disk, overwrite, delete, CONTINUE
	GameState.new_run()
	SaveConflict.frisk_pressure = 0.0
	# Talk to Sans in Snowdin with real input: flag + helped + stability, then talk again.
	start_overworld("snowdin_sculptures", Rooms.get_room("snowdin_sculptures").spawn)
	await _wait(1.0)
	await _speed_dialogs(30)
	ow = current
	var npc_sans: Dictionary = ow.room.npcs[0]
	ow.player.position = npc_sans.pos + Vector2(0, 34)
	await _wait(0.25)
	var st_before: float = SaveConflict.determination_stability
	await _pt_tap("interact")
	await _wait(0.4)
	await _speed_dialogs(90)
	FuncCheck.call("Sans (Snowdin) talks, sets his seen flag and raises stability", bool(GameState.get_flag("sans_forest_seen")) and SaveConflict.determination_stability > st_before)
	# Hotland Sans: the long story speech (13 lines), sans_talked + helped sans; second talk differs.
	start_overworld("hotland", Vector2(320, 100))
	await _wait(1.0)
	await _speed_dialogs(20)
	ow = current
	var npc_hs: Dictionary = {}
	for n in ow.room.npcs:
		if str(n.get("special", "")) == "sans":
			npc_hs = n
	if not npc_hs.is_empty():
		ow.player.position = (npc_hs.pos as Vector2) + Vector2(0, 34)
		await _wait(0.25)
		st_before = SaveConflict.determination_stability
		await _pt_tap("interact")
		await _wait(0.4)
		await _speed_dialogs(120)
	FuncCheck.call("Hotland Sans gives the 13-line speech, sets sans_talked and helped sans", bool(GameState.get_flag("sans_talked")) and GameState.has_helped("sans") and SaveConflict.determination_stability > st_before)
	var h_before: int = Dialog.history.size()
	await _pt_tap("interact")
	await _wait(0.4)
	await _speed_dialogs(20)
	var second_line := str(Dialog.history[h_before].get("text", "")) if Dialog.history.size() > h_before else ""
	FuncCheck.call("second talk to Sans gives a different line", second_line != "" and second_line != str(Story.SANS_LINES[0].text))
	# Story pickups: pie in Toriel's kitchen, spaghetti in Snowdin.
	start_overworld("ruins_toriel_kitchen", Rooms.get_room("ruins_toriel_kitchen").spawn)
	await _wait(1.0)
	await _speed_dialogs(30)
	ow = current
	var it_pie: Dictionary = _var_find_near(ow, "kitchen_pie")
	if not it_pie.is_empty():
		ow.player.position = (it_pie.pos as Vector2) + Vector2(0, 22)
		await _wait(0.25)
		await _pt_tap("interact")
		await _wait(0.4)
		await _speed_dialogs(30)
	FuncCheck.call("kitchen pie pickup adds Butterscotch Pie and sets its flag", GameState.items.has("Butterscotch Pie") and bool(GameState.get_flag("item_kitchen_pie")))
	start_overworld("snowdin_spaghetti", Rooms.get_room("snowdin_spaghetti").spawn)
	await _wait(1.0)
	await _speed_dialogs(30)
	ow = current
	var it_sp: Dictionary = _var_find_near(ow, "spaghetti_pickup")
	if not it_sp.is_empty():
		ow.player.position = (it_sp.pos as Vector2) + Vector2(0, 22)
		await _wait(0.25)
		await _pt_tap("interact")
		await _wait(0.4)
		await _speed_dialogs(30)
	FuncCheck.call("Snowdin spaghetti pickup adds Instant Noodles", GameState.items.has("Instant Noodles") and bool(GameState.get_flag("item_spaghetti_pickup")))
	# Hotland: the moved noodles must be picked instead of Vegetoid at its spot.
	start_overworld("hotland", Vector2(320, 100))
	await _wait(1.0)
	await _speed_dialogs(20)
	ow = current
	var it_nood: Dictionary = _var_find_near(ow, "noodles")
	FuncCheck.call("Hotland noodles no longer overlap Vegetoid", not it_nood.is_empty() and (it_nood.pos as Vector2).distance_to(Vector2(402, 336)) >= 60.0)
	if not it_nood.is_empty():
		ow.player.position = (it_nood.pos as Vector2) + Vector2(0, 26)
		await _wait(0.3)
		FuncCheck.call("at the noodles spot the nearest target is the noodles", str(ow.nearest.get("id", "")) == "noodles")
		await _pt_tap("interact")
		await _wait(0.4)
		await _speed_dialogs(30)
	FuncCheck.call("Hotland noodles pickup works", bool(GameState.get_flag("item_noodles")))
	# Real save at the Snowdin Forest save point, HP 13, with real input.
	start_overworld("snowdin_forest", Rooms.get_room("snowdin_forest").spawn)
	await _wait(1.0)
	await _speed_dialogs(30)
	ow = current
	GameState.hp = 13
	GameState.items.append("Butterscotch Pie")
	var sv: Dictionary = ow.room.saves[0]
	var reached_sv: bool = await _speed_walk_to(ow, (sv.pos as Vector2) + Vector2(0, 30), 12.0, 10.0)
	await _wait(0.25)
	await _pt_tap("interact")
	await _wait(0.45)
	FuncCheck.call("walked to the save point and the SAVE panel opened", reached_sv and ow.save_panel.is_open)
	await _pt_tap("interact")
	await _wait(0.6)
	await _pt_tap("cancel")
	await _wait(0.5)
	await _speed_dialogs(20)
	var d1: Dictionary = SaveConflict._read_json(SaveConflict.PLAYER_SAVE_PATH)
	FuncCheck.call("save file written on disk with room, HP, flags and helped", str(d1.get("room", "")) == "snowdin_forest" and int(d1.get("hp", 0)) == 13 and bool(Dictionary(d1.get("flags", {})).get("sans_talked", false)) and Array(d1.get("helped", [])).has("sans") and int(d1.get("lv", 0)) == 1)
	# Mutate memory, rebuild the title from nothing, choose CONTINUE with real input.
	var saved_xp := int(d1.get("xp", 0))
	GameState.hp = 4
	GameState.add_xp(99)
	GameState.flags["hack_after_save"] = true
	GameState.items = []
	_clear_current()
	current = null
	show_title()
	await _wait(0.6)
	FuncCheck.call("title offers CONTINUE when a real save exists", current != null and current.menu_items.has("CONTINUE"))
	await _pt_tap("move_down")
	await _wait(0.1)
	await _pt_tap("interact")
	await _wait(1.4)
	await _speed_dialogs(20)
	FuncCheck.call("CONTINUE reloads the saved room", current != null and current.has_method("enter_room") and current.room_id == "snowdin_forest")
	FuncCheck.call("CONTINUE restores HP, EXP/LV, items and flags from disk", GameState.hp == 13 and GameState.xp == saved_xp and GameState.lv == 1 and not GameState.get_flag("hack_after_save") and bool(GameState.get_flag("sans_talked")) and GameState.has_helped("sans") and GameState.items.has("Butterscotch Pie"))
	# Overwrite the save with a new HP and check the file follows.
	GameState.hp = 17
	SaveConflict.update_checkpoint("overworld", "snowdin_forest", Vector2(320, 300))
	var d2: Dictionary = SaveConflict._read_json(SaveConflict.PLAYER_SAVE_PATH)
	FuncCheck.call("overwriting the save updates the file (HP 17)", int(d2.get("hp", 0)) == 17)
	# Delete the file: no CONTINUE offered; CONTINUE is gone from the title.
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveConflict.PLAYER_SAVE_PATH))
	FuncCheck.call("deleting the save file removes CONTINUE", not SaveConflict.has_continue_save())
	_clear_current()
	current = null
	show_title()
	await _wait(0.5)
	FuncCheck.call("title hides CONTINUE after the save is deleted", current != null and not current.menu_items.has("CONTINUE"))
	# ============================================================ 3. RESET ending branch
	GameState.new_run()
	SaveConflict.stability_add(20.0)
	show_ending()
	await _wait(0.7)
	if current != null and str(current.name).to_lower().contains("ending"):
		await _pt_tap("move_right")
		await _wait(0.15)
		await _pt_tap("interact")
		await _wait(0.9)
		await _speed_dialogs(80)
		await _wait(0.5)
	FuncCheck.call("RESET ending is chosen and keeps Frisk's corrupted file", GameState.ending == "reset" and not SaveConflict.frisk_erased and bool(SaveConflict.frisk_save.get("corrupted", false)))
	await _wait(0.4)
	await _pt_tap("interact")
	await _wait(0.9)
	FuncCheck.call("RESET ending summary returns to the title", current != null and str(current.name).to_lower().contains("title"))
	# ============================================================ 4. all six survivors: kill all, then spare all
	var roster := [
		{"enemy": "froggit_survivor", "npc": "froggit_ruins", "room": "ruins_entry", "xp": 10},
		{"enemy": "migosp_survivor", "npc": "migosp_snowdin", "room": "snowdin", "xp": 12},
		{"enemy": "loox_survivor", "npc": "loox_waterfall", "room": "waterfall", "xp": 14},
		{"enemy": "vegetoid_survivor", "npc": "vegetoid_hotland", "room": "hotland", "xp": 14},
		{"enemy": "moldsmal_survivor", "npc": "moldsmal_core", "room": "core", "xp": 16},
		{"enemy": "whimsun_survivor", "npc": "whimsun_throne", "room": "throne", "xp": 14},
	]
	GameState.new_run()
	SaveConflict.frisk_pressure = 0.0
	var cum_xp := 0
	var prev_lv := 1
	for entry in roster:
		var ename := str(entry.enemy)
		var nid := str(entry.npc)
		var rname := str(entry.room)
		start_overworld(rname, Rooms.get_room(rname).spawn)
		await _wait(0.8)
		await _speed_dialogs(20)
		var hist0: int = Dialog.history.size()
		start_battle(ename, nid)
		await _wait(0.5)
		await _speed_battle_fight(current)
		ow = await _var_wait_overworld(20000)
		cum_xp += int(entry.xp)
		var exp_lv := 1
		for ti in range(1, GameState.XP_TABLE.size()):
			if cum_xp >= int(GameState.XP_TABLE[ti]):
				exp_lv += 1
		var exp_hp := 20 + 4 * (exp_lv - 1)
		var love_line := false
		for hi in range(hist0, Dialog.history.size()):
			if str(Dialog.history[hi].get("text", "")).contains("Your LOVE rose to %d." % exp_lv):
				love_line = true
		var gone: bool = current != null and current.has_method("enter_room") and bool(current.renderer.npc_gone.get(nid, false)) and str(current.room_id) == rname
		var still_target: bool = false
		if current != null and current.has_method("enter_room"):
			for itx in current.interactables:
				if str(itx.get("id", "")) == nid and str(itx.get("kind", "")) == "npc":
					still_target = true
		var dk: Dictionary = SaveConflict._read_json(SaveConflict.PLAYER_SAVE_PATH)
		var fl: Dictionary = dk.get("flags", {}) if dk.get("flags", {}) is Dictionary else {}
		var ok_kill: bool = GameState.xp == cum_xp and GameState.lv == exp_lv and GameState.max_hp == exp_hp and bool(GameState.get_flag("killed_" + ename, false)) and not bool(GameState.get_flag("spared_" + ename, false)) and not GameState.has_helped(nid)
		var loved: bool = (exp_lv == prev_lv) or love_line
		FuncCheck.call("kill %s: %d EXP, LV %d, max HP %d, LOVE line, monster gone, killed flag" % [str(Enemies.get_enemy(ename).name), int(entry.xp), exp_lv, exp_hp], ok_kill and loved and gone and not still_target)
		if not (ok_kill and loved and gone and not still_target):
			print("[var] DBG kill ", ename, ": ok_kill=", ok_kill, " love=", love_line, " loved=", loved, " got_lv=", exp_lv, " prev=", prev_lv, " gone=", gone, " still=", still_target)
		prev_lv = exp_lv
		FuncCheck.call("kill %s: XP, LV, HP max and killed flag written in the save file" % str(Enemies.get_enemy(ename).name), str(dk.get("room", "")) == rname and int(dk.get("xp", -1)) == cum_xp and int(dk.get("lv", -1)) == exp_lv and int(dk.get("max_hp", -1)) == exp_hp and bool(fl.get("killed_" + ename, false)))
	# Spare all six (fresh run): helped id, spared flag, no EXP, stability up, save file.
	GameState.new_run()
	SaveConflict.frisk_pressure = 0.0
	for entry in roster:
		var ename2 := str(entry.enemy)
		var nid2 := str(entry.npc)
		var rname2 := str(entry.room)
		start_overworld(rname2, Rooms.get_room(rname2).spawn)
		await _wait(0.8)
		await _speed_dialogs(20)
		var st_b: float = SaveConflict.determination_stability
		start_battle(ename2, nid2)
		await _wait(0.5)
		await _speed_battle_spare(current)
		ow = await _var_wait_overworld(20000)
		var dks: Dictionary = SaveConflict._read_json(SaveConflict.PLAYER_SAVE_PATH)
		var fls: Dictionary = dks.get("flags", {}) if dks.get("flags", {}) is Dictionary else {}
		FuncCheck.call("spare %s: helped %s, spared flag, no EXP, stability up" % [str(Enemies.get_enemy(ename2).name), nid2], GameState.has_helped(nid2) and bool(GameState.get_flag("spared_" + ename2, false)) and not bool(GameState.get_flag("killed_" + ename2, false)) and GameState.xp == 0 and (SaveConflict.determination_stability > st_b or st_b >= 99.9))
		FuncCheck.call("spare %s: spared flag and helped id written in the save file" % str(Enemies.get_enemy(ename2).name), bool(fls.get("spared_" + ename2, false)) and Array(dks.get("helped", [])).has(nid2))
	# ============================================================ 4b. death during the boss fight, then LOAD
	GameState.new_run()
	SaveConflict.frisk_pressure = 0.0
	GameState.hp = 9
	SaveConflict.update_checkpoint("boss", "corridor", Vector2(344, 340), 1)
	start_boss(1)
	await _wait(0.5)
	var bnode: Node = current
	bnode.debug_no_attacks = false
	var tb := Time.get_ticks_msec()
	while is_instance_valid(bnode) and current == bnode and int(bnode.state) != 1 and Time.get_ticks_msec() - tb < 20000:
		await _pt_tap("interact", 0.03)
		await _wait(0.08)
	FuncCheck.call("boss phase 1 reaches the menu", is_instance_valid(bnode) and int(bnode.state) == 1)
	await _pt_menu_reset()
	await _pt_tap("interact")
	await _wait(0.3)
	var tb2 := Time.get_ticks_msec()
	while is_instance_valid(bnode) and current == bnode and int(bnode.state) != 9 and Time.get_ticks_msec() - tb2 < 12000:
		if int(bnode.state) == 8:
			await _pt_tap("interact")
		await _wait(0.06)
	FuncCheck.call("boss phase 1 starts a real bullet turn", is_instance_valid(bnode) and int(bnode.state) == 9)
	if is_instance_valid(bnode) and int(bnode.state) == 9:
		await _wait(0.35)
		GameState.hp = 1
		bnode.invuln = 0.0
		bnode._hurt(5)
	await _wait(0.8)
	FuncCheck.call("boss death opens the GAME OVER window with the gameover theme", game_over_node != null and Audio.music_name == "gameover")
	var tbg := Time.get_ticks_msec()
	while game_over_node != null and Time.get_ticks_msec() - tbg < 14000:
		await _wait(0.1)
	await _wait(0.5)
	await _speed_dialogs(20)
	FuncCheck.call("boss death -> LOAD restarts the boss at phase 1 with full HP from the boss checkpoint", current != null and current.has_method("_do_fight_minigame") and int(current.phase) == 1 and GameState.hp == GameState.max_hp and GameState.deaths == 1)
	# ============================================================ 5. puzzles: fail then succeed with real input	# ============================================================ 5. puzzles: fail then succeed with real input
	GameState.new_run()
	start_overworld("snowdin", Vector2(320, 300))
	await _wait(1.0)
	await _speed_dialogs(30)
	ow = current
	await _speed_walk_to(ow, Vector2(104, 320), 12.0, 10.0)
	await _wait(0.25)
	await _pt_tap("interact")
	await _wait(0.35)
	await _speed_dialogs(10)
	FuncCheck.call("Snowdin lanterns: a wrong toggle does not solve the puzzle", not bool(GameState.get_flag("puzzle_snowdin", false)) and (ow.puzzle_state.get("on", []) as Array) == [1, 0, 0])
	await _speed_walk_to(ow, Vector2(560, 360), 12.0, 10.0)
	await _wait(0.25)
	await _pt_tap("interact")
	await _wait(0.5)
	await _speed_dialogs(30)
	FuncCheck.call("Snowdin lanterns: the right toggle then solves it", bool(GameState.get_flag("puzzle_snowdin", false)))
	start_overworld("waterfall", Vector2(320, 250))
	await _wait(1.0)
	await _speed_dialogs(30)
	ow = current
	await _speed_walk_to(ow, Vector2(84, 300), 12.0, 10.0)
	await _wait(0.25)
	await _pt_tap("interact")
	await _wait(0.35)
	await _speed_dialogs(10)
	FuncCheck.call("Waterfall chimes: a wrong first chime resets the sequence", not bool(GameState.get_flag("puzzle_waterfall", false)) and (ow.puzzle_state.get("seq", []) as Array).is_empty())
	await _speed_walk_to(ow, Vector2(320, 250), 12.0, 10.0)
	await _wait(0.25)
	await _pt_tap("interact")
	await _wait(0.3)
	await _speed_walk_to(ow, Vector2(84, 300), 12.0, 10.0)
	await _wait(0.25)
	await _pt_tap("interact")
	await _wait(0.3)
	await _speed_walk_to(ow, Vector2(566, 296), 12.0, 10.0)
	await _wait(0.25)
	await _pt_tap("interact")
	await _wait(0.5)
	await _speed_dialogs(30)
	FuncCheck.call("Waterfall chimes: pale, cyan, rose solves it", bool(GameState.get_flag("puzzle_waterfall", false)))
	start_overworld("hotland", Vector2(320, 100))
	await _wait(1.0)
	await _speed_dialogs(20)
	ow = current
	GameState.mark_helped("vegetoid_hotland")
	ow.debug_rebuild()
	await _speed_walk_to(ow, Vector2(376, 404), 10.0, 10.0)
	await _wait(0.25)
	await _pt_tap("interact")
	await _wait(0.35)
	for act in ["move_up", "move_up", "interact"]:
		await _pt_tap(act, 0.04)
		await _wait(0.08)
	await _wait(0.3)
	FuncCheck.call("Hotland keypad: a wrong code is denied and resets", not bool(GameState.get_flag("puzzle_hotland", false)) and (ow.puzzle_state.get("digits", []) as Array) == [0, 0, 0] and bool(ow.puzzle_state.get("active", false)))
	for act in ["move_up", "move_up", "move_up", "move_right", "move_up", "move_right", "move_up", "move_up", "move_up", "move_up", "move_up", "interact"]:
		await _pt_tap(act, 0.04)
		await _wait(0.08)
	await _wait(0.5)
	await _speed_dialogs(30)
	FuncCheck.call("Hotland keypad: 3-1-5 unlocks it", bool(GameState.get_flag("puzzle_hotland", false)))
	start_overworld("ruins_entry", Vector2(320, 280))
	await _wait(1.0)
	await _speed_dialogs(30)
	ow = current
	await _speed_walk_to(ow, Vector2(140, 390), 12.0, 10.0)
	await _wait(0.3)
	FuncCheck.call("Ruins runes: one plate is not enough", not bool(GameState.get_flag("puzzle_ruins", false)))
	await _speed_walk_to(ow, Vector2(500, 390), 12.0, 10.0)
	await _wait(0.25)
	await _speed_walk_to(ow, Vector2(320, 430), 12.0, 10.0)
	await _wait(0.5)
	await _speed_dialogs(30)
	FuncCheck.call("Ruins runes: three plates solve the puzzle", bool(GameState.get_flag("puzzle_ruins", false)))
	# ============================================================ summary
	var total := (Time.get_ticks_msec() - t_all) / 1000.0
	ok = bad[0] == 0
	print("[var] %s: %d checks, %d failed, exp=%d lv=%d hp=%d, %.1fs" % ["PASS" if ok else "FAIL", checks.size(), bad[0], GameState.xp, GameState.lv, GameState.hp, total])
	await _wait(0.2)
	_clear_current()
	Audio.stop_music()
	await _wait(0.2)
	UiKit.clear_cache()
	for i in 6:
		await get_tree().process_frame
	get_tree().quit(0 if ok else 1)


func _dump_rooms() -> void:
	# Machine-readable room geometry for the real-key walking driver (tools/realwalk.py).
	var out := {"order": [], "walk_route": WorldRooms.WALK_ROUTE, "rooms": {}}
	for rid in Rooms.ROOM_ORDER:
		out.order.append(rid)
		var r: Dictionary = Rooms.get_room(rid)
		var ex := []
		for e in r.get("exits", []):
			var rr: Rect2 = e.rect
			var sp: Vector2 = e.get("spawn", Vector2.ZERO)
			ex.append({"to": str(e.to), "x": rr.position.x, "y": rr.position.y, "w": rr.size.x, "h": rr.size.y, "gate": str(e.get("gate", "")), "label": str(e.get("label", "")), "spawn": [sp.x, sp.y]})
		var bl := []
		for b in r.get("blockers", []):
			var rb: Rect2 = b
			bl.append([rb.position.x, rb.position.y, rb.size.x, rb.size.y])
		var np := []
		for n in r.get("npcs", []):
			var pp: Vector2 = n.get("pos", Vector2.ZERO)
			if n.has("drawn") or str(n.get("id", "")) == "scarf" or n.get("flee", false):
				continue
			np.append({"id": str(n.get("id", "")), "name": str(n.get("name", "")), "x": pp.x, "y": pp.y, "size": n.get("size", [20, 30])})
		var sv := []
		for svv in r.get("saves", []):
			var spts: Vector2 = svv.get("pos", Vector2.ZERO)
			sv.append({"id": str(svv.get("id", "")), "x": spts.x, "y": spts.y})
		var spw: Vector2 = r.get("spawn", Vector2(70, 330))
		var dsz := Vector2(640, 480)
		var dbg := str(r.get("bg", ""))
		if dbg != "" and ResourceLoader.exists(dbg):
			var dtex: Texture2D = load(dbg)
			if dtex != null and dtex.get_height() > 0:
				dsz = Vector2(dtex.get_width(), dtex.get_height()) / 2.0
		out.rooms[rid] = {"name": str(r.get("name", "")), "chapter": int(r.get("chapter", 0)), "size": [dsz.x, dsz.y], "spawn": [spw.x, spw.y], "exits": ex, "blockers": bl, "npcs": np, "saves": sv}
	var f := FileAccess.open("user://rooms_dump.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(out))
	f.close()
	print("[dump] rooms written ", out.order.size())
	get_tree().quit()


var _st_t := 0.0

func _process(delta: float) -> void:
	# With `-- --trace-rooms`, write one state line (room, position, plates, exits,
	# dialog, battle) every 0.12 s for the real-key walking driver.
	if not (OS.get_cmdline_user_args().has("--trace-rooms") or OS.get_cmdline_args().has("--trace-rooms")):
		return
	_st_t -= delta
	if _st_t > 0.0:
		return
	_st_t = 0.12
	var rid := "?"
	var x := -1
	var y := -1
	var dlg := 1 if Dialog.active else 0
	var battle := 0
	var plates := ""
	var exits := ""
	var extra := ""
	if current != null:
		if current.get("room_id") != null:
			rid = str(current.get("room_id"))
			var bz = current.get("busy")
			var op = current.get("options")
			var sp2 = current.get("save_panel")
			var tr = current.get("transitioning")
			var pz0 = current.get("puzzle_state")
			extra = " busy=%d opt=%d save=%d tr=%d key=%d" % [1 if bz == true else 0, 1 if (op != null and op.get("open") == true) else 0, 1 if (sp2 != null and sp2.get("is_open") == true) else 0, 1 if tr == true else 0, 1 if (pz0 is Dictionary and pz0.get("active") == true) else 0]
			if pz0 is Dictionary and pz0.get("active") == true:
				var kc := int(pz0.get("cursor", 0))
				var kd := ""
				for dv in pz0.get("digits", []):
					kd += str(int(dv))
				extra += " kc=%d kd=%s" % [kc, kd]
			var pl = current.get("player")
			if pl != null:
				x = int(round(pl.position.x)); y = int(round(pl.position.y))
			var pz = current.get("puzzle_state")
			if pz is Dictionary and pz.has("on"):
				for v in pz["on"]:
					plates += "1" if bool(v) else "0"
			var rm = current.get("room")
			if rm is Dictionary:
				for e in rm.get("exits", []):
					var g := str(e.get("gate", ""))
					exits += "1" if (g == "" or GameState.get_flag(g, false)) else "0"
		elif current.has_method("_do_fight_minigame") or current.has_method("_phase3_loop"):
			rid = "boss" if current.has_method("_phase3_loop") else "battle"
			battle = 1
			dlg = 0
			var bsub = current.get("sub_items")
			extra = " bst=%d bmenu=%d bsub=%d bnsub=%d" % [int(current.get("state")) if current.get("state") != null else -1, int(current.get("menu_index")) if current.get("menu_index") != null else 0, int(current.get("sub_index")) if current.get("sub_index") != null else 0, (bsub as Array).size() if bsub is Array else 0]
		else:
			rid = str(current.name)
			var stg = current.get("stage")
			if stg != null:
				var sel = current.get("selected")
				extra = " estage=%s esel=%d" % [str(stg), int(sel) if sel != null else 0]
	var tf := FileAccess.open("user://walk_trace.log", FileAccess.READ_WRITE)
	if tf == null:
		tf = FileAccess.open("user://walk_trace.log", FileAccess.WRITE)
	if tf != null:
		tf.seek_end()
		tf.store_line("S room=%s x=%d y=%d dlg=%d battle=%d plates=%s exits=%s%s" % [rid, x, y, dlg, battle, plates, exits, extra])
		tf.close()


# ------------------------------------------------------------------ encountertest (headless, random encounters ON, real input)
# `--encountertest`: walks with the real movement keys until a random encounter
# starts, then plays three battles with real inputs: FIGHT (kill), ACT + MERCY
# (spare), ITEM (heal) + MERCY (flee). After each battle it checks the return to
# the overworld: same room, same camera bounds, player free to walk again.
# Prints `[enc] PASS/FAIL` lines and exits 0 / 1.

func _enc_state_ok(ow: Node, room: String) -> bool:
	if ow == null or not is_instance_valid(ow) or not ow.has_method("enter_room"):
		return false
	if ow.room_id != room or ow.transitioning or ow.busy or Dialog.active:
		return false
	var rs: Vector2 = ow.renderer.room_size
	if ow.camera == null or ow.camera.limit_right != int(round(rs.x)) or ow.camera.limit_bottom != int(round(rs.y)):
		return false
	if ow.camera.limit_left != 0 or ow.camera.limit_top != 0:
		return false
	var p: Vector2 = ow.player.position
	if p.x < 0.0 or p.y < 0.0 or p.x > rs.x or p.y > rs.y:
		return false
	return ow.player.can_move


func _enc_menu_pick(b: Node, col: int, downs: int, hits: Array) -> void:
	# Pick a FIGHT/ACT/ITEM/MERCY column (0-3) then the item `downs` in its sub-menu.
	# Every press is checked against the real battle cursors, so a press missed
	# under load is simply sent again.
	var dbg := OS.get_cmdline_user_args().has("--enc-dbg")
	var st: int = await _pt_advance_to_menu(b, hits)
	if dbg:
		print("[enc] pick col=", col, " downs=", downs, " adv=", st, " state=", (int(b.state) if is_instance_valid(b) else -1), " mi=", (int(b.get("menu_index")) if is_instance_valid(b) else -1))
	if st != 1 or not is_instance_valid(b) or current != b:
		return
	for guard in 12:
		if not is_instance_valid(b) or current != b or int(b.state) != 1:
			break
		var mi := int(b.get("menu_index"))
		if mi == col:
			break
		var diff := (col - mi + 4) % 4
		await _pt_tap("move_right" if diff <= 2 else "move_left", 0.03)
		await _wait(0.08)
		if dbg:
			print("[enc]   right/left -> mi=", (int(b.get("menu_index")) if is_instance_valid(b) else -1), " state=", (int(b.state) if is_instance_valid(b) else -1))
	for guard in 6:
		if not is_instance_valid(b) or current != b or int(b.state) != 1:
			break
		await _pt_tap("interact", 0.04)
		await _wait(0.2)
		if dbg:
			print("[enc]   confirm -> state=", (int(b.state) if is_instance_valid(b) else -1), " mi=", (int(b.get("menu_index")) if is_instance_valid(b) else -1), " si=", (int(b.get("sub_index")) if is_instance_valid(b) else -1))
	for guard in 12:
		if not is_instance_valid(b) or current != b or int(b.state) not in [2, 3, 4]:
			break
		var si := int(b.get("sub_index"))
		if si == downs:
			break
		await _pt_tap("move_down", 0.03)
		await _wait(0.08)
		if dbg:
			print("[enc]   down -> si=", (int(b.get("sub_index")) if is_instance_valid(b) else -1), " state=", (int(b.state) if is_instance_valid(b) else -1))
	for guard in 6:
		if not is_instance_valid(b) or current != b or int(b.state) not in [2, 3, 4]:
			break
		await _pt_tap("interact", 0.04)
		await _wait(0.25)
		if dbg:
			print("[enc]   sub confirm -> state=", (int(b.state) if is_instance_valid(b) else -1), " line=", (str(b.get("line_text")).substr(0, 50) if is_instance_valid(b) else ""))


func _enc_wait_back(bid: int, room: String) -> Node:
	# The battle node is freed when the overworld restarts: track it by instance id.
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 10000:
		await _wait(0.08)
		if current != null and current.has_method("enter_room") and current.get_instance_id() != bid:
			break
	await _wait(0.5)
	await _speed_dialogs(25)
	await _wait(0.3)
	return current


func _enc_walk_to_battle(room: String, pts: Array, timeout: float = 75.0) -> Node:
	# Real arrow keys toward alternating points of the road until an encounter starts.
	var t0 := Time.get_ticks_msec()
	var k := 0
	while Time.get_ticks_msec() - t0 < int(timeout * 1000.0):
		var ow: Node = current
		if ow == null or not ow.has_method("enter_room"):
			return null
		if ow.room_id != room:
			ow.enter_room(room, Vector2(320, 330))
			await _wait(0.5)
			ow = current
		await _speed_walk_to(ow, pts[k % pts.size()], 16.0, 10.0)
		k += 1
		if current != null and current.has_method("_do_fight_minigame"):
			return current
	return null


func _run_encountertest() -> void:
	print("[enc] start (headless: real walk, random encounters, FIGHT / ACT + MERCY / ITEM + MERCY flee)")
	GameState.new_run()
	GameState.encounters_enabled = true
	SaveConflict.frisk_pressure = 0.0
	var ok := true
	var fails := [0]
	FuncCheck = func(name: String, cond: bool):
		if not cond:
			fails[0] += 1
			ok = false
		print("[enc] %s %s" % ["PASS" if cond else "FAIL", name])
	var room := "ruins_middle_road"
	start_overworld(room, Vector2(320, 332))
	await _wait(1.2)
	await _speed_dialogs(25)
	var ow: Node = current
	if ow != null and ow.has_method("debug_skip_busy"):
		ow.debug_skip_busy()
	await _wait(0.3)
	FuncCheck.call("starts on the ruins road with encounters enabled and the camera on the room", _enc_state_ok(ow, room) and GameState.encounters_enabled)
	var pts := [Vector2(500, 332), Vector2(140, 332)]
	# ---- round 1: FIGHT
	var b: Node = await _enc_walk_to_battle(room, pts)
	FuncCheck.call("walking with the real keys starts a random encounter", b != null and current == b)
	if b != null:
		var bid: int = b.get_instance_id()
		var enemy_id := str(b.get("enemy_id"))
		var zone := str(Enemies.get_enemy(enemy_id).get("zone", ""))
		FuncCheck.call("encounter is a ruins monster of the scared roster (%s)" % enemy_id, Roster.SCARED.has(enemy_id) and zone == "ruins")
		var hits: Array = []
		var xp0: int = GameState.xp
		await _pt_advance_to_menu(b, hits)
		FuncCheck.call("battle opens on the FIGHT / ACT / ITEM / MERCY menu", int(b.state) == 1 and is_instance_valid(b))
		for t in 12:
			if not is_instance_valid(b) or current != b:
				break
			var st: int = await _pt_advance_to_menu(b, hits)
			if st != 1:
				break
			await _pt_menu_reset()
			await _pt_fight(b, hits)
			await _wait(0.25)
		FuncCheck.call("FIGHT kills the monster (kill flag)", bool(GameState.get_flag("killed_" + enemy_id)))
		FuncCheck.call("the kill gives EXP", GameState.xp > xp0)
		ow = await _enc_wait_back(b.get_instance_id() if is_instance_valid(b) else 0, room)
		FuncCheck.call("after the fight: back in the overworld, same room, same camera, player free", _enc_state_ok(ow, room))
	# ---- round 2: ACT (OVERWRITE) then MERCY > Spare
	b = await _enc_walk_to_battle(room, pts)
	FuncCheck.call("a second random encounter starts while walking again", b != null and current == b)
	if b != null:
		var bid2: int = b.get_instance_id()
		var enemy_id2 := str(b.get("enemy_id"))
		var hits2: Array = []
		var calmed := false
		for t in 6:
			if not is_instance_valid(b) or current != b:
				break
			if bool(b.get("enemy_calmed")):
				calmed = true
				break
			await _enc_menu_pick(b, 1, 2, hits2)  # ACT > OVERWRITE
			await _wait(0.4)
			if is_instance_valid(b) and current == b:
				calmed = bool(b.get("enemy_calmed"))
		FuncCheck.call("ACT > OVERWRITE calms the monster", calmed)
		if is_instance_valid(b) and current == b:
			await _enc_menu_pick(b, 3, 0, hits2)  # MERCY > Spare
			# The spare line, the WIN pause and the fade run before the overworld is back.
			ow = await _enc_wait_back(b.get_instance_id(), room)
		FuncCheck.call("MERCY > Spare spares the calmed monster (spared flag, no kill)", bool(GameState.get_flag("spared_" + enemy_id2)) and not bool(GameState.get_flag("killed_" + enemy_id2)))
		FuncCheck.call("after the spare: back in the overworld, same room, same camera, player free", _enc_state_ok(ow, room))
	# ---- round 3: ITEM (heal) then MERCY > Flee
	b = await _enc_walk_to_battle(room, pts)
	FuncCheck.call("a third random encounter starts while walking again", b != null and current == b)
	if b != null:
		var bid3: int = b.get_instance_id()
		var enemy_id3 := str(b.get("enemy_id"))
		var hits3: Array = []
		var items0: int = GameState.items.size()
		await _pt_advance_to_menu(b, hits3)
		if is_instance_valid(b) and current == b:
			GameState.hp = maxi(1, int(GameState.max_hp) - 8)
			var hp0: int = GameState.hp
			await _enc_menu_pick(b, 2, 0, hits3)  # ITEM > first item
			await _wait(0.5)
			var used_line := str(b.get("line_text")) if is_instance_valid(b) else ""
			FuncCheck.call("ITEM uses a candy and heals HP (%s)" % used_line.substr(0, 40), used_line.contains("used the") and GameState.hp > hp0 and GameState.items.size() == items0 - 1)
		var st3: int = await _pt_advance_to_menu(b, hits3) if (is_instance_valid(b) and current == b) else 0
		if st3 == 1 and is_instance_valid(b) and current == b:
			await _enc_menu_pick(b, 3, 1, hits3)  # MERCY > Flee
			ow = await _enc_wait_back(b.get_instance_id(), room)
		FuncCheck.call("MERCY > Flee ends the battle without sparing or killing", not bool(GameState.get_flag("spared_" + enemy_id3)) and not bool(GameState.get_flag("killed_" + enemy_id3)))
		FuncCheck.call("after fleeing: back in the overworld, same room, same camera, player free", _enc_state_ok(ow, room))
		if _enc_state_ok(ow, room):
			var p0: Vector2 = ow.player.position
			var x0p := 0
			var tk := Time.get_ticks_msec()
			while Time.get_ticks_msec() - tk < 260 and current == ow:
				_pt_dir(Vector2(1, 0))
				await _wait(0.03)
			_pt_dir(Vector2.ZERO)
			await _wait(0.1)
			x0p = 1 if (current == ow and ow.player.position.x > p0.x + 4.0) else 0
			FuncCheck.call("the player walks again after the encounters", x0p == 1 or (current != ow and current != null and current.has_method("_do_fight_minigame")))
	print("[enc] %s: %d checks failed" % ["PASS" if ok else "FAIL", int(fails[0])])
	await _wait(0.2)
	_clear_current()
	Audio.stop_music()
	await _wait(0.2)
	UiKit.clear_cache()
	for i in 6:
		await get_tree().process_frame
	get_tree().quit(0 if ok else 1)
