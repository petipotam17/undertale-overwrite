class_name RoomRenderer
extends Node2D
## Draws the whole overworld room procedurally: palette, floor tiles, props,
## NPC sprites, SAVE points, timeline echoes and the corruption overlay.
## Colours desaturate when reality stability is low and come back as it rises.

const FRISK_DIR := "res://assets/overworld/frisk/"
const FRISK_PARTS := "res://assets/battle/boss/frisk_parts/"

var room: Dictionary = {}
var time := 0.0
var npc_gone: Dictionary = {}
var npc_offset: Dictionary = {}
var item_taken: Dictionary = {}
var echo_ghost: Dictionary = {}
var echo_t := 0.0
var echo_duration := 2.6
var particles: Array = []
var _rng := RandomNumberGenerator.new()


func set_room(room_data: Dictionary) -> void:
	room = room_data
	echo_ghost = {}
	echo_t = 0.0
	_build_particles()


func _build_particles() -> void:
	particles.clear()
	_rng.seed = hash(str(room.get("id", ""))) + 99
	var count := 46
	for i in count:
		particles.append({
			"pos": Vector2(_rng.randf_range(0, 640), _rng.randf_range(0, 480)),
			"phase": _rng.randf_range(0, TAU),
			"size": 1 + (i % 2),
		})


func _process(delta: float) -> void:
	time += delta
	if not echo_ghost.is_empty():
		echo_t += delta
	_update_particles(delta)
	queue_redraw()


func _update_particles(delta: float) -> void:
	var ch := int(room.get("chapter", 1))
	for p in particles:
		var pos: Vector2 = p.pos
		match ch:
			1:  # Ruins: drifting ash and dust
				pos += Vector2(-8.0 + sin(time + p.phase) * 6.0, 12.0 + (p.size * 2.0)) * delta
			2:  # Snowdin: falling snow
				pos += Vector2(-14.0 + sin(time * 1.3 + p.phase) * 10.0, 36.0 + p.size * 6.0) * delta
			3:  # Waterfall: floating spores
				pos += Vector2(sin(time * 0.9 + p.phase) * 10.0, -8.0 + cos(time + p.phase) * 6.0) * delta
			4:  # Hotland: rising embers
				pos += Vector2(sin(time * 2.0 + p.phase) * 14.0, -26.0 - p.size * 8.0) * delta
			_:  # Corridor: golden dust
				pos += Vector2(sin(time + p.phase) * 6.0 + 5.0, -3.0 + cos(time * 1.4 + p.phase) * 4.0) * delta
		if pos.y > 484.0:
			pos.y = -4.0
		elif pos.y < -4.0:
			pos.y = 484.0
		if pos.x > 644.0:
			pos.x = -4.0
		elif pos.x < -4.0:
			pos.x = 644.0
		p.pos = pos


func _sat_factor() -> float:
	return clampf(0.55 + 0.45 * (SaveConflict.determination_stability / 100.0), 0.0, 1.0)


func _c(key: String, fallback: String = "ffffff") -> Color:
	var hex: String = str(room.get("palette", {}).get(key, fallback))
	return UiKit.sat(Color(hex), _sat_factor())


func _draw() -> void:
	if room.is_empty():
		return
	draw_rect(Rect2(0, 0, 640, 480), _c("bg"))
	var fr: Rect2 = room.get("floor_rect", Rect2(24, 24, 592, 432))
	draw_rect(fr, _c("floor"))
	var f2 := _c("floor2")
	var x := int(fr.position.x)
	while x < int(fr.end.x):
		var y := int(fr.position.y)
		while y < int(fr.end.y):
			if (int(x / 32) + int(y / 32)) % 2 == 0:
				draw_rect(Rect2(x, y, 32, 32), f2)
			y += 32
		x += 32

	# Walls / outer frame
	var wc := _c("wall")
	var ec := _c("accent")
	for wr in room.get("walls", []):
		var r: Rect2 = wr
		draw_rect(r, wc)
		# subtle edge highlight
		draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 2), UiKit.sat(ec, 0.35))

	# Floor edge shadow
	draw_rect(Rect2(fr.position.x, fr.position.y, fr.size.x, 3), Color(0, 0, 0, 0.35))
	draw_rect(Rect2(fr.position.x, fr.end.y - 3, fr.size.x, 3), Color(0, 0, 0, 0.35))

	# Props
	for prop in room.get("props", []):
		_draw_prop(prop)

	# Exits
	for ex in room.get("exits", []):
		var er: Rect2 = ex.rect
		draw_rect(er, _c("bg"))
		var pulse := 0.55 + 0.45 * sin(time * 4.0)
		var cx := er.position.x + er.size.x * 0.5
		draw_rect(Rect2(cx - 14, er.position.y + 4, 28, 4), Color(ec.r, ec.g, ec.b, pulse))
		UiKit.draw_text_center(self, Vector2(cx, er.position.y - 8), str(ex.get("label", "")), 12, Color(ec.r, ec.g, ec.b, 0.9), true)

	# SAVE points
	for sv in room.get("saves", []):
		_draw_save_point(sv.pos)

	# Timeline echoes
	for e in room.get("echoes", []):
		_draw_echo(e)

	# Items
	for it in room.get("items", []):
		if not item_taken.get(it.id, false):
			_draw_item(it)

	# NPCs
	for n in room.get("npcs", []):
		if npc_gone.get(n.id, false):
			continue
		var off: Vector2 = npc_offset.get(n.id, Vector2.ZERO)
		_draw_npc(n, off)

	# Corridor Frisk
	if room.has("frisk"):
		_draw_corridor_frisk(room.frisk.pos)

	# Active echo ghost (transparent memory of Frisk's action)
	if not echo_ghost.is_empty():
		_draw_echo_ghost(echo_ghost)

	# Ambient particles
	_draw_particles()

	# Corruption overlay driven by Frisk's proximity
	var corrupt := SaveConflict.get_corruption()
	if corrupt > 0.06:
		_draw_corruption(corrupt)


func _draw_prop(prop: Dictionary) -> void:
	var r: Rect2 = prop.get("rect", Rect2())
	var acc := _c("accent")
	var det := _c("detail")
	match str(prop.get("type", "")):
		"hole":
			draw_circle(r.position + r.size * 0.5, r.size.x * 0.62, Color(0, 0, 0, 0.85))
			draw_arc(r.position + r.size * 0.5, r.size.x * 0.62, 0, TAU, 24, _c("wall"), 3.0)
		"grass":
			draw_rect(r, Color(0, 0, 0, 0.12))
			var gx := r.position.x + 6.0
			while gx < r.end.x - 4.0:
				var gh := 4.0 + fmod(gx * 7.0, 5.0)
				draw_line(Vector2(gx, r.end.y - 4), Vector2(gx + 2, r.end.y - 4 - gh), UiKit.sat(acc, _sat_factor()), 1.5)
				draw_line(Vector2(gx + 6, r.end.y - 2), Vector2(gx + 5, r.end.y - 8), UiKit.sat(acc, _sat_factor()), 1.5)
				gx += 13.0
		"house":
			var body := UiKit.sat(Color(prop.get("body", "4a3a2c")), _sat_factor())
			var roof := UiKit.sat(Color(prop.get("roof", "2c2119")), _sat_factor())
			# roof trapezoid
			var roof_poly := PackedVector2Array([
				Vector2(r.position.x - 8, r.position.y + 4),
				Vector2(r.position.x + r.size.x + 8, r.position.y + 4),
				Vector2(r.position.x + r.size.x - 12, r.position.y - 26),
				Vector2(r.position.x + 12, r.position.y - 26),
			])
			draw_colored_polygon(roof_poly, roof)
			draw_rect(r, body)
			draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 3), Color(0, 0, 0, 0.4))
			if prop.get("door", false):
				var dr := Rect2(r.position.x + r.size.x * 0.5 - 16, r.end.y - 42, 32, 42)
				draw_rect(dr, UiKit.sat(Color("1b130e"), _sat_factor()))
				draw_rect(Rect2(dr.position.x, dr.position.y, 3, dr.size.y), Color(0, 0, 0, 0.5))
				draw_circle(Vector2(dr.end.x - 7, dr.position.y + 22), 2.0, UiKit.sat(Color("c9a227"), _sat_factor()))
			if prop.get("windows", false):
				var wy := r.position.y + 20.0
				draw_rect(Rect2(r.position.x + 22, wy, 24, 22), UiKit.sat(Color("0a0a0a"), 1.0))
				draw_rect(Rect2(r.end.x - 46, wy, 24, 22), UiKit.sat(Color("0a0a0a"), 1.0))
				draw_rect(Rect2(r.position.x + 24, wy + 2, 20, 18), Color(0.95, 0.75, 0.3, 0.25))
			if prop.get("burnt", false):
				draw_rect(Rect2(r.position.x + r.size.x - 44, r.end.y - 30, 30, 14), Color(0, 0, 0, 0.55))
				draw_rect(Rect2(r.position.x + 12, r.position.y + 8, 18, 8), Color(0, 0, 0, 0.45))
		"tree":
			var trunk := UiKit.sat(Color("1a2436"), _sat_factor())
			var snow := UiKit.sat(Color("e3ebf5"), _sat_factor())
			draw_rect(Rect2(r.position.x + r.size.x * 0.5 - 4, r.position.y + 16, 8, r.size.y - 16), trunk)
			draw_colored_polygon(PackedVector2Array([
				Vector2(r.position.x + r.size.x * 0.5, r.position.y),
				Vector2(r.position.x + r.size.x, r.position.y + 34),
				Vector2(r.position.x, r.position.y + 34),
			]), trunk)
			draw_colored_polygon(PackedVector2Array([
				Vector2(r.position.x + r.size.x * 0.5, r.position.y),
				Vector2(r.position.x + r.size.x * 0.82, r.position.y + 20),
				Vector2(r.position.x + r.size.x * 0.5, r.position.y + 14),
				Vector2(r.position.x + r.size.x * 0.18, r.position.y + 20),
			]), snow)
		"table":
			var tc := UiKit.sat(Color(prop.get("color", "4a3a2c")), _sat_factor())
			draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 6), tc)
			draw_rect(Rect2(r.position.x + 4, r.position.y + 6, 4, r.size.y - 6), tc.darkened(0.25))
			draw_rect(Rect2(r.end.x - 8, r.position.y + 6, 4, r.size.y - 6), tc.darkened(0.25))
		"rock":
			var rc := UiKit.sat(Color(prop.get("color", "2a211a")), _sat_factor())
			draw_colored_polygon(PackedVector2Array([
				Vector2(r.position.x, r.end.y), Vector2(r.position.x + 6, r.position.y + 6),
				Vector2(r.position.x + r.size.x * 0.6, r.position.y),
				Vector2(r.end.x, r.position.y + r.size.y * 0.5), Vector2(r.end.x, r.end.y),
			]), rc)
			draw_line(Vector2(r.position.x + 6, r.position.y + 6), Vector2(r.position.x + r.size.x * 0.5, r.position.y + r.size.y * 0.4), rc.lightened(0.2), 1.5)
		"crack":
			# Timeline crack: bright magenta fissure in the wall.
			var glow := 0.45 + 0.35 * sin(time * 5.0 + r.position.x)
			var cc := Color(0.9, 0.35, 1.0, glow)
			var p0 := Vector2(r.position.x, r.position.y + r.size.y * 0.5)
			var p1 := Vector2(r.position.x + r.size.x * 0.4, r.position.y + r.size.y * 0.2)
			var p2 := Vector2(r.position.x + r.size.x * 0.65, r.position.y + r.size.y * 0.8)
			var p3 := Vector2(r.end.x, r.position.y + r.size.y * 0.35)
			draw_polyline(PackedVector2Array([p0, p1, p2, p3]), cc, 2.5)
			draw_line(p1, Vector2(p1.x + 14, p1.y - 10), cc, 1.5)
			draw_line(p2, Vector2(p2.x + 10, p2.y + 10), cc, 1.5)
		"sign":
			var sc := UiKit.sat(Color("6b5a45"), _sat_factor())
			draw_rect(r, sc)
			draw_rect(Rect2(r.position.x, r.position.y, 2, r.size.y), sc.darkened(0.4))
			UiKit.draw_text(self, Vector2(r.position.x + 6, r.position.y + 13), str(prop.get("text", "")), 11, UiKit.sat(Color("ffffff"), 0.8))
		"pool":
			var pc := UiKit.sat(Color(prop.get("color", "0a3d5c")), _sat_factor())
			draw_rect(r, pc)
			for k in 4:
				var wy := r.position.y + 12 + k * 22
				var off := sin(time * 1.8 + k) * 8.0
				draw_line(Vector2(r.position.x + 10 + off, wy), Vector2(r.end.x - 12 + off, wy), Color(0.45, 0.85, 0.95, 0.35), 2.0)
		"lava":
			var lc := UiKit.sat(Color(prop.get("color", "ff5a1f")), _sat_factor())
			draw_rect(r, Color(lc.r * 0.45, lc.g * 0.25, 0.05))
			for k in 3:
				var ly := r.position.y + 14 + k * (r.size.y / 3.4)
				var lx := r.position.x + fmod(time * 20.0 + k * 37.0, maxf(1.0, r.size.x - 30.0))
				draw_line(Vector2(lx, ly), Vector2(lx + 24, ly), lc, 2.0)
				draw_circle(Vector2(r.position.x + fmod(time * 13.0 + k * 53.0, r.size.x), ly), 2.5, lc.lightened(0.2))
		"crystal":
			var cr := UiKit.sat(acc, _sat_factor())
			draw_colored_polygon(PackedVector2Array([
				Vector2(r.position.x + r.size.x * 0.5, r.position.y),
				Vector2(r.end.x, r.position.y + r.size.y * 0.55),
				Vector2(r.position.x + r.size.x * 0.5, r.end.y),
				Vector2(r.position.x, r.position.y + r.size.y * 0.55),
			]), cr)
			draw_line(Vector2(r.position.x + r.size.x * 0.5, r.position.y + 4), Vector2(r.position.x + r.size.x * 0.5, r.end.y - 4), cr.lightened(0.4), 1.5)
		"core_door":
			draw_rect(r, UiKit.sat(Color("1c2630"), _sat_factor()))
			var gl := 0.55 + 0.35 * sin(time * 3.0)
			draw_rect(Rect2(r.position.x + 6, r.position.y + 6, r.size.x - 12, r.size.y - 6), Color(0.2, 0.85, 1.0, 0.35 * gl))
			draw_rect(Rect2(r.position.x + 10, r.position.y + 10, r.size.x - 20, r.size.y - 10), UiKit.sat(Color("0a141c"), 1.0))
			UiKit.draw_text_center(self, Vector2(r.position.x + r.size.x * 0.5, r.position.y + 34), "CORE", 11, UiKit.CYAN)
		"window":
			var wc2 := UiKit.sat(Color("ffe066"), _sat_factor())
			draw_rect(r, wc2)
			draw_rect(Rect2(r.position.x + 4, r.position.y, r.size.x - 8, r.size.y), UiKit.sat(Color("fff2b0"), _sat_factor()))
			for k in 6:
				var py := r.position.y + k * (r.size.y / 6.0)
				draw_line(Vector2(r.position.x, py), Vector2(r.end.x, py), wc2.darkened(0.15), 2.0)
			# Light shaft on the floor.
			draw_colored_polygon(PackedVector2Array([
				Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.end.y),
				Vector2(r.end.x + 70, r.end.y + 30), Vector2(r.position.x + 30, r.end.y + 30),
			]), Color(1.0, 0.9, 0.5, 0.12))
		"carpet":
			draw_rect(r, UiKit.sat(Color(prop.get("color", "7a1420")), _sat_factor()))
			draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 3), UiKit.sat(Color("c9a227"), _sat_factor()))
			draw_rect(Rect2(r.position.x, r.end.y - 3, r.size.x, 3), UiKit.sat(Color("c9a227"), _sat_factor()))
		"pillar":
			draw_rect(r, UiKit.sat(Color("8a6d1a"), _sat_factor()))
			draw_rect(Rect2(r.position.x + 3, r.position.y, r.size.x - 6, r.size.y), UiKit.sat(Color("d9b23a"), _sat_factor()))


func _draw_save_point(pos: Vector2) -> void:
	var pulse := 0.6 + 0.4 * sin(time * 5.0)
	var col := Color(1.0, 0.92, 0.25)
	draw_circle(pos + Vector2(0, -14), 12.0, Color(1.0, 0.9, 0.3, 0.12 * pulse))
	var star := PackedVector2Array([
		pos + Vector2(0, -28), pos + Vector2(4, -18), pos + Vector2(14, -14), pos + Vector2(4, -10),
		pos + Vector2(0, 0), pos + Vector2(-4, -10), pos + Vector2(-14, -14), pos + Vector2(-4, -18),
	])
	draw_colored_polygon(star, col)
	draw_circle(pos + Vector2(0, -14), 2.5, UiKit.WHITE)
	# Unstable: sometimes a red glitch flicker over the save star.
	if SaveConflict.get_corruption() > 0.3 and fmod(time, 1.7) < 0.12:
		UiKit.draw_text_center(self, Vector2(pos.x, pos.y - 36), SaveConflict.frisk_stats_line(), 11, Color(1, 0.3, 0.3), true)


func _draw_echo(e: Dictionary) -> void:
	var pos: Vector2 = e.pos
	var found := GameState.has_echo(e.id)
	var kind: String = str(e.get("kind", "rift"))
	if kind == "flower":
		var glow := 0.55 + 0.35 * sin(time * 3.0 + pos.x)
		var cy := pos + Vector2(0, -22)
		draw_circle(cy, 16.0, Color(0.25, 0.85, 0.9, 0.16 * glow))
		draw_line(Vector2(pos.x, pos.y), cy, UiKit.sat(Color("2f8f7a"), 0.8), 2.5)
		# petals
		for i in 5:
			var a := -PI * 0.5 + (i - 2) * 0.5
			draw_colored_polygon(PackedVector2Array([
				cy, cy + Vector2(cos(a), sin(a)) * 12.0 + Vector2(-3, 0), cy + Vector2(cos(a), sin(a)) * 12.0 + Vector2(3, 0)
			]), Color(0.45, 0.95, 1.0, 0.85 * glow))
		draw_circle(cy, 3.0, Color(1, 1, 1, glow))
		if found:
			draw_circle(cy, 18.0, Color(0.4, 0.9, 1.0, 0.06))
	else:
		# Torn timeline rift: jagged magenta/black flicker.
		for k in range(-2, 3):
			var h := 24.0 + 6.0 * sin(time * 13.0 + k * 2.1 + pos.x)
			var x := pos.x + k * 4.0 + sin(time * 21.0 + k) * 1.5
			var a := 0.35 + 0.35 * absf(sin(time * 9.0 + k * 1.3))
			draw_rect(Rect2(x - 1.5, pos.y - 22 - h, 3.0, h + 22 + absf(k) * 4.0), Color(0.9, 0.35, 1.0, a if k != 0 else 0.85))
		draw_rect(Rect2(pos.x - 1.0, pos.y - 46, 2.0, 48), Color(0, 0, 0, 0.7))
		if not found:
			draw_colored_polygon(PackedVector2Array([
				Vector2(pos.x - 5, pos.y - 56), Vector2(pos.x + 5, pos.y - 56), Vector2(pos.x, pos.y - 48)
			]), Color(0.95, 0.45, 1.0, 0.9))


func _draw_item(it: Dictionary) -> void:
	var pos: Vector2 = it.pos
	if it.id == "burnt_pie":
		draw_circle(pos, 11.0, UiKit.sat(Color("b07a3a"), _sat_factor()))
		draw_circle(pos, 7.5, UiKit.sat(Color("241812"), _sat_factor()))
		draw_line(pos + Vector2(-4, -2), pos + Vector2(2, -5), Color(0.45, 0.35, 0.28), 1.5)
	else:
		draw_rect(Rect2(pos.x - 8, pos.y - 10, 16, 10), UiKit.sat(Color("f0e6d2"), _sat_factor()))
		draw_rect(Rect2(pos.x - 8, pos.y - 10, 16, 3), UiKit.sat(Color("d94b3b"), _sat_factor()))


func _draw_npc(n: Dictionary, off: Vector2) -> void:
	var pos: Vector2 = n.pos + off
	if str(n.get("drawn", "")) == "frisk_will":
		# Frisk's anchored will: red flickering silhouette.
		var flip := int(time * 11.0) % 3 == 0
		var tint := Color(1.0, 0.15, 0.15, 0.35 + 0.3 * absf(sin(time * 14.0)))
		var tex := UiKit.tex(FRISK_DIR + ("spr_maincharad_1" if flip else "spr_maincharad_0") + ".png")
		if tex != null:
			draw_texture_rect(tex, Rect2(pos.x - 10 + (2 if flip else 0), pos.y - 30, 20, 30), false, tint)
		return
	var tex := UiKit.tex(str(n.get("texture", "")))
	if tex == null:
		return
	var sz: Array = n.get("size", [20, 30])
	var w := float(sz[0])
	var h := float(sz[1])
	# soft shadow
	draw_circle(Vector2(pos.x, pos.y - 2), w * 0.36, Color(0, 0, 0, 0.28))
	# flickering frame change when Frisk is near
	if SaveConflict.frisk_pressure > 35.0 and int(time * 12.0) % 5 == 0:
		draw_texture_rect(tex, Rect2(pos.x - w * 0.5 + 2, pos.y - h, w, h), false, Color(1.0, 0.55, 0.55, 0.55))
	else:
		draw_texture_rect(tex, Rect2(pos.x - w * 0.5, pos.y - h, w, h), false)


func _draw_frisk_parts_at(origin: Vector2, scale_f: float, head_name: String, alpha: float, jitter: Vector2) -> void:
	# origin is the top-left of the 72x146 sprite space.
	var legs := UiKit.tex(FRISK_PARTS + "legs_b.png")
	var torso := UiKit.tex(FRISK_PARTS + "torso_plain.png")
	var head := UiKit.tex(FRISK_PARTS + head_name + ".png")
	var mod := Color(1, 1, 1, alpha)
	if legs != null:
		draw_texture_rect(legs, Rect2(origin + (Vector2(6, 100) + jitter) * scale_f, Vector2(62, 46) * scale_f), false, mod)
	if torso != null:
		draw_texture_rect(torso, Rect2(origin + (Vector2(4, 52) + jitter) * scale_f, Vector2(66, 52) * scale_f), false, mod)
	if head != null:
		draw_texture_rect(head, Rect2(origin + (Vector2(0, 0) + jitter) * scale_f, Vector2(72, 62) * scale_f), false, mod)


func _draw_corridor_frisk(pos: Vector2) -> void:
	var corrupt := SaveConflict.get_corruption()
	var scale_f := 0.42
	var origin := pos + Vector2(-36.0 * scale_f, -146.0 * scale_f)
	# Red aura
	draw_circle(pos + Vector2(0, -30), 34.0, Color(1.0, 0.1, 0.1, 0.10 + 0.12 * absf(sin(time * 3.0))))
	var heads := ["head_calm", "head_smirk", "head_blood_red", "head_shock", "head_serious_red"]
	var hi := 0
	var jitter := Vector2.ZERO
	if corrupt > 0.25:
		hi = int(time * (7.0 + corrupt * 9.0)) % heads.size()
		if int(time * 15.0) % 4 == 0:
			jitter = Vector2(1.5, 0)
	_draw_frisk_parts_at(origin, scale_f, heads[hi], 1.0, jitter)
	# Knife in hand
	var knife := UiKit.tex("res://assets/battle/boss/spr_strike_0.png")
	if knife != null:
		var kpos := pos + Vector2(12, -34)
		draw_set_transform(kpos, 0.35 + sin(time * 2.0) * 0.05, Vector2(0.42, 0.42))
		draw_texture(knife, Vector2(-13, -55))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_echo_ghost(e: Dictionary) -> void:
	var cfg: Dictionary = e.get("ghost", {})
	var pos: Vector2 = cfg.get("pos", Vector2(320, 240))
	var t := echo_t
	var fade := clampf(1.0 - (t - echo_duration) / 1.5, 0.0, 1.0)
	var flick := 0.45 + 0.35 * absf(sin(time * 18.0))
	var alpha := (0.55 if t < echo_duration else 0.25) * (0.6 + 0.4 * flick) * maxf(0.25, fade)
	# Slide a little during the slash
	var slide := Vector2.ZERO
	if cfg.get("slash", false) and t < echo_duration:
		slide = Vector2(lerpf(-18.0, 14.0, clampf(t / 1.2, 0.0, 1.0)), 0.0)
	if cfg.has("ghost_char"):
		var gt := UiKit.tex(str(cfg.ghost_char))
		if gt != null:
			var gs := gt.get_size()
			draw_texture_rect(gt, Rect2(pos.x - gs.x * 0.5 + slide.x, pos.y - gs.y + slide.y, gs.x, gs.y), false, Color(1.0, 0.2, 0.2, alpha))
	else:
		var fr_tex := UiKit.tex(FRISK_DIR + ("spr_maincharad_1" if int(time * 12.0) % 2 == 0 else "spr_maincharad_0") + ".png")
		if fr_tex != null:
			draw_texture_rect(fr_tex, Rect2(pos.x - 10 + slide.x, pos.y - 30 + slide.y, 20, 30), false, Color(1.0, 0.25, 0.25, alpha))
	# Ghost slash arc in transparent red
	if cfg.get("slash", false) and t < echo_duration:
		var p := clampf(t / echo_duration, 0.0, 1.0)
		var cy := pos.y - 14.0
		var x1 := pos.x - 26.0 + p * 40.0
		draw_colored_polygon(PackedVector2Array([
			Vector2(x1, cy - 46), Vector2(x1 + 10, cy - 46), Vector2(x1 + 16, cy + 46), Vector2(x1 + 6, cy + 46)
		]), Color(1.0, 0.1, 0.1, 0.35 * (1.0 - p)))
		var knife := UiKit.tex("res://assets/battle/boss/spr_strike_0.png")
		if knife != null:
			draw_set_transform(Vector2(pos.x + slide.x, cy - 20), -0.5 + p * 1.2, Vector2(0.5, 0.5))
			draw_texture(knife, Vector2(-13, -55), Color(1, 0.3, 0.3, 0.95))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	UiKit.draw_text_center(self, Vector2(pos.x, pos.y - 44), "[ TIMELINE TEAR ]", 12, Color(1.0, 0.35, 1.0, 0.9), true)


func _draw_particles() -> void:
	var ch := int(room.get("chapter", 1))
	var col := Color(1, 1, 1)
	match ch:
		1: col = Color(0.75, 0.68, 0.55, 0.35)
		2: col = Color(1, 1, 1, 0.75)
		3: col = Color(0.35, 0.95, 0.95, 0.55)
		4: col = Color(1.0, 0.55, 0.2, 0.8)
		_: col = Color(1.0, 0.92, 0.5, 0.5)
	for p in particles:
		var s: int = p.size
		draw_rect(Rect2(round(p.pos.x), round(p.pos.y), s, s), col)


func _draw_corruption(corrupt: float) -> void:
	var t: float = floor(time * 14.0)
	# Scanlines
	var y := 0
	while y < 480:
		draw_rect(Rect2(0, y, 640, 1), Color(0, 0, 0, 0.22 * corrupt))
		y += 4
	# Random red/black tear bars
	for i in 7:
		var hsh := fmod(sin(float(i) * 12.9898 + t * 78.233) * 43758.5453, 1.0)
		var by := absf(hsh) * 480.0
		var bh := 1.0 + fmod(hsh * 17.0, 4.0)
		var off := (fmod(hsh * 53.0, 1.0) - 0.5) * 30.0 * corrupt
		draw_rect(Rect2(off, by, 640, bh), Color(1.0, 0.1, 0.1, 0.16 * corrupt))
		draw_rect(Rect2(-off, fmod(by + 97.0, 480.0), 640, 1), Color(0, 0, 0, 0.4 * corrupt))
	if corrupt > 0.55 and fmod(time, 0.4) < 0.05:
		draw_rect(Rect2(0, 0, 640, 480), Color(1.0, 0.15, 0.15, 0.05))
