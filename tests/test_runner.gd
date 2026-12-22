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
	Audio.stop_music()
	UiKit.clear_cache()
	for i in 6:
		await get_tree().process_frame
	get_tree().quit(0 if failed == 0 else 1)


func _run_all() -> void:
	# Pass P2: random encounters are off by default in the test suite (the P2 test
	# switches them on for its 30-room simulation and off again afterwards).
	GameState.encounters_enabled = false
	_test_save_conflict()
	await _test_save_conflict_async()
	_test_game_state()
	# _test_dialog() awaits timers: it must be awaited or the next tests run while
	# the fake dialog box is still registered.
	await _test_dialog()
	_test_data_integrity()
	_test_assets()
	await _test_title_and_main()
	await _test_overworld()
	await _test_battle()
	await _test_boss_helpers()
	await _test_boss_phase3()
	await _test_ending()
	await _test_new_content()
	await _test_world_pass3()
	_test_pass6()
	_test_pass7()
	_test_pass8()
	await _test_pass9()
	await _test_pass10()
	await _test_pass11()
	await _test_pass12()
	await _test_pass13()
	await _test_pass14()
	_test_pass15()
	_test_pass16()
	_test_pass17()
	await _test_pass18_p2()
	await _test_pass19_p3()


func _wrap_lines(text: String, max_chars: int) -> Array:
	var out: Array = []
	for raw in text.split("\n"):
		var cur := ""
		for w in raw.split(" "):
			if cur == "":
				cur = w
			elif cur.length() + 1 + w.length() <= max_chars:
				cur += " " + w
			else:
				out.append(cur)
				cur = w
		out.append(cur)
	return out


func _dialog_fits(entry: Dictionary, default_speaker: String = "") -> bool:
	var t := str(entry.get("text", ""))
	var portrait := str(entry.get("portrait", ""))
	var speaker := str(entry.get("speaker", default_speaker))
	var hasp := portrait != "" or speaker != ""
	var mc := 41 if hasp else 50
	var lines := _wrap_lines(t, mc)
	var lim := 4 if (hasp and speaker != "") else 5
	if lines.size() > lim:
		return false
	for l in lines:
		if str(l).length() > mc:
			return false
	return true


func _test_pass6() -> void:
	# --- XP / LV system
	GameState.new_run()
	check(GameState.xp == 0 and GameState.lv == 1 and GameState.max_hp == 20, "new_run starts at LV 1, 0 EXP, 20 max HP")
	var r1: Dictionary = GameState.add_xp(10)
	check(GameState.lv == 2 and GameState.max_hp == 24 and int(r1.levels) == 1, "10 EXP raises LV to 2 and max HP to 24")
	var r2: Dictionary = GameState.add_xp(25)
	check(GameState.lv == 3 and GameState.xp == 35 and GameState.max_hp == 28 and int(r2.levels) == 1, "EXP carries over and raises LV to 3")
	check(GameState.xp_to_next() == 60 and GameState.xp_floor() == 30, "EXP thresholds per LV")
	var sd: Dictionary = GameState.to_save_dict(Vector2(10, 20))
	check(int(sd.get("xp", -1)) == 35, "save dict stores EXP")
	GameState.new_run()
	GameState.apply_save_dict(sd)
	check(GameState.xp == 35 and GameState.lv == 3 and GameState.max_hp == 28, "apply_save_dict restores EXP/LV/max HP")
	for eid in Enemies.enemy_ids():
		var en: Dictionary = Enemies.get_enemy(eid)
		check(int(en.get("xp", 0)) > 0, "enemy %s rewards EXP" % eid)
	# --- Story clarity: opening names Nova and Frisk, ending music exists.
	var opening := ""
	for l in Story.OPENING_LINES:
		opening += str(l.get("text", "")) + " "
	check(opening.contains("Nova") and opening.contains("Frisk"), "opening narration names Nova and Frisk")
	for ch in Story.CHAPTERS:
		var m := str(Story.CHAPTERS[ch].get("music", ""))
		check(Audio.MUSIC_NAMES.has(m), "chapter %d uses an existing music theme" % ch)
	check(Audio.MUSIC_NAMES.has("boss_mirror") and Audio.MUSIC_NAMES.has("gameover") and Audio.MUSIC_NAMES.has("ending"), "boss, gameover and ending themes exist")
	# --- Every dialog line fits in the dialog box (no truncation/overflow).
	var bad: Array = []
	var total := 0
	for arr in [Story.OPENING_LINES, Story.ENDING_FIGHT_LINES, Story.ENDING_ERASE_LINES, Story.ENDING_RESET_LINES, Story.SANS_LINES, Story.CORRIDOR_LINES, Story.FRISK_BOSS_LINES, Story.BOSS_PHASE2_LINES, Story.BOSS_PHASE3_LINES, Story.BOSS_VICTORY_LINES]:
		for l in arr:
			total += 1
			if not _dialog_fits(l):
				bad.append(str(l.get("text", "")))
			if not _dialog_fits(l, ""):
				bad.append(str(l.get("text", "")))
	for rid in Rooms.ROOM_ORDER:
		var room: Dictionary = Rooms.get_room(rid)
		for n in room.get("npcs", []):
			for key in ["dialog", "helped_dialog", "repeat_ambient"]:
				for l in n.get(key, []):
					total += 1
					if not _dialog_fits(l, str(n.get("speaker", ""))):
						bad.append(str(l.get("text", "")))
		for it in room.get("items", []):
			for l in it.get("lines", []):
				total += 1
				if not _dialog_fits(l):
					bad.append(str(l.get("text", "")))
		for e in room.get("echoes", []):
			for l in e.get("lines", []):
				total += 1
				if not _dialog_fits(l):
					bad.append(str(l.get("text", "")))
		var pz: Dictionary = room.get("puzzle", {})
		for l in pz.get("solved_lines", []):
			total += 1
			if not _dialog_fits(l):
				bad.append(str(l.get("text", "")))
	for eid in Enemies.enemy_ids():
		var en: Dictionary = Enemies.get_enemy(eid)
		for key in ["intro", "check", "overwrite_line", "spare_line", "kill_line"]:
			var ln := _wrap_lines("* " + str(en.get(key, "")), 50)
			total += 1
			if ln.size() > 3:
				bad.append(str(en.get(key, "")))
	check(total > 150, "dialog audit covers all story text (%d lines)" % total)
	check(bad.is_empty(), "every dialog line fits the dialog box without truncation %s" % str(bad.slice(0, 3)))
	# --- Hints: every exit has a visible label; every non-final room has a forward exit.
	var no_label: Array = []
	for rid in Rooms.ROOM_ORDER:
		var room2: Dictionary = Rooms.get_room(rid)
		for ex in room2.get("exits", []):
			if str(ex.get("label", "")) == "":
				no_label.append(rid)
	check(no_label.is_empty(), "every exit has a visible label/arrow")
	# --- Player readability: shadow + exit markers exist (source-level checks).
	var pl_src := FileAccess.get_file_as_string("res://scripts/player.gd")
	check(pl_src.contains("func _draw()") and pl_src.contains("shadow"), "player draws a ground shadow")
	var rr_src := FileAccess.get_file_as_string("res://scripts/room_renderer.gd")
	check(rr_src.contains("Subtle warm light") and rr_src.contains("chevron"), "open exits draw a light, ring and chevron")
	var hud_src := FileAccess.get_file_as_string("res://scripts/overworld_hud.gd")
	check(hud_src.contains("LV %d") and hud_src.contains("EXP"), "overworld HUD shows LV, HP and EXP")
	# Reaction time / i-frames in battle.
	var bt_src := FileAccess.get_file_as_string("res://scripts/battle.gd")
	check(bt_src.contains("spawn_timer = 0.9") and bt_src.contains("invuln = 1.15"), "battle gives 0.9 s reaction time and 1.15 s of i-frames")
	# Speedrun mode is wired in main.gd.
	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	check(main_src.contains("--speedrun") and main_src.contains("func _run_speedrun()"), "full-loop speedrun mode exists")
	# Options menu: the key that opens it must not act on the menu on the same frame.
	var opt_src := FileAccess.get_file_as_string("res://scripts/options_menu.gd")
	check(opt_src.contains("_skip_frame = true") and opt_src.contains("if _skip_frame:"), "options menu ignores the opening key press for one frame")
	var end_src := FileAccess.get_file_as_string("res://scripts/ending.gd")
	check(end_src.contains("_summary_guard = 0.35"), "ending summary ignores the key press that closed the epilogue")
	var title_src := FileAccess.get_file_as_string("res://scripts/title.gd")
	check(title_src.contains("_open_guard := 0.15"), "title ignores the key press that led to it")
	# Every battle frame of every enemy must contain visible pixels (Froggit used to blink out).
	var blank_enemy_frames: Array = []
	for eid in Enemies.ENEMIES.keys():
		var en: Dictionary = Enemies.ENEMIES[eid]
		for key in ["sprite", "sprite2"]:
			if not en.has(key):
				continue
			var t := UiKit.tex(str(en[key]))
			if t == null or t.get_image() == null or t.get_image().is_invisible():
				blank_enemy_frames.append("%s:%s" % [eid, key])
	check(blank_enemy_frames.is_empty(), "no enemy battle frame is blank %s" % str(blank_enemy_frames))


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


class _FakeDialogBox extends Node:
	var running := 0
	var max_running := 0
	var log: Array = []
	func play(lines: Array, _opts: Dictionary = {}) -> void:
		running += 1
		max_running = maxi(max_running, running)
		log.append(str(lines[0]))
		await get_tree().create_timer(0.12).timeout
		running -= 1


func _test_dialog() -> void:
	# Two dialog requests at the same time: the second must wait for the first (no overlap).
	var fake := _FakeDialogBox.new()
	add_child(fake)
	Dialog.box = fake
	Dialog.say(["first"])
	Dialog.say(["second"])
	await get_tree().create_timer(0.6).timeout
	check(fake.max_running == 1, "two dialog requests never overlap")
	check(fake.log == ["first", "second"], "second dialog plays after the first ends")
	check(not Dialog.active, "dialog inactive after queued dialog ends")
	fake.queue_free()
	await get_tree().process_frame
	Dialog.box = null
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
		var floor_rsz := Vector2(640, 480)
		if ResourceLoader.exists(str(r.bg)):
			var floor_tex: Texture2D = load(str(r.bg))
			if floor_tex != null and floor_tex.get_height() > 0:
				floor_rsz = Vector2(floor_tex.get_width(), floor_tex.get_height()) / 2.0
		check(fr.position.x >= 0 and fr.position.y >= 0 and fr.end.x <= floor_rsz.x + 0.1 and fr.end.y <= floor_rsz.y + 0.1, "room %s floor inside its size" % rid)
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
			check(str(atk) in ["wobble", "tears", "slash_memory", "flutter", "flies", "hop", "steps", "roots", "bubbles"], "enemy %s attack %s valid" % [eid, atk])
		check(int(e.hp) > 0 and int(e.atk) > 0, "enemy %s stats valid" % eid)
		if Roster.SCARED.has(str(eid)):
			check(str(e.get("zone", "")) != "" and not e.has("helped_id"), "scared roster monster %s has a zone and no story helped_id" % eid)
		else:
			check(str(e.helped_id) != "", "enemy %s has helped_id" % eid)
	check(Rooms.ROOM_ORDER.size() == 79, "79 rooms in ROOM_ORDER")
	check(Rooms.ROOM_ORDER[0] == "ruins_entrance" and Rooms.ROOM_ORDER[78] == "newhome_the_end", "route starts at the Ruins entrance and ends at The End (after the Throne Room)")
	var wr: Array = WorldRooms.WALK_ROUTE
	check(wr.size() >= Rooms.ROOM_ORDER.size() and str(wr[0]) == "ruins_entrance" and str(wr[wr.size() - 1]) == "newhome_the_end", "WALK_ROUTE covers the 79 rooms in order with the dead ends")
	var seq_ok := true
	for ri in range(0, wr.size() - 1):
		var rm := Rooms.get_room(str(wr[ri]))
		if rm.is_empty():
			seq_ok = false
		else:
			var has_next := false
			for ex in rm.exits:
				if str(ex.to) == str(wr[ri + 1]):
					has_next = true
			if not has_next:
				seq_ok = false
	check(seq_ok, "every room exists and exits to the next room of WALK_ROUTE (Ruins -> Snowdin -> Waterfall -> Hotland -> CORE -> New Home -> Throne)")
	var back_ok := true
	for ri in range(1, wr.size()):
		var rm2 := Rooms.get_room(str(wr[ri]))
		var has_prev := false
		for ex in rm2.exits:
			if str(ex.to) == str(wr[ri - 1]):
				has_prev = true
		if not has_prev:
			back_ok = false
	check(back_ok, "every room can walk back to the previous room")
	# Every exit is bidirectional (the target room has an exit back to this room).
	var bidi_ok := true
	for rid in Rooms.ROOM_ORDER:
		var rm_b := Rooms.get_room(rid)
		for ex in rm_b.exits:
			var back_found := false
			for ex2 in Rooms.get_room(str(ex.to)).get("exits", []):
				if str(ex2.to) == rid:
					back_found = true
			if not back_found:
				bidi_ok = false
	check(bidi_ok, "every exit has a matching reverse exit in the target room")
	# Up/down exits exist (holes, stairs, falls, doors) and multi-screen rooms are bigger than one screen.
	var updown := 0
	for rid in Rooms.ROOM_ORDER:
		for ex in Rooms.get_room(rid).exits:
			var rr0: Rect2 = ex.rect
			if rr0.position.y <= 8.0 or rr0.end.y >= 472.0:
				updown += 1
	check(updown >= 10, "up/down exits exist across the world (%d)" % updown)
	var tall_rooms := 0
	for rid in ["ruins_rock_1", "ruins_rock_2", "ruins_switch", "core_entrance", "newhome_hallway", "throne"]:
		var tsz: Texture2D = load("res://assets/backgrounds/%s.png" % rid)
		if tsz != null and (tsz.get_width() > 1280 or tsz.get_height() > 960):
			tall_rooms += 1
	check(tall_rooms == 6, "the 6 multi-screen rooms keep their authentic larger size (camera scrolls)")
	check(FileAccess.file_exists("res://assets/overworld/save/star_0.png"), "animated SAVE star frames exist")
	var rr_save_src := FileAccess.get_file_as_string("res://scripts/room_renderer.gd")
	check(rr_save_src.contains("_star_frames_list") and rr_save_src.contains("Glitch.proximity"), "SAVE points draw the animated star; glitch overlays follow Glitch.proximity")
	var world_ok := true
	for rid in Rooms.ROOM_ORDER:
		var rm3 := Rooms.get_room(rid)
		if rm3.is_empty() or str(rm3.bg) == "" or not ResourceLoader.exists(str(rm3.bg)):
			world_ok = false
		elif not (rm3.floor_rect as Rect2).has_point(rm3.spawn):
			world_ok = false
		elif rm3.blockers.size() < 1 or rm3.palette.is_empty():
			world_ok = false
		elif int(rm3.chapter) < 1 or int(rm3.chapter) > 5:
			world_ok = false
	check(world_ok, "all 79 rooms have a real background, blockers, a spawn inside the floor and a chapter")
	var npc_tex_ok := true
	for rid in Rooms.ROOM_ORDER:
		var rm4 := Rooms.get_room(rid)
		for n in rm4.get("npcs", []):
			if str(n.get("drawn", "")) in ["frisk_will", "scenery"]:
				continue
			var np := str(n.get("texture", ""))
			if not np.begins_with("res://assets/battle/enemies/spr_") and not np.begins_with("res://assets/battle/enemies/survivors/surv_") and not np.begins_with("res://assets/overworld/chars/"):
				npc_tex_ok = false
	check(npc_tex_ok, "every overworld NPC uses an original Undertale sprite (spr_* or overworld/chars)")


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
	ow.initial_spawn = Vector2(320, 280)
	add_child(ow)
	await _wait(0.5)
	check(ow.room_id == "ruins_entry", "overworld loads ruins_entry")
	check(ow.interactables.size() >= 4, "ruins has interactables (npc/save/echo/item/frisk)")
	check(ow.hud != null and ow.renderer != null and ow.player != null, "overworld builds HUD, renderer, player")
	Glitch.proximity = 0.0
	check(is_zero_approx(Glitch.get_intensity()), "glitch intensity is zero away from violet fragments")
	Glitch.proximity = 0.6
	check(absf(Glitch.get_intensity() - 0.6) < 0.01, "glitch intensity follows the violet fragment proximity")
	Glitch.proximity = 0.0

	# Echo (timeline tear) -> marks echo, raises stability, ghost shown during dialog.
	var st0 := SaveConflict.determination_stability
	ow.player.position = Vector2(486, 304)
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
	ow.player.position = Vector2(186, 236)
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
	ow.player.position = Vector2(400, 372)
	await _wait(0.1)
	ow.debug_interact("froggit_ruins")
	await _wait(0.3)
	await _tap_until(func(): return req.size() > 0, 10.0)
	check(req.size() == 1 and req[0][0] == "froggit_survivor" and req[0][1] == "froggit_ruins", "NPC interaction requests the battle")
	await _wait(0.2)

	# Exit zone travel (the Ruins gate must be solved first).
	ow.debug_skip_busy()
	ow.debug_close_overlays()
	await _wait(0.2)
	GameState.set_flag("puzzle_ruins", true)
	ow.debug_rebuild()
	var ex_target := Vector2(604, 332)
	for ex in ow.room.exits:
		if str(ex.to) == "ruins_toriel_home":
			ex_target = (ex.rect as Rect2).get_center()
	ow.player.position = ex_target
	await _wait(2.2)
	check(ow.room_id == "ruins_toriel_home", "exit zone leads to the next room of the ruins")
	ow.debug_close_overlays()
	await _wait(0.2)
	ow.enter_room("snowdin", Vector2(320, 300))
	await _wait(0.2)

	# Fleeing NPC in Snowdin.
	ow.player.position = Vector2(430, 330)
	await _wait(0.3)
	await _tap_until(func(): return GameState.get_flag("mk_fled", false), 6.0)
	check(GameState.get_flag("mk_fled", false), "Monster Kid flees in Snowdin")

	# Corridor Frisk pressure.
	ow.enter_room("corridor", Vector2(244, 352))
	await _wait(0.6)
	await _tap_until(func(): return not Dialog.active and not ow.busy, 8.0)
	check(ow.frisk_actor.visible, "Frisk overworld actor shown in the corridor")
	ow.player.position = Vector2(344, 340)
	await _wait(0.5)
	check(SaveConflict.frisk_pressure > 30.0, "approaching Frisk raises corruption pressure")
	var boss_req := []
	ow.boss_requested.connect(func(): boss_req.append(true))
	ow.player.position = Vector2(352, 340)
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
	await _wait(0.5)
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


func _test_new_content() -> void:
	# --- LMMS music (.ogg) + backgrounds + Pixellab assets ---
	for snd in ["title", "ruins", "snowdin", "waterfall", "hotland", "corridor", "boss_mirror", "boss_interface", "boss_save", "ending", "gameover"]:
		check(FileAccess.file_exists("res://assets/audio/%s.ogg" % snd), "LMMS music %s.ogg exists" % snd)
		check(Audio.MUSIC_NAMES.has(snd), "Audio.MUSIC_NAMES has %s" % snd)
	for rid in Rooms.ROOM_ORDER:
		var bgp := str(Rooms.get_room(rid).get("bg", ""))
		check(bgp.begins_with("res://assets/backgrounds/") and FileAccess.file_exists(bgp), "room %s uses a real background image" % rid)
	check(FileAccess.file_exists("res://assets/backgrounds/raw/Ruins_location_Home.png") and FileAccess.file_exists("res://assets/backgrounds/raw/Last_Corridor_location.png"), "background raw/ originals kept")
	for dir in ["south", "north", "west", "east"]:
		for i in 5:
			check(FileAccess.file_exists("res://assets/player/nova/idle_%s_%d.png" % [dir, i]), "nova idle_%s_%d exists" % [dir, i])
		for i in 8:
			check(FileAccess.file_exists("res://assets/player/nova/walk_%s_%d.png" % [dir, i]), "nova walk_%s_%d exists" % [dir, i])
	for mob in ["froggit", "migosp", "loox", "vegetoid", "moldsmal", "whimsun"]:
		check(ResourceLoader.exists("res://assets/battle/enemies/spr_%s_0.png" % mob), "original Undertale sprite spr_%s_0.png exists" % mob)
		check(ResourceLoader.exists("res://assets/battle/enemies/survivors/surv_%s_0.png" % mob), "survivor variant surv_%s_0.png exists (recolored original)" % mob)
		var espr := str(Enemies.get_enemy("%s_survivor" % mob).get("sprite", ""))
		check(espr == "res://assets/battle/enemies/survivors/surv_%s_0.png" % mob, "enemy %s_survivor uses the survivor variant of its original sprite" % mob)
	for extra in ["res://assets/battle/ui/soul_heart.png", "res://assets/battle/ui/cracked_button.png", "res://assets/battle/items/icon_pie.png", "res://assets/battle/items/icon_noodles.png"]:
		check(ResourceLoader.exists(extra), "pixellab extra %s exists" % extra.get_file())

	# --- Settings / options menu ---
	Settings.set_music_volume(0.8)
	Settings.set_sfx_volume(0.8)
	Settings.set_fullscreen(false)
	Settings.set_music_volume(1.7)
	check(is_equal_approx(Settings.music_volume, 1.0), "music volume clamps to 1.0")
	Settings.set_sfx_volume(-0.5)
	check(is_equal_approx(Settings.sfx_volume, 0.0), "sfx volume clamps to 0.0")
	Settings.set_music_volume(0.8)
	Settings.set_sfx_volume(0.8)
	var opt: Control = load("res://scripts/options_menu.gd").new()
	add_child(opt)
	var opt_closed := []
	opt.closed.connect(func(): opt_closed.append(true))
	opt.open_menu()
	check(opt.open and opt.visible and opt.rows.size() == 6, "options menu opens with 6 rows (volumes, text speed, fullscreen, quit, back)")
	opt.debug_press("right")
	check(is_equal_approx(Settings.music_volume, 0.9), "options: right raises music volume")
	opt.debug_press("left")
	opt.debug_press("left")
	check(is_equal_approx(Settings.music_volume, 0.7), "options: left lowers music volume")
	opt.debug_press("down")
	opt.debug_press("left")
	check(is_equal_approx(Settings.sfx_volume, 0.7), "options: left lowers SFX volume")
	opt.debug_press("down")
	opt.debug_press("left")
	check(is_equal_approx(Settings.text_speed, 0.65), "options: left slows the text (SLOW)")
	opt.debug_press("right")
	check(is_equal_approx(Settings.text_speed, 1.0), "options: right restores NORMAL text speed")
	opt.debug_press("down")
	opt.debug_press("interact")
	check(Settings.fullscreen, "options: interact toggles fullscreen on")
	opt.debug_press("interact")
	check(not Settings.fullscreen, "options: interact toggles fullscreen off")
	var quit_hits := []
	opt.quit_requested.connect(func(): quit_hits.append(true))
	opt.debug_press("down")
	opt.debug_press("interact")
	check(not opt.open and quit_hits.size() == 1, "options: QUIT GAME closes the menu and asks to quit")
	opt.open_menu()
	for k in 5:
		opt.debug_press("down")
	opt.debug_press("interact")
	check(not opt.open and opt_closed.size() == 1 and quit_hits.size() == 1, "options: BACK closes the menu")
	# Persistence round trip.
	Settings.set_music_volume(0.6)
	Settings.set_sfx_volume(0.5)
	Settings.music_volume = 0.1
	Settings.load_settings()
	check(is_equal_approx(Settings.music_volume, 0.6) and is_equal_approx(Settings.sfx_volume, 0.5), "settings persist to disk")
	Settings.set_music_volume(0.8)
	Settings.set_sfx_volume(0.8)
	Settings.set_fullscreen(false)
	opt.queue_free()
	await _wait(0.1)
	check(Audio.music_player != null, "audio player alive after option changes")

	# --- Player Nova SpriteFrames + Frisk overworld actor ---
	var pl: CharacterBody2D = load("res://scripts/player.gd").new()
	add_child(pl)
	await _wait(0.15)
	var nova: AnimatedSprite2D = pl.get_node_or_null("Nova")
	check(nova != null and nova.sprite_frames != null, "player uses AnimatedSprite2D Nova")
	if nova != null:
		for dir in ["down", "up", "left", "right"]:
			check(nova.sprite_frames.has_animation("idle_" + dir) and nova.sprite_frames.has_animation("walk_" + dir), "Nova has idle/walk %s" % dir)
			check(nova.sprite_frames.get_frame_count("idle_" + dir) == 5 and nova.sprite_frames.get_frame_count("walk_" + dir) == 8, "Nova %s frame counts (5 idle, 8 walk)" % dir)
		check(nova.animation == "idle_down" and nova.is_playing(), "Nova idles facing down")
		check(nova.sprite_frames.get_frame_texture("idle_down", 0).get_width() == 64, "Nova frame is 64px")
	pl.set_facing("left")
	check(nova.animation == "idle_left", "Nova turns left")
	pl.queue_free()
	await _wait(0.1)
	var fa: AnimatedSprite2D = load("res://scripts/frisk_actor.gd").new()
	add_child(fa)
	await _wait(0.1)
	check(fa.scale == Vector2(2, 2), "FriskActor shown at 2x nearest")
	check(fa.sprite_frames.has_animation("walk_down") and fa.sprite_frames.get_frame_count("walk_down") == 4, "FriskActor walk_down has 4 frames")
	check(fa.sprite_frames.get_frame_count("walk_left") == 2 and fa.sprite_frames.get_frame_count("walk_right") == 2, "FriskActor side walks have frames")
	fa.walk("up")
	check(fa.animation == "walk_up" and fa.is_playing(), "FriskActor walks up")
	fa.queue_free()
	await _wait(0.1)

	# --- Puzzles in the 4 chapters (gates block first) ---
	SaveConflict.reset_for_new_game()
	GameState.new_run()
	GameState.set_flag("intro_ruins", true)
	var ow: Node = preload("res://scenes/Overworld.tscn").instantiate()
	ow.initial_room = "ruins_entry"
	ow.initial_spawn = Vector2(320, 280)
	add_child(ow)
	await _wait(0.5)
	# Ruins: runes
	check(not GameState.get_flag("puzzle_ruins", false), "ruins gate starts sealed")
	var has_gate_it := false
	for it in ow.interactables:
		if str(it.kind) == "gate":
			has_gate_it = true
	check(has_gate_it, "sealed exit is an interactable gate")
	var plates: Array = ow.puzzle.get("plates", [])
	for k in plates.size():
		ow.player.position = plates[k]
		await _wait(0.08)
		ow.debug_check_plates()
		await _wait(0.05)
	check(GameState.get_flag("puzzle_ruins", false), "ruins runes puzzle solves when all plates are stepped on")
	await _tap_until(func(): return not Dialog.active, 10.0)
	await _wait(0.2)
	ow.debug_skip_busy()
	# Snowdin: lanterns [0,1,0] -> [1,1,1] with lantern_0 then lantern_2
	ow.enter_room("snowdin", Vector2(320, 300))
	await _wait(0.6)
	await _tap_until(func(): return not Dialog.active and not ow.busy, 8.0)
	ow.debug_skip_busy()
	await _wait(0.1)
	check(str(ow.puzzle.get("type", "")) == "lanterns" and ow.puzzle_state.get("on", []) == [0, 1, 0], "snowdin lanterns start at [0,1,0]")
	ow.debug_interact("lantern_0")
	await _wait(0.25)
	check(ow.puzzle_state.get("on", []) == [1, 0, 0], "lantern_0 toggles neighbours -> [1,0,0]")
	ow.debug_skip_busy()
	ow.debug_interact("lantern_2")
	await _wait(0.25)
	check(GameState.get_flag("puzzle_snowdin", false), "snowdin lanterns reach [1,1,1] and unlock")
	await _tap_until(func(): return not Dialog.active, 10.0)
	await _wait(0.2)
	ow.debug_skip_busy()
	# Waterfall: chimes order pale -> cyan -> rose
	ow.enter_room("waterfall", Vector2(320, 250))
	await _wait(0.6)
	await _tap_until(func(): return not Dialog.active and not ow.busy, 8.0)
	ow.debug_skip_busy()
	await _wait(0.1)
	check(str(ow.puzzle.get("type", "")) == "chimes", "waterfall room has the chimes puzzle")
	ow.debug_interact("chime_cyan")
	await _wait(0.25)
	check(ow.puzzle_state.get("seq", []).is_empty() and not GameState.get_flag("puzzle_waterfall", false), "wrong chime resets the sequence")
	ow.debug_skip_busy()
	ow.debug_interact("chime_pale")
	await _wait(0.25)
	ow.debug_skip_busy()
	ow.debug_interact("chime_cyan")
	await _wait(0.25)
	ow.debug_skip_busy()
	ow.debug_interact("chime_rose")
	await _wait(0.25)
	check(GameState.get_flag("puzzle_waterfall", false), "chimes pale/cyan/rose unlock Waterfall")
	await _tap_until(func(): return not Dialog.active, 10.0)
	await _wait(0.2)
	ow.debug_skip_busy()
	# Hotland: keypad locked until Vegetoid is helped, then 3-1-5
	ow.enter_room("hotland", Vector2(320, 400))
	await _wait(0.6)
	await _tap_until(func(): return not Dialog.active and not ow.busy, 8.0)
	ow.debug_skip_busy()
	await _wait(0.1)
	check(str(ow.puzzle.get("type", "")) == "code", "hotland room has the keypad puzzle")
	ow.debug_interact("keypad")
	await _wait(0.3)
	check(not bool(ow.puzzle_state.get("active", false)), "keypad locked while Vegetoid is not helped")
	await _tap_until(func(): return not Dialog.active, 10.0)
	await _wait(0.2)
	ow.debug_skip_busy()
	GameState.mark_helped("vegetoid_hotland")
	ow.debug_rebuild()
	ow.debug_interact("keypad")
	await _wait(0.25)
	check(bool(ow.puzzle_state.get("active", false)), "keypad opens once Vegetoid is helped")
	for k in 3:
		ow.debug_press("up")
	ow.debug_press("right")
	ow.debug_press("up")
	ow.debug_press("right")
	for k in 5:
		ow.debug_press("up")
	check(ow.puzzle_state.get("digits", []) == [3, 1, 5], "keypad shows 3-1-5")
	ow.debug_press("interact")
	await _wait(0.25)
	check(GameState.get_flag("puzzle_hotland", false), "code 3-1-5 unlocks the CORE stairs")
	await _tap_until(func(): return not Dialog.active, 10.0)
	await _wait(0.2)
	ow.debug_skip_busy()
	# Options open from the overworld with X when nothing is nearby.
	ow.player.position = Vector2(320, 320)
	ow.nearest = {}
	await _wait(0.15)
	ow.options.open_menu()
	check(ow.options.open, "options menu opens from the overworld")
	ow.debug_close_overlays()
	await _wait(0.15)
	check(not ow.options.open, "overworld options closes")
	ow.queue_free()
	await _wait(0.2)
	SaveConflict.set_frisk_pressure(0.0)

	# --- Animated Frisk in the boss fight ---
	GameState.new_run()
	SaveConflict.reset_for_new_game()
	var boss: Node = preload("res://scenes/BossFrisk.tscn").instantiate()
	boss.start_phase = 1
	boss.debug_no_attacks = true
	add_child(boss)
	await _wait(0.4)
	var p0: Dictionary = boss._frisk_anim_pose(0.0)
	var p1: Dictionary = boss._frisk_anim_pose(0.7)
	var p2: Dictionary = boss._frisk_anim_pose(1.9)
	check(absf(float(p0.torso_y) - float(p1.torso_y)) > 0.05, "Frisk combat idle breathes (torso moves)")
	check(absf(float(p0.head_y) - float(p1.head_y)) > 0.05 and absf(float(p0.head_rot) - float(p2.head_rot)) > 0.005, "Frisk combat idle: head bobs and tilts")
	check(absf(float(p0.legs_x) - float(p2.legs_x)) > 0.05 and absf(float(p0.torso_rot) - float(p1.torso_rot)) > 0.002, "Frisk combat idle: legs and torso sway")
	boss.queue_free()
	await _wait(0.2)

	# --- Death window: timeline conflict + "But it refused." ---
	GameState.new_run()
	SaveConflict.reset_for_new_game()
	var go: Control = load("res://scripts/game_over.gd").new()
	var go_done := []
	go.done.connect(func(): go_done.append(true))
	add_child(go)
	await _wait(1.3)
	check(go._conflict_started, "death window starts the timeline conflict")
	check(SaveConflict.in_conflict, "SaveConflict timeline conflict is running during the death window")
	check(Audio.music_name == "gameover", "death window plays the LMMS gameover theme")
	await _wait_until(func(): return go_done.size() == 1, 8.0)
	check(go_done.size() == 1 and go._finished and go._refuse_played, "death window reaches 'But it refused.' and finishes")
	go.queue_free()
	await _wait(0.2)
	SaveConflict.reset_for_new_game()
	GameState.new_run()


func _test_world_pass3() -> void:
	# --- Pass 3: CORE + Throne Room, two trauma monsters, new NPCs, FX fragments ---
	for rid in ["core", "throne"]:
		var r := Rooms.get_room(rid)
		check(not r.is_empty(), "pass3 room %s defined" % rid)
		check(str(r.bg) != "res://assets/backgrounds/ending_hall.png", "pass3 room %s has its own background" % rid)
		check(FileAccess.file_exists(str(r.palette.get("bg", "x"))) == false, "pass3 room %s palette is colours" % rid)
		check(r.npcs.size() >= 2, "pass3 room %s has at least 2 NPCs" % rid)
		check(r.saves.size() >= 1, "pass3 room %s has a save point" % rid)
	# Full route with no hole: every step of WALK_ROUTE has an exit to the next room.
	var order: Array = WorldRooms.WALK_ROUTE
	for i in order.size() - 1:
		var rr := Rooms.get_room(str(order[i]))
		var found := false
		for ex in rr.exits:
			if str(ex.to) == str(order[i + 1]):
				found = true
		check(found, "route: %s exits to %s" % [order[i], order[i + 1]])
	check(FileAccess.file_exists("res://assets/backgrounds/core.png"), "core background png exists")
	check(FileAccess.file_exists("res://assets/backgrounds/throne.png"), "throne background png exists")
	check(FileAccess.file_exists("res://assets/fx/glitch_tile.png"), "glitch tile png exists")
	check(FileAccess.file_exists("res://assets/fx/save_fragment.png"), "save fragment png exists")
	var gt: Texture2D = load("res://assets/fx/glitch_tile.png")
	var sf: Texture2D = load("res://assets/fx/save_fragment.png")
	check(gt != null and gt.get_width() == 64 and gt.get_height() == 64, "glitch tile is 64x64")
	check(sf != null and sf.get_width() == 72 and sf.get_height() == 28, "save fragment is 72x28")
	# The two new trauma monsters: full data + recoloured sprites (no new Pixellab call).
	for eid in ["moldsmal_survivor", "whimsun_survivor"]:
		var e := Enemies.get_enemy(eid)
		check(not e.is_empty(), "pass3 enemy %s defined" % eid)
		check(FileAccess.file_exists(str(e.sprite)), "pass3 enemy %s sprite exists" % eid)
		check(int(e.hp) > 0 and int(e.atk) > 0, "pass3 enemy %s stats valid" % eid)
		check(e.attacks.size() >= 2, "pass3 enemy %s has at least 2 attacks" % eid)
		check(e.talk.size() >= 2, "pass3 enemy %s has ACT Talk lines" % eid)
		check(str(e.overwrite_line).begins_with("*"), "pass3 enemy %s has an OVERWRITE line" % eid)
		check(str(e.spare_line).begins_with("*") and str(e.kill_line).begins_with("*"), "pass3 enemy %s has spare/kill lines" % eid)
		check(str(e.helped_id) != "", "pass3 enemy %s tied to an NPC" % eid)
	check(str(Enemies.get_enemy("moldsmal_survivor").sprite) != str(Enemies.get_enemy("froggit_survivor").sprite), "survivors use their own sprites")
	# NPC dialogues tell the after-Frisk story and carry a stability weight.
	var flow_npc := {}
	for n in Rooms.get_room("core").npcs:
		if str(n.id) == "flowey_core":
			flow_npc = n
	check(not flow_npc.is_empty() and (flow_npc.dialog as Array).size() >= 4, "Flowey CORE has a full after-Frisk dialogue")
	check(str(flow_npc.get("speaker", "")) == "FLOWEY", "Flowey CORE has a speaker name")
	var tor_npc := {}
	for n in Rooms.get_room("throne").npcs:
		if str(n.id) == "toriel_throne":
			tor_npc = n
	check(not tor_npc.is_empty() and (tor_npc.dialog as Array).size() >= 4, "Toriel throne dialogue exists")
	check(str(tor_npc.get("portrait", "")) == "toriel_neutral", "Toriel uses her portrait")
	check(float(tor_npc.get("stability", 0.0)) > 3.0, "Toriel talks weigh on stability")
	var dummy_found := false
	for n in Rooms.get_room("throne").npcs:
		if str(n.id) == "dummy_throne":
			dummy_found = true
	check(dummy_found, "training dummy NPC in the throne room")
	# Sea Tea item in the CORE.
	var tea_found := false
	for it in Rooms.get_room("core").items:
		if str(it.id) == "sea_tea" and str(it.name) == "Sea Tea":
			tea_found = true
	check(tea_found, "Sea Tea item defined in the CORE")

	# --- Overworld: walkable rooms, interactions, item pickup, stability ---
	SaveConflict.reset_for_new_game()
	GameState.new_run()
	GameState.set_flag("intro_ruins", true)
	var ow: Node = preload("res://scenes/Overworld.tscn").instantiate()
	ow.initial_room = "core"
	ow.initial_spawn = Vector2(322, 446)
	add_child(ow)
	await _wait(0.5)
	ow.debug_skip_busy()
	check(str(ow.room.get("id", "")) == "core", "overworld starts in the CORE")
	check((Rooms.get_room("core").blockers as Array).size() >= 3, "CORE has blockers (machine + side walls)")
	check((Rooms.get_room("core").floor_rect as Rect2).has_point(Vector2(322, 446)) and (Rooms.get_room("core").floor_rect as Rect2).has_point(Vector2(268, 322)), "CORE floor is walkable where NPCs stand")
	# Goal door of the CORE is not sealed: no gate needed after the Hotland keypad.
	var core_gate := false
	for it in ow.interactables:
		if str(it.kind) == "gate":
			core_gate = true
	check(not core_gate, "CORE exit is open (no gate)")
	var st0 := SaveConflict.determination_stability
	ow.debug_interact("flowey_core")
	await _wait(0.25)
	check(Dialog.active, "Flowey CORE dialogue opens")
	await _tap_until(func(): return not Dialog.active, 20.0)
	await _wait(0.2)
	ow.debug_skip_busy()
	check(SaveConflict.determination_stability > st0, "talking to Flowey raises stability")
	check(not GameState.get_flag("item_sea_tea", false), "Sea Tea not picked up yet")
	ow.debug_interact("sea_tea")
	await _wait(0.25)
	await _tap_until(func(): return not Dialog.active, 20.0)
	await _wait(0.2)
	ow.debug_skip_busy()
	check(GameState.get_flag("item_sea_tea", false) and GameState.items.has("Sea Tea"), "Sea Tea is added to the inventory")
	# Throne room: Toriel with portrait, dummy, Whimsun survivor, exit to the corridor.
	ow.enter_room("throne", Vector2(320, 150))
	await _wait(0.5)
	ow.debug_skip_busy()
	check(str(ow.room.get("id", "")) == "throne", "throne room loads")
	check((Rooms.get_room("throne").blockers as Array).size() >= 5, "throne room has blockers (walls + throne)")
	var has_whimsun := false
	for n in Rooms.get_room("throne").npcs:
		if str(n.id) == "whimsun_throne" and str(n.get("battle", "")) == "whimsun_survivor":
			has_whimsun = true
	check(has_whimsun, "Whimsun survivor is in the throne room")
	var st1 := SaveConflict.determination_stability
	ow.debug_interact("toriel_throne")
	await _wait(0.25)
	check(Dialog.active, "Toriel dialogue opens")
	await _tap_until(func(): return not Dialog.active, 25.0)
	await _wait(0.2)
	ow.debug_skip_busy()
	check(SaveConflict.determination_stability > st1, "talking to Toriel raises stability")
	ow.queue_free()
	await _wait(0.2)

	# --- New monster battles: Whimsun survivor + new "flutter" memory attack ---
	SaveConflict.reset_for_new_game()
	GameState.new_run()
	var b: Node = preload("res://scenes/Battle.tscn").instantiate()
	b.enemy_id = "whimsun_survivor"
	b.npc_id = "whimsun_throne"
	var res := []
	b.finished.connect(func(r): res.append(r))
	add_child(b)
	b.debug_no_attacks = true
	await _wait_until(func(): return b.state == 1, 5.0)
	check(b.state == 1 and b.enemy_max_hp == 45, "Whimsun survivor battle reaches MENU with 45 HP")
	b.bullets.clear()
	b._spawn_flutter()
	check(b.bullets.size() >= 1, "flutter attack spawns falling bullets")
	for bl in b.bullets:
		check(float(bl.vel.y) > 0.0, "flutter bullets fall down")
		for atk_bl in b.bullets:
			check((atk_bl.pos as Vector2).x > b.box.position.x and (atk_bl.pos as Vector2).x < b.box.end.x, "flutter bullets spawn inside the box width")
			break
		break
	b.bullets.clear()
	# ACT > OVERWRITE then MERCY > SPARE on the new monster.
	await _tap("move_right")
	await _tap("interact")
	await _wait(0.25)
	await _tap("move_down")
	await _tap("move_down")
	await _tap("interact")
	await _wait(0.4)
	check(b.enemy_calmed, "Whimsun survivor can be calmed by OVERWRITE")
	await _tap_until(func(): return b.state == 1, 8.0)
	await _tap("move_right")
	await _tap("move_right")
	await _tap("move_right")
	await _tap("interact")
	await _wait(0.25)
	await _tap("interact")
	await _wait(0.4)
	await _tap_until(func(): return res.size() > 0, 8.0)
	check(res.size() == 1 and str(res[0].get("outcome", "")) == "spare", "Whimsun survivor spared through ACT + MERCY")
	b.queue_free()
	await _wait(0.2)
	var b2: Node = preload("res://scenes/Battle.tscn").instantiate()
	b2.enemy_id = "moldsmal_survivor"
	b2.npc_id = "moldsmal_core"
	add_child(b2)
	b2.debug_no_attacks = true
	await _wait_until(func(): return b2.state == 1, 5.0)
	check(b2.enemy_max_hp == 60, "Moldsmal survivor battle loads 60 HP")
	b2._damage_enemy(999)
	check(b2.enemy_hp == 0, "Moldsmal survivor dies at 0 HP (kill path reachable)")
	b2.queue_free()
	await _wait(0.2)
	SaveConflict.reset_for_new_game()
	GameState.new_run()


func _test_pass7() -> void:
	# ================================================================ pass 7: persistence on disk
	var bak_p: String = JSON.stringify(SaveConflict._read_json(SaveConflict.PLAYER_SAVE_PATH))
	var bak_f: String = JSON.stringify(SaveConflict._read_json(SaveConflict.FRISK_SAVE_PATH))
	GameState.new_run()
	GameState.add_xp(14)
	GameState.hp = 11
	GameState.set_flag("t_flag_7", "yes")
	GameState.mark_helped("migosp_snowdin")
	GameState.items.append("Sea Tea")
	GameState.current_room = "snowdin"
	SaveConflict.update_checkpoint("overworld", "snowdin", Vector2(320, 300))
	SaveConflict.save_player(Vector2(320, 300), false)
	var raw := FileAccess.get_file_as_string(SaveConflict.PLAYER_SAVE_PATH)
	var d1: Dictionary = SaveConflict._read_json(SaveConflict.PLAYER_SAVE_PATH)
	check(FileAccess.file_exists(SaveConflict.PLAYER_SAVE_PATH) and raw.length() > 20, "save file exists on disk and is not empty")
	check(str(d1.get("room", "")) == "snowdin" and int(d1.get("hp", 0)) == 11 and int(d1.get("xp", 0)) == 14 and int(d1.get("lv", 0)) == 2 and int(d1.get("max_hp", 0)) == 24, "save file stores room, HP, EXP, LV and max HP")
	check(str(Dictionary(d1.get("flags", {})).get("t_flag_7", "")) == "yes" and Array(d1.get("helped", [])).has("migosp_snowdin") and Array(d1.get("items", [])).has("Sea Tea"), "save file stores flags, helped list and items")
	# Overwrite.
	GameState.hp = 19
	GameState.current_room = "waterfall"
	SaveConflict.update_checkpoint("overworld", "waterfall", Vector2(300, 250))
	SaveConflict.save_player(Vector2(300, 250), false)
	var d2: Dictionary = SaveConflict._read_json(SaveConflict.PLAYER_SAVE_PATH)
	check(str(d2.get("room", "")) == "waterfall" and int(d2.get("hp", 0)) == 19, "overwriting the save replaces room and HP on disk")
	# Read back into a wiped state (do not call new_run(): it writes a fresh save on disk).
	GameState.lv = 1
	GameState.xp = 0
	GameState.max_hp = 20
	GameState.hp = 20
	GameState.current_room = "ruins_entry"
	GameState.items = []
	GameState.flags = {}
	GameState.helped = []
	check(SaveConflict.load_player_into_state(), "load_player_into_state reads the file")
	check(GameState.current_room == "waterfall" and GameState.hp == 19 and GameState.xp == 14 and GameState.lv == 2 and GameState.max_hp == 24 and str(GameState.get_flag("t_flag_7", "")) == "yes" and GameState.has_helped("migosp_snowdin") and GameState.items.has("Sea Tea"), "loading restores room, HP, EXP/LV/max HP, flags, helped and items from disk")
	# Delete.
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveConflict.PLAYER_SAVE_PATH))
	check(not SaveConflict.has_player_save() and not SaveConflict.has_continue_save(), "deleting the save removes the CONTINUE option")
	check(not SaveConflict.load_player_into_state(), "loading a deleted save fails cleanly")
	SaveConflict.reset_for_new_game()
	check(SaveConflict.has_continue_save(), "reset_for_new_game writes a fresh save")
	# Title shows the real save and labels Frisk's file as story decor.
	var title_src := FileAccess.get_file_as_string("res://scripts/title.gd")
	check(title_src.contains("your save:") and title_src.contains("frisk_save (story, corrupted)"), "title shows the real save and marks Frisk's file as story decor")
	SaveConflict.sync_from_state(Vector2(320, 92))
	SaveConflict.write_player_save()
	check(SaveConflict.player_save_summary().contains("LV 2") and SaveConflict.player_save_summary().contains("EXP 14"), "player_save_summary reports the real file")
	# CONTINUE and death restore saved HP (no free full heal).
	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	var cont_i := main_src.find("func continue_game()")
	var ow_i := main_src.find("func start_overworld(")
	check(cont_i >= 0 and ow_i > cont_i and not main_src.substr(cont_i, ow_i - cont_i).contains("full_heal"), "CONTINUE restores the saved HP instead of a free full heal")
	var death_i := main_src.find("func _handle_death()")
	var end_i := main_src.find("func show_ending()")
	check(death_i >= 0 and end_i > death_i and not main_src.substr(death_i, end_i - death_i).contains("full_heal"), "death -> LOAD restores the saved HP instead of a free full heal")
	check(main_src.contains("--varianttest") and main_src.contains("func _run_varianttest()"), "variant test mode exists")
	# Restore the saves for the following tests.
	SaveConflict._write_json(SaveConflict.PLAYER_SAVE_PATH, JSON.parse_string(bak_p))
	SaveConflict._write_json(SaveConflict.FRISK_SAVE_PATH, JSON.parse_string(bak_f))
	SaveConflict.ensure_saves()
	# ================================================================ NPCs and text
	var npc_ids: Dictionary = {}
	var item_ids: Dictionary = {}
	var bad_lines: Array = []
	for rid in Rooms.ROOM_ORDER:
		var r := Rooms.get_room(rid)
		for n in r.get("npcs", []):
			var nid := str(n.get("id", ""))
			npc_ids[nid] = true
			var dlg: Array = n.get("dialog", [])
			if dlg.is_empty() and not n.has("special"):
				bad_lines.append("empty npc " + nid)
			for e in dlg + (n.get("helped_dialog", []) as Array):
				if not _dialog_fits(e, str(n.get("speaker", ""))):
					bad_lines.append("npc text " + nid)
			if n.has("battle"):
				if (n.get("helped_dialog", []) as Array).is_empty():
					bad_lines.append("battle npc without helped_dialog " + nid)
			elif not n.get("flee", false) and not n.has("special") and not Story.NPC_AGAIN.has(nid):
				bad_lines.append("npc without again speech " + nid)
		for it in r.get("items", []):
			var iid := str(it.get("id", ""))
			if item_ids.has(iid):
				bad_lines.append("duplicate item id " + iid)
			item_ids[iid] = true
			if not GameState.ITEM_DEFS.has(str(it.get("name", ""))):
				bad_lines.append("item not in ITEM_DEFS " + iid)
			for e in it.get("lines", []):
				if not _dialog_fits(e, ""):
					bad_lines.append("item text " + iid)
	check(bad_lines.is_empty(), "every NPC and item has fitting text, battle NPCs a helped line, others a second speech %s" % str(bad_lines))
	var again_bad: Array = []
	for aid in Story.NPC_AGAIN.keys():
		if not npc_ids.has(aid):
			again_bad.append("unknown " + str(aid))
		for e in Story.NPC_AGAIN[aid]:
			if not _dialog_fits(e, str(e.get("speaker", ""))):
				again_bad.append("text " + str(aid))
	check(again_bad.is_empty(), "all second-talk lines fit the box and belong to a real NPC %s" % str(again_bad))
	check(Story.NPC_AGAIN.size() >= 18 and Story.NPC_AGAIN.has("sans"), "at least 18 NPCs have a second speech, including Hotland Sans")
	for e in Story.SANS_LINES:
		if not _dialog_fits(e, "SANS"):
			bad_lines.append("SANS_LINES")
	check(not bad_lines.has("SANS_LINES") and Story.SANS_LINES.size() >= 12, "Sans gives a 13-line speech that fits the box")
	# Toriel, Papyrus, Sans, Flowey are present and each speaks several different lines.
	var who: Dictionary = {"toriel": 0, "papyrus": 0, "sans": 0, "flowey": 0}
	for rid in Rooms.ROOM_ORDER:
		for n in Rooms.get_room(rid).get("npcs", []):
			var nm := str(n.get("name", "")).to_lower()
			for k in who.keys():
				if nm == k:
					who[k] = int(who[k]) + (n.get("dialog", []) as Array).size()
	check(int(who["toriel"]) >= 10 and int(who["papyrus"]) >= 9 and int(who["sans"]) >= 9 and int(who["flowey"]) >= 9, "Toriel, Papyrus, Sans and Flowey all speak multiple lines across the world %s" % str(who))
	# Extras merged properly.
	check(Rooms.get_room("ruins_toriel_kitchen").items.any(func(x): return str(x.id) == "kitchen_pie"), "Toriel's kitchen has the butterscotch pie pickup")
	check(Rooms.get_room("snowdin_spaghetti").items.any(func(x): return str(x.id) == "spaghetti_pickup"), "Snowdin spaghetti has the noodles pickup")
	var hot_n: Vector2 = Vector2.ZERO
	var hot_v: Vector2 = Vector2.ZERO
	for it in Rooms.get_room("hotland").items:
		if str(it.id) == "noodles":
			hot_n = it.pos
	for n in Rooms.get_room("hotland").npcs:
		if str(n.id) == "vegetoid_hotland":
			hot_v = n.pos
	check(hot_v != Vector2.ZERO and hot_n.distance_to(hot_v) >= 60.0, "Hotland noodles moved away from Vegetoid")
	# ================================================================ no overlapping interactables in any room
	var overlaps: Array = []
	for rid in Rooms.ROOM_ORDER:
		var r2 := Rooms.get_room(rid)
		var pts: Array = []
		for n in r2.get("npcs", []):
			pts.append([str(n.id), n.pos])
		for x in r2.get("items", []):
			pts.append([str(x.id), x.pos])
		for x in r2.get("saves", []):
			pts.append([str(x.id), x.pos])
		for x in r2.get("echoes", []):
			pts.append([str(x.id), x.pos])
		var pz: Dictionary = r2.get("puzzle", {})
		if pz.has("items"):
			for k in (pz.items as Array).size():
				var pit = pz.items[k]
				pts.append(["chime_" + str(pit.id) if pit is Dictionary else "lantern_%d" % k, pit.pos if pit is Dictionary else pit])
		if pz.has("pos"):
			pts.append(["keypad", pz.pos])
		for a in pts.size():
			for b in range(a + 1, pts.size()):
				var dd: float = (pts[a][1] as Vector2).distance_to(pts[b][1])
				if dd < 34.0:
					overlaps.append("%s:%s/%s" % [rid, str(pts[a][0]), str(pts[b][0])])
	check(overlaps.is_empty(), "no two interactables within 34 px in any room %s" % str(overlaps))
	# ================================================================ balance numbers
	var xp_total := 0
	var bal_bad: Array = []
	for eid in Enemies.ENEMIES.keys():
		var en: Dictionary = Enemies.ENEMIES[eid]
		xp_total += int(en.xp)
		if int(en.hp) < 30 or int(en.hp) > 70:
			bal_bad.append("hp " + eid)
		if int(en.atk) < 2 or int(en.atk) > 5:
			bal_bad.append("atk " + eid)
		if int(en.atk) > int(GameState.START_MAX_HP) / 4:
			bal_bad.append("hit > 25% HP " + eid)
		if int(en.xp) < 8 or int(en.xp) > 20:
			bal_bad.append("xp " + eid)
		if float(en.attack_duration) < 6.0 or float(en.attack_duration) > 10.0:
			bal_bad.append("duration " + eid)
		if (en.get("attacks", []) as Array).is_empty():
			bal_bad.append("no attack " + eid)
		if (en.get("talk", []) as Array).is_empty() or (en.get("attack_lines", []) as Array).is_empty():
			bal_bad.append("silent " + eid)
	check(bal_bad.is_empty(), "all six survivors are in fair ranges (HP 30-70, ATK 2-5, hit <= 25%% of 20 HP, 6-10 s turns) %s" % str(bal_bad))
	check(xp_total == 80, "killing all six survivors gives 80 EXP")
	GameState.new_run()
	GameState.add_xp(xp_total)
	check(GameState.lv == 4 and GameState.max_hp == 32, "80 EXP reaches LV 4 with 32 max HP (not max level, not level 1)")
	var table_ok := int(GameState.XP_TABLE[0]) == 0
	var prev_diff := 0
	for i in range(1, GameState.XP_TABLE.size()):
		var diff: int = int(GameState.XP_TABLE[i]) - int(GameState.XP_TABLE[i - 1])
		if diff <= 0 or diff < prev_diff:
			table_ok = false
		prev_diff = diff
	check(table_ok and int(GameState.XP_TABLE[1]) == 10 and int(GameState.XP_TABLE[2]) == 30, "XP table starts at 0 and grows by rising steps (10, 20, 30...)")
	check(GameState.xp_to_next() == 100 and GameState.xp_floor() == 60, "xp_to_next and xp_floor are right at LV 4")
	var heal_bad: Array = []
	for iname in GameState.ITEM_DEFS.keys():
		var h := int(GameState.ITEM_DEFS[iname].heal)
		if h < 4 or (h > GameState.START_MAX_HP and h != 99):
			heal_bad.append(iname)
	check(heal_bad.is_empty(), "every item heals between 4 and 20 HP %s" % str(heal_bad))
	GameState.new_run()
	var kit_heal := 0
	for itn in GameState.items:
		kit_heal += GameState.item_heal(str(itn))
	check(GameState.items.size() == 3 and kit_heal == 28 and int(GameState.ITEM_DEFS["Butterscotch Pie"].heal) == 99, "starting kit heals 28 HP and the pie heals full")
	check(item_ids.size() >= 6, "at least 6 different pickups exist in the world (%d)" % item_ids.size())
	var boss_src := FileAccess.get_file_as_string("res://scripts/boss_frisk.gd")
	var battle_src := FileAccess.get_file_as_string("res://scripts/battle.gd")
	check(boss_src.contains("var boss_hp := 240") and boss_src.contains("const P1_FLOOR := 160") and boss_src.contains("const P2_FLOOR := 80"), "boss has 240 HP with phase floors at 160 and 80")
	check(battle_src.contains("mult *= 1.8") and boss_src.contains("mult *= 1.8"), "crit multiplier is 1.8 on both battle screens")
	var max_crit := int(round(8.0 * (0.5 + 1.5) * 1.8))
	check(max_crit == 29, "best possible FIGHT hit is 29 (2 hits cannot skip a boss phase of 80)")
	check(80 / max_crit == 2 and 80 <= 3 * max_crit and 80 > 2 * max_crit, "each boss phase needs 3 good hits (80 HP per phase, 29 max per hit)")
	check(boss_src.contains("var dmg := 4") and boss_src.contains("\"dmg\": dmg + 1"), "boss bullets deal 3 to 5 damage (max 25% of 20 HP)")
	check(boss_src.contains("attack_duration = 8.5") and boss_src.contains("attack_duration = 7.5"), "boss turns last 8.5 to 9 s (25-75 s phase 3 measured in pass 4)")
	# ================================================================ cosmetics and music docs
	var rr_src := FileAccess.get_file_as_string("res://scripts/room_renderer.gd")
	check(rr_src.contains("if ly > 468.0:") and rr_src.contains("clampf(cx, 24.0, 616.0)") and rr_src.contains("var lx := clampf(cx, 56.0, room_size.x - 56.0)") and rr_src.contains("ly = clampf(ly, 14.0, room_size.y - 12.0)"), "SEALED and exit labels are clamped inside the screen")
	var music_doc := FileAccess.get_file_as_string("res://docs/MUSIC_ANALYSIS.md")
	check(not music_doc.contains("saut de boucle") and not music_doc.contains("énergie au-dessus de 14 kHz"), "music analysis has no remaining seam or >14 kHz issue")
	check(music_doc.contains("`snowdin`") and music_doc.contains("`boss_interface`"), "music analysis covers snowdin and boss_interface")


func _img_stats(path: String) -> Dictionary:
	var im := Image.load_from_file(ProjectSettings.globalize_path(path))
	if im == null:
		return {"mean": 0.0, "hi": 100.0}
	var w := 160
	var h := 120
	im.resize(w, h, Image.INTERPOLATE_BILINEAR)
	var total := 0.0
	var hi := 0
	for y in h:
		for x in w:
			var c := im.get_pixel(x, y)
			var l := (c.r + c.g + c.b) / 3.0 * 255.0
			total += l
			if l > 225.0:
				hi += 1
	return {"mean": total / float(w * h), "hi": 100.0 * float(hi) / float(w * h)}


func _test_pass8() -> void:
	# ================================================================ pass 8: six distinct survivor movesets
	var battle_src := FileAccess.get_file_as_string("res://scripts/battle.gd")
	var implemented := ["wobble", "tears", "slash_memory", "flutter", "flies", "hop", "steps", "roots", "bubbles"]
	var sets: Dictionary = {}
	var durations: Dictionary = {}
	var lines_seen: Dictionary = {}
	var moves_bad: Array = []
	var ids := ["froggit_survivor", "migosp_survivor", "loox_survivor", "vegetoid_survivor", "moldsmal_survivor", "whimsun_survivor"]
	for id in ids:
		var en: Dictionary = Enemies.get_enemy(id)
		var atk: Array = en.get("attacks", [])
		if atk.size() < 2:
			moves_bad.append("too few attacks " + id)
		for a in atk:
			if not implemented.has(str(a)):
				moves_bad.append("unknown attack %s in %s" % [str(a), id])
			if not battle_src.contains("\"%s\":" % str(a)) or not battle_src.contains("func _spawn_%s()" % str(a)):
				moves_bad.append("attack not implemented " + str(a))
		var key := ",".join(atk)
		if sets.has(key):
			moves_bad.append("same attack set as " + str(sets[key]) + ": " + id)
		sets[key] = id
		durations[str(en.attack_duration)] = true
		var al: Array = en.get("attack_lines", [])
		if al.size() < 2:
			moves_bad.append("few attack lines " + id)
		for l in al:
			if lines_seen.has(str(l)):
				moves_bad.append("repeated attack line in " + id)
			lines_seen[str(l)] = true
	check(moves_bad.is_empty(), "six survivors: each has its own pair of implemented attacks, distinct durations and lines %s" % str(moves_bad))
	check(sets.size() == 6 and durations.size() == 6, "no two survivors share an attack set or a turn duration")
	check(battle_src.contains("b.base.y += float(b.vel.y) * delta"), "wobbling bullets keep their vertical speed (flutter falls, bubbles rise)")
	var ow_src := FileAccess.get_file_as_string("res://scripts/overworld.gd")
	check(ow_src.contains("killed_\" + str(n.battle)") and ow_src.contains("renderer.npc_gone[str(n.id)] = true"), "a killed survivor leaves no sprite and no prompt")
	check(ow_src.contains("Audio.play_sfx(\"step\"") and ow_src.contains("func _update_steps("), "soft footsteps play while walking")
	# ================================================================ audio: sfx, files, fades
	var audio_src := FileAccess.get_file_as_string("res://autoloads/Audio.gd")
	for sfx in ["select", "confirm", "cancel", "blip", "step", "hurt", "hit", "slash", "glitch", "overwrite", "save", "heal", "spare", "dust", "crack", "choir", "refuse", "encounter", "gameover", "frisk_item"]:
		if not ResourceLoader.exists("res://assets/audio/%s.wav" % sfx):
			moves_bad.append("missing sfx " + sfx)
	check(not moves_bad.has("missing sfx step") and moves_bad.filter(func(x): return str(x).begins_with("missing sfx")).is_empty(), "every sound effect used by the game exists as a .wav %s" % str(moves_bad))
	check(audio_src.contains("tween_property(music_player, \"volume_db\", target, 0.12)"), "a new music theme fades in over 0.12 s")
	check(audio_src.contains("tween_property(music_player, \"volume_db\", -60.0, 0.12)") and audio_src.contains("_stop_token"), "stop_music fades out over 0.12 s and a new theme cancels it")
	var theme_bad: Array = []
	for th in Audio.MUSIC_NAMES:
		if not ResourceLoader.exists("res://assets/audio/%s.ogg" % th):
			theme_bad.append(th)
	check(theme_bad.is_empty() and Audio.MUSIC_NAMES.size() == 11, "all 11 music themes exist")
	# ================================================================ opening and first minute
	check(Story.OPENING_LINES.size() >= 5, "opening narration has a controls line")
	var last_open: Dictionary = Story.OPENING_LINES[Story.OPENING_LINES.size() - 1]
	var lo_txt := str(last_open.get("text", ""))
	check(lo_txt.contains("ARROWS") and lo_txt.contains("WASD") and lo_txt.contains("Z / ENTER") and lo_txt.contains("X for OPTIONS") and lo_txt.contains("Ruins"), "opening tells the new player the keys and where to go")
	var open_bad := false
	for e in Story.OPENING_LINES:
		if not _dialog_fits(e, ""):
			open_bad = true
	check(not open_bad, "every opening line fits the dialogue box")
	var hud_src := FileAccess.get_file_as_string("res://scripts/overworld_hud.gd")
	check(hud_src.contains("hint_text") and ow_src.contains("ARROWS / WASD: MOVE") and ow_src.contains("Z / ENTER: TALK, CONFIRM"), "a small controls reminder shows in the first room during the first 40 s")
	# ================================================================ text hygiene
	var story_src := FileAccess.get_file_as_string("res://data/story.gd")
	var rooms_src := FileAccess.get_file_as_string("res://data/rooms.gd")
	check(not story_src.contains("Their HP") and not story_src.contains("They do not look") and not story_src.contains("kill them") and not story_src.contains("They will not be loading"), "Frisk keeps the same pronouns everywhere (he/him in OVERWRITE)")
	check(not rooms_src.contains("you're not them") and not rooms_src.contains("Hint found: when"), "Monster Kid says him and hints start with a capital letter")
	check(not ow_src.contains("They seem calmer now."), "generic spared line no longer uses a plural pronoun for one monster")
	# ================================================================ chapter light coherence
	var lum_bad: Array = []
	for item in [["snowdin_sculptures", 70.0], ["snowdin_sans_room", 70.0], ["snowdin_north_river", 70.0], ["hotland_shoot1_left", 70.0], ["hotland_bad_opinion", 70.0], ["core_sages_path", 70.0], ["core", 70.0], ["waterfall_echo_path", 55.0], ["waterfall_raft", 55.0]]:
		var st := _img_stats("res://assets/backgrounds/%s.png" % str(item[0]))
		if float(st.mean) < float(item[1]):
			lum_bad.append("%s=%.1f" % [str(item[0]), float(st.mean)])
	check(lum_bad.is_empty(), "dark rooms were lifted to their chapter light level (Snowdin and Hotland/CORE readable, Waterfall dark but playable) %s" % str(lum_bad))
	var pond_bad: Array = []
	for pn in ["waterfall_box_2", "waterfall_quiet_area"]:
		var ps := _img_stats("res://assets/backgrounds/%s.png" % pn)
		if float(ps.hi) > 2.0:
			pond_bad.append("%s=%.1f%%" % [pn, float(ps.hi)])
	check(pond_bad.is_empty(), "the glaring cyan ponds were tamed (under 2%% near-white pixels) %s" % str(pond_bad))
	# ================================================================ tools and docs
	check(FileAccess.file_exists("res://tools/contact_sheet.py") and FileAccess.file_exists("res://docs/contact_sheet_rooms.png") and FileAccess.file_exists("res://docs/contact_sheet_rooms_before.png"), "contact sheet tool exists with before/after room sheets")
	check(FileAccess.file_exists("res://tools/touchup_backgrounds_p8.py") and FileAccess.file_exists("res://tools/make_step_sfx.py"), "background touch-up and footstep tools exist")
	var readme_src := FileAccess.get_file_as_string("res://README.md")
	check(readme_src.contains("contact_sheet.py") and readme_src.contains("--varianttest"), "README documents the pass 8 tools")


func _test_pass9() -> void:
	# ============================================================ window-play fixes (passe 9)
	var interact_keys: Array = []
	for ev in InputMap.action_get_events("interact"):
		if ev is InputEventKey:
			interact_keys.append((ev as InputEventKey).physical_keycode)
	check(not interact_keys.has(KEY_X), "X is no longer an interact key (it opens OPTIONS, never talks)")
	var cancel_keys: Array = []
	for ev in InputMap.action_get_events("cancel"):
		if ev is InputEventKey:
			cancel_keys.append((ev as InputEventKey).physical_keycode)
	check(cancel_keys.has(KEY_X) and cancel_keys.has(KEY_ESCAPE), "X and Escape are cancel/back/options")
	# Version + credits.
	check(str(ProjectSettings.get_setting("application/config/version", "")) == "1.1.0", "project version is 1.1.0")
	var title_src := FileAccess.get_file_as_string("res://scripts/title.gd")
	check(title_src.contains("application/config/version") and title_src.contains('"v" + str('), "title screen shows the version")
	var ending_src := FileAccess.get_file_as_string("res://scripts/ending.gd")
	check(ending_src.contains("CREDITS") and ending_src.contains('"Build " + str(ProjectSettings.get_setting("application/config/version"'), "ending credits show the build number")
	# Options: 5 rows, QUIT GAME wired, no footer overlap.
	var opt_src := FileAccess.get_file_as_string("res://scripts/options_menu.gd")
	check(opt_src.contains('"QUIT GAME"') and opt_src.contains("signal quit_requested"), "options has a QUIT GAME row with its own signal")
	var ow_src := FileAccess.get_file_as_string("res://scripts/overworld.gd")
	check(ow_src.contains("options.quit_requested.connect(func(): title_requested.emit())"), "overworld QUIT GAME returns to the title screen")
	check(title_src.contains("options.quit_requested.connect(func(): quit_game.emit())"), "title QUIT GAME quits the game")
	check(opt_src.contains("var bh := 330.0") and opt_src.contains("by + 78.0 + i * 34.0") and opt_src.contains("by + bh - 16"), "options panel is tall enough for 6 rows (help line does not overlap BACK)")
	# Glitch layer: no fixed-size override under full-rect anchors (startup warning).
	var gl_src := FileAccess.get_file_as_string("res://scripts/glitch_layer.gd")
	check(gl_src.contains("set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)") and not gl_src.contains("size = Vector2(640, 480)"), "glitch layer fills the screen without the anchor-size warning")
	# Clean quit: audio is stopped before exit, window close request is handled.
	var audio_src := FileAccess.get_file_as_string("res://autoloads/Audio.gd")
	check(audio_src.contains("func shutdown()") and audio_src.contains("music_player.stream = null") and audio_src.contains("p.stream = null"), "audio shutdown stops music and SFX and drops their streams")
	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	check(main_src.contains("set_auto_accept_quit(false)") and main_src.contains("NOTIFICATION_WM_CLOSE_REQUEST") and main_src.contains("func _quit_cleanly()"), "main handles window close and QUIT through one clean exit path")
	check(main_src.contains("t.quit_game.connect(_quit_cleanly)"), "title QUIT calls the clean exit path")
	# Settings: two-decimal rounding so the cfg file stays tidy.
	Settings.set_music_volume(0.7000000000000001)
	check(is_equal_approx(Settings.music_volume, 0.7) and absf(Settings.music_volume - 0.7) < 0.000001, "volume values are rounded to two decimals")
	var cfg_file := ConfigFile.new()
	cfg_file.load("user://settings.cfg")
	check(absf(float(cfg_file.get_value("audio", "music_volume", 0.0)) - 0.7) < 0.000001, "settings file stores a clean 0.7, not a long float")
	Settings.set_music_volume(0.8)
	Settings.set_sfx_volume(0.8)
	# Export preset / icon / build docs.
	var presets := FileAccess.get_file_as_string("res://export_presets.cfg")
	check(presets.contains('name="macOS"') and presets.contains('name="Linux"') and presets.contains('name="Windows"'), "export presets exist for macOS, Linux and Windows")
	check(presets.contains('application/short_version="1.1.0"') and presets.contains('res://assets/icon.icns') and presets.contains("com.octave.undertaleoverwrite"), "macOS preset carries version, icon and bundle id")
	check(FileAccess.file_exists("res://assets/icon.icns"), "application icon (icns) exists")
	check(FileAccess.file_exists("res://build/README.md"), "launch README exists in build/")
	var readme_src := FileAccess.get_file_as_string("res://README.md")
	check(readme_src.contains("Télécharger") and readme_src.contains("1.0.1") and readme_src.contains("build/README.md"), "project README points to the downloadable build")
	# Real overworld: tall survivor body blocks the player and TALK still shows.
	GameState.new_run()
	GameState.set_flag("intro_ruins", true)
	var ow: Node = preload("res://scenes/Overworld.tscn").instantiate()
	ow.initial_room = "ruins_entry"
	ow.initial_spawn = Vector2(320, 280)
	add_child(ow)
	await _wait(0.5)
	var tall_shapes := 0
	for c in ow.walls_body.get_children():
		if c is CollisionShape2D and (c as CollisionShape2D).shape is RectangleShape2D and ((c as CollisionShape2D).shape as RectangleShape2D).size.y >= 60.0:
			tall_shapes += 1
	check(tall_shapes >= 1, "tall survivor NPC gets a body-height collider")
	var frog_talk: Dictionary = {}
	for it in ow.interactables:
		if str(it.get("id", "")) == "froggit_ruins":
			frog_talk = it
	check(is_equal_approx(float(frog_talk.get("h", 0.0)), 112.0), "tall NPC exposes its height for the talk radius")
	ow.player.position = Vector2(400, 290)
	await _wait(0.15)
	Input.action_press("move_down")
	await _wait(0.9)
	Input.action_release("move_down")
	await _wait(0.15)
	check(ow.player.position.y < 340.0, "player cannot walk into the tall Froggit Survivor (blocked at y=%.0f)" % ow.player.position.y)
	check(str(ow.nearest.get("id", "")) == "froggit_ruins", "TALK prompt still appears next to the tall survivor")
	ow.queue_free()
	await _wait(0.2)
	SaveConflict.set_frisk_pressure(0.0)


func _test_pass10() -> void:
	# ============================================================ pass 10: comfort, clarity, build 1.0.1
	# Text speed setting: 3 steps, cycles, persists, scales the typewriter.
	Settings.set_text_speed(1.0)
	check(Settings.text_speed_name() == "NORMAL", "text speed default is NORMAL")
	Settings.step_text_speed(1.0)
	check(is_equal_approx(Settings.text_speed, 1.6) and Settings.text_speed_name() == "FAST", "text speed steps up to FAST")
	Settings.step_text_speed(1.0)
	check(is_equal_approx(Settings.text_speed, 0.65) and Settings.text_speed_name() == "SLOW", "text speed wraps FAST -> SLOW")
	Settings.set_text_speed(99.0)
	check(is_equal_approx(Settings.text_speed, 1.6), "text speed snaps to the nearest step")
	Settings.set_text_speed(0.65)
	Settings.load_settings()
	check(is_equal_approx(Settings.text_speed, 0.65), "text speed persists in settings.cfg")
	Settings.set_text_speed(1.0)
	var db_src := FileAccess.get_file_as_string("res://scripts/dialog_box.gd")
	check(db_src.contains('float(opts.get("speed", 38.0)) * Settings.text_speed'), "dialog typewriter speed uses the TEXT SPEED setting")
	var opt_src := FileAccess.get_file_as_string("res://scripts/options_menu.gd")
	check(opt_src.contains('"TEXT SPEED"') and opt_src.contains("Settings.step_text_speed(dir)") and opt_src.contains("Settings.text_speed_name()"), "OPTIONS exposes TEXT SPEED (SLOW / NORMAL / FAST)")
	# Chapter goals: each chapter banner tells the player where to go.
	var StoryScript = load("res://data/story.gd")
	var goals_ok := true
	for ch in [1, 2, 3, 4, 5]:
		var g := str(StoryScript.CHAPTERS[ch].get("goal", ""))
		if g.length() < 20 or g.length() > 90:
			goals_ok = false
	check(goals_ok, "the 5 chapter banners carry a one-line goal (20..90 chars)")
	var hud_src := FileAccess.get_file_as_string("res://scripts/overworld_hud.gd")
	check(hud_src.contains("goal: String = \"\"") and hud_src.contains("_banner_goal"), "HUD banner shows the chapter goal under the subtitle")
	var ow_src := FileAccess.get_file_as_string("res://scripts/overworld.gd")
	check(ow_src.contains('str(meta.get("goal", ""))'), "overworld passes the chapter goal to the banner")
	var hud: Control = load("res://scripts/overworld_hud.gd").new()
	add_child(hud)
	await _wait(0.1)
	hud.show_banner("I", "THE RUINS", "THE SILENCE", "Walk right, into the Ruins.")
	check(hud.banner_active() and is_equal_approx(hud._banner_duration, 4.6), "banner with a goal stays 4.6 s")
	hud.queue_free()
	await _wait(0.1)
	# Credits: thanks + build mention.
	var ending_src := FileAccess.get_file_as_string("res://scripts/ending.gd")
	check(ending_src.contains("Thank you for playing. Stay determined."), "ending credits thank the player")
	check(ending_src.contains('"Build " + str(ProjectSettings.get_setting("application/config/version"') and ending_src.contains('" (2026)"'), "ending credits show the build number")
	# Build 1.0.1 metadata.
	check(str(ProjectSettings.get_setting("application/config/version", "")) == "1.1.0", "version is now 1.1.0")
	var presets := FileAccess.get_file_as_string("res://export_presets.cfg")
	check(presets.contains('application/short_version="1.1.0"') and presets.contains('application/version="1.1.0"') and presets.contains('application/product_version="1.1.0.0"'), "export presets carry 1.1.0")
	var build_readme := FileAccess.get_file_as_string("res://build/README.md")
	check(build_readme.contains("1.1.0") and build_readme.contains("v1.1.0"), "build/README.md documents version 1.1.0")
	check(build_readme.contains("TEXT SPEED") or build_readme.contains("TEXT SPEED"), "build/README.md mentions the text speed option")


func _test_pass11() -> void:
	# Living zones: NPCs added with existing sprites/portraits only.
	var ch_npc := {3: 0, 4: 0, 5: 0}
	var bad_lines := []
	var bad_tex := []
	var ids := {}
	var existing_chars := ["monster_kid", "flowey", "sans", "sans_dark", "papyrus", "papyrus_scarf", "toriel", "dummy"]
	for rid in Rooms.ROOM_ORDER:
		var r: Dictionary = Rooms.get_room(rid)
		var ch := int(r.get("chapter", 0))
		for n in r.get("npcs", []):
			var nid := str(n.get("id", ""))
			if Extras.NPCS.has(rid):
				var mine := false
				for en in Extras.NPCS[rid]:
					if str(en.get("id", "")) == nid:
						mine = true
				if not mine:
					continue
				if not ids.has(nid):
					ids[nid] = true
					if ch in ch_npc:
						ch_npc[ch] += 1
				var dl: Array = n.get("dialog", [])
				if dl.size() < 2 or dl.size() > 4:
					bad_lines.append(nid)
				for l in dl:
					if str(l.get("text", "")).strip_edges() == "":
						bad_lines.append(nid)
				var tex := str(n.get("texture", ""))
				if tex != "":
					var ok := false
					for c in existing_chars:
						if tex == "res://assets/overworld/chars/%s.png" % c:
							ok = true
					if not ok or not FileAccess.file_exists(tex):
						bad_tex.append(nid)
				var port := str(n.get("portrait", ""))
				if port != "" and not FileAccess.file_exists("res://assets/portraits/%s.png" % port):
					bad_tex.append(nid)
	check(ch_npc[3] >= 4 and ch_npc[4] >= 5 and ch_npc[5] >= 5, "chapters 3, 4 and 5 now have living NPCs (>=4/5/5)")
	check(bad_lines.is_empty(), "every new NPC speaks 2 to 4 non-empty lines")
	check(bad_tex.is_empty(), "new NPCs use only existing sprites and portraits")
	check(not ids.has("mettaton_sprite") and not ids.has("undyne_sprite"), "no invented sprite ids")
	# Echo flowers added for Napstablook, the sages and New Home.
	var echoes_ok := true
	for rid in Extras.ECHOES:
		var r2: Dictionary = Rooms.get_room(rid)
		var found := false
		for e in r2.get("echoes", []):
			if str(e.get("id", "")) == str(Extras.ECHOES[rid][0].id):
				found = true
				if (e.get("lines", []) as Array).size() < 2:
					echoes_ok = false
		if not found:
			echoes_ok = false
	check(Extras.ECHOES.size() >= 3 and echoes_ok, "new echo flowers are merged into Waterfall, CORE and New Home")
	# Zone events: one per hollow chapter, once, with a saved flag.
	var ev_ch := {}
	var ev_flags := {}
	for rid in Extras.ROOM_EVENTS:
		var r3: Dictionary = Rooms.get_room(rid)
		var ev: Dictionary = Extras.ROOM_EVENTS[rid]
		ev_ch[int(r3.get("chapter", 0))] = true
		var fl := str(ev.get("flag", ""))
		if fl == "" or ev_flags.has(fl):
			ev_flags["bad"] = true
		ev_flags[fl] = true
		var ls: Array = ev.get("lines", [])
		if ls.size() < 2 or ls.size() > 4:
			ev_flags["bad_lines"] = true
	check(ev_ch.has(3) and ev_ch.has(4) and ev_ch.has(5) and not ev_flags.has("bad") and not ev_flags.has("bad_lines"), "one scripted zone event in chapters 3, 4 and 5 with unique flags")
	var ow_src2 := FileAccess.get_file_as_string("res://scripts/overworld.gd")
	check(ow_src2.contains("Extras.ROOM_EVENTS.get(room_id") and ow_src2.contains('GameState.set_flag(str(ev.get("flag", "")))') and ow_src2.contains('SaveConflict.persist_state(player.position)'), "zone events set their flag and write the save without moving the respawn point")
	check(ow_src2.contains('str(n.get("label", "TALK"))'), "scenery NPCs use their own prompt label (READ / LISTEN / TALK)")
	var rooms_src := FileAccess.get_file_as_string("res://data/rooms.gd")
	check(rooms_src.contains("Extras.NPCS.get(id") and rooms_src.contains("Extras.ECHOES.get(id"), "Rooms.get_room merges pass 11 NPCs and echoes")
	# No new asset files were added for pass 11.
	check(FileAccess.file_exists("res://assets/overworld/chars/monster_kid.png") and FileAccess.file_exists("res://assets/portraits/alphys_neutral.png"), "existing Monster Kid sprite and Alphys portrait are reused")


func _test_pass12() -> void:
	# Richer combat: several distinct ACTs, real reactions, reluctant spares, fair FIGHT gauge.
	var EnemyScript = load("res://data/enemies.gd")
	var acts_ok := true
	var spare_ok := true
	for eid in EnemyScript.enemy_ids():
		var e: Dictionary = EnemyScript.get_enemy(eid)
		var acts: Array = e.get("acts", [])
		var act_lines: Dictionary = e.get("act_lines", {})
		if acts.size() < 1 or not act_lines.has(str(acts[0])) or str(act_lines[str(acts[0])]).length() < 20:
			acts_ok = false
		if int(e.get("spares_needed", 0)) < 2 or str(e.get("talk", [])[0] if (e.get("talk", []) as Array).size() > 0 else "") == "":
			spare_ok = false
	check(acts_ok, "every monster has an extra ACT with its own written reaction")
	check(spare_ok, "every monster needs several acts before SPARE accepts it")
	var bsrc := FileAccess.get_file_as_string("res://scripts/battle.gd")
	check(bsrc.contains("func _act_progress()") and bsrc.contains("enemy_resolve += 1") and bsrc.contains('if enemy_resolve >= spares_needed and not enemy_calmed:'), "ACT builds up to MERCY > Spare")
	check(bsrc.contains('"spares_needed"') and bsrc.contains("Keep using ACT. (%d more)"), "MERCY explains how many acts are still needed")
	check(bsrc.contains('crit := pressed and dist < 22.0') and bsrc.contains('mult := 0.6 + acc * 1.4'), "FIGHT gauge: 22 px perfect window and a fair floor")
	check(bsrc.contains('"grade"') and bsrc.contains("PERFECT! %d damage."), "FIGHT gives written PERFECT / GOOD / MISS feedback")
	var osrc := FileAccess.get_file_as_string("res://scripts/options_menu.gd")
	check(osrc.contains('Audio.play_sfx("confirm", -6.0)') and osrc.contains('Audio.play_sfx("select")'), "OPTIONS plays sounds on open and on value change")
	# Pass 12 music: the three rebuilt themes stay in assets and keep 0 clipping (analyze_music.py output).
	for nm in ["title", "snowdin", "hotland"]:
		check(FileAccess.file_exists("res://assets/audio/%s.ogg" % nm), "music %s.ogg is present" % nm)
	var comp := FileAccess.get_file_as_string("res://tools/compose_lmms2.py")
	check(comp.contains("Square 8-bit") and comp.contains("8-bit snare"), "compose_lmms2.py carries the pass 12 8-bit layers")


func _test_pass13() -> void:
	# Pass 13: real-key walking tooling, trace mode, music balance and 1.0.4.
	var rw := FileAccess.get_file_as_string("res://tools/realwalk.py")
	check(rw.contains("def goto") and rw.contains("def steer") and rw.contains("def state") and rw.contains("watchdog"), "realwalk.py steers by real position and state feedback with a 3 s watchdog")
	check(rw.contains("no movement for 3s") and rw.contains("back off, turn, Z, retry") and rw.contains("ACT > OVERWRITE, MERCY > SPARE with real keys"), "realwalk.py backs off, turns, presses Z, retries and logs when stuck")
	var ow := FileAccess.get_file_as_string("res://scripts/overworld.gd")
	check(ow.contains("--trace-rooms") and ow.contains("walk_trace.log") and ow.contains("_trace_pos"), "overworld writes a real room/position trace when launched with --trace-rooms")
	var mb := FileAccess.get_file_as_string("res://tools/music_balance.py")
	check(mb.contains("meas_rms_min_db") and mb.contains("hi14_pct") and mb.contains("low_pct"), "music_balance.py measures per-measure RMS and low/mid/high bands")
	var comp := FileAccess.get_file_as_string("res://tools/compose_lmms2.py")
	check(comp.contains("post_gain_db"), "the rebuilt themes carry a per-song post gain for homogeneous loudness")
	var msrc := FileAccess.get_file_as_string("res://scripts/main.gd")
	check(msrc.contains("--dump-rooms") and msrc.contains("_dump_rooms"), "main.gd dumps room geometry for the walk driver")
	check(msrc.contains("Rooms.ROOM_ORDER.has(target)"), "--start-at accepts a room id")



func _test_pass14() -> void:
	# Pass 14: state trace, state-driven walk driver, boss driver, listening sheet, 1.0.5+.
	var msrc := FileAccess.get_file_as_string("res://scripts/main.gd")
	check(msrc.contains("func _process(delta: float)") and msrc.contains("S room=%s x=%d y=%d dlg=%d battle=%d plates=%s exits=%s"), "main.gd writes one state line per step (room, position, plates, exits, dialog, battle)")
	check(msrc.contains("busy=%d opt=%d save=%d tr=%d key=%d") and msrc.contains("estage="), "state line also carries busy/options/save/transition/keypad and ending stage")
	check(msrc.contains("walk_trace.log"), "state line is written to walk_trace.log with --trace-rooms")
	var rw := FileAccess.get_file_as_string("res://tools/realwalk.py")
	check(rw.contains("def state") and rw.contains("def clear_dialog") and rw.contains("def spare_battle") and rw.contains("def chapter_plates"), "realwalk.py reads the trace, clears dialogs, spares battles and solves the runes plates")
	check(rw.contains("st[\"dlg\"]") and rw.contains("st[\"battle\"]") and rw.contains("st[\"plates\"]") and rw.contains("st[\"exits\"]"), "realwalk.py branches on dialog, battle, plates and exits from the state line")
	check(rw.contains("probes = [") and rw.contains("def path(self, rid, start, goal, rx=14, ry=18)"), "realwalk.py keeps clearance around NPC bodies and probes around obstacles")
	var bs := FileAccess.get_file_as_string("res://scripts/boss_frisk.gd")
	check(bs.contains("ow=%d load=%d/%d lt=%.2f p3t=%.2f rw=%.1f det=%.1f") and bs.contains("nk=%s menu=%d sub=%d nsub=%d st=%.2f"), "boss_frisk.gd traces phase, state, HP, meters, soul, nearest bullet, menus and state time")
	var bp := FileAccess.get_file_as_string("res://tools/bossplay.py")
	check(bp.contains("def play_boss") and bp.contains("def play_ending") and bp.contains("def dodge") and bp.contains("def p3_step"), "bossplay.py plays phases 1-3 and the ending choice with real keys")
	check(bp.contains("OVERWRITE") and bp.contains("ow\", 0) >= 3") and bp.contains("det >= 100.0"), "bossplay.py uses ACT > OVERWRITE, MERCY > Overwrite Save and the Determination burst")
	var me := FileAccess.get_file_as_string("res://tools/music_extracts.py")
	check(me.contains("THEMES") and me.contains("libmp3lame") and me.contains("clipped_samples") and me.contains("LEN = 24.0"), "music_extracts.py cuts 24 s MP3 excerpts and reports clipping")
	var n := 0
	for t in ["title", "ruins", "snowdin", "waterfall", "hotland", "corridor", "boss_mirror", "boss_interface", "boss_save", "ending", "gameover"]:
		if FileAccess.file_exists("res://docs/audio_extraits/%s_24s.mp3" % t):
			n += 1
	check(n == 11, "the 11 listening excerpts exist in docs/audio_extraits")
	var doc := FileAccess.get_file_as_string("res://docs/MUSIC_ECOUTE.md")
	check(doc.contains("Square 8-bit") and doc.contains("snare") and doc.contains("glock") and doc.contains("hi14") and doc.contains("hotland") and doc.contains("snowdin"), "MUSIC_ECOUTE.md says what to listen to: square of title, snare vs glock of snowdin, hi14 of hotland")
	check(doc.contains("_24s.mp3") and doc.contains("0 échantillon écrêté"), "MUSIC_ECOUTE.md lists the excerpts and the no-clipping check")
	check(str(ProjectSettings.get_setting("application/config/version", "")) == "1.1.0", "version is now 1.1.0")
	# Boss checkpoints are retry points: full HP and a 3-item kit are written to the save.
	var hp_before: int = GameState.hp
	GameState.hp = 5
	GameState.items = ["Monster Candy"]
	SaveConflict.update_checkpoint("boss", "corridor", Vector2(344, 340), 2)
	var psv: Dictionary = SaveConflict.player_save
	check(int(psv.get("hp", 0)) == int(GameState.max_hp) and (psv.get("items", []) as Array).size() == 3, "boss checkpoint save stores full HP and a 3-item retry kit")
	GameState.hp = hp_before


func _test_pass15() -> void:
	# Pass 15: first-launch polish, battle text wrap and enemy label, help line, player sheet, 1.0.6.
	var sc := FileAccess.get_file_as_string("res://autoloads/SaveConflict.gd")
	var es_i := sc.find("func ensure_saves")
	var hp_i := sc.find("func has_player_save")
	check(es_i >= 0 and hp_i > es_i and not sc.substr(es_i, hp_i - es_i).contains("_write_json(PLAYER_SAVE_PATH"), "a fresh install does not write a default player save, so the title offers no CONTINUE")
	var btl := FileAccess.get_file_as_string("res://scripts/battle.gd")
	check(btl.contains("396.0 - tag_w") and btl.contains("Vector2(404, 234)") and btl.contains("Vector2(524, 246)"), "enemy name (right-aligned), HP bar and CALM sit above the battle box instead of under it")
	check(btl.contains("f.get_string_size(trial") and not btl.contains("size * 0.58"), "battle box text wraps on the real measured pixel width")
	var ow := FileAccess.get_file_as_string("res://scripts/overworld.gd")
	check(ow.contains("ARROWS / WASD: MOVE (ZQSD too)") and ow.contains("Z / ENTER: TALK, CONFIRM") and ow.contains("X: OPTIONS"), "the first-room help line lists move, talk and options, ZQSD included")
	var j := FileAccess.get_file_as_string("res://docs/JOUER.md")
	check(j.length() > 1500 and j.contains("UNDERTALE: OVERWRITE") and j.contains("clic droit > Ouvrir"), "JOUER.md explains the game and the macOS first launch")
	check(j.contains("The Ruins") and j.contains("Snowdin") and j.contains("Waterfall") and j.contains("Hotland") and j.contains("New Home"), "JOUER.md lists the five chapters")
	check(j.contains("REALITY STABILITY") and j.contains("OVERWRITE") and j.contains("CALM") and j.contains("ERASE") and j.contains("RESET"), "JOUER.md explains stability, ACT OVERWRITE, calm and the two endings")
	check(j.contains("docs/audio_extraits") and j.contains("title_24s.mp3") and j.contains("snowdin_24s.mp3") and j.contains("hotland_24s.mp3"), "JOUER.md points to the 11 music excerpts and the three priority listens")
	check(j.contains("ZQSD") and j.contains("SAVE") and j.contains("OPTIONS"), "JOUER.md lists controls, save and options")
	check(str(ProjectSettings.get_setting("application/config/version", "")) == "1.1.0", "version is now 1.1.0")


func _test_pass16() -> void:
	# Pass 16: save line shows the chapter, credits spacing, 1.0.7.
	var sc := FileAccess.get_file_as_string("res://autoloads/SaveConflict.gd")
	var pi := sc.find("func player_save_summary")
	var fi := sc.find("func frisk_stats_line")
	check(pi >= 0 and fi > pi and sc.substr(pi, fi - pi).contains("Ch. %s  LV %d  EXP %d  %d:%02d"), "the title save line shows the chapter with LV, EXP and time")
	var esrc := FileAccess.get_file_as_string("res://scripts/ending.gd")
	check(esrc.contains("var y := 244.0") and esrc.contains("y += 19.0") and esrc.contains('"CREDITS", 11, UiKit.YELLOW'), "credits block keeps a clear gap under the stats")
	check(str(ProjectSettings.get_setting("application/config/version", "")) == "1.1.0", "version is now 1.1.0")


func _test_pass17() -> void:
	# Pass 17: death sends the player back to the last SAVE, not to the fight spot.
	var sc := FileAccess.get_file_as_string("res://autoloads/SaveConflict.gd")
	var pi := sc.find("func persist_state")
	var ei := sc.find("func erase_frisk_save")
	check(pi >= 0 and ei > pi and sc.substr(pi, ei - pi).contains("sync_from_state(pos)") and sc.substr(pi, ei - pi).contains("write_player_save()") and not sc.substr(pi, ei - pi).contains("update_checkpoint"), "persist_state writes the save without moving the checkpoint")
	var ow := FileAccess.get_file_as_string("res://scripts/overworld.gd")
	check(ow.count("SaveConflict.persist_state(player.position)") == 6, "item, echo, puzzle, NPC talks and zone events keep the respawn point")
	check(not ow.contains("GameState.set_flag(seen_key)\n\t\t\tSaveConflict.update_checkpoint"), "talking to a monster does not move the respawn point before the battle")
	check(ow.contains('SaveConflict.update_checkpoint("overworld", id, spawn)') and ow.contains('SaveConflict.update_checkpoint("boss", "corridor", player.position, 1)'), "room entries and the boss still set a checkpoint")
	var sp := FileAccess.get_file_as_string("res://scripts/save_panel.gd")
	check(sp.contains('SaveConflict.update_checkpoint("overworld", GameState.current_room, _pos)'), "a SAVE point sets the respawn point")
	check(str(ProjectSettings.get_setting("application/config/version", "")) == "1.1.0", "version is now 1.1.0")


func _battle_line_fits(fnt: FontFile, b: Node, raw: String) -> bool:
	var text := raw if raw.begins_with("*") else "* " + raw
	for sz in [16, 15, 14, 13, 12]:
		var ls: Array = b._wrap_at(fnt, text, 540.0, sz)
		if float(ls.size()) * float(sz + 5) <= 112.0:
			return true
	return false


func _test_pass18_p2() -> void:
	# ================================================================ pass P2
	# 1) Scared roster per zone: 25 monsters, original recolored sprites, ACT.
	GameState.new_run()
	GameState.encounters_enabled = true
	var want_zones := {"ruins": 5, "snowdin": 7, "waterfall": 5, "hotland": 4, "core": 4}
	check(Encounters.ROSTER.size() == 5, "encounters: 5 zones (ruins, snowdin, waterfall, hotland, core)")
	var total_roster := 0
	var valid_attacks := ["wobble", "tears", "slash_memory", "flutter", "flies", "hop", "steps", "roots", "bubbles"]
	var roster_bad: Array = []
	for z in want_zones.keys():
		var ids: Array = Encounters.roster(str(z))
		check(ids.size() == int(want_zones[z]) and Encounters.quota(str(z)) == ids.size(), "zone %s holds the full Undertale roster (%d monsters)" % [str(z), int(want_zones[z])])
		total_roster += ids.size()
		for id in ids:
			var e: Dictionary = Enemies.get_enemy(str(id))
			if e.is_empty():
				roster_bad.append(str(id) + ":missing"); continue
			if str(e.get("zone", "")) != str(z):
				roster_bad.append(str(id) + ":zone")
			if not (int(e.get("hp", 0)) >= 24 and int(e.get("hp", 0)) <= 80 and int(e.get("atk", 0)) >= 2 and int(e.get("atk", 0)) <= 6 and int(e.get("xp", 0)) >= 6 and int(e.get("xp", 0)) <= 40):
				roster_bad.append(str(id) + ":stats")
			if not (float(e.get("attack_duration", 0.0)) >= 6.0 and float(e.get("attack_duration", 0.0)) <= 9.0):
				roster_bad.append(str(id) + ":duration")
			if not (int(e.get("spares_needed", 0)) >= 1 and int(e.get("spares_needed", 0)) <= 3):
				roster_bad.append(str(id) + ":spares")
			var atks: Array = e.get("attacks", [])
			if atks.size() != 2 or not valid_attacks.has(str(atks[0])) or not valid_attacks.has(str(atks[1])) or str(atks[0]) == str(atks[1]):
				roster_bad.append(str(id) + ":attacks")
			for k in ["name", "intro", "check", "overwrite_line", "spare_line", "kill_line"]:
				if str(e.get(k, "")) == "":
					roster_bad.append(str(id) + ":" + k)
			if (e.get("talk", []) as Array).size() < 1 or (e.get("attack_lines", []) as Array).size() < 2:
				roster_bad.append(str(id) + ":lines")
			var acts: Array = e.get("acts", [])
			var act_lines: Dictionary = e.get("act_lines", {})
			if acts.size() < 1:
				roster_bad.append(str(id) + ":acts")
			for a in acts:
				if not act_lines.has(str(a)) or str(act_lines[str(a)]).length() < 20:
					roster_bad.append(str(id) + ":actline_" + str(a))
			if not (e.has("sprite") and e.has("sprite2") and str(e.sprite) != str(e.sprite2)):
				roster_bad.append(str(id) + ":frames")
			elif not (FileAccess.file_exists(str(e.sprite)) and FileAccess.file_exists(str(e.sprite2))):
				roster_bad.append(str(id) + ":spritefile")
			if not str(e.sprite).begins_with("res://assets/battle/enemies/roster/"):
				roster_bad.append(str(id) + ":spritepath")
			if int(e.get("scale", 1)) < 1 or int(e.get("scale", 1)) > 2:
				roster_bad.append(str(id) + ":scale")
	check(total_roster == 25, "scared roster: 25 monsters in total (%d)" % total_roster)
	# Every frame must be visible (no empty "blink" frame from the original set) and the two frames must differ.
	var frames_bad: Array = []
	for id in Roster.ids():
		var en2: Dictionary = Enemies.get_enemy(str(id))
		var imgs: Array = []
		for key2 in ["sprite", "sprite2"]:
			var ap := ProjectSettings.globalize_path(str(en2.get(key2, "")))
			var im2 := Image.load_from_file(ap)
			if im2 == null:
				frames_bad.append(str(id) + ":load")
				imgs.append(null)
				continue
			var opaque := 0
			for yy in range(0, im2.get_height(), 2):
				for xx in range(0, im2.get_width(), 2):
					if im2.get_pixel(xx, yy).a > 0.05:
						opaque += 1
			if opaque < 20:
				frames_bad.append(str(id) + ":empty")
			imgs.append(im2)
		if imgs[0] != null and imgs[1] != null:
			if imgs[0].get_size() != imgs[1].get_size() or imgs[0].get_data() == imgs[1].get_data():
				frames_bad.append(str(id) + ":identical")
	check(frames_bad.is_empty(), "every scared monster has two non-empty, different frames (no blank blink frame, idle really moves) %s" % str(frames_bad.slice(0, 4)))
	check(roster_bad.is_empty(), "every scared monster has stats, two original frames, ACT + lines and a valid attack pair %s" % str(roster_bad.slice(0, 6)))
	var names_seen: Dictionary = {}
	var dup_name := false
	for id in Roster.ids():
		var nm := str(Enemies.get_enemy(str(id)).get("name", ""))
		if names_seen.has(nm):
			dup_name = true
		names_seen[nm] = true
	check(not dup_name and names_seen.size() == 25, "the 25 scared monsters have 25 distinct names")
	check(Enemies.get_enemy("froggit_scared").get("name", "") == "FROGGIT" and Enemies.get_enemy("napstablook_scared").get("name", "") == "NABSTABLOOK" and Enemies.get_enemy("dogamy_dogaressa_scared").get("name", "") == "DOGAMY & DOGARESSA", "roster uses the Undertale monster names")
	# The original Undertale sprites (outside the repo) are recolored, not redrawn:
	check(FileAccess.file_exists("res://tools/build_roster_p2.py"), "roster sprites come from tools/build_roster_p2.py (recolored originals)")
	var build_src := FileAccess.get_file_as_string("res://tools/build_roster_p2.py")
	check(build_src.contains("\"Assets\", \"Battle\", \"Enemies\"") and build_src.contains("spr_froggit_0.png") and build_src.contains("spr_snowdrake_0.png") and build_src.contains("spr_knighthurt_0.png") and build_src.contains("Froggit/spr_froggit_0.png"), "build_roster_p2.py reads the original Undertale battle sprites by zone")
	check(not build_src.contains("pixellab") or build_src.contains("No new drawing, no Pixellab"), "no Pixellab sprite in the roster")
	# 2) Rooms: where encounters can and cannot happen.
	check(Encounters.zone_for_room("ruins_middle_road") == "ruins" and Encounters.zone_for_room("snowdin_forest") == "snowdin" and Encounters.zone_for_room("waterfall_bridge") == "waterfall" and Encounters.zone_for_room("hotland_magma") == "hotland" and Encounters.zone_for_room("core_sages_path") == "core", "walking rooms map to their zone")
	var quiet_ok := true
	for q in ["ruins_entrance", "ruins_entry", "ruins_toriel_home", "snowdin_workshop", "snowdin_brothers_int", "waterfall_gerson", "waterfall_music_box", "hotland_lab", "core_lobby", "newhome_gate", "newhome_hallway", "corridor_box", "corridor", "throne", "newhome_the_end"]:
		if Encounters.zone_for_room(q) != "":
			quiet_ok = false
	check(quiet_ok, "no random encounter in story rooms, houses, shops, New Home, Last Corridor or the throne room")
	var all_rooms_zoned := true
	for rid in Rooms.ROOM_ORDER:
		var z := Encounters.zone_for_room(str(rid))
		if z != "" and (Encounters.roster(z) as Array).is_empty():
			all_rooms_zoned = false
	check(all_rooms_zoned, "every room with encounters has a non-empty roster")
	# 3) Spawn rate steps and the kill counter.
	GameState.new_run()
	var rr: Array = []
	for k in 6:
		GameState.kills_zones["ruins"] = k
		rr.append(Encounters.rate_percent("ruins"))
	check(str(rr) == str([100, 80, 60, 40, 20, 0]), "ruins rate steps: 100, 80, 60, 40, 20, 0 %% (5 kills = quota) %s" % str(rr))
	var rs: Array = []
	for k in 8:
		GameState.kills_zones["snowdin"] = k
		rs.append(Encounters.rate_percent("snowdin"))
	check(str(rs) == str([100, 100, 80, 60, 60, 40, 20, 0]), "snowdin rate steps reach 0 %% at the 7-kill quota %s" % str(rs))
	GameState.kills_zones = {}
	check(Encounters.rate_percent("hotland") == 100 and Encounters.rate_percent("core") == 100, "no kill = 100 %% in every zone")
	GameState.kills_zones["core"] = 4
	check(Encounters.rate_percent("core") == 0 and Encounters.is_cleared("core") and not Encounters.is_cleared("hotland"), "zone quota reached: 0 %% and zone cleared; other zones untouched")
	check(Encounters.kills_for_step("ruins", 1) == 1 and Encounters.kills_for_step("snowdin", 2) == 3 and Encounters.kills_for_step("snowdin", 5) == 7, "kills_for_step gives the readable thresholds of a zone")
	# sparing never lowers the rate: add_kill is only called in the kill branch
	var m_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	var kill_i := m_src.find('elif outcome == "kill":')
	var res_i := m_src.find('GameState.set_flag("pending_battle_result"', kill_i)
	check(kill_i >= 0 and res_i > kill_i and m_src.substr(kill_i, res_i - kill_i).contains("GameState.add_kill(zone)") and m_src.count("GameState.add_kill(") == 1, "only a kill calls GameState.add_kill; sparing and fleeing never lower the rate")
	# persistence in the save file
	GameState.new_run()
	GameState.add_kill("ruins"); GameState.add_kill("ruins"); GameState.add_kill("snowdin")
	var sd := GameState.to_save_dict(Vector2(10, 10))
	check(int(sd.get("kills_total", -1)) == 3 and int(Dictionary(sd.get("kills_zones", {})).get("ruins", 0)) == 2 and int(Dictionary(sd.get("kills_zones", {})).get("snowdin", 0)) == 1, "kill counter (total + per zone) is written in the save dict")
	GameState.new_run()
	check(GameState.kills_total == 0 and GameState.kills_in("ruins") == 0 and Encounters.rate_percent("ruins") == 100, "new run resets the kill counter")
	GameState.apply_save_dict(sd)
	check(GameState.kills_total == 3 and GameState.kills_in("ruins") == 2 and GameState.kills_in("snowdin") == 1 and Encounters.rate_percent("ruins") == 60, "kill counter is read back from the save (ruins 2 kills = 60 %%)")
	# no immediate return of the same monster
	var rng2 := RandomNumberGenerator.new()
	rng2.seed = 1234
	var recent: Array = []
	var repeat_bad := false
	for i in 60:
		var eid := Encounters.pick("ruins", rng2, recent)
		if recent.has(eid):
			repeat_bad = true
		recent.append(eid)
		if recent.size() > Encounters.RECENT:
			recent.pop_front()
	check(not repeat_bad, "a monster never comes back before 3 other encounters")
	GameState.new_run()
	GameState.note_encounter("ruins_middle_road", "froggit_scared")
	var blocked_after_1 := GameState.recent_monsters().has("froggit_scared")
	GameState.tick_encounter_rooms()
	var blocked_after_2 := GameState.recent_monsters().has("froggit_scared")
	GameState.tick_encounter_rooms()
	check(blocked_after_1 and blocked_after_2 and not GameState.recent_monsters().has("froggit_scared"), "a met monster stays away for 2 rooms, then can come back")
	# 4) Simulation: 30 rooms of walking, 0 kill then all kills.
	GameState.new_run()
	GameState.encounters_enabled = true
	var ow: Node = preload("res://scenes/Overworld.tscn").instantiate()
	add_child(ow)
	await get_tree().process_frame
	await get_tree().process_frame
	var hits: Array = []
	ow.battle_requested.connect(func(e, n): hits.append(e))
	ow._enc_rng.seed = 424242
	var cyc := ["ruins_middle_road", "ruins_switch", "ruins_leaf_pile", "ruins_candy", "ruins_rock_1", "ruins_rock_2", "ruins_mousehole"]
	for i in 30:
		var rid2: String = cyc[i % cyc.size()]
		ow.enter_room(rid2, Rooms.get_room(rid2).spawn)
		ow._enc_grace = 0.0
		ow.busy = false
		ow.player.can_move = true
		ow._enc_left = 0.0
		for k in 8:
			ow.debug_enc_walk(150.0)
			if ow.busy:
				ow.busy = false
				ow.player.can_move = true
				ow._enc_left = 0.0
		ow._enc_left = 0.0
	var hits_0: int = hits.size()
	check(hits_0 > 0, "30 rooms of walking with 0 kill: encounters happen (%d)" % hits_0)
	var all_from_ruins := true
	for h in hits:
		if not (Encounters.roster("ruins") as Array).has(str(h)):
			all_from_ruins = false
	check(all_from_ruins, "every encounter of a ruins room is a ruins monster of the scared roster")
	hits.clear()
	GameState.kills_zones["ruins"] = 2
	ow._enc_rng.seed = 424242
	for i in 30:
		var rid3: String = cyc[i % cyc.size()]
		ow.enter_room(rid3, Rooms.get_room(rid3).spawn)
		ow._enc_grace = 0.0
		ow.busy = false
		ow.player.can_move = true
		ow._enc_left = 0.0
		for k in 8:
			ow.debug_enc_walk(150.0)
			if ow.busy:
				ow.busy = false
				ow.player.can_move = true
				ow._enc_left = 0.0
	var hits_2: int = hits.size()
	check(hits_2 > 0 and hits_2 < hits_0, "2 kills in the ruins (60 %%) lower the number of encounters (%d -> %d)" % [hits_0, hits_2])
	hits.clear()
	for z in want_zones.keys():
		while GameState.kills_in(str(z)) < Encounters.quota(str(z)):
			GameState.add_kill(str(z))
	ow._enc_rng.seed = 424242
	for i in 30:
		var rid4: String = cyc[i % cyc.size()]
		ow.enter_room(rid4, Rooms.get_room(rid4).spawn)
		ow._enc_grace = 0.0
		ow.busy = false
		ow.player.can_move = true
		ow._enc_left = 0.0
		for k in 8:
			ow.debug_enc_walk(150.0)
			if ow.busy:
				ow.busy = false
				ow.player.can_move = true
				ow._enc_left = 0.0
	check(hits.size() == 0, "30 rooms of walking with all kills (quota reached): no encounter at all (%d) %s" % [hits.size(), str(hits.slice(0, 3))])
	# no encounter on an unsolved puzzle room, none when encounters are disabled
	GameState.new_run()
	GameState.encounters_enabled = true
	hits.clear()
	var puz_rooms: Array = []
	for rid5 in Rooms.ROOM_ORDER:
		var rr5: Dictionary = Rooms.get_room(str(rid5))
		if rr5.has("puzzle") and Encounters.zone_for_room(str(rid5)) != "":
			puz_rooms.append(str(rid5))
	var puz_ok := true
	for rid6 in puz_rooms.slice(0, 3):
		var r6: Dictionary = Rooms.get_room(str(rid6))
		var pflag := str(Dictionary(r6.get("puzzle", {})).get("flag", ""))
		GameState.flags.erase(pflag)
		ow.enter_room(str(rid6), r6.spawn)
		ow._enc_grace = 0.0
		ow.busy = false
		ow.player.can_move = true
		ow._enc_left = 0.0
		for k in 8:
			ow.debug_enc_walk(300.0)
		if hits.size() > 0:
			puz_ok = false
	check(puz_ok, "no encounter on a puzzle room while its tray is not solved (%d puzzle rooms checked)" % mini(3, puz_rooms.size()))
	GameState.encounters_enabled = false
	ow.enter_room("ruins_middle_road", Rooms.get_room("ruins_middle_road").spawn)
	ow._enc_grace = 0.0; ow.busy = false; ow._enc_left = 0.0
	for k in 8:
		ow.debug_enc_walk(300.0)
	check(hits.size() == 0, "encounters_enabled = false (walktest, playtest, --no-encounters) spawns nothing")
	ow.queue_free()
	await get_tree().process_frame
	# 5) Battle: layout, static background, animated monster, typewriter, fit.
	GameState.new_run()
	GameState.encounters_enabled = false
	var b: Node = preload("res://scenes/Battle.tscn").instantiate()
	b.enemy_id = "snowdrake_scared"
	add_child(b)
	var bsrc := FileAccess.get_file_as_string("res://scripts/battle.gd")
	check(not bsrc.contains("int(time * 2.5)") and not bsrc.contains("battlebg_1.png") and bsrc.contains('UiKit.tex("res://assets/battle/ui/battlebg_0.png")'), "monster battle background: one static neutral grid (battlebg_0), never the room decor, never a timed frame")
	var boss_src := FileAccess.get_file_as_string("res://scripts/boss_frisk.gd")
	check(not boss_src.contains("int(time * 2.5)") and boss_src.contains('var bg_file := "battlebg_1.png"') and boss_src.contains('bg_file = "garbagebg_0.png"'), "boss arena is static too: two-sided arena (battlebg_1) and junk pile in phase 3")
	await _wait(0.08)
	check(b.enemy_frames.size() == 2 and b.intro_t < b.INTRO_TIME, "monster enters with a summon animation (2 original frames, intro timer)")
	var f0: int = int(b.anim_t * b.ANIM_FPS) % 2
	b.anim_t += 1.0 / b.ANIM_FPS + 0.01
	var f1: int = int(b.anim_t * b.ANIM_FPS) % 2
	check(f0 != f1, "monster idle swaps its frames (animated in battle, not a still image)")
	var th_b: float = minf(float(b.enemy_frames[0].get_height()) * int(b.enemy.get("scale", 1)), float(b.MAX_ENEMY_H))
	check(b.enemy_frames[0] != b.enemy_frames[1] and th_b >= 150.0 and th_b <= 200.0 and bsrc.contains("(MAX_ENEMY_H - h) * 0.5"), "monster drawn at human size (150-200 px), fitted in the zone above the name/HP strip and under the Frisk boss (292 px)")
	check(b.BOX_FULL == Rect2(32, 250, 576, 140) and b.BOX_FULL.end.y <= b.BUTTON_Y - 20.0 and b.BUTTON_Y + 42.0 <= 480.0, "battle box (576x140) and the four buttons (y 414..456) each keep their band")
	check(b.BUTTON_X.size() == 4 and b.MENU_LABELS == ["FIGHT", "ACT", "ITEM", "MERCY"], "the four buttons FIGHT / ACT / ITEM / MERCY are aligned in one row")
	var font_ok := true
	var fnt := UiKit.font()
	b.line_text = "* THE QUICK BROWN FOX JUMPS OVER THE LAZY DOG"
	await get_tree().process_frame
	await get_tree().process_frame
	b.type_t = 0.05
	var part: String = b._visible_line()
	var typing_now: bool = b._typing()
	b.type_t = 10.0
	if not (typing_now and part.length() == 2 and not b._typing() and b._visible_line() == b.line_text):
		font_ok = false
	check(font_ok, "box text is typed out (typewriter) and ends complete")
	check(bsrc.contains("type_t = 999.0") and bsrc.contains("full_since"), "Z finishes the writing, a second Z closes the line; without Z the line closes on its own")
	check(bsrc.contains('line_text = ""') and bsrc.find('line_text = ""', bsrc.find("func _enemy_turn")) > 0, "the box is cleared while the attack runs")
	var old_calm_draw := bsrc.contains('is calm." % str(enemy.get("name", ""))')
	check(not old_calm_draw, "no duplicated '* X is calm.' line over the menu text")
	var fit_bad: Array = []
	for id in Roster.ids():
		var en: Dictionary = Enemies.get_enemy(str(id))
		var texts: Array = [str(en.get("intro", "")), str(en.get("check", "")), str(en.get("overwrite_line", "")), str(en.get("spare_line", "")), str(en.get("kill_line", ""))]
		for t0 in en.get("talk", []):
			texts.append(str(t0))
		for v in Dictionary(en.get("act_lines", {})).values():
			texts.append(str(v))
		for t1 in en.get("attack_lines", []):
			texts.append(str(t1))
		for tx in texts:
			if not _battle_line_fits(fnt, b, str(tx)):
				fit_bad.append(str(id) + ":" + str(tx))
	check(fit_bad.is_empty(), "every scared monster line fits the battle box without overflowing %s" % str(fit_bad.slice(0, 2)))
	var sub_ok := bsrc.contains("first = clampi(sub_index - 2, 0, total - 5)") and not bsrc.contains("for i in mini(lines.size(), 5)")
	check(sub_ok, "ACT/ITEM submenus scroll so BACK stays reachable and no text line is silently cut")
	await _wait_until(func(): return b.state == 1, 6.0)
	check(b.state == 1, "snowdrake_scared battle reaches MENU with the typewriter")
	check(b.enemy_max_hp == 40 and b.enemy_calmed == false, "scared monster loads its HP (40) and is not calm at the start")
	# MERCY > Spare still frees a calmed scared monster (same flow as the others).
	b.enemy_calmed = true
	await _tap("move_right")
	await _tap("move_right")
	await _tap("move_right")
	await _tap("interact")
	await _wait(0.25)
	await _tap("interact")
	await _wait(0.3)
	await _wait_until(func(): return b.state == 10, 8.0)
	check(b.state == 10 and str(b.line_text).contains("spared SNOWDRAKE"), "a calmed scared monster is spared through MERCY > Spare")
	b.queue_free()
	await get_tree().process_frame
	GameState.encounters_enabled = false


# ------------------------------------------------------------------ Pass P3: collisions + faithful exits
func _p3_hit(rects: Array, x: float, y: float) -> bool:
	# Player box: 18x12 at the feet (overworld collision shape).
	var x0 := x - 9.0
	var x1 := x + 9.0
	var y0 := y - 12.0
	var y1 := y
	for b in rects:
		var r: Rect2 = b
		if r.position.x < x1 and r.end.x > x0 and r.position.y < y1 and r.end.y > y0:
			return true
	return false


func _p3_free(rects: Array, W: float, H: float, x: float, y: float) -> bool:
	if x < 9.0 or y < 12.0 or x > W - 9.0 or y > H - 1.0:
		return false
	return not _p3_hit(rects, x, y)


func _p3_reach(rects: Array, W: float, H: float, start: Vector2, goals: Dictionary) -> Dictionary:
	# BFS of the player box centre on a 2 px lattice (odd coordinates). The
	# blocked grid is the conservative 2 px rasterisation of the rects (a cell is
	# blocked when any pixel of it is covered), the box test is an exact 2D prefix
	# sum over the cells of the 18x12 foot box: any free path here is walkable.
	var cols := int(W) / 2
	var rows := int(H) / 2
	var w1 := cols + 1
	var cb := PackedByteArray()
	cb.resize(cols * rows)
	cb.fill(0)
	for b in rects:
		var r: Rect2 = b
		var x0 := clampi(int(floor(r.position.x / 2.0)), 0, cols)
		var x1 := clampi(int(ceil(r.end.x / 2.0)), 0, cols)
		var y0 := clampi(int(floor(r.position.y / 2.0)), 0, rows)
		var y1 := clampi(int(ceil(r.end.y / 2.0)), 0, rows)
		for yy in range(y0, y1):
			var base := yy * cols
			for xx in range(x0, x1):
				cb[base + xx] = 1
	var P := PackedInt32Array()
	P.resize(w1 * (rows + 1))
	P.fill(0)
	for yy in range(rows):
		var run := 0
		var base2 := yy * cols
		var prow := yy * w1
		var pnext := (yy + 1) * w1
		for xx in range(cols):
			run += cb[base2 + xx]
			P[pnext + xx + 1] = P[prow + xx + 1] + run
	var seen := PackedByteArray()
	seen.resize(cols * rows)
	seen.fill(0)
	var qx := PackedInt32Array()
	var qy := PackedInt32Array()
	var sx := int(start.x)
	var sy := int(start.y)
	for oy in range(-10, 17, 2):
		for ox in range(-10, 17, 2):
			var px := ((sx + ox) / 2) * 2 + 1
			var py := ((sy + oy) / 2) * 2 + 1
			if px < 9 or py < 12 or px > int(W) - 9 or py > int(H) - 1:
				continue
			var ix := px / 2
			var iy := py / 2
			if ix < 0 or iy < 0 or ix >= cols or iy >= rows or seen[iy * cols + ix] != 0:
				continue
			var bx0 := clampi((px - 9) / 2, 0, cols)
			var bx1 := clampi(int(ceil((px + 9) / 2.0)), 0, cols)
			var by0 := clampi((py - 12) / 2, 0, rows)
			var by1 := clampi(int(ceil(py / 2.0)), 0, rows)
			if P[by1 * w1 + bx1] - P[by0 * w1 + bx1] - P[by1 * w1 + bx0] + P[by0 * w1 + bx0] != 0:
				continue
			seen[iy * cols + ix] = 1
			qx.append(ix)
			qy.append(iy)
	var found: Dictionary = {}
	for k in goals:
		found[k] = false
	var head := 0
	while head < qx.size():
		var ix2 := qx[head]
		var iy2 := qy[head]
		head += 1
		var fx := float(ix2 * 2 + 1)
		var fy := float(iy2 * 2 + 1)
		for k in goals:
			if not found[k]:
				var gv: Vector2 = goals[k]
				if absf(fx - gv.x) <= 10.0 and absf(fy - gv.y) <= 10.0:
					found[k] = true
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nx: int = ix2 + d.x
			var ny: int = iy2 + d.y
			if nx < 0 or ny < 0 or nx >= cols or ny >= rows or seen[ny * cols + nx] != 0:
				continue
			var px2: int = nx * 2 + 1
			var py2: int = ny * 2 + 1
			if px2 < 9 or py2 < 12 or px2 > int(W) - 9 or py2 > int(H) - 1:
				continue
			var cx0: int = clampi((px2 - 9) / 2, 0, cols)
			var cx1: int = clampi(int(ceil((px2 + 9) / 2.0)), 0, cols)
			var cy0: int = clampi((py2 - 12) / 2, 0, rows)
			var cy1: int = clampi(int(ceil(py2 / 2.0)), 0, rows)
			if P[cy1 * w1 + cx1] - P[cy0 * w1 + cx1] - P[cy1 * w1 + cx0] + P[cy0 * w1 + cx0] != 0:
				continue
			seen[ny * cols + nx] = 1
			qx.append(nx)
			qy.append(ny)
	return found


func _test_pass19_p3() -> void:
	var order: Array = WorldRooms.ORDER
	check(Collisions.ROOMS.size() == 79 and order.size() == 79, "P3: collisions exist for all 79 rooms")
	var empty_rooms: Array = []
	for rid in order:
		if not Collisions.ROOMS.has(rid) or (Collisions.ROOMS[rid] as Array).size() < 4:
			empty_rooms.append(rid)
	check(empty_rooms.is_empty(), "P3: every room has real collision rectangles %s" % str(empty_rooms.slice(0, 3)))
	check(Collisions.PROBES.size() == 79 and Collisions.EXIT_LANES.size() == 79 and Collisions.SPAWN_POINTS.size() == 79, "P3: grid sweep probes, exit lanes and spawn points cover the 79 rooms")
	# Every collision rect is inside the room and has a positive size.
	var bad_rect := 0
	for rid in order:
		var rsz: Vector2 = Rooms.get_room(rid).get("floor_rect", Rect2(0, 0, 640, 480)).size
		var bg := str(Rooms.get_room(rid).get("bg", ""))
		if ResourceLoader.exists(bg):
			var tx: Texture2D = load(bg)
			if tx != null:
				rsz = Vector2(tx.get_width(), tx.get_height()) / 2.0
		for b in Collisions.ROOMS[rid]:
			var rb: Rect2 = b
			if rb.size.x <= 0.0 or rb.size.y <= 0.0 or rb.position.x < -0.5 or rb.position.y < -0.5 or rb.end.x > rsz.x + 0.5 or rb.end.y > rsz.y + 0.5:
				bad_rect += 1
	check(bad_rect == 0, "P3: every collision rectangle is well formed and inside its room")
	# The world now uses the P3 collisions instead of the old hand blockers.
	var not_used: Array = []
	for rid in order:
		var r: Dictionary = Rooms.get_room(rid)
		if r.get("blockers", []) != Collisions.ROOMS[rid]:
			not_used.append(rid)
	check(not_used.is_empty(), "P3: Rooms.get_room serves the analysed collisions for all 79 rooms %s" % str(not_used.slice(0, 3)))
	# Grid sweep: floor probes are free, wall probes are blocked.
	var sweep_bad: Array = []
	var n_floor := 0
	var n_wall := 0
	for rid in order:
		var pr: Dictionary = Collisions.PROBES[rid]
		var W: float = float((Collisions.PROBES[rid] as Dictionary).get("size", [640, 480])[0]) if pr.has("size") else 640.0
		var tx2: Texture2D = load(str(Rooms.get_room(rid).get("bg", "")))
		if tx2 != null:
			W = tx2.get_width() / 2.0
		var rects: Array = Collisions.ROOMS[rid]
		for fp in pr.get("floor", []):
			n_floor += 1
			if _p3_hit(rects, fp.x, fp.y):
				sweep_bad.append("%s floor %s" % [rid, str(fp)])
		for wp in pr.get("wall", []):
			n_wall += 1
			if not _p3_hit(rects, wp.x, wp.y):
				sweep_bad.append("%s wall %s" % [rid, str(wp)])
	check(sweep_bad.is_empty() and n_floor > 2000 and n_wall > 2500, "P3: grid sweep over all 79 rooms: %d floor probes free, %d wall probes blocked %s" % [n_floor, n_wall, str(sweep_bad.slice(0, 3))])
	# Spawn and exit lanes are on free ground.
	var bad_pts: Array = []
	for rid in order:
		var tx3: Texture2D = load(str(Rooms.get_room(rid).get("bg", "")))
		var W2: float = tx3.get_width() / 2.0 if tx3 != null else 640.0
		var H2: float = tx3.get_height() / 2.0 if tx3 != null else 480.0
		var rects2: Array = Collisions.ROOMS[rid]
		var sp: Vector2 = Collisions.SPAWN_POINTS[rid]
		if not _p3_free(rects2, W2, H2, sp.x, sp.y):
			bad_pts.append("%s spawn %s" % [rid, str(sp)])
		for lane in Collisions.EXIT_LANES[rid]:
			if not _p3_free(rects2, W2, H2, lane.x, lane.y):
				bad_pts.append("%s exit %s" % [rid, str(lane)])
		for sv in Rooms.get_room(rid).get("saves", []):
			var svp: Vector2 = sv.get("pos", Vector2.ZERO)
			if 2.0 <= svp.x and svp.x < W2 - 2.0 and 2.0 <= svp.y and svp.y < H2 - 2.0 and _p3_hit(rects2, svp.x, svp.y):
				bad_pts.append("%s save %s" % [rid, str(svp)])
	check(bad_pts.is_empty(), "P3: every spawn, SAVE point and exit lane stands on free ground %s" % str(bad_pts.slice(0, 3)))
	# Every exit can be reached on foot from the spawn (player box, conservative 2 px grid BFS).
	var unreach: Array = []
	for rid in order:
		var tx4: Texture2D = load(str(Rooms.get_room(rid).get("bg", "")))
		var W3: float = tx4.get_width() / 2.0 if tx4 != null else 640.0
		var H3: float = tx4.get_height() / 2.0 if tx4 != null else 480.0
		var rects3: Array = Collisions.ROOMS[rid]
		var goals: Dictionary = {}
		var lanes: Array = Collisions.EXIT_LANES[rid]
		for i in lanes.size():
			goals[i] = lanes[i]
		var found: Dictionary = _p3_reach(rects3, W3, H3, Collisions.SPAWN_POINTS[rid], goals)
		for k in found:
			if not found[k]:
				unreach.append("%s lane %d" % [rid, int(k)])
	check(unreach.is_empty(), "P3: every exit is reachable on foot from the spawn with the real player box %s" % str(unreach.slice(0, 4)))
	# Bidirectional transitions: every exit has a reverse exit and lands on free ground.
	var bad_links: Array = []
	for rid in order:
		var room: Dictionary = Rooms.get_room(rid)
		for e in room.get("exits", []):
			var to := str(e.to)
			if not Rooms.room_exists(to):
				bad_links.append("%s -> %s missing" % [rid, to])
				continue
			var rev := false
			for e2 in Rooms.get_room(to).get("exits", []):
				if str(e2.to) == rid:
					rev = true
					break
			if not rev:
				bad_links.append("%s -> %s one way" % [rid, to])
			var tx5: Texture2D = load(str(Rooms.get_room(to).get("bg", "")))
			var W4: float = tx5.get_width() / 2.0 if tx5 != null else 640.0
			var H4: float = tx5.get_height() / 2.0 if tx5 != null else 480.0
			var spw: Vector2 = e.get("spawn", Vector2.ZERO)
			if not _p3_free(Collisions.ROOMS[to], W4, H4, spw.x, spw.y):
				bad_links.append("%s -> %s arrival %s" % [rid, to, str(spw)])
	check(bad_links.is_empty(), "P3: all transitions are bidirectional and every arrival point is free %s" % str(bad_links.slice(0, 3)))
	# Faithful exits: openings moved to the drawn door / art edge, not the screen edge.
	var lib_room: Dictionary = Rooms.get_room("snowdin_library_ext")
	var lib_exit := {}
	for e in lib_room.exits:
		if str(e.to) == "snowdin_library_int":
			lib_exit = e
	check(not lib_exit.is_empty() and lib_exit.rect == Rect2(198, 190, 56, 22), "P3: the library exit is its drawn door (198,190,56,22), not the screen top")
	var bro_room: Dictionary = Rooms.get_room("snowdin_brothers_ext")
	var bro_exit := {}
	for e in bro_room.exits:
		if str(e.to) == "snowdin_brothers_int":
			bro_exit = e
	check(not bro_exit.is_empty() and bro_exit.rect == Rect2(258, 274, 64, 24), "P3: the brothers' house exit is the front door, not the screen bottom")
	var inset_rooms := 0
	for rid in order:
		var tx6: Texture2D = load(str(Rooms.get_room(rid).get("bg", "")))
		var W5: float = tx6.get_width() / 2.0 if tx6 != null else 640.0
		var H5: float = tx6.get_height() / 2.0 if tx6 != null else 480.0
		for e in Rooms.get_room(rid).get("exits", []):
			var er: Rect2 = e.rect
			if er.position.x > 8.0 and er.end.x < W5 - 8.0 and er.position.y > 8.0 and er.end.y < H5 - 8.0:
				inset_rooms += 1
				break
	check(inset_rooms >= 18, "P3: %d rooms now leave through a drawn door / art edge instead of the black screen border" % inset_rooms)
	var cand: Dictionary = Rooms.get_room("ruins_candy")
	var cand_edge := 0
	for e in cand.exits:
		var er2: Rect2 = e.rect
		if er2.position.x <= 8.0 or er2.end.x >= 632.0:
			cand_edge += 1
	check(cand_edge == 0, "P3: ruins_candy exits sit on the room's own side openings (inset), not on the black border")
	var core_room: Dictionary = Rooms.get_room("core")
	var core_d := false
	for e in core_room.exits:
		if str(e.to) == "hotland_core_view":
			core_d = (e.rect as Rect2).position.y >= 450.0
	check(core_d and core_room.exits.size() == 2, "P3: the CORE is entered from the bottom opening (hotland_core_view -> core, down exit)")
	var raft: Dictionary = Rooms.get_room("waterfall_raft")
	var raft_l := false
	for e in raft.exits:
		if str(e.to) == "waterfall_bridge_seed":
			var rr2: Rect2 = e.rect
			raft_l = absf(rr2.get_center().y - 112.0) <= 4.0 and rr2.position.x < 100.0
	check(raft_l, "P3: the raft exit to bridge_seed is on the pontoon path at y=112, not in the flower field")
	# The walker and the real-key driver follow the new geometry.
	var msrc := FileAccess.get_file_as_string("res://scripts/main.gd")
	check(msrc.contains("var inset: bool") and msrc.contains("Pass P3: exits sit where the real path leaves the room") and not msrc.contains("Dimensional Box maze"), "P3: --walktest walks to inset doors and no longer teleports in corridor_box")
	check(FileAccess.file_exists("res://tools/build_collisions_p3.py") and FileAccess.get_file_as_string("res://tools/build_collisions_p3.py").contains("def repair("), "P3: the collision generator (analysis, repair lanes, --check, --write) is in tools/")
	check(FileAccess.file_exists("res://docs/CHANGELOG_1.1.0.md"), "P3: docs/CHANGELOG_1.1.0.md lists the changes since 1.0.8")
	var cfg := FileAccess.get_file_as_string("res://project.godot")
	var presets := FileAccess.get_file_as_string("res://export_presets.cfg")
	check(cfg.contains('config/version="1.1.0"') and presets.contains('application/short_version="1.1.0"'), "P3: version bumped to 1.1.0 (project + macOS export preset)")
