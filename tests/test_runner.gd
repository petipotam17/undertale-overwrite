extends Node
## Headless test suite. Run with:
##   godot --headless --path . res://tests/TestRunner.tscn
## NOTE: tests reset the save files in user:// (fresh run).

var passed := 0
var failed := 0
var failures: Array = []


func check(cond: bool, test_name: String) -> void:
	if cond:
		passed += 1
		print("PASS  ", test_name)
	else:
		failed += 1
		failures.append(test_name)
		print("FAIL  ", test_name)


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


func _tap_until(cond: Callable, timeout: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(timeout * 1000.0):
		if cond.call():
			return true
		await _tap("interact")
		await _wait(0.12)
	return bool(cond.call())


func _wait_until(cond: Callable, timeout: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(timeout * 1000.0):
		if cond.call():
			return true
		await get_tree().process_frame
	return bool(cond.call())


func _ready() -> void:
	await _run_all()
	print("")
	print("=== TESTS: %d passed, %d failed ===" % [passed, failed])
	if failed > 0:
		print("FAILED: ", failures)
	await _wait(0.1)
	get_tree().quit(0 if failed == 0 else 1)


func _run_all() -> void:
	_test_save_conflict()
	await _test_save_conflict_async()
	_test_game_state()
	_test_dialog()
	_test_data_integrity()
	_test_assets()
	await _test_title_and_main()
	await _test_overworld()
	await _test_battle()
	await _test_boss_helpers()
	await _test_boss_phase3()
	await _test_ending()


func _test_save_conflict() -> void:
	SaveConflict.ensure_saves()
	SaveConflict.reset_for_new_game()
	GameState.new_run()
	check(FileAccess.file_exists(SaveConflict.PLAYER_SAVE_PATH), "player_save.json written")
	check(FileAccess.file_exists(SaveConflict.FRISK_SAVE_PATH), "frisk_save.json written")
	check(SaveConflict.frisk_stats_line() == "LV 15 — 0:42:18", "frisk stats line is LV 15 — 0:42:18")
	check(absf(SaveConflict.determination_stability - 35.0) < 0.01, "stability starts at 35")
	SaveConflict.stability_add(500.0)
	check(SaveConflict.determination_stability == 100.0, "stability clamps at 100")
	SaveConflict.stability_add(-500.0)
	check(SaveConflict.determination_stability == 0.0, "stability clamps at 0")
	SaveConflict.stability_add(45.0)
	SaveConflict.set_frisk_pressure(80.0)
	var c_pressure := SaveConflict.get_corruption()
	check(c_pressure > 0.5, "frisk pressure raises corruption (%.2f)" % c_pressure)
	SaveConflict.set_frisk_pressure(0.0)
	SaveConflict.suppress(10.0)
	SaveConflict.set_frisk_pressure(80.0)
	check(SaveConflict.get_corruption() < c_pressure, "OVERWRITE suppression lowers corruption")
	SaveConflict.suppression = 0.0
	SaveConflict.set_frisk_pressure(0.0)
	SaveConflict.stability_add(-45.0)  # back to 0 for interference test
	var interfered_any := false
	for i in 40:
		if SaveConflict.maybe_interfere():
			interfered_any = true
	check(interfered_any, "save interference can trigger")
	check(SaveConflict.interference_count() > 0, "interference counter increments")
	SaveConflict.stability_add(40.0)
	var res := SaveConflict.save_player(Vector2(123, 234), false)
	check(not bool(res.interfered), "save_player without interference check")
	var d := SaveConflict._read_json(SaveConflict.PLAYER_SAVE_PATH)
	check(absf(float(d["pos"][0]) - 123.0) < 0.01 and absf(float(d["pos"][1]) - 234.0) < 0.01, "player pos persisted to disk")
	GameState.items = ["Monster Candy"]
	GameState.hp = 5
	SaveConflict.sync_from_state(Vector2(123, 234))
	SaveConflict.write_player_save()
	GameState.items = []
	GameState.hp = 20
	check(SaveConflict.load_player_into_state(), "load_player_into_state succeeds")
	check(GameState.items == ["Monster Candy"] and GameState.hp == 5, "save restore gives saved items and hp")
	GameState.full_heal()
	SaveConflict.erase_frisk_save()
	check(SaveConflict.frisk_erased and bool(SaveConflict.frisk_save.get("erased", false)), "erase_frisk_save erases Frisk's file")
	check(bool(SaveConflict._read_json(SaveConflict.FRISK_SAVE_PATH).get("erased", false)), "erased flag on disk")
	SaveConflict.reset_for_new_game()
	check(not SaveConflict.frisk_erased and not bool(SaveConflict.frisk_save.get("erased", true)), "reset_for_new_game restores Frisk's save")


func _test_save_conflict_async() -> void:
	var t0 := Time.get_ticks_msec()
	await SaveConflict.timeline_conflict()
	var dt := Time.get_ticks_msec() - t0
	check(not SaveConflict.in_conflict and dt >= 1000, "timeline_conflict animates then finishes (%d ms)" % dt)


func _test_game_state() -> void:
	GameState.new_run()
	check(GameState.chapter == 1 and GameState.current_room == "ruins_entry", "new_run starts in chapter 1 / ruins")
	check(GameState.items.size() == 3, "new_run gives 3 items")
	GameState.damage(15)
	check(GameState.hp == 5, "damage lowers HP")
	var res := GameState.use_item(0)
	check(bool(res.ok) and int(res.healed) == 10 and GameState.hp == 15, "Monster Candy heals 10")
	GameState.add_item("Instant Noodles")
	check(GameState.items.has("Instant Noodles"), "add_item works")
	GameState.damage(999)
	check(GameState.hp == 0, "damage clamps at 0")
	GameState.full_heal()
	check(GameState.hp == GameState.max_hp, "full_heal restores HP")
	GameState.mark_helped("froggit_ruins")
	GameState.mark_echo("echo_ruins")
	check(GameState.has_helped("froggit_ruins") and GameState.has_echo("echo_ruins"), "helped / echo tracking")
	GameState.play_time = 125.0
	check(GameState.format_time() == "2:05", "format_time m:ss")


func _test_dialog() -> void:
	var a := Dialog.corrupt_text("hello world", 1.0)
	var b := Dialog.corrupt_text("hello world", 1.0)
	check(a != "hello world" and a == b, "corrupt_text is deterministic and changes text")
	var c := Dialog.corrupt_text("hello world", 0.0)
	check(c == "hello world", "corrupt_text severity 0 keeps text")


func _test_data_integrity() -> void:
	check(Story.CHAPTERS.size() == 5, "5 chapters defined")
	for ch in [1, 2, 3, 4, 5]:
		check(Story.CHAPTERS.has(ch), "chapter %d exists" % ch)
	var covered := {}
	for rid in Rooms.ROOM_ORDER:
		check(Rooms.room_exists(rid), "room %s exists" % rid)
		var r := Rooms.get_room(rid)
		covered[int(r.chapter)] = true
		for key in ["bg", "floor", "floor2", "wall", "accent", "detail"]:
			check(r.palette.has(key), "room %s palette has %s" % [rid, key])
		var fr: Rect2 = r.floor_rect
		check(fr.position.x >= 0 and fr.position.y >= 0 and fr.end.x <= 640.1 and fr.end.y <= 480.1, "room %s floor inside 640x480" % rid)
		var sp: Vector2 = r.spawn
		check(fr.has_point(sp), "room %s spawn inside floor" % rid)
		check(r.walls.size() > 0, "room %s has walls" % rid)
		for ex in r.exits:
			check(Rooms.room_exists(str(ex.to)), "room %s exit to %s exists" % [rid, ex.to])
			check((ex.spawn as Vector2).x > 0 and (ex.spawn as Vector2).y > 0, "room %s exit spawn valid" % rid)
		for n in r.npcs:
			if n.has("battle"):
				check(Enemies.ENEMIES.has(str(n.battle)), "room %s npc %s battle %s exists" % [rid, n.id, n.battle])
				check(str(Enemies.get_enemy(str(n.battle)).helped_id) == str(n.id), "room %s npc id matches enemy helped_id" % rid)
			if n.has("dialog") or n.has("helped_dialog"):
				check(r.npcs.size() > 0, "room %s has npc data" % rid)
		for e in r.echoes:
			check(e.lines.size() >= 1, "echo %s has lines" % e.id)
		for sv in r.saves:
			check(fr.has_point(sv.pos), "save %s inside room" % sv.id)
	for ch in [1, 2, 3, 4, 5]:
		check(covered.has(ch), "chapter %d has a room" % ch)
	for eid in Enemies.enemy_ids():
		var e := Enemies.get_enemy(eid)
		for atk in e.attacks:
			check(str(atk) in ["wobble", "tears", "slash_memory"], "enemy %s attack %s valid" % [eid, atk])
		check(int(e.hp) > 0 and int(e.atk) > 0, "enemy %s stats valid" % eid)
		check(str(e.helped_id) != "", "enemy %s has helped_id" % eid)
	check(Rooms.ROOM_ORDER.size() == 5, "5 rooms in ROOM_ORDER")


func _test_assets() -> void:
	var sounds := ["blip", "select", "confirm", "cancel", "hit", "hurt", "slash", "heal", "save", "spare", "overwrite",
		"glitch", "gameover", "refuse", "encounter", "dust", "choir", "frisk_item", "crack",
		"title", "ruins", "snowdin", "waterfall", "hotland", "boss_mirror", "boss_interface", "boss_save", "ending"]
	for s in sounds:
		check(ResourceLoader.exists("res://assets/audio/%s.wav" % s), "audio %s.wav exists" % s)
	for part in ["head_smile_red", "head_neutral_red", "head_happy", "head_calm", "head_blood_red", "head_blood_closed",
		"head_blood_smirk", "head_smirk", "head_shock", "head_serious_red", "torso_wound", "torso_plain", "torso_knife",
		"legs_a", "legs_b", "full_body"]:
		check(ResourceLoader.exists("res://assets/battle/boss/frisk_parts/%s.png" % part), "frisk part %s.png exists" % part)
	for f in ["spr_fightbt_0.png", "spr_fightbt_1.png", "spr_actbt_center_0.png", "spr_actbt_center_1.png",
		"spr_itembt_0.png", "spr_itembt_1.png", "spr_sparebt_0.png", "spr_sparebt_1.png", "spr_savebt_0.png",
		"spr_savebt_1.png", "heart_red_0.png", "heart_yellow_0.png", "heartbreak_0.png", "battlebg_0.png",
		"battlebg_1.png", "garbagebg_0.png", "undertale_title.png", "gameoverbg.png"]:
		check(ResourceLoader.exists("res://assets/battle/ui/" + f), "ui asset %s exists" % f)
	for p in ["sans_neutral", "sans_blink", "sans_empty", "papyrus_neutral", "toriel_neutral"]:
		check(ResourceLoader.exists("res://assets/portraits/%s.png" % p), "portrait %s exists" % p)
	check(ResourceLoader.exists("res://assets/fonts/VCR_OSD_MONO.ttf"), "pixel font exists")


func _test_title_and_main() -> void:
	GameState.new_run()
	var m: Node = preload("res://scenes/Main.tscn").instantiate()
	add_child(m)
	await _wait(0.4)
	check(m.glitch_layer != null, "Main creates the global glitch layer")
	check(m.current != null and m.current.has_method("_choose") == false, "Main shows title first")
	check(Audio.music_name == "title", "title music plays")
	m.queue_free()
	await _wait(0.15)
	# Title scene direct.
	var t: Node = preload("res://scenes/Title.tscn").instantiate()
	add_child(t)
	await _wait(0.2)
	check(t.menu_items.size() >= 2, "title has menu items")
	var got := []
	t.start_new.connect(func(): got.append("new"))
	await _tap("interact")
	await _wait(0.1)
	check(got == ["new"], "title BEGIN emits start_new")
	t.queue_free()
	await _wait(0.1)


func _test_overworld() -> void:
	GameState.new_run()
	GameState.set_flag("intro_ruins", true)
	var ow: Node = preload("res://scenes/Overworld.tscn").instantiate()
	ow.initial_room = "ruins_entry"
	ow.initial_spawn = Vector2(320, 120)
	add_child(ow)
	await _wait(0.5)
	check(ow.room_id == "ruins_entry", "overworld loads ruins_entry")
	check(ow.interactables.size() >= 4, "ruins has interactables (npc/save/echo/item/frisk)")
	check(ow.hud != null and ow.renderer != null and ow.player != null, "overworld builds HUD, renderer, player")
	check(absf(Glitch.get_intensity() - 0.0) > 0.0, "glitch intensity non-zero at low stability")

	# Echo (timeline tear) -> marks echo, raises stability, ghost shown during dialog.
	var st0 := SaveConflict.determination_stability
	ow.player.position = Vector2(552, 250)
	await _wait(0.1)
	ow.debug_interact("echo_ruins")
	await _wait(0.4)
	check(ow.current_echo_id == "echo_ruins", "echo activates ghost")
	check(SaveConflict.frisk_pressure >= 40.0, "echo raises Frisk pressure")
	await _tap_until(func(): return not Dialog.active, 12.0)
	await _wait(0.3)
	check(GameState.has_echo("echo_ruins"), "echo marked as found")
	check(SaveConflict.determination_stability > st0, "echo raises stability")
	check(ow.current_echo_id == "", "echo deactivates")

	# Save point -> panel opens, save writes the file.
	ow.player.position = Vector2(470, 150)
	await _wait(0.1)
	ow.debug_interact("save_ruins")
	await _wait(0.25)
	check(ow.save_panel.is_open, "save panel opens at SAVE point")
	ow.save_panel.select_option()
	await _wait(0.2)
	check(SaveConflict._read_json(SaveConflict.PLAYER_SAVE_PATH).has("pos"), "save point writes player_save")
	ow.save_panel.close()
	await _wait(0.3)
	check(not ow.save_panel.is_open, "save panel closes")

	# Battle NPC -> dialogue then battle_requested.
	var req := []
	ow.battle_requested.connect(func(e, n): req.append([e, n]))
	ow.player.position = Vector2(330, 320)
	await _wait(0.1)
	ow.debug_interact("froggit_ruins")
	await _wait(0.3)
	await _tap_until(func(): return req.size() > 0, 10.0)
	check(req.size() == 1 and req[0][0] == "froggit_survivor" and req[0][1] == "froggit_ruins", "NPC interaction requests the battle")
	await _wait(0.2)

	# Exit zone travel.
	ow.debug_skip_busy()
	ow.player.position = Vector2(320, 462)
	await _wait(1.4)
	check(ow.room_id == "snowdin", "exit zone leads to snowdin")

	# Fleeing NPC in Snowdin.
	ow.player.position = Vector2(400, 340)
	await _wait(0.3)
	await _tap_until(func(): return GameState.get_flag("mk_fled", false), 6.0)
	check(GameState.get_flag("mk_fled", false), "Monster Kid flees in Snowdin")

	# Corridor Frisk pressure.
	ow.enter_room("corridor", Vector2(480, 300))
	await _wait(0.6)
	await _tap_until(func(): return not Dialog.active and not ow.busy, 8.0)
	ow.player.position = Vector2(480, 300)
	await _wait(0.5)
	check(SaveConflict.frisk_pressure > 30.0, "approaching Frisk raises corruption pressure")
	var boss_req := []
	ow.boss_requested.connect(func(): boss_req.append(true))
	ow.player.position = Vector2(500, 292)
	await _wait(0.15)
	ow.debug_interact("frisk")
	await _wait(0.3)
	await _tap_until(func(): return boss_req.size() > 0, 12.0)
	check(boss_req.size() == 1, "interacting with Frisk requests the boss")
	check(str(GameState.checkpoint.get("mode", "")) == "boss", "boss checkpoint set")
	ow.queue_free()
	await _wait(0.2)
	SaveConflict.set_frisk_pressure(0.0)


func _test_battle() -> void:
	GameState.new_run()
	var b: Node = preload("res://scenes/Battle.tscn").instantiate()
	b.enemy_id = "froggit_survivor"
	b.npc_id = "froggit_ruins"
	var results := []
	b.finished.connect(func(r): results.append(r))
	add_child(b)
	b.debug_no_attacks = true
	await _wait_until(func(): return b.state == 1, 5.0)
	check(b.state == 1, "battle reaches MENU")
	check(b.enemy_max_hp == 40, "enemy hp loaded from data")
	# FIGHT mini-game.
	var hp0: int = b.enemy_hp
	await _tap("interact")  # select FIGHT
	await _wait(0.5)
	await _tap("interact")  # strike near centre
	await _wait(0.9)
	check(b.enemy_hp < hp0, "FIGHT deals damage (%d -> %d)" % [hp0, b.enemy_hp])
	await _wait_until(func(): return b.state == 1, 12.0)
	check(b.state == 1, "battle returns to MENU after the enemy turn")
	# ACT > OVERWRITE.
	await _tap("move_right")
	await _tap("interact")
	await _wait(0.25)
	await _tap("move_down")
	await _tap("move_down")
	await _tap("interact")
	await _wait(0.4)
	check(b.enemy_calmed, "ACT > OVERWRITE calms the monster")
	check(SaveConflict.suppression > 0.0, "OVERWRITE suppresses corruption")
	await _tap_until(func(): return b.state == 1, 8.0)
	# MERCY > SPARE.
	await _tap("move_right")
	await _tap("move_right")
	await _tap("move_right")
	await _tap("interact")
	await _wait(0.25)
	await _tap("interact")  # Spare
	await _wait(0.4)
	await _tap_until(func(): return results.size() > 0, 8.0)
	check(results.size() == 1 and str(results[0].get("outcome", "")) == "spare", "MERCY > SPARE ends the battle with spare")
	b.queue_free()
	await _wait(0.2)
	check(SaveConflict.determination_stability > 42.0, "stability rose during the battle test (OVERWRITE +8)")
	# Kill path check (pure data/logic): hp 0 after damage.
	var b2: Node = preload("res://scenes/Battle.tscn").instantiate()
	b2.enemy_id = "loox_survivor"
	add_child(b2)
	b2.debug_no_attacks = true
	await _wait(0.3)
	b2._damage_enemy(999)
	check(b2.enemy_hp == 0, "enemy HP clamps at 0 on big damage")
	b2.queue_free()
	await _wait(0.2)


func _test_boss_helpers() -> void:
	GameState.new_run()
	var boss: Node = preload("res://scenes/BossFrisk.tscn").instantiate()
	boss.start_phase = 1
	boss.debug_no_attacks = true
	add_child(boss)
	await _tap_until(func(): return boss.state == 1, 20.0)
	check(boss.state == 1, "boss phase 1 reaches MENU after intro")
	check(boss.boss_max_hp == 240 and boss.boss_hp == 240, "boss starts with 240 HP")
	# Frisk opens his own ITEM menu when hurt.
	boss.boss_hp = 200
	check(boss._should_frisk_heal(), "Frisk wants to heal below 205 HP")
	var hp_before: int = boss.boss_hp
	await boss._do_frisk_item()
	check(boss.pie_used and boss.boss_hp == hp_before + 34, "Frisk eats Butterscotch Pie (+34 HP)")
	# ACT > OVERWRITE weakens the save (meter + damage).
	boss.overwrite_meter = 0
	var hp2: int = boss.boss_hp
	await boss._resolve_action({"type": "act", "id": "OVERWRITE"})
	check(boss.overwrite_meter == 1 and boss.boss_hp == hp2 - 10, "ACT > OVERWRITE damages Frisk and fills the meter")
	# MERCY > Overwrite Save requires 3 OVERWRITE uses.
	await boss._resolve_action({"type": "mercy", "id": "Overwrite Save"})
	check(boss.boss_hp == hp2 - 10, "Overwrite Save is locked under 3 OVERWRITE")
	boss.overwrite_meter = 3
	var hp3: int = boss.boss_hp
	await boss._resolve_action({"type": "mercy", "id": "Overwrite Save"})
	check(boss.boss_hp == hp3 - 24 and boss.overwrite_meter == 0, "MERCY > Overwrite Save deals 24 damage at 3/3")
	# Checkpoint phase helper.
	boss._set_checkpoint_phase(2)
	check(int(GameState.checkpoint.get("boss_phase", 0)) == 2 and str(GameState.checkpoint.get("mode", "")) == "boss", "boss phase checkpoint written")
	# LOAD grab: mashing wins.
	boss._load_grab()
	for i in 8:
		await _tap("interact")
	await _wait(0.2)
	check(boss.load_success, "LOAD grab: mashing Z tears the cursor away")
	# LOAD grab: no input fails.
	boss._load_grab()
	await _wait(2.9)
	check(not boss.load_success, "LOAD grab: waiting fails and LOAD completes")
	boss.queue_free()
	await _wait(0.3)


func _test_boss_phase3() -> void:
	GameState.new_run()
	var boss: Node = preload("res://scenes/BossFrisk.tscn").instantiate()
	boss.start_phase = 3
	boss.debug_no_attacks = true
	var results := []
	boss.finished.connect(func(r): results.append(r))
	add_child(boss)
	await _tap_until(func(): return boss.state == 13, 10.0)
	check(boss.state == 13, "boss phase 3 (SAVE War) starts")
	GameState.full_heal()
	# Move the soul up to the SAVE button (320, 404 -> 320, 143).
	_send_action("move_up", true)
	await _wait(1.62)
	_send_action("move_up", false)
	await _wait(0.15)
	var save_rect := Rect2(265, 122, 110, 42)
	check(save_rect.grow(10.0).has_point(boss.soul_pos), "soul reaches the giant SAVE button (pos %s)" % str(boss.soul_pos))
	var r0: float = boss.rewrite
	await _tap("interact")
	await _wait(0.3)
	check(boss.rewrite > r0, "writing on SAVE raises the rewrite gauge")
	# Fill the DETERMINATION meter and burst with X.
	boss.determination = 99.0
	var r1: float = boss.rewrite
	await _wait(0.3)
	await _tap("cancel")
	await _wait(0.2)
	check(boss.determination < 50.0 and boss.rewrite > r1 + 10.0, "X triggers OVERWRITE burst when DETERMINATION is full")
	# Keep writing until victory.
	var t := 0.0
	while boss.rewrite < 100.0 and GameState.hp > 0 and t < 40.0 and results.is_empty():
		await _tap("interact")
		await _wait(0.12)
		t += 0.25
	await _tap_until(func(): return results.size() > 0, 20.0)
	check(results.size() == 1 and str(results[0].get("outcome", "")) == "overwritten", "phase 3 ends with Frisk overwritten (not killed)")
	check(GameState.hp > 0, "player is alive at victory")
	boss.queue_free()
	await _wait(0.3)


func _test_ending() -> void:
	GameState.new_run()
	SaveConflict.stability_add(20.0)
	var e: Node = preload("res://scenes/Ending.tscn").instantiate()
	var done := []
	e.finished.connect(func(): done.append(true))
	add_child(e)
	await _wait(0.3)
	check(e.stage == "choice", "ending starts at the choice")
	e.selected = 0
	e._choose(0)
	await _tap_until(func(): return e.stage == "summary", 20.0)
	check(e.stage == "summary", "epilogue reaches the summary")
	check(SaveConflict.frisk_erased and GameState.ending == "erase", "ERASE choice erases Frisk's save")
	await _tap("interact")
	await _wait(0.2)
	check(done.size() == 1, "ending emits finished")
	e.queue_free()
	await _wait(0.2)
	# Risky reset branch on a fresh save.
	SaveConflict.reset_for_new_game()
	GameState.new_run()
	var e2: Node = preload("res://scenes/Ending.tscn").instantiate()
	add_child(e2)
	await _wait(0.3)
	e2._choose(1)
	await _tap_until(func(): return e2.stage == "summary", 20.0)
	check(e2.stage == "summary" and GameState.ending == "reset" and not SaveConflict.frisk_erased, "RESET choice keeps Frisk's corrupted save")
	e2.queue_free()
	await _wait(0.2)
	SaveConflict.reset_for_new_game()
	GameState.new_run()
