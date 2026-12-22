extends Node2D
## Overworld controller: room loading, collisions, interactions, timeline echoes,
## unstable save points, Frisk proximity corruption, chapter puzzles and transitions.

signal battle_requested(enemy_id: String, npc_id: String)
signal boss_requested
signal title_requested

var initial_room := "ruins_entrance"
var initial_spawn := Vector2(200, 340)

## Distance (px) at which a violet rift starts to glitch the screen; full strength at ~36 px.
const RIFT_GLITCH_RADIUS := 170.0
var _glitch_shake := 0.0

var room: Dictionary = {}
var room_id := ""
var player: CharacterBody2D
var renderer: RoomRenderer
var walls_body: StaticBody2D
var camera: Camera2D
var hud: Control
var dialog_box: Control
var save_panel: Control
var options: Control
var fade_rect: ColorRect
var frisk_actor: AnimatedSprite2D

var interactables: Array = []
var nearest: Dictionary = {}
var busy := false
var transitioning := false
var current_echo_id := ""
var ambient_cooldown := 2.5
var _shown_chapter := -1
var _fleeing := false
var _ready_done := false

var puzzle: Dictionary = {}
var _step_dist := 0.0
var _step_cooldown := 0.0
var _last_step_pos := Vector2.ZERO
var puzzle_state: Dictionary = {}
var _gate_msg_cooldown := 0.0
## Pass P2: random encounters. _enc_left is the walking distance (px) before the
## next roll, re-rolled after each roll; _enc_grace is the short calm time after
## a room change; _enc_last is the player position of the previous frame.
var _enc_rng := RandomNumberGenerator.new()
var _enc_left := -1.0
var _enc_grace := 0.0
var _enc_last := Vector2.ZERO


func _ready() -> void:
	room_id = initial_room

	renderer = RoomRenderer.new()
	renderer.name = "RoomRenderer"
	add_child(renderer)

	walls_body = StaticBody2D.new()
	walls_body.name = "Walls"
	walls_body.collision_layer = 1
	walls_body.collision_mask = 0
	add_child(walls_body)

	frisk_actor = load("res://scripts/frisk_actor.gd").new()
	frisk_actor.name = "FriskActor"
	frisk_actor.z_index = 6
	frisk_actor.visible = false
	add_child(frisk_actor)

	player = load("res://scripts/player.gd").new()
	player.name = "Player"
	add_child(player)

	camera = Camera2D.new()
	camera.name = "Camera"
	camera.position = Vector2(320, 240)
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = 640
	camera.limit_bottom = 480
	add_child(camera)
	camera.make_current()

	var ui := CanvasLayer.new()
	ui.name = "UI"
	ui.layer = 10
	add_child(ui)

	hud = load("res://scripts/overworld_hud.gd").new()
	hud.name = "HUD"
	ui.add_child(hud)

	dialog_box = load("res://scripts/dialog_box.gd").new()
	dialog_box.name = "DialogBox"
	ui.add_child(dialog_box)
	Dialog.box = dialog_box

	save_panel = load("res://scripts/save_panel.gd").new()
	save_panel.name = "SavePanel"
	ui.add_child(save_panel)

	options = load("res://scripts/options_menu.gd").new()
	options.name = "Options"
	ui.add_child(options)
	options.quit_requested.connect(func(): title_requested.emit())

	var fade_layer := CanvasLayer.new()
	fade_layer.name = "Fade"
	fade_layer.layer = 60
	add_child(fade_layer)
	fade_rect = ColorRect.new()
	fade_rect.color = Color(0, 0, 0, 1)
	fade_rect.position = Vector2.ZERO
	fade_rect.size = Vector2(640, 480)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_rect.modulate = Color(1, 1, 1, 0)
	fade_layer.add_child(fade_rect)

	_ready_done = true
	enter_room(initial_room, initial_spawn)


func enter_room(id: String, spawn: Vector2) -> void:
	if not Rooms.room_exists(id):
		push_error("Overworld: unknown room %s" % id)
		return
	room_id = id
	room = Rooms.get_room(id)
	_trace_on = OS.get_cmdline_user_args().has("--trace-rooms") or OS.get_cmdline_args().has("--trace-rooms")
	if _trace_on:
		# Real-key walk driver: leave a trace of rooms actually entered.
		var tf := FileAccess.open("user://walk_trace.log", FileAccess.READ_WRITE)
		if tf == null:
			tf = FileAccess.open("user://walk_trace.log", FileAccess.WRITE)
		tf.seek_end()
		tf.store_line(id)
		tf.close()
	GameState.current_room = id
	GameState.chapter = maxi(GameState.chapter, int(room.chapter))

	renderer.set_room(room)
	renderer.npc_gone = {"mk_flee": bool(GameState.get_flag("mk_fled", false))}
	# Killed survivors leave no sprite and no prompt behind.
	for n in room.get("npcs", []):
		if n.has("battle") and GameState.get_flag("killed_" + str(n.battle), false):
			renderer.npc_gone[str(n.id)] = true
	renderer.npc_offset = {}
	renderer.item_taken = {}
	for it in room.get("items", []):
		renderer.item_taken[str(it.id)] = bool(GameState.get_flag("item_" + str(it.id), false))

	# Puzzle state for this room.
	puzzle = room.get("puzzle", {})
	puzzle_state = {}
	if not puzzle.is_empty():
		var ptype := str(puzzle.get("type", ""))
		match ptype:
			"runes":
				puzzle_state = {"on": [false, false, false]}
			"lanterns":
				puzzle_state = {"on": (puzzle.get("start", [0, 0, 0]) as Array).duplicate()}
			"chimes":
				puzzle_state = {"seq": []}
			"code":
				puzzle_state = {"digits": [0, 0, 0], "cursor": 0, "active": false, "msg": "", "digits_n": int(puzzle.get("digits", 6))}
	renderer.puzzle = puzzle
	renderer.puzzle_state = puzzle_state
	renderer.code_state = puzzle_state

	# Frisk overworld actor (Last Corridor).
	if room.has("frisk"):
		frisk_actor.visible = true
		frisk_actor.position = room.frisk.pos
		frisk_actor.face("left")
	else:
		frisk_actor.visible = false

	player.position = spawn
	player.set_facing("right" if id == "corridor" else "down")
	player.bounds = Rect2(Vector2.ZERO, renderer.room_size)
	_setup_camera_for_room()
	save_panel.close()
	_rebuild_colliders()
	_build_interactables()
	nearest = {}
	_gate_msg_cooldown = 0.0
	hud.set_prompt("")
	# Pass P2: fresh encounter counter, short calm time, old monsters free again.
	_enc_left = -1.0
	_enc_grace = 0.6
	_enc_last = spawn
	GameState.tick_encounter_rooms()

	var ch := int(room.chapter)
	var meta: Dictionary = Story.CHAPTERS.get(ch, {})
	if _shown_chapter != ch:
		_shown_chapter = ch
		hud.show_banner(str(meta.get("roman", "")), str(meta.get("title", "")), str(meta.get("subtitle", "")), str(meta.get("goal", "")))
	Audio.play_music(str(meta.get("music", "ruins")))

	# Chapter entry / travel is an automatic checkpoint (also written to disk).
	SaveConflict.update_checkpoint("overworld", id, spawn)
	_run_room_events()


func _setup_camera_for_room() -> void:
	# Pass P1: the room can be larger than the 640x480 screen; the camera follows
	# the player and is clamped to the room bounds.
	if camera == null:
		return
	var rs: Vector2 = renderer.room_size if renderer != null else Vector2(640, 480)
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(round(rs.x))
	camera.limit_bottom = int(round(rs.y))
	camera.position = player.position + Vector2(0, -18)
	camera.offset = Vector2.ZERO
	camera.reset_smoothing()


func _update_camera(delta: float) -> void:
	if camera == null or player == null:
		return
	if busy or transitioning or Dialog.active or save_panel.is_open or (options != null and options.open):
		camera.offset = Vector2.ZERO
		return
	var target: Vector2 = player.position + Vector2(0, -18)
	camera.position = camera.position.lerp(target, clampf(delta * 10.0, 0.0, 1.0))
	if _glitch_shake > 0.05:
		camera.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _glitch_shake
	else:
		camera.offset = Vector2.ZERO


func _update_glitch() -> void:
	# Pass P1: the VHS glitch (grain, chromatic split, shake, corruption overlay)
	# exists only near a violet fragment (a "rift" echo) and fades with distance.
	var prox := 0.0
	if not (busy or Dialog.active or save_panel.is_open or (options != null and options.open)):
		for e in room.get("echoes", []):
			if str(e.get("kind", "rift")) == "flower":
				continue
			var d: float = player.position.distance_to(e.pos)
			if d < RIFT_GLITCH_RADIUS:
				prox = maxf(prox, clampf(1.0 - (d - 36.0) / (RIFT_GLITCH_RADIUS - 36.0), 0.0, 1.0))
	Glitch.proximity = prox
	_glitch_shake = prox * prox * 2.4


func _exit_tree() -> void:
	Glitch.proximity = 0.0


func _puzzle_solved() -> bool:
	var flag := str(puzzle.get("flag", ""))
	return flag == "" or GameState.get_flag(flag, false)


func _rebuild_colliders() -> void:
	for c in walls_body.get_children():
		c.queue_free()
	var blockers: Array = room.get("blockers", room.get("walls", []))
	for wr in blockers:
		_add_blocker(wr)
	# Sealed exits get a solid barrier.
	for ex in room.get("exits", []):
		var gate := str(ex.get("gate", ""))
		if gate != "" and not GameState.get_flag(gate, false):
			var er: Rect2 = ex.rect
			_add_blocker(Rect2(er.position.x, er.position.y - 2, er.size.x, er.size.y))
	# NPC bodies (bigger characters -> bigger footprints).
	for n in room.get("npcs", []):
		if renderer.npc_gone.get(n.id, false):
			continue
		if n.has("drawn") or str(n.get("id", "")) == "scarf" or n.get("flee", false):
			continue
		if n.has("battle") and GameState.has_helped(str(n.id)):
			# Spared monsters step aside (and stop blocking the way).
			renderer.npc_offset[str(n.id)] = n.get("helped_offset", Vector2(96, 0))
			continue
		var ns := CollisionShape2D.new()
		var nr := RectangleShape2D.new()
		var w: float = float(n.get("size", [20, 30])[0])
		var h: float = float(n.get("size", [20, 30])[1])
		# Cover the lower body: tall survivor sprites (112 px) must not be walked through.
		nr.size = Vector2(clampf(w * 0.35, 18.0, 40.0), clampf(h * 0.6, 16.0, 68.0))
		ns.shape = nr
		ns.position = n.pos - Vector2(0, h * 0.3)
		walls_body.add_child(ns)


func _add_blocker(r: Rect2) -> void:
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = r.size
	shape.shape = rect
	shape.position = r.position + r.size * 0.5
	walls_body.add_child(shape)


func _build_interactables() -> void:
	interactables.clear()
	for n in room.get("npcs", []):
		if renderer.npc_gone.get(n.id, false):
			continue
		var npos: Vector2 = n.pos
		if renderer.npc_offset.has(str(n.id)):
			npos += renderer.npc_offset[str(n.id)]
		interactables.append({"kind": "npc", "id": str(n.id), "pos": npos, "label": str(n.get("label", "TALK")), "h": float(n.get("size", [20, 30])[1]), "data": n})
	for sv in room.get("saves", []):
		interactables.append({"kind": "save", "id": str(sv.id), "pos": sv.pos, "label": "SAVE", "data": sv})
	for e in room.get("echoes", []):
		var lab := "LISTEN" if str(e.get("kind", "rift")) == "flower" else "ECHO"
		interactables.append({"kind": "echo", "id": str(e.id), "pos": e.pos, "label": lab, "data": e})
	for it in room.get("items", []):
		if renderer.item_taken.get(str(it.id), false):
			continue
		interactables.append({"kind": "item", "id": str(it.id), "pos": it.pos, "label": "TAKE", "data": it})
	if room.has("frisk"):
		interactables.append({"kind": "frisk", "id": "frisk", "pos": room.frisk.pos, "label": "APPROACH", "data": room.frisk})
	# Puzzle devices.
	if not puzzle.is_empty() and not _puzzle_solved():
		match str(puzzle.get("type", "")):
			"lanterns":
				var items: Array = puzzle.get("items", [])
				for i in items.size():
					interactables.append({"kind": "puzzle", "id": "lantern_%d" % i, "pos": items[i], "label": "LIGHT", "data": {"index": i}})
			"chimes":
				for it2 in puzzle.get("items", []):
					interactables.append({"kind": "puzzle", "id": "chime_" + str(it2.id), "pos": it2.pos, "label": "RING", "data": {"chime": str(it2.id)}})
			"code":
				interactables.append({"kind": "puzzle", "id": "keypad", "pos": puzzle.pos, "label": "USE", "data": {}})
	# Sealed exits can be examined for the riddle.
	for ex in room.get("exits", []):
		var gate := str(ex.get("gate", ""))
		if gate != "" and not GameState.get_flag(gate, false):
			var er: Rect2 = ex.rect
			interactables.append({"kind": "gate", "id": "gate_" + gate, "pos": er.position + er.size * 0.5, "label": "EXAMINE", "data": {"gate": gate}})


func _run_room_events() -> void:
	# First-time narration for a chapter.
	var lines: Array = []
	if room_id == "ruins_entrance" and not GameState.get_flag("intro_ruins"):
		GameState.set_flag("intro_ruins")
		lines = Story.OPENING_LINES
	elif room_id == "corridor" and not GameState.get_flag("intro_corridor"):
		GameState.set_flag("intro_corridor")
		lines = Story.CORRIDOR_LINES
	if not lines.is_empty():
		busy = true
		player.can_move = false
		await get_tree().create_timer(1.1).timeout
		if is_inside_tree():
			await Dialog.say(lines)
		busy = false
		player.can_move = true
	# Pass 11: scripted zone event (once per save, flag written to the checkpoint).
	var ev: Dictionary = Extras.ROOM_EVENTS.get(room_id, {})
	if not ev.is_empty() and not GameState.get_flag(str(ev.get("flag", ""))):
		GameState.set_flag(str(ev.get("flag", "")))
		SaveConflict.stability_add(float(ev.get("stability", 0.0)))
		SaveConflict.persist_state(player.position)
		busy = true
		player.can_move = false
		await get_tree().create_timer(0.45).timeout
		if is_inside_tree():
			Glitch.pulse(0.45, 0.6)
			await Dialog.say(ev.get("lines", []), {"speed": 36.0})
		busy = false
		player.can_move = true
	# Result of a battle we just came back from.
	var pending = GameState.get_flag("pending_battle_result", null)
	if pending is Dictionary and not pending.is_empty():
		GameState.flags.erase("pending_battle_result")
		busy = true
		player.can_move = false
		await Dialog.say(_battle_result_lines(pending))
		busy = false
		player.can_move = true


func _battle_result_lines(pending: Dictionary) -> Array:
	var enemy := Enemies.get_enemy(str(pending.get("enemy", "")))
	var outcome := str(pending.get("outcome", "flee"))
	if outcome == "spare":
		return [
			{"text": str(enemy.get("spare_line", "* You spared the monster.")), "effect": "none"},
			{"text": "Reality stability rises. The colours come back a little.", "effect": "none"},
		]
	if outcome == "kill":
		var lines: Array = [
			{"text": str(enemy.get("kill_line", "* ...")), "effect": "none"},
			{"text": "The dust settles. The timeline grows colder.", "effect": "none"},
		]
		var xp_gain := int(pending.get("xp", 0))
		if xp_gain > 0:
			lines.append({"text": "You earned %d EXP." % xp_gain, "effect": "none"})
		if int(pending.get("levels", 0)) > 0:
			lines.append({"text": "Your LOVE rose to %d. Max HP is now %d." % [GameState.lv, GameState.max_hp], "effect": "none"})
		return lines
	return [{"text": "You ran away. The memory follows you.", "effect": "none"}]


func _update_pressure() -> void:
	var p := 0.0
	if current_echo_id != "":
		p = maxf(p, 45.0)
	if room_id == "corridor" and room.has("frisk"):
		var d: float = player.position.distance_to(room.frisk.pos)
		p = maxf(p, clampf(1.0 - d / 320.0, 0.0, 1.0) * 100.0)
	for n in room.get("npcs", []):
		if str(n.get("drawn", "")) == "frisk_will":
			var d2: float = player.position.distance_to(n.pos)
			if d2 < 170.0:
				p = maxf(p, (1.0 - d2 / 170.0) * 65.0)
	for e in room.get("echoes", []):
		if player.position.distance_to(e.pos) < 90.0:
			p = maxf(p, 10.0 if str(e.get("kind", "rift")) == "flower" else 22.0)
	SaveConflict.set_frisk_pressure(p)


var _trace_t := 0.0
var _trace_on := false

func _trace_pos(delta: float) -> void:
	# With `-- --trace-rooms`, write the real player position for the walk driver.
	if player == null:
		return
	_trace_t -= delta
	if _trace_t > 0.0:
		return
	_trace_t = 0.15
	var tf := FileAccess.open("user://walk_trace.log", FileAccess.READ_WRITE)
	if tf == null:
		return
	tf.seek_end()
	tf.store_line("P %d %d" % [int(round(player.position.x)), int(round(player.position.y))])
	tf.close()


func _process(delta: float) -> void:
	if not _ready_done:
		return
	_update_camera(delta)
	_update_glitch()
	_gate_msg_cooldown = maxf(0.0, _gate_msg_cooldown - delta)
	if options != null and options.open:
		player.can_move = false
		_update_pressure()
		return
	# CORE keypad mini-UI.
	if bool(puzzle_state.get("active", false)):
		player.can_move = false
		_update_pressure()
		_code_input_frame()
		renderer.code_state = puzzle_state
		return
	if busy or transitioning or Dialog.active or save_panel.is_open:
		player.can_move = false
		_update_pressure()
		return
	player.can_move = true
	_update_pressure()

	# Soft footsteps while walking (never during battles, dialogs or menus).
	_update_steps(delta)
	# Pass P2: random encounters, Undertale-style, after enough walking.
	_update_encounters(delta)

	# Effects of a just-spared monster (colliders / offsets).
	_sync_spared_npcs()

	# Fleeing NPC (Snowdin): runs away as soon as the player gets close.
	if not _fleeing and not GameState.get_flag("mk_fled"):
		for n in room.get("npcs", []):
			if n.get("flee", false) and player.position.distance_to(n.pos) < 96.0:
				_flee_npc(n)
				return

	# Repeating ambient dialogue (Snowdin timeline echo).
	ambient_cooldown -= delta
	if ambient_cooldown <= 0.0:
		for n in room.get("npcs", []):
			if n.has("repeat_ambient") and GameState.get_flag("scarf_seen") and player.position.distance_to(n.pos) < 130.0:
				ambient_cooldown = 7.0
				_play_ambient(n)
				return

	# Ruins rune plates: step on each one.
	_check_plates()

	# Exits (walk-in zones).
	for ex in room.get("exits", []):
		var er: Rect2 = ex.rect
		if er.has_point(player.position):
			_travel(ex)
			return

	# Nearest interactable.
	nearest = {}
	var best := 9999.0
	for it in interactables:
		var d: float = player.position.distance_to(it.pos)
		var limit := 78.0 if str(it.kind) == "frisk" else (maxf(50.0, float(it.get("h", 30.0)) * 0.72) if str(it.kind) == "npc" else 50.0)
		if d < limit and d < best:
			best = d
			nearest = it
	if not nearest.is_empty():
		var lab := "[Z] " + str(nearest.label)
		var pname := ""
		if str(nearest.kind) == "npc":
			pname = str(nearest.data.get("name", ""))
		elif str(nearest.kind) == "item":
			pname = str(nearest.data.get("name", ""))
		elif str(nearest.kind) == "gate":
			pname = "sealed door"
		if pname != "":
			lab += "  ·  " + pname.to_upper()
		hud.set_prompt(lab)
	else:
		hud.set_prompt("[X] OPTIONS")
	# First minutes: a small controls reminder in the top-right corner.
	if int(GameState.chapter) == 1 and float(GameState.play_time) < 40.0 and room_id == "ruins_entrance":
		hud.set_hint("ARROWS / WASD: MOVE (ZQSD too)    Z / ENTER: TALK, CONFIRM    X: OPTIONS")
	else:
		hud.set_hint("")

	# Options (X / Escape) when nothing is close enough to talk to.
	if nearest.is_empty() and Input.is_action_just_pressed("cancel") and options != null:
		options.open_menu()
		return

	if not nearest.is_empty() and Input.is_action_just_pressed("interact"):
		_interact(nearest)


func _update_steps(delta: float) -> void:
	_step_cooldown = maxf(0.0, _step_cooldown - delta)
	if player == null:
		return
	var moved := player.position.distance_to(_last_step_pos)
	if moved > 0.6:
		_step_dist += moved
		_last_step_pos = player.position
		if _step_dist >= 34.0 and _step_cooldown <= 0.0:
			_step_dist = 0.0
			_step_cooldown = 0.22
			Audio.play_sfx("step", -14.0)
	else:
		_step_dist = 0.0
		_last_step_pos = player.position


func _update_encounters(delta: float) -> void:
	# Pass P2: no monster stands in the room; walking triggers them. Nothing in
	# story rooms, houses, shops or New Home (Encounters.zone_for_room), nor on a
	# puzzle tray that is still being solved.
	if not GameState.encounters_enabled:
		return
	if _enc_grace > 0.0:
		_enc_grace = maxf(0.0, _enc_grace - delta)
		_enc_last = player.position
		return
	var zone := Encounters.zone_for_room(room_id)
	if zone == "" or (not puzzle.is_empty() and not _puzzle_solved()):
		_enc_left = -1.0
		_enc_last = player.position
		return
	var moved := player.position.distance_to(_enc_last)
	_enc_last = player.position
	if moved > 0.5 and moved < 40.0:
		_enc_advance(moved)


func _enc_advance(moved: float) -> void:
	var zone := Encounters.zone_for_room(room_id)
	if zone == "" or Encounters.rate(zone) <= 0.0:
		_enc_left = -1.0
		return
	if _enc_left < 0.0:
		_enc_left = Encounters.next_walk(_enc_rng)
		return
	_enc_left -= moved
	if _enc_left > 0.0:
		return
	_enc_left = Encounters.next_walk(_enc_rng)
	if _enc_rng.randf() >= Encounters.rate(zone):
		return
	_start_encounter(zone)


func _start_encounter(zone: String) -> void:
	var enemy_id := Encounters.pick(zone, _enc_rng, GameState.recent_monsters())
	if enemy_id == "":
		return
	GameState.note_encounter(room_id, enemy_id)
	# Where to put the player back after the battle (same spot, like Undertale).
	GameState.set_flag("enc_pos", {"room": room_id, "x": player.position.x, "y": player.position.y})
	busy = true
	player.can_move = false
	_enc_left = -1.0
	battle_requested.emit(enemy_id, "")


func _sync_spared_npcs() -> void:
	for n in room.get("npcs", []):
		if n.has("battle") and GameState.has_helped(str(n.id)) and not renderer.npc_offset.has(str(n.id)):
			_rebuild_colliders()
			_build_interactables()
			return


func _interact(target: Dictionary) -> void:
	if busy or transitioning:
		return
	busy = true
	player.can_move = false
	match str(target.kind):
		"save":
			await save_panel.open(player.position)
		"echo":
			await _do_echo(target.data)
		"item":
			await _do_item(target.data)
		"npc":
			await _do_npc(target.data)
		"frisk":
			await _do_frisk()
		"puzzle":
			await _do_puzzle(target)
		"gate":
			await _do_gate(target)
	busy = false
	player.can_move = true


# ------------------------------------------------------------------ puzzles

func _check_plates() -> void:
	if str(puzzle.get("type", "")) != "runes" and str(puzzle.get("type", "")) != "lanterns":
		return
	if str(puzzle.get("type", "")) == "runes" and not _puzzle_solved():
		var plates: Array = puzzle.get("plates", [])
		var on: Array = puzzle_state.get("on", [false, false, false])
		var changed := false
		for i in plates.size():
			if not bool(on[i]) and player.position.distance_to(plates[i]) < 20.0:
				on[i] = true
				changed = true
				Audio.play_sfx("select")
				Glitch.pulse(0.25, 0.3)
				SaveConflict.stability_add(1.5)
		if changed:
			puzzle_state["on"] = on
			var all_on := true
			for v in on:
				if not bool(v):
					all_on = false
			if all_on:
				_solve_puzzle()


func _do_puzzle(target: Dictionary) -> void:
	if _puzzle_solved():
		return
	var id := str(target.data.get("chime", ""))
	match str(puzzle.get("type", "")):
		"lanterns":
			var idx := int(target.data.get("index", 0))
			var on: Array = puzzle_state.get("on", [0, 0, 0])
			for k in [idx - 1, idx, idx + 1]:
				if k >= 0 and k < on.size():
					on[k] = 1 - int(on[k])
			puzzle_state["on"] = on
			Audio.play_sfx("select")
			Glitch.pulse(0.3, 0.35)
			var target_arr: Array = puzzle.get("target", [1, 1, 1])
			var ok := true
			for k in target_arr.size():
				if int(on[k]) != int(target_arr[k]):
					ok = false
			if ok:
				await _solve_puzzle()
		"chimes":
			var seq: Array = puzzle_state.get("seq", [])
			var order: Array = puzzle.get("order", [])
			seq.append(id)
			var prefix_ok := true
			for k in seq.size():
				if k >= order.size() or str(seq[k]) != str(order[k]):
					prefix_ok = false
					break
			if not prefix_ok:
				Audio.play_sfx("glitch")
				Glitch.pulse(0.5, 0.5)
				puzzle_state["seq"] = []
			else:
				Audio.play_sfx("select")
				puzzle_state["seq"] = seq
				if seq.size() == order.size():
					await _solve_puzzle()
		"code":
			if not GameState.has_helped("vegetoid_hotland"):
				await Dialog.say([{"text": str(puzzle.get("locked_line", "The keypad is blocked.")), "effect": "none"}])
				return
			puzzle_state["active"] = true
			puzzle_state["cursor"] = 0
			puzzle_state["msg"] = ""
			puzzle_state["digits"] = [0, 0, 0]


func _do_gate(target: Dictionary) -> void:
	var flag := str(target.data.get("gate", ""))
	if flag == "" or GameState.get_flag(flag, false):
		return
	Audio.play_sfx("glitch")
	Glitch.pulse(0.4, 0.5)
	await Dialog.say([
		{"text": str(puzzle.get("title", "THE WAY IS SEALED")) + ".", "effect": "glitch"},
		{"text": str(puzzle.get("hint", "Something in this room still waits.")), "effect": "none"},
	])


func _code_input_frame() -> void:
	if Input.is_action_just_pressed("move_left"):
		_code_input("left")
	elif Input.is_action_just_pressed("move_right"):
		_code_input("right")
	elif Input.is_action_just_pressed("move_up"):
		_code_input("up")
	elif Input.is_action_just_pressed("move_down"):
		_code_input("down")
	elif Input.is_action_just_pressed("interact"):
		_code_input("interact")
	elif Input.is_action_just_pressed("cancel"):
		_code_input("cancel")


func _code_input(action: String) -> void:
	if not bool(puzzle_state.get("active", false)):
		return
	var digits: Array = puzzle_state.get("digits", [0, 0, 0])
	var cursor := int(puzzle_state.get("cursor", 0))
	var maxd := int(puzzle_state.get("digits_n", 6))
	match action:
		"left":
			puzzle_state["cursor"] = (cursor - 1 + digits.size()) % digits.size()
			Audio.play_sfx("select")
		"right":
			puzzle_state["cursor"] = (cursor + 1) % digits.size()
			Audio.play_sfx("select")
		"up":
			digits[cursor] = (int(digits[cursor]) + 1) % maxd
			puzzle_state["digits"] = digits
			puzzle_state["msg"] = ""
			Audio.play_sfx("select")
		"down":
			digits[cursor] = (int(digits[cursor]) - 1 + maxd) % maxd
			puzzle_state["digits"] = digits
			puzzle_state["msg"] = ""
			Audio.play_sfx("select")
		"interact":
			var code: Array = puzzle.get("code", [])
			var ok := code.size() == digits.size()
			if ok:
				for k in code.size():
					if int(digits[k]) != int(code[k]):
						ok = false
			if ok:
				puzzle_state["active"] = false
				_solve_puzzle()
			else:
				puzzle_state["msg"] = "ACCESS DENIED"
				puzzle_state["digits"] = [0, 0, 0]
				puzzle_state["cursor"] = 0
				Audio.play_sfx("glitch")
				Glitch.pulse(0.5, 0.5)
		"cancel":
			puzzle_state["active"] = false
			Audio.play_sfx("confirm")


func _solve_puzzle() -> void:
	var flag := str(puzzle.get("flag", ""))
	if flag == "" or GameState.get_flag(flag, false):
		return
	GameState.set_flag(flag)
	Audio.play_sfx("confirm")
	Glitch.pulse(0.8, 0.9)
	SaveConflict.stability_add(5.0)
	_rebuild_colliders()
	_build_interactables()
	SaveConflict.persist_state(player.position)
	await Dialog.say(puzzle.get("solved_lines", [{"text": "The seal breaks.", "effect": "none"}]))


# ------------------------------------------------------------------ interactions

func _do_echo(e: Dictionary) -> void:
	var first := not GameState.has_echo(str(e.id))
	if first:
		GameState.mark_echo(str(e.id))
		SaveConflict.stability_add(4.0 if str(e.get("kind", "rift")) == "flower" else 6.0)
	current_echo_id = str(e.id)
	renderer.echo_ghost = e
	renderer.echo_t = 0.0
	Glitch.pulse(0.85, 1.1)
	Glitch.boost(0.22)
	Audio.play_sfx("glitch")
	await Dialog.say(e.get("lines", []), {"speed": 36.0})
	current_echo_id = ""
	renderer.echo_ghost = {}
	SaveConflict.set_frisk_pressure(0.0)
	if first:
		SaveConflict.persist_state(player.position)


func _do_item(it: Dictionary) -> void:
	await Dialog.say(it.get("lines", []))
	GameState.set_flag("item_" + str(it.id))
	renderer.item_taken[str(it.id)] = true
	GameState.add_item(str(it.name))
	SaveConflict.stability_add(2.0)
	SaveConflict.persist_state(player.position)
	_build_interactables()


func _do_npc(n: Dictionary) -> void:
	if str(n.get("special", "")) == "sans":
		if not GameState.get_flag("sans_talked"):
			await Dialog.say(Story.SANS_LINES)
			GameState.set_flag("sans_talked")
			GameState.mark_helped("sans")
			SaveConflict.stability_add(12.0)
			SaveConflict.persist_state(player.position)
		else:
			await Dialog.say(Story.NPC_AGAIN["sans"])
		return
	var npc_id := str(n.id)
	var seen_key := npc_id + "_seen"
	if n.has("battle"):
		if GameState.has_helped(npc_id):
			if GameState.get_flag(seen_key) and Story.NPC_AGAIN.has(npc_id):
				await Dialog.say(Story.NPC_AGAIN[npc_id])
			else:
				await Dialog.say(n.get("helped_dialog", [{"text": "The monster seems calmer now.", "effect": "none"}]))
			GameState.set_flag(seen_key)
		else:
			await Dialog.say(n.get("dialog", []))
			GameState.set_flag(seen_key)
			# Do not move the respawn here: a death goes back to the last SAVE.
			busy = false
			player.can_move = true
			battle_requested.emit(str(n.battle), npc_id)
		return
	# Scarf, Frisk's will, generic NPCs. A second talk never repeats the first speech.
	if GameState.get_flag(seen_key) and Story.NPC_AGAIN.has(npc_id):
		await Dialog.say(Story.NPC_AGAIN[npc_id])
	else:
		await Dialog.say(n.get("dialog", []))
	# Frisk's will reacts to the Frisk proximity: calm down after the talk.
	if str(n.get("drawn", "")) == "frisk_will":
		current_echo_id = ""
		SaveConflict.set_frisk_pressure(0.0)
		Glitch.pulse(0.4, 0.5)
	if not GameState.get_flag(str(n.id) + "_seen"):
		GameState.set_flag(str(n.id) + "_seen")
		if str(n.id) == "scarf":
			GameState.set_flag("scarf_seen")
			SaveConflict.stability_add(6.0)
		else:
			SaveConflict.stability_add(float(n.get("stability", 3.0)))
		SaveConflict.persist_state(player.position)


func _do_frisk() -> void:
	await Dialog.say(Story.FRISK_BOSS_LINES)
	SaveConflict.update_checkpoint("boss", "corridor", player.position, 1)
	busy = false
	player.can_move = true
	boss_requested.emit()


func _flee_npc(n: Dictionary) -> void:
	_fleeing = true
	busy = true
	player.can_move = false
	await Dialog.say(n.get("dialog", []))
	GameState.set_flag("mk_fled")
	renderer.npc_gone[str(n.id)] = true
	_rebuild_colliders()
	_build_interactables()
	SaveConflict.stability_add(2.0)
	Audio.play_sfx("select")
	busy = false
	player.can_move = true
	_fleeing = false


func _play_ambient(n: Dictionary) -> void:
	if busy or Dialog.active:
		return
	busy = true
	player.can_move = false
	Audio.play_sfx("glitch")
	Glitch.pulse(0.35, 0.4)
	await Dialog.say(n.get("repeat_ambient", []), {"speed": 26.0})
	busy = false
	player.can_move = true


func _travel(ex: Dictionary) -> void:
	if transitioning:
		return
	var gate := str(ex.get("gate", ""))
	if gate != "" and not GameState.get_flag(gate, false):
		# Should not happen (barrier), but never let a sealed exit pass.
		if _gate_msg_cooldown <= 0.0:
			_gate_msg_cooldown = 2.0
			Audio.play_sfx("glitch")
		return
	transitioning = true
	player.can_move = false
	Audio.play_sfx("confirm")
	var tw := create_tween()
	tw.tween_property(fade_rect, "modulate:a", 1.0, 0.28)
	await tw.finished
	if OS.get_cmdline_user_args().has("--wt-dbg"):
		print("[travel] ", room_id, " -> ", ex.to, " at ", ex.spawn, " from ", player.position)
	enter_room(str(ex.to), ex.spawn)
	var tw2 := create_tween()
	tw2.tween_property(fade_rect, "modulate:a", 0.0, 0.28)
	await tw2.finished
	transitioning = false


# ----------------------------------------------------------- debug / tests

func debug_interact(id: String) -> void:
	for it in interactables:
		if str(it.id) == id:
			_interact(it)
			return


func debug_close_overlays() -> void:
	if save_panel.is_open:
		save_panel.close()
	if options != null and options.open:
		options.close_menu()
	if dialog_box.active:
		dialog_box.advance()


func debug_skip_busy() -> void:
	busy = false
	_fleeing = false
	player.can_move = true


func debug_press(action: String) -> void:
	_code_input(action)


func debug_check_plates() -> void:
	_check_plates()


func debug_rebuild() -> void:
	_rebuild_colliders()
	_build_interactables()


func debug_enc_walk(px: float) -> void:
	# Tests: advance the real encounter walk counter by `px` pixels.
	_enc_advance(px)
