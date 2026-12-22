extends Node2D
## Classic Undertale-style battle: dynamic box, red soul, FIGHT (critical timing),
## ACT (with exclusive OVERWRITE), ITEM, MERCY, i-frames and erratic memory attacks.

signal finished(result: Dictionary)

const BOX_FULL := Rect2(32, 250, 576, 140)
const BOX_TARGET := Rect2(32, 286, 576, 104)
const BUTTON_X := [30.0, 185.0, 345.0, 500.0]
const BUTTON_Y := 414.0
const MENU_LABELS := ["FIGHT", "ACT", "ITEM", "MERCY"]
const MENU_TEXTURES := [
	["spr_fightbt_0.png", "spr_fightbt_1.png"],
	["spr_actbt_center_0.png", "spr_actbt_center_1.png"],
	["spr_itembt_0.png", "spr_itembt_1.png"],
	["spr_sparebt_0.png", "spr_sparebt_1.png"],
]
## Pass P2: monster animation and box text (typewriter) settings.
const ANIM_FPS := 3.0      # idle frame swap (2 frames, like the Frisk boss limbs)
const TYPE_SPEED := 42.0   # characters per second in the battle box
const INTRO_TIME := 0.45   # summon animation (slide in + fade)
const MAX_ENEMY_H := 200   # monster zone height: fits above the name/HP strip (Frisk boss is 292 px)

enum State { INTRO, MENU, ACT_SUB, ITEM_SUB, MERCY_SUB, FIGHT_AIM, ATTACK_ANIM, RESULT, ENEMY_TALK, ENEMY_ATTACK, WIN, LOSE }

var enemy_id := "froggit_survivor"
var npc_id := ""
var enemy: Dictionary = {}
var enemy_hp := 40
var enemy_max_hp := 40
var enemy_calmed := false
var enemy_resolve := 0
var spares_needed := 2
var enemy_sprite_tex: Texture2D
var enemy_sprite2_tex: Texture2D
## Pass P2: the idle frames of this monster (original / recolored sprites).
var enemy_frames: Array = []
var anim_t := 0.0
var intro_t := 0.0
var type_t := 0.0
var _shown_src := ""
var enemy_flash := 0.0
var enemy_shake := 0.0

var state: int = State.INTRO
var state_time := 0.0
var time := 0.0
var box := BOX_FULL
var box_target := BOX_FULL
var soul_pos := Vector2(320, 330)
var soul_visible := false
var invuln := 0.0
var hurt_flash := 0.0
var shake_screen := 0.0
var bullets: Array = []
var menu_index := 0
var sub_index := 0
var sub_items: Array = []
var sub_title := ""
var aim_x := 40.0
var aim_done := false
var attack_name := ""
var attack_time := 0.0
var attack_duration := 7.0
var spawn_timer := 0.0
var wave_index := 0
var attack_count := 0
var line_text := ""
var damage_number := ""
var damage_number_pos := Vector2(320, 140)
var damage_number_time := 0.0
var result_outcome := ""
var rng := RandomNumberGenerator.new()
var _last_attack_line := ""
var debug_no_attacks := false


func _ready() -> void:
	rng.seed = hash(enemy_id) + 7
	enemy = Enemies.get_enemy(enemy_id)
	if enemy.is_empty():
		enemy = Enemies.get_enemy("froggit_survivor")
	enemy_hp = int(enemy.get("hp", 40))
	spares_needed = maxi(1, int(enemy.get("spares_needed", 2)))
	enemy_resolve = 0
	enemy_max_hp = enemy_hp
	enemy_sprite_tex = UiKit.tex(str(enemy.get("sprite", "")))
	enemy_sprite2_tex = UiKit.tex(str(enemy.get("sprite2", "")))
	for t in [enemy_sprite_tex, enemy_sprite2_tex]:
		if t != null and not enemy_frames.has(t):
			enemy_frames.append(t)
	line_text = str(enemy.get("intro", "* Something blocks the way."))
	Audio.play_sfx("encounter")
	Glitch.pulse(0.5, 0.5)
	_run_battle()


func _run_battle() -> void:
	# Intro line.
	state = State.INTRO
	await _wait(1.5)
	# Main loop: player turn -> resolve -> enemy turn.
	while result_outcome == "":
		var action: Dictionary = await _player_turn()
		if action.is_empty():
			continue
		var res: Dictionary = await _resolve_action(action)
		if res.has("outcome"):
			result_outcome = str(res.outcome)
			break
		if bool(res.get("skip_enemy", false)):
			continue
		await _enemy_turn()
		if GameState.hp <= 0:
			result_outcome = "dead"
			break
	await _finish(result_outcome)


func _wait(seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		await get_tree().process_frame
		t += get_process_delta_time()


func _wait_confirm(seconds: float, allow_confirm: bool = true) -> void:
	# Pass P2: the text is written out (typewriter), then Z finishes the writing,
	# a second Z closes the line; without Z the line closes on its own.
	var t := 0.0
	var total := seconds + float(line_text.length()) / TYPE_SPEED
	var full_since := -1.0
	while t < total:
		await get_tree().process_frame
		t += get_process_delta_time()
		if _typing():
			full_since = -1.0
		elif full_since < 0.0:
			full_since = t
		if not allow_confirm or not Input.is_action_just_pressed("interact"):
			continue
		if _typing():
			type_t = 999.0
			continue
		if full_since >= 0.0 and t - full_since < 0.12:
			continue
		break


func _typing() -> bool:
	return int(type_t * TYPE_SPEED) < line_text.length()


func _visible_line() -> String:
	var n := int(type_t * TYPE_SPEED)
	if n >= line_text.length():
		return line_text
	return line_text.substr(0, maxi(0, n))


# ------------------------------------------------------------- player turn

func _player_turn() -> Dictionary:
	state = State.MENU
	menu_index = 0
	sub_index = 0
	line_text = ""
	if enemy_calmed:
		line_text = "* %s is calm. You can SPARE it now." % str(enemy.get("name", "The monster"))
	while true:
		await get_tree().process_frame
		if Input.is_action_just_pressed("move_left"):
			menu_index = (menu_index - 1 + MENU_LABELS.size()) % MENU_LABELS.size()
			Audio.play_sfx("select")
		if Input.is_action_just_pressed("move_right"):
			menu_index = (menu_index + 1) % MENU_LABELS.size()
			Audio.play_sfx("select")
		if Input.is_action_just_pressed("interact"):
			Audio.play_sfx("confirm")
			match menu_index:
				0:
					return {"type": "fight"}
				1:
					var a: Dictionary = await _submenu_act()
					if not a.is_empty():
						return a
				2:
					var b: Dictionary = await _submenu_item()
					if not b.is_empty():
						return b
				3:
					var c: Dictionary = await _submenu_mercy()
					if not c.is_empty():
						return c
			state = State.MENU
			line_text = ("* %s is calm. You can SPARE it now." % str(enemy.get("name", "The monster"))) if enemy_calmed else ""
		queue_redraw()
	return {}


func _submenu_act() -> Dictionary:
	state = State.ACT_SUB
	line_text = ""
	sub_title = "ACT"
	sub_items = ["Check", "Talk", "OVERWRITE"]
	for extra in enemy.get("acts", []):
		if not sub_items.has(extra):
			sub_items.append(extra)
	var picked: Dictionary = await _submenu_loop()
	if picked.is_empty():
		return {}
	sub_title = ""
	Audio.play_sfx("confirm")
	line_text = ""
	return {"type": "act", "id": str(picked.id)}


func _submenu_item() -> Dictionary:
	state = State.ITEM_SUB
	line_text = ""
	sub_title = "ITEM"
	sub_items = GameState.items.duplicate()
	sub_items.append("BACK")
	var picked: Dictionary = await _submenu_loop()
	if picked.is_empty() or str(picked.id) == "BACK":
		sub_title = ""
		return {}
	sub_title = ""
	return {"type": "item", "index": int(picked.id)}


func _submenu_mercy() -> Dictionary:
	state = State.MERCY_SUB
	line_text = ""
	sub_title = "MERCY"
	sub_items = ["Spare", "Flee"]
	var picked: Dictionary = await _submenu_loop()
	if picked.is_empty():
		return {}
	sub_title = ""
	return {"type": "mercy", "id": str(picked.id)}


func _submenu_loop() -> Dictionary:
	sub_index = 0
	while true:
		await get_tree().process_frame
		if Input.is_action_just_pressed("move_up"):
			sub_index = (sub_index - 1 + sub_items.size()) % sub_items.size()
			Audio.play_sfx("select")
		if Input.is_action_just_pressed("move_down"):
			sub_index = (sub_index + 1) % sub_items.size()
			Audio.play_sfx("select")
		if Input.is_action_just_pressed("interact"):
			Audio.play_sfx("confirm")
			return {"id": sub_items[sub_index]}
		if Input.is_action_just_pressed("cancel"):
			Audio.play_sfx("cancel")
			return {}
		queue_redraw()
	return {}


func _resolve_action(action: Dictionary) -> Dictionary:
	var type := str(action.get("type", ""))
	if type == "fight":
		var aim: Dictionary = await _do_fight_minigame()
		var dmg := int(aim.damage)
		_damage_enemy(dmg)
		line_text = ("* PERFECT! %d damage." % dmg) if bool(aim.get("crit", false)) else ("* %s. %d damage." % [str(aim.get("grade", "GOOD")), dmg])
		state = State.RESULT
		await _wait(0.55)
		if enemy_hp <= 0:
			return {"outcome": "kill"}
		return {}
	if type == "act":
		var id := str(action.get("id", ""))
		match id:
			"Check":
				line_text = str(enemy.get("check", "* You look closely."))
				state = State.RESULT
				await _wait_confirm(2.2)
				return {}
			"Talk":
				var talks: Array = enemy.get("talk", ["The monster does not answer."])
				line_text = str(talks[rng.randi() % talks.size()])
				var calmed_now := _act_progress()
				if calmed_now:
					line_text += "  It is ready to be SPARED now."
				state = State.RESULT
				await _wait_confirm(1.9)
				return {"skip_enemy": true} if calmed_now else {}
			"OVERWRITE":
				enemy_calmed = true
				SaveConflict.suppress(9.0)
				SaveConflict.stability_add(8.0)
				Glitch.pulse(0.9, 0.6)
				Audio.play_sfx("overwrite")
				line_text = str(enemy.get("overwrite_line", "* You overwrite the pain."))
				state = State.RESULT
				await _wait_confirm(2.2)
				return {"skip_enemy": true}
			_:
				var act_lines: Dictionary = enemy.get("act_lines", {})
				if act_lines.has(id):
					line_text = str(act_lines[id])
					Audio.play_sfx("select")
					var calmed_act := _act_progress()
					if calmed_act:
						line_text += "  It is ready to be SPARED now."
					state = State.RESULT
					await _wait_confirm(2.0)
					return {"skip_enemy": true} if calmed_act else {}
				line_text = "* Nothing happens."
				state = State.RESULT
				await _wait_confirm(1.0)
				return {}
	if type == "item":
		var idx := int(action.get("index", -1))
		var res: Dictionary = GameState.use_item(idx)
		if bool(res.ok):
			Audio.play_sfx("heal")
			line_text = "* You used the %s. Recovered %d HP." % [str(res.item), int(res.healed)]
		else:
			line_text = "* You have nothing to use."
		state = State.RESULT
		await _wait_confirm(1.5)
		return {}
	if type == "mercy":
		var id2 := str(action.get("id", ""))
		if id2 == "Spare":
			if enemy_calmed:
				return {"outcome": "spare"}
			var left_spare := maxi(1, spares_needed - enemy_resolve)
			line_text = "* %s is not ready to be spared yet. Keep using ACT. (%d more)" % [str(enemy.get("name", "The monster")), left_spare]
			Audio.play_sfx("cancel")
			state = State.RESULT
			await _wait_confirm(1.8)
			return {}
		elif id2 == "Flee":
			result_outcome = ""
			line_text = "* You ran away."
			state = State.RESULT
			await _wait_confirm(0.8)
			return {"outcome": "flee"}
	return {}


func _act_progress() -> bool:
	# Reluctant monsters need several acts before MERCY > Spare accepts them.
	enemy_resolve += 1
	if enemy_resolve >= spares_needed and not enemy_calmed:
		enemy_calmed = true
		Audio.play_sfx("spare", -10.0)
		return true
	return false


func _do_fight_minigame() -> Dictionary:
	state = State.FIGHT_AIM
	box_target = BOX_TARGET
	aim_x = 44.0
	aim_done = false
	line_text = ""
	# Sweep the white line. Press Z near the centre for a critical hit.
	var pressed := false
	while true:
		await get_tree().process_frame
		aim_x += 520.0 * get_process_delta_time()
		if Input.is_action_just_pressed("interact"):
			pressed = true
			break
		if aim_x >= 596.0:
			aim_x = 596.0
			break
	var dist := absf(aim_x - 320.0)
	var acc := clampf(1.0 - dist / 276.0, 0.0, 1.0)
	var mult := 0.6 + acc * 1.4
	var crit := pressed and dist < 22.0
	if crit:
		mult *= 1.8
	var dmg := maxi(1, int(round(8.0 * mult)))
	if crit:
		Audio.play_sfx("slash")
		Glitch.pulse(0.8, 0.4)
	else:
		Audio.play_sfx("slash", -8.0)
	state = State.ATTACK_ANIM
	box_target = BOX_FULL
	await _wait(0.25)
	var grade := "PERFECT" if crit else ("GOOD" if pressed else "MISS")
	return {"damage": dmg, "crit": crit, "grade": grade}


func _damage_enemy(dmg: int) -> void:
	enemy_hp = maxi(0, enemy_hp - dmg)
	enemy_flash = 0.25
	enemy_shake = 0.25
	damage_number = str(dmg)
	damage_number_pos = Vector2(320, 146)
	damage_number_time = 0.9
	Audio.play_sfx("hit")
	Glitch.pulse(0.45, 0.25)


# -------------------------------------------------------------- enemy turn

func _enemy_turn() -> void:
	box_target = BOX_FULL
	if enemy_calmed:
		state = State.ENEMY_TALK
		line_text = "* The monster breathes. It is not attacking."
		await _wait_confirm(1.0)
		return
	state = State.ENEMY_TALK
	var attacks: Array = enemy.get("attacks", ["wobble"])
	attack_name = str(attacks[attack_count % attacks.size()])
	var lines: Array = enemy.get("attack_lines", ["The memories lash out."])
	var al := str(lines[rng.randi() % lines.size()])
	if al == _last_attack_line and lines.size() > 1:
		al = str(lines[(lines.find(al) + 1) % lines.size()])
	_last_attack_line = al
	line_text = "* " + al
	attack_count += 1
	await _wait_confirm(1.35)
	# Pass P2: the box is empty while the soul dodges (the line was read).
	line_text = ""

	# Attack phase.
	state = State.ENEMY_ATTACK
	attack_duration = float(enemy.get("attack_duration", 7.0))
	attack_time = 0.0
	# Reaction time: the first bullet only comes after 0.9 s, so the player has
	# time to see the box, find the soul and move.
	spawn_timer = 0.9
	wave_index = 0
	bullets.clear()
	soul_pos = Vector2(320, box.position.y + box.size.y * 0.5)
	soul_visible = true
	invuln = 0.8
	while attack_time < attack_duration and GameState.hp > 0:
		await get_tree().process_frame
	bullets.clear()
	soul_visible = false
	if GameState.hp > 0:
		state = State.RESULT
		await _wait(0.25)


func _update_attack(delta: float) -> void:
	attack_time += delta
	# Soul movement inside the box.
	var v := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	soul_pos += v * 155.0 * delta
	var inset := 12.0
	soul_pos.x = clampf(soul_pos.x, box.position.x + inset, box.end.x - inset)
	soul_pos.y = clampf(soul_pos.y, box.position.y + inset, box.end.y - inset)

	spawn_timer -= delta
	if debug_no_attacks:
		spawn_timer = 999.0
	if spawn_timer <= 0.0:
		match attack_name:
			"wobble":
				_spawn_wobble()
				spawn_timer = 0.62
			"tears":
				_spawn_tears()
				spawn_timer = 0.38
			"slash_memory":
				_spawn_slash_memory()
				spawn_timer = 1.25
			"flutter":
				_spawn_flutter()
				spawn_timer = 0.46
			"flies":
				_spawn_flies()
				spawn_timer = 0.9
			"hop":
				_spawn_hop()
				spawn_timer = 0.78
			"steps":
				_spawn_steps()
				spawn_timer = 0.62
			"roots":
				_spawn_roots()
				spawn_timer = 1.05
			"bubbles":
				_spawn_bubbles()
				spawn_timer = 0.55
			_:
				_spawn_wobble()
				spawn_timer = 0.55

	# Update bullets.
	var i := bullets.size() - 1
	while i >= 0:
		var b: Dictionary = bullets[i]
		b.life -= delta
		if float(b.wob) != 0.0:
			# The wobble base travels with the bullet's own vertical speed, so a bullet
			# that falls while wobbling still falls (flutter) and a rising one rises (bubbles).
			b.base.y += float(b.vel.y) * delta
		b.pos += b.vel * delta
		if float(b.wob) != 0.0:
			b.pos.y = b.base.y + sin(attack_time * float(b.wob_freq) + float(b.phase)) * float(b.wob)
		match str(b.kind):
			"warn":
				if b.life <= 0.0:
					b.kind = "slash"
					b.life = 0.22
					b.max_life = 0.22
					Audio.play_sfx("slash", -8.0)
			"slash":
				if b.life <= 0.0:
					bullets.remove_at(i)
					i -= 1
					continue
		var out_of_bounds := false
		if str(b.kind) != "warn" and str(b.kind) != "slash":
			if b.pos.x < box.position.x - 40 or b.pos.x > box.end.x + 40 or b.pos.y < box.position.y - 40 or b.pos.y > box.end.y + 40:
				out_of_bounds = true
		if out_of_bounds or b.life <= 0.0:
			bullets.remove_at(i)
			i -= 1
			continue
		# Collision with the soul.
		if str(b.kind) == "rect" or str(b.kind) == "circle" or str(b.kind) == "slash":
			if invuln <= 0.0:
				var half: Vector2 = b.size
				var hit := Rect2(b.pos - half, half * 2.0).grow(-1.0).intersects(Rect2(soul_pos - Vector2(4, 4), Vector2(8, 8)))
				if hit:
					_hurt(int(b.dmg))
					if str(b.kind) == "slash":
						bullets.remove_at(i)
						i -= 1
						continue
		i -= 1


func _spawn_bullet(d: Dictionary) -> void:
	if bullets.size() > 140:
		return
	d["phase"] = rng.randf() * TAU
	d["wob"] = float(d.get("wob", 0.0))
	d["wob_freq"] = float(d.get("wob_freq", 0.0))
	d["base"] = d.pos
	if not d.has("max_life"):
		d["max_life"] = d.life
	bullets.append(d)


func _spawn_wobble() -> void:
	# Erratic memory bullets: some cross the box, some jitter in place.
	var from_left := rng.randf() < 0.5
	var y := rng.randf_range(box.position.y + 20, box.end.y - 20)
	var speed := rng.randf_range(85.0, 125.0)
	_spawn_bullet({
		"pos": Vector2(box.position.x - 10 if from_left else box.end.x + 10, y),
		"vel": Vector2(speed if from_left else -speed, 0),
		"size": Vector2(rng.randf_range(5.0, 8.0), rng.randf_range(5.0, 8.0)),
		"color": Color(1, 1, 1) if rng.randf() < 0.7 else Color(1.0, 0.55, 0.55),
		"kind": "rect", "life": 4.0, "dmg": int(enemy.get("atk", 3)),
		"wob": rng.randf_range(8.0, 26.0), "wob_freq": rng.randf_range(3.0, 7.0),
	})
	if rng.randf() < 0.45:
		var p := Vector2(rng.randf_range(box.position.x + 30, box.end.x - 30), rng.randf_range(box.position.y + 24, box.end.y - 24))
		var ang := rng.randf() * TAU
		_spawn_bullet({
			"pos": p, "vel": Vector2(cos(ang), sin(ang)) * rng.randf_range(35.0, 65.0),
			"size": Vector2(6, 6), "color": Color(1.0, 0.75, 0.75), "kind": "circle",
			"life": 2.2, "dmg": int(enemy.get("atk", 3)),
		})


func _spawn_tears() -> void:
	# Falling memory rain from above the box.
	var x := rng.randf_range(box.position.x + 14, box.end.x - 14)
	_spawn_bullet({
		"pos": Vector2(x, box.position.y - 8), "vel": Vector2(rng.randf_range(-10.0, 10.0), rng.randf_range(110.0, 165.0)),
		"size": Vector2(5, 9), "color": Color(1, 1, 1) if rng.randf() < 0.65 else Color(1.0, 0.65, 0.65),
		"kind": "rect", "life": 4.0, "dmg": int(enemy.get("atk", 3)),
	})


func _spawn_slash_memory() -> void:
	# Frisk's signature: a straight vertical slash with a short white warning.
	var x := rng.randf_range(box.position.x + 46, box.end.x - 46)
	if absf(x - soul_pos.x) < 46.0:
		x = clampf(soul_pos.x + (60.0 if soul_pos.x < 320.0 else -60.0), box.position.x + 40, box.end.x - 40)
	_spawn_bullet({
		"pos": Vector2(x, box.position.y + box.size.y * 0.5),
		"vel": Vector2.ZERO,
		"size": Vector2(24, box.size.y * 0.5),
		"color": Color(1.0, 0.15, 0.15),
		"kind": "warn", "life": 0.62, "max_life": 0.62, "dmg": int(enemy.get("atk", 3)) + 1,
	})


func _spawn_flutter() -> void:
	# Whimsun's memory: fast zigzag "wings" falling from the top of the box.
	var x := rng.randf_range(box.position.x + 18, box.end.x - 18)
	var col := Color(0.86, 0.78, 1.0) if rng.randf() < 0.6 else Color(1.0, 0.7, 0.9)
	for side in ([-1.0, 1.0] if rng.randf() < 0.45 else [0.0]):
		_spawn_bullet({
			"pos": Vector2(x + side * 10.0, box.position.y - 8),
			"vel": Vector2(side * rng.randf_range(26.0, 46.0), rng.randf_range(96.0, 132.0)),
			"size": Vector2(5, 8), "color": col, "kind": "rect", "life": 4.0,
			"dmg": int(enemy.get("atk", 3)),
			"wob": rng.randf_range(10.0, 22.0), "wob_freq": rng.randf_range(5.0, 9.0),
		})


func _spawn_flies() -> void:
	# Froggit's memory: small pale "startled flies" dart in from the box edges.
	var atk := int(enemy.get("atk", 3))
	for k in rng.randi_range(3, 4):
		var from_side := rng.randf() < 0.72
		if from_side:
			var left := rng.randf() < 0.5
			var y := rng.randf_range(box.position.y + 14, box.end.y - 14)
			var speed := rng.randf_range(100.0, 135.0)
			_spawn_bullet({
				"pos": Vector2(box.position.x - 8 if left else box.end.x + 8, y),
				"vel": Vector2(speed if left else -speed, rng.randf_range(-12.0, 12.0)),
				"size": Vector2(4, 4), "color": Color(1.0, 0.93, 0.55), "kind": "circle",
				"life": 3.2, "dmg": atk,
				"wob": rng.randf_range(8.0, 16.0), "wob_freq": rng.randf_range(7.0, 11.0),
			})
		else:
			var x := rng.randf_range(box.position.x + 16, box.end.x - 16)
			_spawn_bullet({
				"pos": Vector2(x, box.position.y - 8),
				"vel": Vector2(rng.randf_range(-18.0, 18.0), rng.randf_range(90.0, 120.0)),
				"size": Vector2(4, 4), "color": Color(1.0, 0.93, 0.55, 0.9), "kind": "circle",
				"life": 3.2, "dmg": atk,
			})


func _spawn_hop() -> void:
	# Froggit's memory: a line of green bullets hopping across the floor in arcs.
	var atk := int(enemy.get("atk", 3))
	var from_left := rng.randf() < 0.5
	var y := box.end.y - rng.randf_range(12.0, 20.0)
	var dir := 1.0 if from_left else -1.0
	for k in 3:
		_spawn_bullet({
			"pos": Vector2((box.position.x - 14.0 if from_left else box.end.x + 14.0) - dir * k * 24.0, y),
			"vel": Vector2(dir * rng.randf_range(84.0, 100.0), 0.0),
			"size": Vector2(7, 7), "color": Color(0.55, 0.95, 0.55), "kind": "circle",
			"life": 6.0, "dmg": atk,
			"wob": rng.randf_range(22.0, 30.0), "wob_freq": rng.randf_range(4.0, 5.2) + k * 0.3,
		})


func _spawn_steps() -> void:
	# Migosp's memory: a marching wall of footsteps with one open lane, side to side.
	var atk := int(enemy.get("atk", 3))
	var from_left := wave_index % 2 == 0
	wave_index += 1
	var lanes := 6
	var gap := wave_index % lanes
	var top := box.position.y + 18.0
	var step := (box.size.y - 36.0) / float(lanes - 1)
	for k in lanes:
		if k == gap:
			continue
		var y := top + k * step
		_spawn_bullet({
			"pos": Vector2(box.position.x - 10 if from_left else box.end.x + 10, y),
			"vel": Vector2(92.0 if from_left else -92.0, 0.0),
			"size": Vector2(7, 7), "color": Color(0.80, 0.86, 1.0), "kind": "rect",
			"life": 5.0, "dmg": atk,
		})


func _spawn_roots() -> void:
	# Vegetoid's memory: slow roots crawl up from the floor in columns, one lane open.
	var atk := int(enemy.get("atk", 3))
	var cols := 3
	var safe := wave_index % cols
	wave_index += 1
	for k in cols:
		if k == safe:
			continue
		var x := box.position.x + box.size.x * (float(k) + 0.5) / float(cols) + rng.randf_range(-14.0, 14.0)
		for j in 3:
			_spawn_bullet({
				"pos": Vector2(x, box.end.y + 12.0 + j * 26.0),
				"vel": Vector2(0.0, -80.0),
				"size": Vector2(8, 8), "color": Color(0.72, 0.86, 0.40), "kind": "circle",
				"life": 4.5, "dmg": atk,
			})


func _spawn_bubbles() -> void:
	# Moldsmal's memory: slow green bubbles drift up from the vents, swaying.
	var atk := int(enemy.get("atk", 3))
	var x := rng.randf_range(box.position.x + 28, box.end.x - 28)
	var r := rng.randf_range(8.0, 13.0)
	_spawn_bullet({
		"pos": Vector2(x, box.end.y + r + 8.0),
		"vel": Vector2(rng.randf_range(-16.0, 16.0), -rng.randf_range(42.0, 58.0)),
		"size": Vector2(r, r),
		"color": Color(0.55, 0.95, 0.75) if rng.randf() < 0.6 else Color(0.85, 1.0, 0.6),
		"kind": "circle", "life": 5.0, "dmg": atk,
		"wob": rng.randf_range(10.0, 20.0), "wob_freq": rng.randf_range(1.5, 2.5),
	})


func debug_hurt(dmg: int) -> void:
	# Test / capture-tour helper: apply one real hit, ignoring invulnerability.
	invuln = 0.0
	_hurt(dmg)


func _hurt(dmg: int) -> void:
	if invuln > 0.0:
		return
	GameState.damage(dmg)
	# 1.15 s of invulnerability (the soul blinks) so one mistake never chains.
	invuln = 1.15
	hurt_flash = 0.25
	shake_screen = 0.25
	Audio.play_sfx("hurt")
	Glitch.pulse(0.7, 0.3)


# ------------------------------------------------------------------ finish

func _finish(outcome: String) -> void:
	bullets.clear()
	soul_visible = false
	if outcome == "dead":
		state = State.LOSE
		Audio.play_sfx("gameover")
		await _wait(0.4)
		finished.emit({"outcome": "dead", "enemy": enemy_id, "npc_id": npc_id})
		return
	state = State.WIN
	var xp_gain := 0
	var levels := 0
	match outcome:
		"spare":
			line_text = str(enemy.get("spare_line", "* You spared the monster."))
			Audio.play_sfx("spare")
			SaveConflict.stability_add(0.0)
		"kill":
			xp_gain = int(enemy.get("xp", 10))
			var res: Dictionary = GameState.add_xp(xp_gain)
			levels = int(res.levels)
			line_text = str(enemy.get("kill_line", "* ..."))
			line_text += "  You earned %d EXP." % xp_gain
			if levels > 0:
				line_text += "  Your LOVE rose to %d." % GameState.lv
			Audio.play_sfx("dust")
		_:
			line_text = "* You ran away."
	await _wait_confirm(1.8 if levels > 0 else 1.3)
	finished.emit({"outcome": outcome, "enemy": enemy_id, "npc_id": npc_id, "xp": xp_gain, "levels": levels})


# ----------------------------------------------------------------- process

func _process(delta: float) -> void:
	time += delta
	state_time += delta
	# Pass P2: summon animation, idle animation and box typewriter.
	intro_t += delta
	anim_t += delta
	if line_text != _shown_src:
		_shown_src = line_text
		type_t = 0.0
	else:
		type_t += delta
	if invuln > 0.0:
		invuln = maxf(0.0, invuln - delta)
	if enemy_flash > 0.0:
		enemy_flash = maxf(0.0, enemy_flash - delta)
	if enemy_shake > 0.0:
		enemy_shake = maxf(0.0, enemy_shake - delta)
	if hurt_flash > 0.0:
		hurt_flash = maxf(0.0, hurt_flash - delta)
	if shake_screen > 0.0:
		shake_screen = maxf(0.0, shake_screen - delta)
	if damage_number_time > 0.0:
		damage_number_time = maxf(0.0, damage_number_time - delta)
	var f := clampf(delta * 9.0, 0.0, 1.0)
	box.position = box.position.lerp(box_target.position, f)
	box.size = box.size.lerp(box_target.size, f)
	if state == State.ENEMY_ATTACK:
		_update_attack(delta)
	queue_redraw()


# ------------------------------------------------------------------- draw

func _draw() -> void:
	var shake := Vector2.ZERO
	if shake_screen > 0.0:
		shake = Vector2(rng.randf_range(-4, 4), rng.randf_range(-4, 4)) * (shake_screen / 0.25)
	draw_rect(Rect2(0, 0, 640, 480), Color(0, 0, 0))
	# Pass P2: the battle background is STATIC. For normal monsters it is the
	# simple neutral box grid (battlebg_0), never the room decor, never an
	# animated frame: the same image on every frame. (Bosses use their own
	# two-sided arena in boss_frisk.gd, static too.)
	var bgt := UiKit.tex("res://assets/battle/ui/battlebg_0.png")
	if bgt != null:
		draw_texture_rect(bgt, Rect2(0, 0, 640, 480), false, Color(1, 1, 1, 0.55))
	# Hurt vignette
	if hurt_flash > 0.0:
		draw_rect(Rect2(0, 0, 640, 480), Color(1.0, 0, 0, 0.12 * (hurt_flash / 0.25)))
	# Enemy sprite: original frames (summon animation, then animated idle).
	if not enemy_frames.is_empty():
		# Human size on screen: integer scale (same 2x pixel step as the Frisk
		# boss, whose limbs are drawn x2), never taller than the boss.
		var k: int = maxi(1, int(enemy.get("scale", 1)))
		var frame_i: int = int(anim_t * ANIM_FPS) % enemy_frames.size()
		var et: Texture2D = enemy_frames[frame_i]
		var es := et.get_size()
		var w := es.x * k
		var h := es.y * k
		if h > MAX_ENEMY_H:
			# Same human size for all: fit the sprite in the zone above the name strip.
			var fit := float(MAX_ENEMY_H) / h
			w *= fit
			h = float(MAX_ENEMY_H)
		# Summon animation: slides up from below the box while fading in.
		var grow := clampf(intro_t / INTRO_TIME, 0.0, 1.0)
		var ease_g := 1.0 - (1.0 - grow) * (1.0 - grow)
		var intro_dy := (1.0 - ease_g) * 46.0
		var ex := 320.0 - w * 0.5 + (rng.randf_range(-5, 5) if enemy_shake > 0.0 else 0.0) + shake.x
		var ey := 24.0 + (MAX_ENEMY_H - h) * 0.5 + intro_dy + (rng.randf_range(-3, 3) if enemy_shake > 0.0 else 0.0) + shake.y
		# Idle: frame swap + small bob; a one-frame monster trembles instead.
		var bob := sin(time * 2.6) * 3.0 * ease_g
		var tremble := 0.0
		if enemy_frames.size() == 1:
			tremble = sin(time * 11.0) * 1.5 * ease_g
			bob = sin(time * 5.0) * 2.0 * ease_g
		draw_circle(Vector2(320.0 + shake.x, ey + h - 4.0), w * 0.32, Color(0, 0, 0, 0.35 * ease_g))
		var mod := Color(1, 1, 1, 0.15 + 0.85 * ease_g)
		if enemy_flash > 0.0:
			mod = Color(1.0, 0.4, 0.4, 0.75)
		if enemy_calmed:
			mod = Color(0.75, 0.95, 1.0, 0.92)
		draw_texture_rect(et, Rect2(roundf(ex + tremble), roundf(ey + bob), w, h), false, mod)
		# Enemy name + HP bar just above the battle box (top edge y = 250) so
		# the box never covers them; the name is right-aligned on the bar.
		var tag := "%s  LV ?  HP" % str(enemy.get("name", "???"))
		var fnt := UiKit.font()
		var tag_w := fnt.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x if fnt != null else 0.0
		var tag_x := clampf(396.0 - tag_w, 32.0, 380.0)
		UiKit.draw_text(self, Vector2(tag_x, 246), tag, 13, UiKit.GREY, false)
		UiKit.draw_hp_bar(self, Vector2(404, 234), enemy_hp, enemy_max_hp, 110)
		if enemy_calmed:
			UiKit.draw_text(self, Vector2(524, 246), "CALM", 12, UiKit.CYAN)

	# Damage number.
	if damage_number_time > 0.0:
		var rise := (0.9 - damage_number_time) * 18.0
		UiKit.draw_text_center(self, Vector2(damage_number_pos.x, damage_number_pos.y - rise), damage_number, 26, Color(1, 0.35, 0.35), true)

	# Battle box.
	UiKit.draw_battle_box(self, box, UiKit.WHITE, 4.0)

	# Box text / menus. Pass P2: written out by the typewriter, one single text
	# (the old extra "* X is calm." line is gone: it overlapped the menu line).
	var shown := _visible_line()
	if shown != "" and state != State.WIN:
		_draw_wrapped(shown if shown.begins_with("*") else "* " + shown, box.position.x + 18, box.position.y + 30, box.size.x - 36, 16, UiKit.WHITE)
	if state == State.ACT_SUB or state == State.ITEM_SUB or state == State.MERCY_SUB:
		_draw_submenu()
	if state == State.FIGHT_AIM:
		# Target arena: white sweep line + centre marker.
		UiKit.draw_text(self, Vector2(box.position.x + 10, box.position.y - 8), str(enemy.get("name", "")), 14, UiKit.WHITE, true)
		UiKit.draw_text(self, Vector2(box.end.x - 150, box.position.y - 8), "[Z] STRIKE", 12, UiKit.GREY)
		for k in 9:
			draw_rect(Rect2(320 - 1, box.position.y + 12 + k * 10, 2, 5), Color(1, 1, 1, 0.45))
		draw_rect(Rect2(aim_x - 2, box.position.y + 8, 4, box.size.y - 16), UiKit.WHITE)
		draw_rect(Rect2(aim_x - 6, box.position.y + 8, 12, 3), UiKit.YELLOW)
		draw_rect(Rect2(aim_x - 6, box.end.y - 11, 12, 3), UiKit.YELLOW)
	if state == State.WIN:
		_draw_wrapped(shown if shown.begins_with("*") else "* " + shown, box.position.x + 18, box.position.y + 34, box.size.x - 36, 17, UiKit.WHITE)

	# Bullets.
	for b in bullets:
		_draw_bullet(b, shake)

	# Soul.
	if soul_visible:
		var blink := invuln > 0.0 and int(invuln * 16.0) % 2 == 0
		if not blink:
			# Soul sprite: 32x32 on the 2x game grid (16x16 art x2), drawn 1:1 nearest.
			var ht := UiKit.tex("res://assets/battle/ui/soul_heart.png")
			var sp := soul_pos + shake
			if ht != null:
				draw_texture_rect(ht, Rect2(roundf(sp.x) - 16, roundf(sp.y) - 16, 32, 32), false)
			else:
				UiKit.draw_heart(self, sp, UiKit.RED, 2)

	# Bottom area: buttons during player turn, HP bar during enemy turn.
	var in_menu := state == State.MENU or state == State.ACT_SUB or state == State.ITEM_SUB or state == State.MERCY_SUB or state == State.FIGHT_AIM
	if in_menu:
		for i in 4:
			var sel := (state == State.MENU and i == menu_index)
			var tex := UiKit.tex("res://assets/battle/ui/" + MENU_TEXTURES[i][1 if sel else 0])
			var bx: float = BUTTON_X[i]
			if tex != null:
				draw_texture_rect(tex, Rect2(bx, BUTTON_Y, 110, 42), false)
			else:
				UiKit.draw_text(self, Vector2(bx + 14, BUTTON_Y + 28), MENU_LABELS[i], 18, UiKit.YELLOW if sel else UiKit.ORANGE)
			if sel:
				UiKit.draw_heart(self, Vector2(bx - 16, BUTTON_Y + 21), UiKit.RED, 2)
	else:
		_draw_player_hp()


func _draw_player_hp() -> void:
	UiKit.draw_text(self, Vector2(32, 442), "YOU", 14, UiKit.WHITE)
	UiKit.draw_text(self, Vector2(76, 442), "LV %d" % GameState.lv, 14, UiKit.WHITE)
	UiKit.draw_hp_bar(self, Vector2(140, 433), GameState.hp, GameState.max_hp, 110)
	UiKit.draw_text(self, Vector2(258, 443), "%d / %d" % [GameState.hp, GameState.max_hp], 14, UiKit.WHITE)


func _draw_submenu() -> void:
	var f := UiKit.font()
	var x := box.position.x + 26
	var y := box.position.y + 28
	UiKit.draw_text(self, Vector2(box.end.x - 110, box.position.y + 24), sub_title, 13, UiKit.DIM)
	if sub_items.is_empty():
		UiKit.draw_text(self, Vector2(x, y), "* (empty)", 16, UiKit.GREY)
		return
	# Pass P2: a scrolling window of 5 lines so every entry stays reachable
	# (ITEM can hold 8 items + BACK) and nothing is drawn outside the box.
	var total := sub_items.size()
	var first := 0
	if total > 5:
		first = clampi(sub_index - 2, 0, total - 5)
	for j in mini(total, 5):
		var i := first + j
		var label := "* " + str(sub_items[i])
		if sub_title == "ITEM":
			label += "  x%d" % _count_item(str(sub_items[i]))
		var col := UiKit.YELLOW if i == sub_index else UiKit.WHITE
		UiKit.draw_text(self, Vector2(x + 18, y + j * 22), label, 16, col)
		if i == sub_index:
			UiKit.draw_heart(self, Vector2(x + 2, y + j * 22 - 6), UiKit.RED, 2)
	UiKit.draw_text(self, Vector2(box.end.x - 90, box.end.y - 12), "X: BACK", 11, UiKit.DIM)


func _count_item(name: String) -> int:
	if name == "BACK":
		return 0
	return GameState.items.count(name)


func _draw_bullet(b: Dictionary, shake: Vector2) -> void:
	var p: Vector2 = b.pos + shake
	var c: Color = b.color
	match str(b.kind):
		"rect":
			draw_rect(Rect2(p - b.size, b.size * 2.0), c)
		"circle":
			draw_circle(p, b.size.x, c)
		"warn":
			var flash := 0.45 + 0.45 * absf(sin(time * 30.0))
			draw_rect(Rect2(p.x - 2, p.y - b.size.y, 4, b.size.y * 2.0), Color(1, 1, 1, flash))
			draw_rect(Rect2(p.x - b.size.x, p.y - b.size.y, b.size.x * 2.0, b.size.y * 2.0), Color(1, 0.4, 0.4, 0.10))
		"slash":
			var a := clampf(b.life / maxf(0.01, b.max_life), 0.0, 1.0)
			draw_rect(Rect2(p.x - b.size.x, p.y - b.size.y, b.size.x * 2.0, b.size.y * 2.0), Color(1, 0.12, 0.12, 0.75 * (0.4 + 0.6 * a)))
			draw_rect(Rect2(p.x - 4, p.y - b.size.y, 8, b.size.y * 2.0), Color(1, 1, 1, 0.9 * a))
			var knife := UiKit.tex("res://assets/battle/boss/spr_slice_o_0.png")
			if knife != null:
				draw_set_transform(Vector2(p.x, p.y), 0.0, Vector2(1.6, 0.9))
				draw_texture(knife, Vector2(-13, -55))
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _wrap_at(f: FontFile, text: String, width: float, size: int) -> Array:
	var words := text.split(" ")
	var lines: Array = []
	var cur := ""
	for w in words:
		var trial := w if cur == "" else cur + " " + w
		if cur == "" or f.get_string_size(trial, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= width:
			cur = trial
		else:
			lines.append(cur)
			cur = w
	lines.append(cur)
	return lines


func _draw_wrapped(text: String, x: float, y: float, width: float, size: int, color: Color) -> void:
	var f := UiKit.font()
	if f == null:
		return
	var lines := _wrap_at(f, text, width, size)
	# Pass P2: never overflow the box. If the wrapped text is taller than the
	# box, the font shrinks one step at a time until every line fits, and all
	# lines are drawn (no silent 5-line cut).
	while size > 11 and float(lines.size()) * float(size + 5) > 112.0:
		size -= 1
		lines = _wrap_at(f, text, width, size)
	var ly := y
	for i in lines.size():
		UiKit.draw_text(self, Vector2(x, ly), str(lines[i]), size, color)
		ly += size + 5.0
