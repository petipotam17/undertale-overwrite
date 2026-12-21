extends Node2D
## Overworld controller: room loading, collisions, interactions, timeline echoes,
## unstable save points, Frisk proximity corruption and chapter transitions.

signal battle_requested(enemy_id: String, npc_id: String)
signal boss_requested
signal title_requested

var initial_room := "ruins_entry"
var initial_spawn := Vector2(320, 92)

var room: Dictionary = {}
var room_id := ""
var player: CharacterBody2D
var renderer: RoomRenderer
var walls_body: StaticBody2D
var camera: Camera2D
var hud: Control
var dialog_box: Control
var save_panel: Control
var fade_rect: ColorRect

var interactables: Array = []
var nearest: Dictionary = {}
var busy := false
var transitioning := false
var current_echo_id := ""
var ambient_cooldown := 2.5
var _shown_chapter := -1
var _fleeing := false
var _ready_done := false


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
	GameState.current_room = id
	GameState.chapter = int(room.chapter)

	renderer.set_room(room)
	renderer.npc_gone = {"mk_flee": bool(GameState.get_flag("mk_fled", false))}
	renderer.item_taken = {}
	for it in room.get("items", []):
		renderer.item_taken[str(it.id)] = bool(GameState.get_flag("item_" + str(it.id), false))

	player.position = spawn
	player.set_facing("right" if id == "corridor" else "down")
	save_panel.close()
	_rebuild_colliders()
	_build_interactables()
	nearest = {}
	hud.set_prompt("")

	var ch := int(room.chapter)
	var meta: Dictionary = Story.CHAPTERS.get(ch, {})
	if _shown_chapter != ch:
		_shown_chapter = ch
		hud.show_banner(str(meta.get("roman", "")), str(meta.get("title", "")), str(meta.get("subtitle", "")))
	Audio.play_music(str(meta.get("music", "ruins")))

	# Chapter entry / travel is an automatic checkpoint (also written to disk).
	SaveConflict.update_checkpoint("overworld", id, spawn)
	_run_room_events()


func _rebuild_colliders() -> void:
	for c in walls_body.get_children():
		c.queue_free()
	for wr in room.get("walls", []):
		var r: Rect2 = wr
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = r.size
		shape.shape = rect
		shape.position = r.position + r.size * 0.5
		walls_body.add_child(shape)
	for n in room.get("npcs", []):
		if renderer.npc_gone.get(n.id, false):
			continue
		if n.has("drawn") or str(n.get("id", "")) == "scarf" or n.get("flee", false):
			continue
		var ns := CollisionShape2D.new()
		var nr := RectangleShape2D.new()
		nr.size = Vector2(20, 12)
		ns.shape = nr
		ns.position = n.pos + Vector2(0, -6)
		walls_body.add_child(ns)


func _build_interactables() -> void:
	interactables.clear()
	for n in room.get("npcs", []):
		if renderer.npc_gone.get(n.id, false):
			continue
		interactables.append({"kind": "npc", "id": str(n.id), "pos": n.pos, "label": "TALK", "data": n})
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


func _run_room_events() -> void:
	# First-time narration for a chapter.
	var lines: Array = []
	if room_id == "ruins_entry" and not GameState.get_flag("intro_ruins"):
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
		return [
			{"text": str(enemy.get("kill_line", "* ...")), "effect": "none"},
			{"text": "The dust settles. The timeline grows colder.", "effect": "none"},
		]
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


func _process(delta: float) -> void:
	if not _ready_done:
		return
	if busy or transitioning or Dialog.active or save_panel.is_open:
		player.can_move = false
		_update_pressure()
		return
	player.can_move = true
	_update_pressure()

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

	# Exits (walk-in zones).
	for ex in room.get("exits", []):
		var er: Rect2 = ex.rect
		if er.has_point(player.position):
			_travel(ex)
			return

	# Nearest interactable.
	nearest = {}
	var best := 50.0
	for it in interactables:
		var d: float = player.position.distance_to(it.pos)
		var limit := 78.0 if str(it.kind) == "frisk" else 50.0
		if d < limit and d < best:
			best = d
			nearest = it
	if not nearest.is_empty():
		hud.set_prompt("[Z] " + str(nearest.label))
	else:
		hud.set_prompt("")

	if not nearest.is_empty() and Input.is_action_just_pressed("interact"):
		_interact(nearest)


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
	busy = false
	player.can_move = true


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
		SaveConflict.update_checkpoint("overworld", room_id, player.position)


func _do_item(it: Dictionary) -> void:
	await Dialog.say(it.get("lines", []))
	GameState.set_flag("item_" + str(it.id))
	renderer.item_taken[str(it.id)] = true
	GameState.add_item(str(it.name))
	SaveConflict.stability_add(2.0)
	SaveConflict.update_checkpoint("overworld", room_id, player.position)
	_build_interactables()


func _do_npc(n: Dictionary) -> void:
	if str(n.get("special", "")) == "sans":
		if not GameState.get_flag("sans_talked"):
			await Dialog.say(Story.SANS_LINES)
			GameState.set_flag("sans_talked")
			GameState.mark_helped("sans")
			SaveConflict.stability_add(12.0)
			SaveConflict.update_checkpoint("overworld", room_id, player.position)
		else:
			await Dialog.say([{"text": "sans: take care of yourself, kid. ...or don't. i'm not your brother.", "portrait": "sans_blink", "speaker": "SANS", "effect": "none"}])
		return
	if n.has("battle"):
		if GameState.has_helped(str(n.id)):
			await Dialog.say(n.get("helped_dialog", [{"text": "They seem calmer now.", "effect": "none"}]))
		else:
			await Dialog.say(n.get("dialog", []))
			SaveConflict.update_checkpoint("overworld", room_id, player.position)
			busy = false
			player.can_move = true
			battle_requested.emit(str(n.battle), str(n.id))
		return
	# Scarf, Frisk's will, generic NPCs.
	await Dialog.say(n.get("dialog", []))
	if not GameState.get_flag(str(n.id) + "_seen"):
		GameState.set_flag(str(n.id) + "_seen")
		if str(n.id) == "scarf":
			GameState.set_flag("scarf_seen")
			SaveConflict.stability_add(6.0)
		else:
			SaveConflict.stability_add(3.0)
		SaveConflict.update_checkpoint("overworld", room_id, player.position)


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
	transitioning = true
	player.can_move = false
	Audio.play_sfx("confirm")
	var tw := create_tween()
	tw.tween_property(fade_rect, "modulate:a", 1.0, 0.28)
	await tw.finished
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
	if dialog_box.active:
		dialog_box.advance()


func debug_skip_busy() -> void:
	busy = false
	_fleeing = false
	player.can_move = true
