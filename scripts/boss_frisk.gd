extends Node2D
## FINAL BOSS: FRISK — three phases.
##  Phase 1 "The Mirror": Frisk fights like an Undertale player (critical bar, knife
##      arcs, and his own ITEM menu when hurt).
##  Phase 2 "Interface Theft": attacks the UI (jittering/cracked buttons, falling
##      corrupted text and code, and the LOAD grab after big hits).
##  Phase 3 "The SAVE War": the box shatters, a giant SAVE button appears; the player
##      and Frisk race to overwrite it. Death -> "But it refused." (handled by Main).

signal finished(result: Dictionary)

const PARTS := "res://assets/battle/boss/frisk_parts/"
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
const SAVE_RECT := Rect2(265, 122, 110, 42)
const CORRUPT_TOKENS := ["ERROR", "LOAD", "SAVE", "0x00FF", "LV 15", "NULL", "frisk", "git reset", "delete", "OVERWRITE", "42:18", "KILL"]

enum State { INTRO, MENU, ACT_SUB, ITEM_SUB, MERCY_SUB, FIGHT_AIM, ATTACK_ANIM, RESULT, ENEMY_TALK, ENEMY_ATTACK, LOAD_GRAB, FRISK_ITEM, PHASE_TRANSITION, PHASE3, VICTORY, LOSE }

var start_phase := 1
var phase := 1
var boss_max_hp := 240
var boss_hp := 240
const P1_FLOOR := 160
const P2_FLOOR := 80
var rewrite := 0.0
var determination := 0.0
var overwrite_meter := 0
var pie_used := false
var noodles_used := false

var state: int = State.INTRO
var time := 0.0
var box := BOX_FULL
var box_target := BOX_FULL
var line_text := ""
var soul_pos := Vector2(320, 330)
var soul_visible := false
var invuln := 0.0
var hurt_flash := 0.0
var shake_screen := 0.0
var boss_flash := 0.0
var boss_shake := 0.0
var damage_number := ""
var damage_number_time := 0.0
var bullets: Array = []
var menu_index := 0
var sub_index := 0
var sub_items: Array = []
var sub_title := ""
var aim_x := 44.0
var attack_time := 0.0
var attack_duration := 8.0
var spawn_timer := 0.0
var attack_count := 0
var wave_index := 0
var ui_jitter := 0.0
var ui_offsets: Array = [0.0, 0.0, 0.0, 0.0]
var ui_cracks := 0
var load_t := 0.0
var load_duration := 2.6
var load_grab := 0
var load_need := 5
var load_success := false
var frisk_item_name := ""
var frisk_item_heal := 0
var frisk_item_list: Array = []
var shatter_t := 0.0
var p3_time := 0.0
var frisk_soul := Vector2(520, 70)
var push_cd := 0.0
var write_cd := 0.0
var p3_atk_timer := 0.6
var p3_text := ""
var p3_text_time := 0.0
var rng := RandomNumberGenerator.new()
var debug_no_attacks := false
var _boss_name := "FRISK"


func _ready() -> void:
	rng.seed = 15004218
	phase = clampi(start_phase, 1, 3)
	GameState.boss_phase = phase
	if phase == 1:
		boss_hp = boss_max_hp
	elif phase == 2:
		boss_hp = P1_FLOOR
	else:
		boss_hp = P2_FLOOR
	Audio.play_sfx("encounter")
	Glitch.pulse(0.9, 0.7)
	_run_boss()


func _wait(seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		await get_tree().process_frame
		t += get_process_delta_time()


func _wait_confirm(seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		await get_tree().process_frame
		t += get_process_delta_time()
		if Input.is_action_just_pressed("interact"):
			break


func _set_checkpoint_phase(p: int) -> void:
	var spawn: Vector2 = GameState.checkpoint.get("spawn", Vector2(540, 290))
	SaveConflict.update_checkpoint("boss", "corridor", spawn, p)


func _run_boss() -> void:
	# Intro dialogue.
	state = State.INTRO
	Audio.play_music("boss_mirror" if phase == 1 else ("boss_interface" if phase == 2 else "boss_save"))
	if start_phase == 1:
		for l in Story.FRISK_BOSS_LINES:
			line_text = str(l.get("text", ""))
			Audio.play_sfx("glitch", -10.0)
			await _wait_confirm(3.2)
		line_text = ""
	else:
		line_text = "* FRISK is still standing. He has not finished deleting you."
		await _wait_confirm(2.0)
		line_text = ""
	await _wait(0.3)

	while true:
		if phase == 1:
			var r1: String = await _battle_loop()
			if r1 == "dead":
				break
			if r1 == "phase_end":
				await _transition_to_phase(2)
		elif phase == 2:
			var r2: String = await _battle_loop()
			if r2 == "dead":
				break
			if r2 == "phase_end":
				await _transition_to_phase(3)
		else:
			var r3: String = await _phase3_loop()
			if r3 == "dead":
				break
			if r3 == "victory":
				break
	await _finish()


func _finish() -> void:
	bullets.clear()
	soul_visible = false
	if GameState.hp <= 0:
		state = State.LOSE
		Audio.play_sfx("gameover")
		await _wait(0.4)
		finished.emit({"outcome": "dead", "phase": phase})
		return
	# Victory (Frisk defeated but NOT killed).
	state = State.VICTORY
	Audio.stop_music()
	Audio.play_sfx("choir")
	SaveConflict.stability_add(25.0)
	SaveConflict.set_frisk_pressure(0.0)
	for l in Story.BOSS_VICTORY_LINES:
		line_text = str(l.get("text", ""))
		Audio.play_sfx("glitch", -12.0)
		await _wait_confirm(3.0)
	await _wait(0.5)
	finished.emit({"outcome": "overwritten", "phase": 3})


# =========================================================== PHASES 1 & 2

func _battle_loop() -> String:
	while true:
		var action: Dictionary = await _player_turn()
		if action.is_empty():
			continue
		var res: Dictionary = await _resolve_action(action)
		var outcome := str(res.get("result", ""))
		if outcome == "phase_end":
			return "phase_end"
		if outcome == "dead":
			return "dead"
		if bool(res.get("skip_turn", false)):
			continue
		# Frisk opens his own ITEM menu when his HP gets low.
		if _should_frisk_heal():
			await _do_frisk_item()
		# If healing changed nothing, he still attacks.
		await _enemy_turn()
		if GameState.hp <= 0:
			return "dead"
		if phase == 1 and boss_hp <= P1_FLOOR:
			return "phase_end"
		if phase == 2 and boss_hp <= P2_FLOOR:
			return "phase_end"
	return "dead"


func _player_turn() -> Dictionary:
	state = State.MENU
	menu_index = 0
	sub_index = 0
	line_text = ""
	ui_jitter = 0.0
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
			line_text = ""
		queue_redraw()
	return {}


func _submenu_act() -> Dictionary:
	state = State.ACT_SUB
	sub_title = "ACT"
	sub_items = ["Check", "Talk", "OVERWRITE"]
	var picked: Dictionary = await _submenu_loop()
	sub_title = ""
	if picked.is_empty():
		return {}
	return {"type": "act", "id": str(picked.id)}


func _submenu_item() -> Dictionary:
	state = State.ITEM_SUB
	sub_title = "ITEM"
	sub_items = GameState.items.duplicate()
	sub_items.append("BACK")
	var picked: Dictionary = await _submenu_loop()
	sub_title = ""
	if picked.is_empty() or str(picked.id) == "BACK":
		return {}
	return {"type": "item", "index": int(picked.id)}


func _submenu_mercy() -> Dictionary:
	state = State.MERCY_SUB
	sub_title = "MERCY"
	sub_items = ["Spare", "Overwrite Save"]
	var picked: Dictionary = await _submenu_loop()
	sub_title = ""
	if picked.is_empty():
		return {}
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
		var crit := bool(aim.crit)
		_damage_boss(dmg)
		state = State.RESULT
		await _wait(0.5)
		if (phase == 1 and boss_hp <= P1_FLOOR) or (phase == 2 and boss_hp <= P2_FLOOR):
			return {"result": "phase_end"}
		# Phase 2: a big hit makes Frisk lunge for LOAD.
		if phase == 2 and (crit or dmg >= 15):
			var ok: bool = await _load_grab()
			if not ok:
				boss_hp = P1_FLOOR
				line_text = "* FRISK clicked LOAD. You are back at the start of phase 2. ...try again."
				state = State.RESULT
				Audio.play_sfx("overwrite")
				Glitch.pulse(1.0, 0.9)
				await _wait_confirm(2.2)
				return {"skip_turn": true}
			else:
				line_text = "* You tore the cursor away from LOAD."
				state = State.RESULT
				await _wait(0.9)
		return {}
	if type == "act":
		var id := str(action.get("id", ""))
		match id:
			"Check":
				line_text = "* FRISK — LV 15. ATK high. DEF high. His file is written over the whole Underground. You cannot kill him. You can overwrite him. ACT > OVERWRITE weakens his grip. MERCY > Overwrite Save finishes it when his file is exposed."
				state = State.RESULT
				await _wait_confirm(3.0)
				return {}
			"Talk":
				line_text = "* You tell him the Underground is still alive. He does not answer. The knife shakes."
				state = State.RESULT
				await _wait_confirm(2.0)
				return {}
			"OVERWRITE":
				overwrite_meter += 1
				SaveConflict.suppress(8.0)
				SaveConflict.stability_add(4.0)
				Glitch.pulse(0.9, 0.6)
				Audio.play_sfx("overwrite")
				_damage_boss(10)
				line_text = "* You overwrite his grip on this room. His SAVE flickers. (OVERWRITE %d/3)" % overwrite_meter
				state = State.RESULT
				await _wait_confirm(1.6)
				if (phase == 1 and boss_hp <= P1_FLOOR) or (phase == 2 and boss_hp <= P2_FLOOR):
					return {"result": "phase_end"}
				return {}
			_:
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
		await _wait_confirm(1.4)
		return {}
	if type == "mercy":
		var id2 := str(action.get("id", ""))
		if id2 == "Spare":
			line_text = "* You cannot spare FRISK yet. First you have to weaken his save with ACT > OVERWRITE."
			state = State.RESULT
			await _wait_confirm(2.0)
			return {}
		elif id2 == "Overwrite Save":
			if overwrite_meter >= 3:
				overwrite_meter = 0
				Glitch.pulse(1.0, 0.7)
				Audio.play_sfx("overwrite")
				_damage_boss(24)
				line_text = "* OVERWRITE SAVE! You press your Determination into his file. It cracks open."
				state = State.RESULT
				await _wait_confirm(1.8)
				if (phase == 1 and boss_hp <= P1_FLOOR) or (phase == 2 and boss_hp <= P2_FLOOR):
					return {"result": "phase_end"}
				return {}
			else:
				line_text = "* His file is still too strong. Weaken him with ACT > OVERWRITE first. (%d/3)" % overwrite_meter
				state = State.RESULT
				await _wait_confirm(1.8)
				return {}
	return {}


func _do_fight_minigame() -> Dictionary:
	state = State.FIGHT_AIM
	box_target = BOX_TARGET
	aim_x = 44.0
	line_text = ""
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
	var mult := 0.5 + acc * 1.5
	var crit := pressed and dist < 12.0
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
	return {"damage": dmg, "crit": crit}


func _damage_boss(dmg: int) -> void:
	boss_hp = maxi(0, boss_hp - dmg)
	boss_flash = 0.25
	boss_shake = 0.25
	damage_number = str(dmg)
	damage_number_time = 0.9
	Audio.play_sfx("hit")
	Glitch.pulse(0.5, 0.25)


func _should_frisk_heal() -> bool:
	if phase == 1 and not pie_used and boss_hp <= 205:
		frisk_item_name = "Butterscotch Pie"
		frisk_item_heal = 34
		frisk_item_list = ["Butterscotch Pie", "Instant Noodles", "Back"]
		return true
	if phase == 2 and not noodles_used and boss_hp <= 115:
		frisk_item_name = "Instant Noodles"
		frisk_item_heal = 20
		frisk_item_list = ["Butterscotch Pie", "Instant Noodles", "Back"]
		return true
	return false


func _do_frisk_item() -> void:
	# Frisk opens his own ITEM menu and eats something, like a player would.
	state = State.FRISK_ITEM
	Audio.play_sfx("frisk_item")
	line_text = ""
	await _wait(0.8)
	if phase == 1:
		pie_used = true
	else:
		noodles_used = true
	boss_hp = clampi(boss_hp + frisk_item_heal, 0, boss_max_hp)
	line_text = "* FRISK opened his ITEM menu. He used the %s. Recovered %d HP." % [frisk_item_name, frisk_item_heal]
	Audio.play_sfx("heal")
	await _wait_confirm(1.8)
	line_text = ""


func _enemy_turn() -> void:
	box_target = BOX_FULL
	state = State.ENEMY_TALK
	if phase == 1:
		var lines1 := [
			"FRISK raises the knife. The white line is his tell.",
			"FRISK swings like he has done it a thousand times.",
			"FRISK watches your soul, not you.",
		]
		line_text = "* " + lines1[attack_count % lines1.size()]
		attack_duration = 8.5
	else:
		var lines2 := [
			"FRISK tabs out of the fight and into your interface.",
			"FRISK drags your buttons across the screen.",
			"FRISK is looking for something. A button. LOAD.",
		]
		line_text = "* " + lines2[attack_count % lines2.size()]
		attack_duration = 7.5
		if attack_count == 0 or ui_cracks == 0:
			ui_offsets = [rng.randf_range(-34, 34), rng.randf_range(-34, 34), rng.randf_range(-34, 34), rng.randf_range(-34, 34)]
		ui_cracks = mini(10, ui_cracks + 2)
	attack_count += 1

	await _wait_confirm(1.4)

	state = State.ENEMY_ATTACK
	attack_time = 0.0
	spawn_timer = 0.35
	wave_index = 0
	bullets.clear()
	soul_pos = Vector2(320, box.position.y + box.size.y * 0.5)
	soul_visible = true
	invuln = 0.7
	while attack_time < attack_duration and GameState.hp > 0:
		await get_tree().process_frame
	bullets.clear()
	soul_visible = false
	if GameState.hp > 0:
		state = State.RESULT
		line_text = ""
		await _wait(0.25)


func _load_grab() -> bool:
	state = State.LOAD_GRAB
	load_t = 0.0
	load_grab = 0
	load_success = false
	bullets.clear()
	soul_visible = false
	Audio.play_sfx("glitch")
	Glitch.pulse(0.7, 0.5)
	while load_t < load_duration and load_grab < load_need:
		await get_tree().process_frame
		load_t += get_process_delta_time()
		if Input.is_action_just_pressed("interact"):
			load_grab += 1
			Audio.play_sfx("select")
			Glitch.pulse(0.35, 0.15)
	if load_grab >= load_need:
		load_success = true
		Audio.play_sfx("spare")
		Glitch.pulse(0.5, 0.3)
	else:
		load_success = false
		Audio.play_sfx("overwrite")
		Glitch.pulse(1.0, 0.8)
	state = State.RESULT
	return load_success


func _transition_to_phase(new_phase: int) -> void:
	bullets.clear()
	soul_visible = false
	line_text = ""
	state = State.PHASE_TRANSITION
	Glitch.pulse(1.0, 1.0)
	Audio.play_sfx("crack")
	shake_screen = 0.8
	phase = new_phase
	GameState.boss_phase = new_phase
	_set_checkpoint_phase(new_phase)
	await _wait(0.7)
	if new_phase == 2:
		boss_hp = P1_FLOOR
		Audio.play_music("boss_interface")
		for l in Story.BOSS_PHASE2_LINES:
			line_text = str(l.get("text", ""))
			Audio.play_sfx("glitch", -10.0)
			await _wait_confirm(2.6)
		line_text = ""
	elif new_phase == 3:
		boss_hp = P2_FLOOR
		Audio.play_music("boss_save")
		for l in Story.BOSS_PHASE3_LINES:
			line_text = str(l.get("text", ""))
			Audio.play_sfx("glitch", -10.0)
			await _wait_confirm(2.8)
		line_text = ""
	await _wait(0.4)


# ================================================================ PHASE 3

func _phase3_loop() -> String:
	# Continuous free-roam battle: both souls race to the SAVE button.
	state = State.PHASE3
	rewrite = 0.0
	determination = 0.0
	p3_time = 0.0
	shatter_t = 0.0
	push_cd = 0.0
	write_cd = 0.0
	p3_atk_timer = 0.7
	wave_index = 0
	bullets.clear()
	soul_pos = Vector2(320, 404)
	frisk_soul = Vector2(540, 64)
	soul_visible = false
	invuln = 0.6
	p3_text = ""
	p3_text_time = 0.0
	while rewrite < 100.0 and GameState.hp > 0:
		await get_tree().process_frame
		_phase3_update(get_process_delta_time())
	if GameState.hp <= 0:
		return "dead"
	# Victory: the SAVE file is overwritten.
	Audio.play_sfx("save")
	Glitch.pulse(1.0, 1.0)
	rewrite = 100.0
	await _wait(0.9)
	return "victory"


func _phase3_update(delta: float) -> void:
	p3_time += delta
	shatter_t += delta
	if p3_text_time > 0.0:
		p3_text_time = maxf(0.0, p3_text_time - delta)
	# Soul movement (free roam over the broken screen).
	var v := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	soul_pos += v * 175.0 * delta
	soul_pos.x = clampf(soul_pos.x, 16.0, 624.0)
	soul_pos.y = clampf(soul_pos.y, 16.0, 424.0)

	# Writing on the SAVE button.
	var near_save := SAVE_RECT.grow(8.0).has_point(soul_pos)
	write_cd = maxf(0.0, write_cd - delta)
	if near_save:
		rewrite += 9.0 * delta
		if Input.is_action_just_pressed("interact") and write_cd <= 0.0:
			rewrite += 4.5
			write_cd = 0.32
			Audio.play_sfx("select")
			Glitch.pulse(0.3, 0.15)
			frisk_soul += (frisk_soul - soul_pos).normalized() * 20.0

	# DETERMINATION meter fills by surviving; X = OVERWRITE burst.
	determination = minf(100.0, determination + 7.5 * delta)
	if Input.is_action_just_pressed("cancel") and determination >= 100.0:
		determination = 0.0
		rewrite = minf(100.0, rewrite + 22.0)
		frisk_soul = Vector2(560, 50)
		bullets.clear()
		push_cd = 1.0
		Glitch.pulse(1.0, 0.7)
		Audio.play_sfx("overwrite")
		p3_text = "* OVERWRITE BURST! Your Determination pushes Frisk back."
		p3_text_time = 1.6

	# Frisk's soul rushes to the SAVE button too.
	var save_center := SAVE_RECT.position + SAVE_RECT.size * 0.5
	var dir := save_center - frisk_soul
	var dist := dir.length()
	var fspeed: float = lerpf(82.0, 36.0, rewrite / 100.0)
	if dist > 4.0:
		frisk_soul += dir.normalized() * fspeed * delta
	frisk_soul.x = clampf(frisk_soul.x, 16.0, 624.0)
	frisk_soul.y = clampf(frisk_soul.y, 16.0, 424.0)

	# Your soul can body-block Frisk's soul.
	push_cd = maxf(0.0, push_cd - delta)
	if push_cd <= 0.0 and soul_pos.distance_to(frisk_soul) < 20.0:
		frisk_soul += (frisk_soul - soul_pos).normalized() * 95.0
		frisk_soul.x = clampf(frisk_soul.x, 16.0, 624.0)
		frisk_soul.y = clampf(frisk_soul.y, 16.0, 424.0)
		push_cd = 0.75
		Audio.play_sfx("cancel", -8.0)
		Glitch.pulse(0.35, 0.2)

	# If Frisk's soul reaches the button, he resists the overwrite.
	if frisk_soul.distance_to(save_center) < 36.0:
		rewrite = maxf(0.0, rewrite - 7.5 * delta)
		if fmod(p3_time, 0.25) < delta:
			Audio.play_sfx("glitch", -18.0)
	rewrite = clampf(rewrite, 0.0, 100.0)

	# Endless attack bursts.
	p3_atk_timer -= delta
	if debug_no_attacks:
		p3_atk_timer = 999.0
	if p3_atk_timer <= 0.0:
		_spawn_p3_wave()
		p3_atk_timer = maxf(0.5, 1.05 - rewrite / 180.0)

	# Bullets.
	var i := bullets.size() - 1
	while i >= 0:
		var b: Dictionary = bullets[i]
		b.life -= delta
		b.pos += b.vel * delta
		if str(b.kind) == "warn":
			if b.life <= 0.0:
				b.kind = "slash"
				b.life = 0.24
				b.max_life = 0.24
				Audio.play_sfx("slash", -8.0)
		elif str(b.kind) == "slash":
			if b.life <= 0.0:
				bullets.remove_at(i)
				i -= 1
				continue
		var out: bool = b.pos.x < -50 or b.pos.x > 690 or b.pos.y < -50 or b.pos.y > 530
		if out or b.life <= 0.0:
			bullets.remove_at(i)
			i -= 1
			continue
		if str(b.kind) != "warn" and _phase3_bullet_hits(b):
			if invuln <= 0.0:
				_hurt(int(b.dmg))
				if str(b.kind) == "slash":
					bullets.remove_at(i)
					i -= 1
					continue
		i -= 1


func _phase3_bullet_hits(b: Dictionary) -> bool:
	var half: Vector2 = b.size
	return Rect2(b.pos - half, half * 2.0).grow(-1.0).intersects(Rect2(soul_pos - Vector2(4, 4), Vector2(8, 8)))


func _spawn_p3_bullet(d: Dictionary) -> void:
	if bullets.size() > 160:
		return
	d["phase"] = rng.randf() * TAU
	d["wob"] = float(d.get("wob", 0.0))
	d["wob_freq"] = float(d.get("wob_freq", 0.0))
	d["base"] = d.pos
	if not d.has("max_life"):
		d["max_life"] = d.life
	bullets.append(d)


func _spawn_p3_wave() -> void:
	var dmg := 4
	match wave_index % 4:
		0:  # Memory rain aimed at the player's soul.
			for k in 4:
				var x := clampf(soul_pos.x + (k - 1.5) * 34.0 + rng.randf_range(-8, 8), 20.0, 620.0)
				_spawn_p3_bullet({"pos": Vector2(x, -10), "vel": Vector2(rng.randf_range(-8, 8), rng.randf_range(150, 190)),
					"size": Vector2(5, 9), "color": Color(1, 1, 1) if k % 2 == 0 else Color(1.0, 0.6, 0.6), "kind": "rect", "life": 4.0, "dmg": dmg})
		1:  # Knives from both sides.
			for k in 2:
				var from_left := k == 0
				var y := clampf(soul_pos.y + rng.randf_range(-70, 70), 30.0, 420.0)
				_spawn_p3_bullet({"pos": Vector2(-10 if from_left else 650, y), "vel": Vector2(165 if from_left else -165, 0),
					"size": Vector2(16, 5), "color": Color(1, 0.2, 0.2), "kind": "knife", "life": 4.5, "dmg": dmg})
		2:  # Frisk's straight slashes: white warning then red band.
			var x2 := rng.randf_range(40.0, 600.0)
			if absf(x2 - soul_pos.x) < 46.0:
				x2 = clampf(soul_pos.x + (64.0 if soul_pos.x < 320.0 else -64.0), 40.0, 600.0)
			_spawn_p3_bullet({"pos": Vector2(x2, 230), "vel": Vector2.ZERO, "size": Vector2(23, 230),
				"color": Color(1, 0.15, 0.15), "kind": "warn", "life": 0.48, "max_life": 0.48, "dmg": dmg + 1})
		3:  # Falling corrupted words.
			for k in 3:
				var tok: String = CORRUPT_TOKENS[rng.randi() % CORRUPT_TOKENS.size()]
				_spawn_p3_bullet({"pos": Vector2(clampf(soul_pos.x + rng.randf_range(-90, 90), 40, 600), -10),
					"vel": Vector2(0, rng.randf_range(105, 140)), "size": Vector2(tok.length() * 5.0, 8.0),
					"color": Color(1.0, 0.85, 0.85), "kind": "text", "text": tok, "life": 5.0, "dmg": dmg - 1})
	wave_index += 1


func _update_attack(delta: float) -> void:
	attack_time += delta
	var v := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	soul_pos += v * 155.0 * delta
	var inset := 12.0
	soul_pos.x = clampf(soul_pos.x, box.position.x + inset, box.end.x - inset)
	soul_pos.y = clampf(soul_pos.y, box.position.y + inset, box.end.y - inset)

	spawn_timer -= delta
	if debug_no_attacks:
		spawn_timer = 999.0
	if spawn_timer <= 0.0:
		if phase == 1:
			if wave_index % 2 == 0:
				_spawn_boss_slash()
				spawn_timer = 1.05
			else:
				_spawn_boss_knife_rain()
				spawn_timer = 0.42
			wave_index += 1
		else:
			if wave_index % 5 == 4:
				_spawn_boss_slash()
				spawn_timer = 1.05
			else:
				_spawn_corrupt_text()
				spawn_timer = 0.55
			wave_index += 1

	var i := bullets.size() - 1
	while i >= 0:
		var b: Dictionary = bullets[i]
		b.life -= delta
		b.pos += b.vel * delta
		if float(b.wob) != 0.0:
			b.pos.y = b.base.y + sin(attack_time * float(b.wob_freq) + float(b.phase)) * float(b.wob)
		if str(b.kind) == "warn":
			if b.life <= 0.0:
				b.kind = "slash"
				b.life = 0.22
				b.max_life = 0.22
				Audio.play_sfx("slash", -8.0)
		elif str(b.kind) == "slash":
			if b.life <= 0.0:
				bullets.remove_at(i)
				i -= 1
				continue
		var out: bool = b.pos.x < box.position.x - 46 or b.pos.x > box.end.x + 46 or b.pos.y < box.position.y - 46 or b.pos.y > box.end.y + 46
		if out or b.life <= 0.0:
			bullets.remove_at(i)
			i -= 1
			continue
		if str(b.kind) != "warn":
			var half: Vector2 = b.size
			if Rect2(b.pos - half, half * 2.0).grow(-1.0).intersects(Rect2(soul_pos - Vector2(4, 4), Vector2(8, 8))) and invuln <= 0.0:
				_hurt(int(b.dmg))
				if str(b.kind) == "slash":
					bullets.remove_at(i)
					i -= 1
					continue
		i -= 1


func _spawn_boss_slash() -> void:
	# Frisk's knife arc: white flash line, then a red vertical cut.
	var x := rng.randf_range(box.position.x + 44, box.end.x - 44)
	if absf(x - soul_pos.x) < 44.0:
		x = clampf(soul_pos.x + (58.0 if soul_pos.x < 320.0 else -58.0), box.position.x + 40, box.end.x - 40)
	_spawn_p3_bullet({"pos": Vector2(x, box.position.y + box.size.y * 0.5), "vel": Vector2.ZERO,
		"size": Vector2(22, box.size.y * 0.5), "color": Color(1, 0.15, 0.15), "kind": "warn",
		"life": 0.58, "max_life": 0.58, "dmg": 4})
	# Second cut slightly offset for a slash arc feeling.
	var x2 := clampf(x + (34.0 if rng.randf() < 0.5 else -34.0), box.position.x + 40, box.end.x - 40)
	if absf(x2 - soul_pos.x) > 50.0:
		_spawn_p3_bullet({"pos": Vector2(x2, box.position.y + box.size.y * 0.5), "vel": Vector2.ZERO,
			"size": Vector2(12, box.size.y * 0.5), "color": Color(1, 0.15, 0.15), "kind": "warn",
			"life": 0.74, "max_life": 0.74, "dmg": 3})


func _spawn_boss_knife_rain() -> void:
	var from_right := rng.randf() < 0.5
	var y := rng.randf_range(box.position.y + 20, box.end.y - 20)
	_spawn_p3_bullet({"pos": Vector2(box.end.x + 14 if from_right else box.position.x - 14, y),
		"vel": Vector2(-150.0 if from_right else 150.0, 0), "size": Vector2(15, 5),
		"color": Color(1, 0.2, 0.2), "kind": "knife", "life": 4.5, "dmg": 4})


func _spawn_corrupt_text() -> void:
	# Corrupted words and code lines fall into the box.
	var tok: String = CORRUPT_TOKENS[rng.randi() % CORRUPT_TOKENS.size()]
	var x := rng.randf_range(box.position.x + 34, box.end.x - 34)
	_spawn_p3_bullet({"pos": Vector2(x, box.position.y - 10), "vel": Vector2(rng.randf_range(-12, 12), rng.randf_range(95, 140)),
		"size": Vector2(tok.length() * 5.0, 8.0), "color": Color(1.0, 0.82, 0.82) if rng.randf() < 0.7 else Color(0.75, 0.9, 1.0),
		"kind": "text", "text": tok, "life": 5.0, "dmg": 3})
	if rng.randf() < 0.35:
		_spawn_p3_bullet({"pos": Vector2(rng.randf_range(box.position.x + 20, box.end.x - 20), rng.randf_range(box.position.y + 20, box.end.y - 20)),
			"vel": Vector2(rng.randf_range(-40, 40), rng.randf_range(-25, 25)), "size": Vector2(6, 6),
			"color": Color(1.0, 0.55, 0.55), "kind": "circle", "life": 2.0, "dmg": 3})


func _hurt(dmg: int) -> void:
	if invuln > 0.0:
		return
	GameState.damage(dmg)
	invuln = 1.0
	hurt_flash = 0.25
	shake_screen = 0.25
	Audio.play_sfx("hurt")
	Glitch.pulse(0.7, 0.3)


# ================================================================ PROCESS

var _btrace_t := 0.0
var _b_state_last := -1
var _b_state_t := 0.0

func _trace_boss(delta: float) -> void:
	# With `-- --trace-rooms`, write one boss state line every 0.10 s for the
	# real-key boss driver: phase, state, HP, meters, soul positions, nearest
	# bullet, menu/sub-menu indices, time spent in the current state.
	if state != _b_state_last:
		_b_state_last = state
		_b_state_t = 0.0
	_b_state_t += delta
	if not (OS.get_cmdline_user_args().has("--trace-rooms") or OS.get_cmdline_args().has("--trace-rooms")):
		return
	_btrace_t -= delta
	if _btrace_t > 0.0:
		return
	_btrace_t = 0.10
	var nx := 0.0
	var ny := 0.0
	var nk := "-"
	var nd := 9999.0
	var bl := ""
	for b in bullets:
		var dv: Vector2 = b.pos - soul_pos
		var dl := dv.length()
		if dl < nd:
			nd = dl; nx = dv.x; ny = dv.y; nk = str(b.get("kind", "?"))
		if bl.length() < 9000:
			var hs: Vector2 = b.size
			bl += "%s:%d:%d:%d:%d:%d:%d:%.2f;%s" % [str(b.get("kind", "?")), int(b.pos.x), int(b.pos.y), int(b.vel.x), int(b.vel.y), int(hs.x), int(hs.y), float(b.life), ("1" if str(b.get("kind", "")) == "warn" else "0")]
	var tf := FileAccess.open("user://boss_trace.log", FileAccess.READ_WRITE)
	if tf == null:
		tf = FileAccess.open("user://boss_trace.log", FileAccess.WRITE)
	tf.seek_end()
	tf.store_line("B phase=%d state=%d boss=%d hp=%d attack=%d ow=%d load=%d/%d lt=%.2f p3t=%.2f rw=%.1f det=%.1f sx=%d sy=%d fx=%d fy=%d n=%d nx=%d ny=%d nd=%d nk=%s menu=%d sub=%d nsub=%d st=%.2f bul=%s" % [phase, state, boss_hp, GameState.hp, attack_count, overwrite_meter, load_grab, load_need, load_t, p3_time, rewrite, determination, int(soul_pos.x), int(soul_pos.y), int(frisk_soul.x), int(frisk_soul.y), bullets.size(), int(nx), int(ny), int(minf(nd, 999.0)), nk, menu_index, sub_index, sub_items.size(), _b_state_t, bl])
	tf.close()


func _process(delta: float) -> void:
	_trace_boss(delta)
	time += delta
	if invuln > 0.0:
		invuln = maxf(0.0, invuln - delta)
	if hurt_flash > 0.0:
		hurt_flash = maxf(0.0, hurt_flash - delta)
	if boss_flash > 0.0:
		boss_flash = maxf(0.0, boss_flash - delta)
	if boss_shake > 0.0:
		boss_shake = maxf(0.0, boss_shake - delta)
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


# =================================================================== DRAW

func _frisk_anim_pose(t_override: float = -1.0) -> Dictionary:
	# Per-frame animation of the separate Frisk parts (legs / torso / head / knife).
	# Idle: breathing, arms and legs sway, head bobs. Other states: attack lunge, hurt,
	# heal (item), phase 2 fever shake and phase 3 glitch drift.
	var t: float = time if t_override < 0.0 else t_override
	var breathe := sin(t * 2.2)
	var pose := {
		"legs": "legs_b",
		"legs_x": sin(t * 1.1 + 0.3) * 1.2,
		"legs_rot": sin(t * 1.1 + 0.9) * 0.010,
		"torso_y": breathe * 1.8,
		"torso_rot": sin(t * 2.2 + 0.4) * 0.022,
		"head_y": breathe * 1.8 + sin(t * 2.2 + 0.8) * 1.4,
		"head_rot": sin(t * 2.2 + 1.2) * 0.040,
		"lunge": 0.0,
		"bounce": 0.0,
		"knife": 0.0,
	}
	match state:
		State.FIGHT_AIM:
			pose.legs = "legs_a"
			pose.lunge = -4.0 + sin(t * 20.0) * 1.5
			pose.torso_rot = -0.07
			pose.head_rot = -0.05
			pose.torso_y = 2.0
			pose.knife = -0.25 + sin(t * 18.0) * 0.08
		State.ATTACK_ANIM:
			pose.legs = "legs_a"
			pose.lunge = -22.0 * clampf(attack_time / 0.25, 0.0, 1.0)
			pose.torso_rot = -0.10
			pose.head_rot = -0.07
			pose.torso_y = 2.5
			pose.knife = 0.35
		State.LOSE:
			pose.legs = "legs_a"
			pose.torso_rot = 0.05
			pose.head_rot = 0.10
			pose.torso_y = 5.0
			pose.head_y = 7.0
		State.FRISK_ITEM:
			pose.bounce = absf(sin(t * 7.0)) * 3.5
			pose.head_rot = 0.10 + sin(t * 5.0) * 0.06
			pose.torso_rot = 0.03
			pose.knife = 0.5 + sin(t * 7.0) * 0.2
		State.ENEMY_TALK:
			pose.head_rot = sin(t * 3.4) * 0.06
			pose.torso_rot = sin(t * 3.4 + 0.5) * 0.02
		State.VICTORY:
			pose.torso_y = -1.5
			pose.head_rot = -0.06
	if state != State.FIGHT_AIM and state != State.ATTACK_ANIM:
		pose.knife = sin(t * 2.2 + 1.6) * 0.07
	if phase == 2:
		pose.torso_rot += sin(t * 9.0) * 0.030
		pose.head_rot += sin(t * 11.0) * 0.045
		pose.legs_x += sin(t * 13.0) * 1.6
		pose.torso_y += sin(t * 8.0 + 1.0) * 1.0
	if phase == 3:
		pose.torso_rot += sin(t * 17.0) * 0.035
		pose.head_rot += sin(t * 19.0) * 0.05
	if boss_flash > 0.0:
		pose.torso_rot += 0.08
		pose.head_rot += 0.10
	return pose


func _draw_frisk_part(tex: Texture2D, spr_off: Vector2, spr_size: Vector2, pivot: Vector2, angle: float, origin: Vector2, scale_f: float, mod: Color) -> void:
	if tex == null:
		return
	draw_set_transform(origin + pivot * scale_f, angle, Vector2.ONE)
	draw_texture_rect(tex, Rect2((spr_off - pivot) * scale_f, spr_size * scale_f), false, mod)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_frisk(pos_center_x: float, top_y: float, scale_f: float, head_name: String, knife_angle: float, alpha: float = 1.0, jitter: Vector2 = Vector2.ZERO) -> void:
	var origin := Vector2(pos_center_x - 36.0 * scale_f, top_y) + jitter
	var mod := Color(1, 1, 1, alpha)
	if boss_flash > 0.0:
		mod = Color(1.0, 0.35, 0.35, alpha)
	# Red aura behind him.
	draw_circle(Vector2(pos_center_x, top_y + 100.0 * scale_f), 62.0 * scale_f, Color(1.0, 0.1, 0.1, 0.07 + 0.05 * absf(sin(time * 3.0))))
	var pose := _frisk_anim_pose()
	var lunge: float = float(pose.lunge)
	var torso_y: float = float(pose.torso_y)
	var bounce: float = float(pose.bounce)
	var legs_tex := UiKit.tex(PARTS + str(pose.legs) + ".png")
	var torso_tex := UiKit.tex(PARTS + "torso_knife.png")
	var head_tex := UiKit.tex(PARTS + head_name + ".png")
	var body_origin := origin + Vector2(lunge, 0.0)
	# Legs pivot around the hips, tiny sway.
	_draw_frisk_part(legs_tex, Vector2(6, 100), Vector2(62, 46), Vector2(37, 103), float(pose.legs_rot), body_origin + Vector2(float(pose.legs_x), bounce * 0.4), scale_f, mod)
	# Torso pivots around the hips and rises/falls with the breath.
	var torso_origin := body_origin + Vector2(0.0, torso_y - bounce)
	_draw_frisk_part(torso_tex, Vector2(4, 52), Vector2(66, 52), Vector2(37, 103), float(pose.torso_rot), torso_origin, scale_f, mod)
	# Head pivots around the neck.
	var head_origin := torso_origin + Vector2(0.0, float(pose.head_y) - torso_y)
	_draw_frisk_part(head_tex, Vector2(0, 0), Vector2(72, 62), Vector2(36, 60), float(pose.head_rot), head_origin, scale_f, mod)
	# Knife in the hand, follows the torso.
	var knife := UiKit.tex("res://assets/battle/boss/spr_strike_0.png")
	if knife != null:
		var hand := torso_origin + Vector2(60, 78) * scale_f
		draw_set_transform(hand, knife_angle + float(pose.knife), Vector2(scale_f * 0.9, scale_f * 0.9))
		draw_texture(knife, Vector2(-13, -55), mod)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw() -> void:
	var shake := Vector2.ZERO
	if shake_screen > 0.0:
		shake = Vector2(rng.randf_range(-5, 5), rng.randf_range(-5, 5)) * (shake_screen / 0.8)
	# Background.
	draw_rect(Rect2(0, 0, 640, 480), Color(0, 0, 0))
	# Pass P2: the boss arena is STATIC too: the two-sided arena (battlebg_1)
	# for phases 1-2, the junk pile for phase 3. No time-based frame swap.
	var bg_file := "battlebg_1.png"
	if phase == 3:
		bg_file = "garbagebg_0.png"
	var bgt := UiKit.tex("res://assets/battle/ui/" + bg_file)
	if bgt != null:
		if phase == 3:
			draw_texture_rect(bgt, Rect2(0, 0, 640, 480), true, Color(1, 1, 1, 0.25))
		else:
			draw_texture_rect(bgt, Rect2(0, 0, 640, 480), false, Color(1, 1, 1, 0.55))
	if hurt_flash > 0.0:
		draw_rect(Rect2(0, 0, 640, 480), Color(1.0, 0, 0, 0.14 * (hurt_flash / 0.25)))

	if phase == 3:
		_draw_phase3(shake)
		return

	# Frisk boss sprite: chooses expression from the current state.
	var heads := ["head_smirk", "head_serious_red", "head_calm"]
	if phase == 2:
		heads = ["head_shock", "head_smile_red", "head_serious_red"]
	if state == State.FRISK_ITEM:
		heads = ["head_happy"]
	if state == State.LOAD_GRAB:
		heads = ["head_blood_red"]
	var head_name: String = heads[int(time * 1.3) % heads.size()]
	var knife_angle := 0.45 + sin(time * 2.0) * 0.06
	if state == State.ENEMY_ATTACK and phase == 1:
		knife_angle = 0.3 + sin(attack_time * 6.0) * 0.7
	if state == State.FIGHT_AIM:
		knife_angle = -0.4
	var jitter := Vector2.ZERO
	if boss_shake > 0.0:
		jitter = Vector2(rng.randf_range(-5, 5), rng.randf_range(-3, 3))
	_draw_frisk(320.0 + shake.x, -8.0 + shake.y, 2.0, head_name, knife_angle, 1.0, jitter)

	# Boss name + HP.
	UiKit.draw_text(self, Vector2(34, 22), "FRISK", 20, UiKit.WHITE)
	UiKit.draw_text(self, Vector2(34, 40), "LV 15", 12, Color(1.0, 0.45, 0.45))
	var phase_total := 240.0
	if phase == 1:
		UiKit.draw_hp_bar(self, Vector2(478, 18), boss_hp - P1_FLOOR + 0, 80, 120)
		UiKit.draw_text(self, Vector2(478, 44), "THE MIRROR", 11, UiKit.GREY)
	else:
		UiKit.draw_hp_bar(self, Vector2(478, 18), boss_hp - P2_FLOOR, 80, 120)
		UiKit.draw_text(self, Vector2(478, 44), "INTERFACE THEFT", 11, UiKit.GREY)

	if damage_number_time > 0.0:
		var rise := (0.9 - damage_number_time) * 20.0
		UiKit.draw_text_center(self, Vector2(320, 190 - rise), damage_number, 26, Color(1, 0.35, 0.35), true)

	# Box (cracked in phase 2).
	UiKit.draw_battle_box(self, box, UiKit.WHITE, 4.0)
	if phase == 2:
		_draw_cracks(box, ui_cracks if state != State.ENEMY_ATTACK else maxi(ui_cracks, 6))

	# Box content.
	if state == State.FRISK_ITEM:
		UiKit.draw_text(self, Vector2(box.position.x + 98, box.position.y + 20), "FRISK's ITEM", 13, UiKit.GREY)
		for i in frisk_item_list.size():
			var sel := (str(frisk_item_list[i]) == frisk_item_name)
			UiKit.draw_text(self, Vector2(box.position.x + 30, box.position.y + 48 + i * 22), "* " + str(frisk_item_list[i]), 16, UiKit.YELLOW if sel else UiKit.WHITE)
			if sel:
				UiKit.draw_heart(self, Vector2(box.position.x + 16, box.position.y + 42 + i * 22), UiKit.RED, 2)
	if state == State.LOAD_GRAB:
		_draw_load_grab()
	if line_text != "" and state != State.VICTORY and state != State.LOSE and state != State.LOAD_GRAB:
		_draw_wrapped(line_text, box.position.x + 18, box.position.y + 30, box.size.x - 36, 16, UiKit.WHITE if phase == 1 else Color(1.0, 0.88, 0.88))
	if state == State.ACT_SUB or state == State.ITEM_SUB or state == State.MERCY_SUB:
		_draw_submenu()
	if state == State.FIGHT_AIM:
		UiKit.draw_text(self, Vector2(box.position.x + 10, box.position.y - 8), "FRISK", 14, UiKit.WHITE, true)
		UiKit.draw_text(self, Vector2(box.end.x - 150, box.position.y - 8), "[Z] STRIKE", 12, UiKit.GREY)
		for k in 9:
			draw_rect(Rect2(319, box.position.y + 12 + k * 10, 2, 5), Color(1, 1, 1, 0.45))
		draw_rect(Rect2(aim_x - 2, box.position.y + 8, 4, box.size.y - 16), UiKit.WHITE)
		draw_rect(Rect2(aim_x - 6, box.position.y + 8, 12, 3), UiKit.YELLOW)
		draw_rect(Rect2(aim_x - 6, box.end.y - 11, 12, 3), UiKit.YELLOW)

	# Bullets.
	for b in bullets:
		_draw_bullet(b, shake)

	# Soul.
	if soul_visible:
		var blink := invuln > 0.0 and int(invuln * 16.0) % 2 == 0
		if not blink:
			var ht := UiKit.tex("res://assets/battle/ui/heart_red_0.png")
			var sp := soul_pos + shake
			if ht != null:
				draw_texture_rect(ht, Rect2(sp.x - 8, sp.y - 8, 16, 16), false)
			else:
				UiKit.draw_heart(self, sp, UiKit.RED, 2)

	# Bottom: buttons (phase 2: shifted and cracking) or player HP.
	var in_menu := state == State.MENU or state == State.ACT_SUB or state == State.ITEM_SUB or state == State.MERCY_SUB or state == State.FIGHT_AIM
	if in_menu:
		var menu_labels: Array = MENU_LABELS
		for i in 4:
			var sel: bool = (state == State.MENU and i == menu_index)
			var tex_path: String = "res://assets/battle/ui/" + str(MENU_TEXTURES[i][1 if sel else 0])
			var tex := UiKit.tex(tex_path)
			var bx: float = BUTTON_X[i]
			if phase == 2:
				bx += float(ui_offsets[i]) + sin(time * 11.0 + i * 2.0) * 3.0
			if tex != null:
				draw_texture_rect(tex, Rect2(bx, BUTTON_Y, 110, 42), false)
			else:
				UiKit.draw_text(self, Vector2(bx + 14, BUTTON_Y + 28), menu_labels[i], 18, UiKit.YELLOW if sel else UiKit.ORANGE)
			if phase == 2:
				# Cracks over the buttons.
				var cc := Color(1, 1, 1, 0.8)
				draw_line(Vector2(bx + 12, BUTTON_Y + 6), Vector2(bx + 52, BUTTON_Y + 34), cc, 1.5)
				draw_line(Vector2(bx + 52, BUTTON_Y + 34), Vector2(bx + 80, BUTTON_Y + 20), cc, 1.5)
				draw_line(Vector2(bx + 76, BUTTON_Y + 38), Vector2(bx + 98, BUTTON_Y + 8), Color(1.0, 0.2, 0.2, 0.8), 1.2)
			if sel:
				UiKit.draw_heart(self, Vector2(bx - 16, BUTTON_Y + 21), UiKit.RED, 2)
	else:
		_draw_player_hp()


func _draw_cracks(rect: Rect2, count: int) -> void:
	for i in count:
		var h1 := fmod(sin(float(i) * 12.9898 + 4.1) * 43758.5453, 1.0)
		var h2 := fmod(sin(float(i) * 78.233 + 1.7) * 43758.5453, 1.0)
		var h3 := fmod(sin(float(i) * 39.317 + 9.3) * 43758.5453, 1.0)
		var side := i % 4
		var p0 := Vector2.ZERO
		if side == 0:
			p0 = Vector2(rect.position.x + absf(h1) * rect.size.x, rect.position.y)
		elif side == 1:
			p0 = Vector2(rect.position.x + absf(h1) * rect.size.x, rect.end.y)
		elif side == 2:
			p0 = Vector2(rect.position.x, rect.position.y + absf(h1) * rect.size.y)
		else:
			p0 = Vector2(rect.end.x, rect.position.y + absf(h1) * rect.size.y)
		var mid := p0 + Vector2((absf(h2) - 0.5) * 46.0, (absf(h3) - 0.5) * 46.0)
		var end := mid + Vector2((absf(h3) - 0.5) * 70.0, (absf(h2) - 0.5) * 70.0)
		draw_line(p0, mid, Color(1, 1, 1, 0.85), 2.0)
		draw_line(mid, end, Color(1.0, 0.3, 0.3, 0.85), 1.5)


func _draw_load_grab() -> void:
	# The LOAD button, top-right, filling up. Mash Z to stop it.
	var br := Rect2(454, 56, 150, 40)
	draw_rect(br.grow(3), UiKit.WHITE)
	draw_rect(br, Color(0.1, 0.02, 0.02))
	var prog := clampf(load_t / load_duration, 0.0, 1.0)
	draw_rect(Rect2(br.position.x, br.end.y - 5, br.size.x * prog, 5), Color(1.0, 0.2, 0.2))
	UiKit.draw_text(self, Vector2(br.position.x + 12, br.position.y + 27), "LOAD [%d/%d]" % [load_grab, load_need], 16, UiKit.YELLOW if int(time * 10) % 2 == 0 else UiKit.ORANGE)
	UiKit.draw_text(self, Vector2(box.position.x + 18, box.position.y + 34), "MASH Z / ENTER TO TEAR THE CURSOR AWAY FROM LOAD!", 16, UiKit.WHITE)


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
			var slice := UiKit.tex("res://assets/battle/boss/spr_slice_o_1.png")
			if slice != null:
				draw_set_transform(Vector2(p.x, p.y), 0.0, Vector2(1.8, 0.9))
				draw_texture(slice, Vector2(-13, -55))
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"knife":
			var knife := UiKit.tex("res://assets/battle/boss/spr_strike_0.png")
			if knife != null:
				var ang := PI * 0.5 if b.vel.x < 0 else -PI * 0.5
				draw_set_transform(p, ang, Vector2(0.62, 0.62))
				draw_texture(knife, Vector2(-13, -55))
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			else:
				draw_rect(Rect2(p - b.size, b.size * 2.0), c)
		"text":
			var tok := str(b.get("text", "ERR"))
			if tok.length() > 0:
				UiKit.draw_text(self, Vector2(p.x - tok.length() * 3.0, p.y), tok, 14, c)


func _draw_player_hp() -> void:
	UiKit.draw_text(self, Vector2(32, 442), "YOU", 14, UiKit.WHITE)
	UiKit.draw_text(self, Vector2(76, 442), "LV %d" % GameState.lv, 14, UiKit.WHITE)
	UiKit.draw_hp_bar(self, Vector2(140, 433), GameState.hp, GameState.max_hp, 110)
	UiKit.draw_text(self, Vector2(258, 443), "%d / %d" % [GameState.hp, GameState.max_hp], 14, UiKit.WHITE)


func _draw_submenu() -> void:
	var x := box.position.x + 26
	var y := box.position.y + 28
	UiKit.draw_text(self, Vector2(box.end.x - 110, box.position.y + 24), sub_title, 13, UiKit.DIM)
	if sub_items.is_empty():
		UiKit.draw_text(self, Vector2(x + 18, y), "* (empty)", 16, UiKit.GREY)
		return
	for i in mini(sub_items.size(), 5):
		var label := "* " + str(sub_items[i])
		if sub_title == "ITEM" and str(sub_items[i]) != "BACK":
			label += "  x%d" % GameState.items.count(str(sub_items[i]))
		var col := UiKit.YELLOW if i == sub_index else UiKit.WHITE
		UiKit.draw_text(self, Vector2(x + 18, y + i * 22), label, 16, col)
		if i == sub_index:
			UiKit.draw_heart(self, Vector2(x + 2, y + i * 22 - 6), UiKit.RED, 2)
	UiKit.draw_text(self, Vector2(box.end.x - 90, box.end.y - 12), "X: BACK", 11, UiKit.DIM)


func _draw_phase3(shake: Vector2) -> void:
	# Broken box shards flying away.
	var st := clampf(shatter_t / 1.6, 0.0, 1.0)
	for i in 14:
		var h := fmod(sin(float(i) * 12.9898 + 3.1) * 43758.5453, 1.0)
		var h2 := fmod(sin(float(i) * 45.233 + 5.7) * 43758.5453, 1.0)
		var sx := 320.0 + (h - 0.5) * 560.0 * (0.25 + st)
		var sy := 320.0 + (h2 - 0.5) * 300.0 * (0.25 + st) - st * 40.0
		var ang := st * (h - 0.5) * 4.0
		var col := Color(1, 1, 1, clampf(1.0 - st * 0.6, 0.2, 1.0))
		draw_set_transform(Vector2(sx, sy) + shake, ang, Vector2.ONE)
		draw_rect(Rect2(-14, -3, 28, 6), col)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Frisk on the left, still holding the knife.
	var head_name := "head_blood_red" if int(time * 2.2) % 2 == 0 else "head_smile_red"
	_draw_frisk(72.0 + shake.x, 36.0 + shake.y * 0.3, 2.0, head_name, 0.45 + sin(time * 3.0) * 0.1, 0.95)

	# Giant SAVE button in the middle.
	var pulse := 0.5 + 0.5 * sin(time * 5.0)
	draw_circle(SAVE_RECT.position + SAVE_RECT.size * 0.5, 66.0 + pulse * 8.0, Color(1.0, 0.95, 0.3, 0.07 + 0.05 * pulse))
	var save_tex := UiKit.tex("res://assets/battle/ui/spr_savebt_1.png")
	if save_tex != null:
		draw_texture_rect(save_tex, SAVE_RECT, false)
	else:
		draw_rect(SAVE_RECT, Color(1.0, 0.9, 0.2))
		UiKit.draw_text(self, SAVE_RECT.position + Vector2(20, 28), "SAVE", 20, UiKit.BLACK)
	# Rewrite progress ring/bar.
	UiKit.draw_text(self, Vector2(SAVE_RECT.position.x - 6, SAVE_RECT.position.y - 10), "SAVE INTEGRITY", 11, UiKit.GREY)
	UiKit.draw_hp_bar(self, Vector2(SAVE_RECT.position.x - 6, SAVE_RECT.end.y + 10), int(round(rewrite)), 100, 122)
	UiKit.draw_text(self, Vector2(SAVE_RECT.end.x + 22, SAVE_RECT.end.y + 22), "%d%%" % int(round(rewrite)), 14, UiKit.YELLOW)

	# Frisk's soul (pink/yellow) and yours (red).
	var fs := frisk_soul + shake
	var pt := UiKit.tex("res://assets/battle/ui/heart_yellow_0.png")
	if pt != null:
		draw_texture_rect(pt, Rect2(fs.x - 8, fs.y - 8, 16, 16), false)
	else:
		UiKit.draw_heart(self, fs, Color(1.0, 0.6, 0.75), 2)
	UiKit.draw_text(self, Vector2(fs.x - 18, fs.y - 12), "FRISK", 9, Color(1.0, 0.6, 0.75, 0.9))

	if invuln <= 0.0 or int(invuln * 16.0) % 2 != 0:
		var ht := UiKit.tex("res://assets/battle/ui/heart_red_0.png")
		var sp := soul_pos + shake
		if ht != null:
			draw_texture_rect(ht, Rect2(sp.x - 8, sp.y - 8, 16, 16), false)
		else:
			UiKit.draw_heart(self, sp, UiKit.RED, 2)

	# Bullets.
	for b in bullets:
		_draw_bullet(b, shake)

	# Bottom HUD: player HP, DETERMINATION meter and hints.
	_draw_player_hp()
	var det_rect := Rect2(250, 432, 180, 12)
	draw_rect(det_rect, Color(0.2, 0.05, 0.05))
	draw_rect(Rect2(det_rect.position.x, det_rect.position.y, det_rect.size.x * clampf(determination / 100.0, 0.0, 1.0), det_rect.size.y), Color(1.0, 0.45, 0.2))
	UiKit.draw_text(self, Vector2(det_rect.position.x, det_rect.position.y - 4), "DETERMINATION", 10, UiKit.GREY)
	if determination >= 100.0:
		var blink := int(time * 8.0) % 2 == 0
		UiKit.draw_text(self, Vector2(det_rect.position.x + 6, det_rect.position.y + 11), "PRESS X — OVERWRITE BURST", 10, UiKit.YELLOW if blink else UiKit.WHITE)
	draw_rect(Rect2(0, 456, 640, 24), Color(0, 0, 0, 0.75))
	UiKit.draw_text_center(self, Vector2(320, 473), "ARROWS: MOVE   Z: WRITE ON SAVE   X: OVERWRITE BURST   (BLOCK HIS SOUL WITH YOURS)", 11, UiKit.GREY)

	if p3_text != "" and p3_text_time > 0.0:
		UiKit.draw_text_center(self, Vector2(320, 108), p3_text, 14, UiKit.YELLOW, true)


func _draw_wrapped(text: String, x: float, y: float, width: float, size: int, color: Color) -> void:
	var f := UiKit.font()
	if f == null:
		return
	var max_chars := int(width / (size * 0.58))
	var words := text.split(" ")
	var lines: Array = []
	var cur := ""
	for w in words:
		if cur == "":
			cur = w
		elif cur.length() + 1 + w.length() <= max_chars:
			cur += " " + w
		else:
			lines.append(cur)
			cur = w
	lines.append(cur)
	var ly := y
	for i in mini(lines.size(), 5):
		UiKit.draw_text(self, Vector2(x, ly), str(lines[i]), size, color)
		ly += size + 5.0
