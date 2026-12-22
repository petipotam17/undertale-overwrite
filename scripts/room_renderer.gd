class_name RoomRenderer
extends Node2D
## Draws the overworld room: authentic aged/glitched Undertale capture (assets/backgrounds)
## through shaders/room_bg.gdshader, plus SAVE points, timeline echoes, items, NPCs,
## puzzle devices, the echo ghost and the corruption overlay.
## The old procedural room drawing is kept as a fallback when a room has no "bg".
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

var bg_rect: ColorRect
var bg_mat: ShaderMaterial
var has_bg := false
## Logical size of the room (640x480 for one-screen rooms; the 6 multi-screen rooms are larger).
var room_size := Vector2(640, 480)
const SAVE_STAR_DIR := "res://assets/overworld/save/"
var _star_frames: Array = []
var puzzle: Dictionary = {}
var puzzle_state: Dictionary = {}
var code_state: Dictionary = {}


func _ready() -> void:
	bg_rect = ColorRect.new()
	bg_rect.name = "Background"
	bg_rect.position = Vector2.ZERO
	bg_rect.size = Vector2(640, 480)
	bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg_rect.z_index = -10  # behind everything this node draws
	bg_mat = ShaderMaterial.new()
	bg_mat.shader = load("res://shaders/room_bg.gdshader")
	bg_rect.material = bg_mat
	bg_rect.visible = false
	add_child(bg_rect)


func set_room(room_data: Dictionary) -> void:
	room = room_data
	echo_ghost = {}
	echo_t = 0.0
	puzzle = room.get("puzzle", {})
	puzzle_state = {}
	code_state = {}
	var bg_path := str(room.get("bg", ""))
	has_bg = bg_path != "" and ResourceLoader.exists(bg_path) and bg_rect != null
	room_size = Vector2(640, 480)
	if has_bg:
		var bg_tex: Texture2D = load(bg_path)
		if bg_tex != null and bg_tex.get_height() > 0:
			# Background PNGs are 2x the logical room.
			room_size = Vector2(bg_tex.get_width(), bg_tex.get_height()) / 2.0
		bg_rect.size = room_size
		bg_mat.set_shader_parameter("bg_tex", bg_tex)
		bg_mat.set_shader_parameter("seed", float(absi(hash(str(room.get("id", "")))) % 1000) / 100.0)
		bg_mat.set_shader_parameter("corrupt", 0.0)
		bg_mat.set_shader_parameter("sat", 1.0)
		bg_mat.set_shader_parameter("t", 0.0)
	if bg_rect != null:
		bg_rect.visible = has_bg
	_build_particles()


func _build_particles() -> void:
	particles.clear()
	_rng.seed = hash(str(room.get("id", ""))) + 99
	var count := 46
	for i in count:
		particles.append({
			"pos": Vector2(_rng.randf_range(0, room_size.x), _rng.randf_range(0, room_size.y)),
			"phase": _rng.randf_range(0, TAU),
			"size": 1 + (i % 2),
		})


func _process(delta: float) -> void:
	time += delta
	if not echo_ghost.is_empty():
		echo_t += delta
	_update_particles(delta)
	if has_bg and bg_mat != null:
		# Pass P1: the room shader corruption follows the proximity of a violet fragment only.
		bg_mat.set_shader_parameter("corrupt", clampf(Glitch.proximity, 0.0, 1.0))
		bg_mat.set_shader_parameter("sat", _sat_factor())
		bg_mat.set_shader_parameter("t", time)
	queue_redraw()


func _update_particles(delta: float) -> void:
	var ch := int(room.get("chapter", 1))
	var style := str(room.get("particle_style", ""))
	var rw := room_size.x
	var rh := room_size.y
	for p in particles:
		var pos: Vector2 = p.pos
		if style == "core":
			pos += Vector2(sin(time * 2.2 + p.phase) * 10.0, -34.0 - p.size * 8.0) * delta
			if pos.y < -4.0:
				pos.y = rh + 4.0
				pos.x = _rng.randf_range(0, rw)
			p.pos = pos
			continue
		if style == "gold":
			pos += Vector2(sin(time * 1.4 + p.phase) * 18.0 + 6.0, 22.0 + p.size * 5.0) * delta
			if pos.y > rh + 4.0:
				pos.y = -4.0
				pos.x = _rng.randf_range(0, rw)
			p.pos = pos
			continue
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
		if pos.y > rh + 4.0:
			pos.y = -4.0
		elif pos.y < -4.0:
			pos.y = rh + 4.0
		if pos.x > rw + 4.0:
			pos.x = -4.0
		elif pos.x < -4.0:
			pos.x = rw + 4.0
		p.pos = pos


func _sat_factor() -> float:
	return clampf(0.55 + 0.45 * (SaveConflict.determination_stability / 100.0), 0.0, 1.0)


func _c(key: String, fallback: String = "ffffff") -> Color:
	var hex: String = str(room.get("palette", {}).get(key, fallback))
	return UiKit.sat(Color(hex), _sat_factor())


func _puzzle_solved() -> bool:
	var flag := str(puzzle.get("flag", ""))
	return flag == "" or GameState.get_flag(flag, false)


func _draw() -> void:
	if room.is_empty():
		return
	if has_bg:
		# Background texture is drawn by bg_rect behind this node; only overlays here.
		_draw_props_overlay()
	else:
		_draw_procedural_room()

	# Exits (label + arrow, or sealed gate)
	for ex in room.get("exits", []):
		var er: Rect2 = ex.rect
		var gate := str(ex.get("gate", ""))
		var sealed: bool = gate != "" and not bool(GameState.get_flag(gate, false))
		if sealed:
			_draw_gate(er)
		else:
			var ec := _c("accent")
			if not has_bg:
				draw_rect(er, _c("bg"))
			var pulse := 0.55 + 0.45 * sin(time * 4.0)
			var cx := er.position.x + er.size.x * 0.5
			var cy := er.position.y + er.size.y * 0.5
			# Subtle warm light + pulsing ring on every open exit, with a chevron that
			# points out of the room so the way forward is always readable.
			var glow := Color(1.0, 0.93, 0.62)
			draw_circle(Vector2(cx, cy), 26.0, Color(glow.r, glow.g, glow.b, 0.07 + 0.06 * pulse))
			draw_arc(Vector2(cx, cy), 15.0 + pulse * 3.0, 0.0, TAU, 20, Color(glow.r, glow.g, glow.b, 0.25 + 0.35 * pulse), 2.0)
			# Direction: rect hugging the left/right/top/bottom edge of the room -> arrow.
			var out_x := 0.0
			var out_y := 0.0
			if er.position.x <= 8.0:
				out_x = -1.0
			elif er.end.x >= room_size.x - 8.0:
				out_x = 1.0
			elif er.position.y <= 8.0:
				out_y = -1.0
			else:
				out_y = 1.0
			var ax := cx + out_x * 18.0
			var ay := cy + out_y * 18.0
			if out_x != 0.0:
				draw_colored_polygon(PackedVector2Array([
					Vector2(ax + out_x * 8.0, ay), Vector2(ax - out_x * 4.0, ay - 7.0), Vector2(ax - out_x * 4.0, ay + 7.0)
				]), Color(glow.r, glow.g, glow.b, 0.5 + 0.5 * pulse))
			else:
				draw_colored_polygon(PackedVector2Array([
					Vector2(ax, ay + out_y * 8.0), Vector2(ax - 7.0, ay - out_y * 4.0), Vector2(ax + 7.0, ay - out_y * 4.0)
				]), Color(glow.r, glow.g, glow.b, 0.5 + 0.5 * pulse))
			draw_rect(Rect2(cx - 14, er.position.y + 4, 28, 4), Color(1.0, 0.92, 0.5, pulse))
			var label_txt := str(ex.get("label", ""))
			# Keep labels fully on screen (inside the room), even for exits hugging a corner.
			var lx := clampf(cx, 56.0, room_size.x - 56.0)
			var ly := er.position.y - 12.0 if er.position.y > 60.0 else er.position.y + 30.0
			ly = clampf(ly, 14.0, room_size.y - 12.0)
			if has_bg:
				UiKit.draw_text_center(self, Vector2(lx, ly), label_txt, 13, Color(1.0, 0.95, 0.6, 0.98), true)
			else:
				UiKit.draw_text_center(self, Vector2(lx, ly), label_txt, 13, Color(ec.r, ec.g, ec.b, 0.95), true)

	# Puzzle devices
	_draw_puzzle()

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

	# Corridor Frisk: aura behind the FriskActor node
	if room.has("frisk"):
		_draw_corridor_frisk_aura(room.frisk.pos)

	# Active echo ghost (transparent memory of Frisk's action)
	if not echo_ghost.is_empty():
		_draw_echo_ghost(echo_ghost)

	# Ambient particles
	_draw_particles()

	# Corruption overlay: only near a violet fragment (same proximity as the VHS glitch)
	var corrupt := Glitch.proximity
	if corrupt > 0.06:
		_draw_corruption(corrupt)


func _draw_props_overlay() -> void:
	for prop in room.get("props", []):
		if str(prop.get("type", "")) == "crack":
			_draw_prop(prop)


func _draw_procedural_room() -> void:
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
	var wc := _c("wall")
	var ec := _c("accent")
	for wr in room.get("walls", []):
		var r: Rect2 = wr
		draw_rect(r, wc)
		draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 2), UiKit.sat(ec, 0.35))
	draw_rect(Rect2(fr.position.x, fr.position.y, fr.size.x, 3), Color(0, 0, 0, 0.35))
	draw_rect(Rect2(fr.position.x, fr.end.y - 3, fr.size.x, 3), Color(0, 0, 0, 0.35))
	for prop in room.get("props", []):
		_draw_prop(prop)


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
			draw_colored_polygon(PackedVector2Array([
				Vector2(r.position.x - 8, r.position.y + 4),
				Vector2(r.position.x + r.size.x + 8, r.position.y + 4),
				Vector2(r.position.x + r.size.x - 12, r.position.y - 26),
				Vector2(r.position.x + 12, r.position.y - 26),
			]), roof)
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


# ------------------------------------------------------------- puzzle rendering

func _draw_gate(er: Rect2) -> void:
	# Sealed exit: shifting red/violet bars and a lock glyph.
	var t: float = floor(time * 12.0)
	var cx := er.position.x + er.size.x * 0.5
	var cy := er.position.y + er.size.y * 0.5
	draw_rect(er, Color(0.05, 0.0, 0.05, 0.55))
	var n := 5
	for i in n:
		var bx := er.position.x + 4 + i * (er.size.x - 8) / float(n)
		var wob := sin(time * 6.0 + i * 1.7) * 2.0
		var hsh := fmod(absf(sin(float(i) * 12.9898 + t * 0.7)) * 43758.5453, 1.0)
		var col := Color(0.95, 0.25, 0.35, 0.55 + 0.35 * hsh) if i % 2 == 0 else Color(0.75, 0.35, 1.0, 0.55 + 0.3 * (1.0 - hsh))
		draw_rect(Rect2(bx + wob, er.position.y + 2 + hsh * 4.0, 4, er.size.y - 4 - hsh * 6.0), col)
	draw_rect(Rect2(cx - 7, cy - 9, 14, 11), Color(0.08, 0.06, 0.1, 0.9))
	draw_arc(Vector2(cx, cy - 9), 5.0, PI, TAU, 8, Color(1.0, 0.85, 0.4, 0.9), 2.0)
	draw_circle(Vector2(cx, cy - 3), 1.8, Color(1.0, 0.85, 0.4, 0.9))
	# Keep the SEALED label on screen (a gate on the bottom edge used to clip it).
	var ly := cy + 18.0
	if ly > 468.0:
		ly = er.position.y - 8.0
	UiKit.draw_text_center(self, Vector2(clampf(cx, 24.0, 616.0), clampf(ly, 12.0, 468.0)), "SEALED", 10, Color(1.0, 0.45, 0.5, 0.9), true)


func _draw_puzzle() -> void:
	if puzzle.is_empty():
		return
	var solved := _puzzle_solved()
	match str(puzzle.get("type", "")):
		"runes":
			var plates: Array = puzzle.get("plates", [])
			var on: Array = puzzle_state.get("on", [false, false, false])
			for i in plates.size():
				var p: Vector2 = plates[i]
				var lit: bool = i < on.size() and bool(on[i])
				var glow := 0.35 + 0.25 * sin(time * 3.0 + i * 1.3) if not lit else 0.85 + 0.15 * sin(time * 6.0)
				var col := Color(1.0, 0.9, 0.45, glow) if lit else Color(0.7, 0.45, 1.0, glow)
				if lit or solved:
					draw_circle(p, 26.0, Color(col.r, col.g, col.b, 0.14))
				# diamond rune
				draw_polyline(PackedVector2Array([p + Vector2(0, -16), p + Vector2(16, 0), p + Vector2(0, 16), p + Vector2(-16, 0), p + Vector2(0, -16)]), col, 2.0)
				draw_circle(p, 4.0, col)
				draw_polyline(PackedVector2Array([p + Vector2(-9, -2), p + Vector2(-4, 3), p + Vector2(0, -4)]), col, 1.5)
				draw_line(p + Vector2(3, 2), p + Vector2(9, -3), col, 1.5)
		"lanterns":
			var items: Array = puzzle.get("items", [])
			var on2: Array = puzzle_state.get("on", [])
			for i in items.size():
				var p2: Vector2 = items[i]
				var lit2: bool = i < on2.size() and bool(on2[i])
				draw_rect(Rect2(p2.x - 2, p2.y - 20, 4, 20), Color(0.25, 0.22, 0.3, 0.95))
				draw_rect(Rect2(p2.x - 8, p2.y - 32, 16, 14), Color(0.1, 0.1, 0.16, 0.95))
				draw_rect(Rect2(p2.x - 8, p2.y - 32, 16, 14), Color(0.75, 0.7, 0.85, 0.7) if not lit2 else Color(1.0, 0.85, 0.4, 0.95), false, 1.5)
				if lit2:
					var fl := 0.8 + 0.2 * sin(time * 11.0 + i)
					draw_circle(Vector2(p2.x, p2.y - 25), 13.0 * fl, Color(1.0, 0.75, 0.3, 0.22))
					draw_colored_polygon(PackedVector2Array([Vector2(p2.x, p2.y - 31), Vector2(p2.x + 4, p2.y - 24), Vector2(p2.x, p2.y - 20), Vector2(p2.x - 4, p2.y - 24)]), Color(1.0, 0.9, 0.45, fl))
				else:
					draw_circle(Vector2(p2.x, p2.y - 25), 4.0, Color(0.55, 0.65, 0.9, 0.5))
				draw_rect(Rect2(p2.x - 6, p2.y - 2, 12, 3), Color(0.5, 0.55, 0.7, 0.8))
		"chimes":
			var items2: Array = puzzle.get("items", [])
			var seq: Array = puzzle_state.get("seq", [])
			for it2 in items2:
				var p3: Vector2 = it2.pos
				var c := Color(str(it2.color))
				var rung: bool = seq.has(str(it2.id)) or solved
				var bob := sin(time * 2.2 + p3.x) * 2.0
				var a := 0.95 if rung else 0.6 + 0.25 * sin(time * 4.0 + p3.x * 0.1)
				var cc := Color(c.r, c.g, c.b, a)
				draw_colored_polygon(PackedVector2Array([p3 + Vector2(0, -34 + bob), p3 + Vector2(9, -22 + bob), p3 + Vector2(0, -10 + bob), p3 + Vector2(-9, -22 + bob)]), cc)
				draw_polyline(PackedVector2Array([p3 + Vector2(0, -34 + bob), p3 + Vector2(9, -22 + bob), p3 + Vector2(0, -10 + bob), p3 + Vector2(-9, -22 + bob), p3 + Vector2(0, -34 + bob)]), Color(1, 1, 1, 0.8), 1.5)
				draw_line(p3 + Vector2(0, -10 + bob), p3 + Vector2(0, -2), Color(0.4, 0.4, 0.5, 0.9), 2.0)
				draw_circle(p3 + Vector2(0, -2), 5.0, Color(0.18, 0.16, 0.26, 1.0))
				if rung:
					draw_circle(p3 + Vector2(0, -22 + bob), 17.0, Color(c.r, c.g, c.b, 0.2))
		"code":
			var pos: Vector2 = puzzle.get("pos", Vector2(376, 404))
			# keypad on the floor
			draw_rect(Rect2(pos.x - 16, pos.y - 30, 32, 24), Color(0.12, 0.1, 0.1, 0.95))
			draw_rect(Rect2(pos.x - 16, pos.y - 30, 32, 24), Color(1.0, 0.55, 0.25, 0.9), false, 2.0)
			draw_rect(Rect2(pos.x - 11, pos.y - 26, 22, 8), Color(0.05, 0.15, 0.08, 1.0) if not solved else Color(0.1, 0.3, 0.15, 1.0))
			for k in 3:
				var d: int = 0
				var cs: Array = code_state.get("digits", [0, 0, 0])
				if k < cs.size():
					d = int(cs[k])
				UiKit.draw_text_center(self, Vector2(pos.x - 7 + k * 7, pos.y - 18), str(d), 9, Color(0.4, 1.0, 0.5) if not solved else Color(1.0, 0.9, 0.4), true)
			draw_line(Vector2(pos.x, pos.y - 6), Vector2(pos.x, pos.y), Color(0.1, 0.1, 0.1), 3.0)
			if bool(code_state.get("active", false)):
				_draw_code_panel(pos)


func _draw_code_panel(pos: Vector2) -> void:
	var bx := 200.0
	var by := 62.0
	var bw := 240.0
	var bh := 150.0
	draw_rect(Rect2(bx, by, bw, bh), Color(0.03, 0.03, 0.05, 0.94))
	draw_rect(Rect2(bx, by, bw, bh), Color(1.0, 0.6, 0.25), false, 2.0)
	UiKit.draw_text_center(self, Vector2(320, by + 24), "CORE KEYPAD", 16, Color(1.0, 0.72, 0.3))
	var digits: Array = code_state.get("digits", [0, 0, 0])
	var cursor := int(code_state.get("cursor", 0))
	var maxd := int(code_state.get("digits_n", puzzle.get("digits", 6)))
	for k in digits.size():
		var cx := 320.0 + (k - 1) * 52.0
		var sel := k == cursor
		draw_rect(Rect2(cx - 20, by + 44, 40, 40), Color(0.1, 0.08, 0.08, 1.0))
		draw_rect(Rect2(cx - 20, by + 44, 40, 40), Color(1.0, 0.9, 0.4) if sel else Color(0.5, 0.35, 0.25), false, 2.0)
		UiKit.draw_text_center(self, Vector2(cx, by + 64), str(int(digits[k])), 28, Color(1.0, 0.95, 0.6) if sel else Color(0.9, 0.85, 0.8))
		if sel:
			draw_colored_polygon(PackedVector2Array([Vector2(cx, by + 36), Vector2(cx - 6, by + 30), Vector2(cx + 6, by + 30)]), Color(1.0, 0.9, 0.4))
			draw_colored_polygon(PackedVector2Array([Vector2(cx, by + 92), Vector2(cx - 6, by + 98), Vector2(cx + 6, by + 98)]), Color(1.0, 0.9, 0.4))
	UiKit.draw_text_center(self, Vector2(320, by + 118), "digits 0-%d  ·  Z: submit  ·  X: leave" % (maxd - 1), 10, UiKit.GREY)
	var msg := str(code_state.get("msg", ""))
	if msg != "":
		UiKit.draw_text_center(self, Vector2(320, by + 136), msg, 11, Color(1.0, 0.4, 0.4) if msg.begins_with("ACCESS") else Color(0.6, 1.0, 0.6))


# ------------------------------------------------------------- entities

func _star_frames_list() -> Array:
	if _star_frames.is_empty():
		for i in 6:
			var p := "%sstar_%d.png" % [SAVE_STAR_DIR, i]
			if ResourceLoader.exists(p):
				_star_frames.append(load(p))
	return _star_frames


func _draw_save_point(pos: Vector2) -> void:
	# Pass P1: every SAVE point is the live animated Undertale star (the painted
	# star was erased from the background). It pulses and sparkles on the 2x grid.
	var pulse := 0.5 + 0.5 * sin(time * 4.0)
	draw_circle(Vector2(pos.x, pos.y + 1), 12.0, Color(0, 0, 0, 0.26))
	draw_circle(pos + Vector2(0, -18), 19.0 + 5.0 * pulse, Color(1.0, 0.9, 0.3, 0.08 + 0.10 * pulse))
	var frames := _star_frames_list()
	if not frames.is_empty():
		var f: int = int(time * 7.0) % frames.size()
		draw_texture_rect(frames[f], Rect2(pos.x - 20, pos.y - 40, 40, 40), false)
	else:
		var col := Color(1.0, 0.92, 0.25)
		var star := PackedVector2Array([
			pos + Vector2(0, -32), pos + Vector2(4, -22), pos + Vector2(14, -18), pos + Vector2(4, -14),
			pos + Vector2(0, -4), pos + Vector2(-4, -14), pos + Vector2(-14, -18), pos + Vector2(-4, -22),
		])
		draw_colored_polygon(star, col)
		draw_circle(pos + Vector2(0, -18), 2.5, UiKit.WHITE)


func _draw_echo(e: Dictionary) -> void:
	var pos: Vector2 = e.pos
	var found := GameState.has_echo(e.id)
	var kind: String = str(e.get("kind", "rift"))
	if kind == "flower":
		var glow := 0.55 + 0.35 * sin(time * 3.0 + pos.x)
		var cy := pos + Vector2(0, -46)
		draw_circle(cy, 16.0, Color(0.25, 0.85, 0.9, 0.16 * glow))
		draw_line(Vector2(pos.x, pos.y - 4), cy, UiKit.sat(Color("2f8f7a"), 0.8), 2.5)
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
			var a2 := 0.35 + 0.35 * absf(sin(time * 9.0 + k * 1.3))
			draw_rect(Rect2(x - 1.5, pos.y - 22 - h, 3.0, h + 22 + absf(k) * 4.0), Color(0.9, 0.35, 1.0, a2 if k != 0 else 0.85))
		draw_rect(Rect2(pos.x - 1.0, pos.y - 46, 2.0, 48), Color(0, 0, 0, 0.7))
		if not found:
			draw_colored_polygon(PackedVector2Array([
				Vector2(pos.x - 5, pos.y - 56), Vector2(pos.x + 5, pos.y - 56), Vector2(pos.x, pos.y - 48)
			]), Color(0.95, 0.45, 1.0, 0.9))


func _draw_item(it: Dictionary) -> void:
	var pos: Vector2 = it.pos
	var tex_path := str(it.get("texture", ""))
	var tex := UiKit.tex(tex_path) if tex_path != "" else null
	if tex != null:
		var bob := sin(time * 2.4 + pos.x) * 2.0
		draw_circle(Vector2(pos.x, pos.y + 2), 12.0, Color(0, 0, 0, 0.25))
		draw_circle(Vector2(pos.x, pos.y - 14 + bob), 18.0, Color(1.0, 0.9, 0.5, 0.10 + 0.05 * sin(time * 4.0)))
		draw_texture_rect(tex, Rect2(pos.x - 16, pos.y - 32 + bob, 32, 32), false)
		return
	if it.id == "sea_tea":
		draw_rect(Rect2(pos.x - 7, pos.y - 14, 14, 14), UiKit.sat(Color("e8f2f6"), _sat_factor()))
		draw_rect(Rect2(pos.x - 7, pos.y - 14, 14, 4), UiKit.sat(Color("4a86c9"), _sat_factor()))
		draw_rect(Rect2(pos.x - 7, pos.y - 15, 14, 2), Color(1, 1, 1, 0.75))
		draw_rect(Rect2(pos.x - 1, pos.y - 23, 2, 8), Color(0.9, 0.9, 0.95, 0.55))
	elif it.id == "burnt_pie":
		draw_circle(pos, 11.0, UiKit.sat(Color("b07a3a"), _sat_factor()))
		draw_circle(pos, 7.5, UiKit.sat(Color("241812"), _sat_factor()))
		draw_line(pos + Vector2(-4, -2), pos + Vector2(2, -5), Color(0.45, 0.35, 0.28), 1.5)
	else:
		draw_rect(Rect2(pos.x - 8, pos.y - 10, 16, 10), UiKit.sat(Color("f0e6d2"), _sat_factor()))
		draw_rect(Rect2(pos.x - 8, pos.y - 10, 16, 3), UiKit.sat(Color("d94b3b"), _sat_factor()))


func _draw_npc(n: Dictionary, off: Vector2) -> void:
	var pos: Vector2 = n.pos + off
	if str(n.get("drawn", "")) == "frisk_will":
		# Frisk's anchored will: the real overworld Frisk sprites at 2x, red and flickering.
		var flip := int(time * 11.0) % 3 == 0
		var tint := Color(1.0, 0.15, 0.15, 0.35 + 0.3 * absf(sin(time * 14.0)))
		var tex := UiKit.tex(FRISK_DIR + ("spr_maincharad_1" if flip else "spr_maincharad_0") + ".png")
		if tex != null:
			draw_circle(Vector2(pos.x, pos.y - 6), 24.0, Color(1.0, 0.1, 0.1, 0.10))
			draw_texture_rect(tex, Rect2(pos.x - 20 + (2 if flip else 0), pos.y - 60, 40, 60), false, tint)
		return
	var tex2 := UiKit.tex(str(n.get("texture", "")))
	if tex2 == null:
		return
	var sz: Array = n.get("size", [20, 30])
	var w := float(sz[0])
	var h := float(sz[1])
	# soft shadow
	draw_circle(Vector2(pos.x, pos.y - 2), w * 0.36, Color(0, 0, 0, 0.28))
	# flickering frame change when Frisk is near
	if SaveConflict.frisk_pressure > 35.0 and int(time * 12.0) % 5 == 0:
		draw_texture_rect(tex2, Rect2(pos.x - w * 0.5 + 2, pos.y - h, w, h), false, Color(1.0, 0.55, 0.55, 0.55))
	else:
		draw_texture_rect(tex2, Rect2(pos.x - w * 0.5, pos.y - h, w, h), false)


func _draw_corridor_frisk_aura(pos: Vector2) -> void:
	var corrupt := Glitch.proximity
	draw_circle(pos + Vector2(0, -34), 40.0, Color(1.0, 0.1, 0.1, 0.10 + 0.12 * absf(sin(time * 3.0))))
	if corrupt > 0.25 and int(time * 15.0) % 4 == 0:
		draw_rect(Rect2(pos.x - 26, pos.y - 66, 52, 4), Color(1.0, 0.2, 0.2, 0.35))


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
			# 2x nearest to match the bigger overworld characters.
			draw_texture_rect(gt, Rect2(pos.x - gs.x + slide.x, pos.y - gs.y * 2.0 + slide.y, gs.x * 2.0, gs.y * 2.0), false, Color(1.0, 0.2, 0.2, alpha))
	else:
		# Real overworld Frisk sprites, 2x, walking in place, tinted red.
		var fr_name := "spr_maincharar_1" if int(time * 12.0) % 2 == 0 else "spr_maincharar_0"
		var fr_tex := UiKit.tex(FRISK_DIR + fr_name + ".png")
		if fr_tex != null:
			draw_texture_rect(fr_tex, Rect2(pos.x - 20 + slide.x, pos.y - 60 + slide.y, 40, 60), false, Color(1.0, 0.25, 0.25, alpha))
	# Ghost slash arc in transparent red
	if cfg.get("slash", false) and t < echo_duration:
		var p := clampf(t / echo_duration, 0.0, 1.0)
		var cy := pos.y - 28.0
		var x1 := pos.x - 30.0 + p * 44.0
		draw_colored_polygon(PackedVector2Array([
			Vector2(x1, cy - 58), Vector2(x1 + 10, cy - 58), Vector2(x1 + 16, cy + 58), Vector2(x1 + 6, cy + 58)
		]), Color(1.0, 0.1, 0.1, 0.35 * (1.0 - p)))
		var knife := UiKit.tex("res://assets/battle/boss/spr_strike_0.png")
		if knife != null:
			draw_set_transform(Vector2(pos.x + slide.x, cy - 20), -0.5 + p * 1.2, Vector2(1.0, 1.0))
			draw_texture(knife, Vector2(-13, -55), Color(1, 0.3, 0.3, 0.95))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	UiKit.draw_text_center(self, Vector2(pos.x, pos.y - 64), "[ TIMELINE TEAR ]", 12, Color(1.0, 0.35, 1.0, 0.9), true)


func _draw_particles() -> void:
	var ch := int(room.get("chapter", 1))
	var col := Color(1, 1, 1)
	match ch:
		1: col = Color(0.75, 0.68, 0.55, 0.35)
		2: col = Color(1, 1, 1, 0.75)
		3: col = Color(0.35, 0.95, 0.95, 0.55)
		4: col = Color(1.0, 0.55, 0.2, 0.8)
		_: col = Color(1.0, 0.92, 0.5, 0.5)
	var style := str(room.get("particle_style", ""))
	for p in particles:
		var s: int = p.size
		if style == "core":
			# Coolant sparks drifting up from the CORE vents.
			var tw := 0.4 + 0.5 * absf(sin(time * 3.0 + p.pos.y * 0.11))
			draw_rect(Rect2(round(p.pos.x), round(p.pos.y), s, s), Color(0.35, 0.8, 1.0, tw))
			draw_rect(Rect2(round(p.pos.x) - 1, round(p.pos.y) + s - 1, s + 2, 2), Color(0.2, 0.5, 0.9, 0.25 * tw))
		elif style == "gold":
			# Golden flower petals tumbling down in the throne room.
			var sway := sin(time * 1.7 + p.pos.y * 0.08) * 4.0
			var pc := Color(1.0, 0.86, 0.32, 0.85) if int(p.pos.x + p.pos.y) % 3 != 0 else Color(1.0, 0.95, 0.6, 0.8)
			draw_rect(Rect2(round(p.pos.x + sway), round(p.pos.y), s + 1, s), pc)
			draw_rect(Rect2(round(p.pos.x + sway) + 1, round(p.pos.y) - 1, s - 1, 2), Color(0.85, 0.6, 0.1, 0.8))
		else:
			draw_rect(Rect2(round(p.pos.x), round(p.pos.y), s, s), col)


func _draw_corruption(corrupt: float) -> void:
	var W: float = room_size.x
	var H: float = room_size.y
	var t: float = floor(time * 14.0)
	# Scanlines
	var y := 0
	while y < H:
		draw_rect(Rect2(0, y, W, 1), Color(0, 0, 0, 0.22 * corrupt))
		y += 4
	# Random red/black tear bars
	for i in 7:
		var hsh := fmod(sin(float(i) * 12.9898 + t * 78.233) * 43758.5453, 1.0)
		var by := absf(hsh) * H
		var bh := 1.0 + fmod(hsh * 17.0, 4.0)
		var off := (fmod(hsh * 53.0, 1.0) - 0.5) * 30.0 * corrupt
		draw_rect(Rect2(off, by, W, bh), Color(1.0, 0.1, 0.1, 0.16 * corrupt))
		draw_rect(Rect2(-off, fmod(by + 97.0, H), W, 1), Color(0, 0, 0, 0.4 * corrupt))
	# --- Corrupted fragments (code + existing art, no Pixellab): glitch tile tears,
	# --- torn save-file cards, broken UI pieces, drifting save/debug text and cracks.
	var tile := UiKit.tex("res://assets/fx/glitch_tile.png")
	var card := UiKit.tex("res://assets/fx/save_fragment.png")
	var tb: float = floor(time * 8.0)
	var amount := int(clampf(round(corrupt * 6.0), 1.0, 6.0))
	for i in amount:
		var h1: float = absf(fmod(sin(float(i) * 12.9898 + tb * 1.7) * 43758.5453, 1.0))
		var h2: float = absf(fmod(sin(float(i) * 78.233 + tb * 2.3) * 9173.5453, 1.0))
		var fx: float = h1 * 520.0 + 20.0
		var fy: float = h2 * 400.0 + 14.0
		var fx2: float = absf(fmod(sin(float(i) * 4.51 + tb * 0.9) * 3571.33, 1.0))
		var fy2: float = absf(fmod(sin(float(i) * 9.87 + tb * 1.1) * 7137.19, 1.0))
		match i % 3:
			0:
				if tile != null:
					var sw: float = 24.0 + floorf(h1 * 56.0)
					var sh: float = 8.0 + floorf(h2 * 18.0)
					var off: float = sin(time * 26.0 + float(i)) * 3.0 * corrupt
					draw_texture_rect_region(tile, Rect2(fx + off, fy, sw, sh), Rect2(0, 0, sw, sh), Color(1, 1, 1, 0.4 + 0.5 * corrupt))
			1:
				if card != null:
					draw_texture_rect(card, Rect2(fx2 * 500.0 + 16.0, fy2 * 370.0 + 14.0, 144, 56), false, Color(1, 1, 1, 0.35 + 0.55 * corrupt))
			2:
				# Torn piece of UI (button corner / menu rail).
				var uw: float = 30.0 + floorf(h1 * 50.0)
				var uh: float = 12.0 + floorf(h2 * 10.0)
				var ux: float = fx2 * 520.0 + 20.0
				var uy: float = fy2 * 390.0 + 16.0
				var ucol := Color(1.0, 0.78, 0.25, 0.35 + 0.4 * corrupt) if i % 2 == 0 else Color(1.0, 0.3, 0.3, 0.3 + 0.4 * corrupt)
				draw_rect(Rect2(ux, uy, uw, uh), Color(0.02, 0.02, 0.04, 0.55))
				draw_rect(Rect2(ux, uy, uw, 2), ucol)
				draw_rect(Rect2(ux + uw - 2, uy, 2, uh), ucol)
				draw_rect(Rect2(ux, uy + uh - 2, uw, 2), ucol)
	# Drifting save / debug text fragments.
	var frags := ["frisk_save.json", "LOAD", "RESET", "LV 15  0:42:18", "player_save", "ERR 0x00FF", "OVERWRITE?"]
	var nfr := int(clampf(round(corrupt * 4.0), 0.0, 4.0))
	for i in nfr:
		var ftxt: String = str(frags[(i * 2 + int(tb)) % frags.size()])
		var tx: float = absf(fmod(sin(float(i) * 21.31 + tb * 1.9) * 4375.53, 1.0)) * 440.0 + 10.0
		var ty: float = absf(fmod(sin(float(i) * 33.77 + tb * 2.7) * 7133.17, 1.0)) * 410.0 + 18.0
		var jx: float = sin(time * 41.0 + float(i) * 2.0) * 2.0 * corrupt
		var tcol := Color(1.0, 0.35, 0.4, 0.35 + 0.45 * corrupt) if i % 2 == 0 else Color(0.4, 0.9, 1.0, 0.3 + 0.45 * corrupt)
		UiKit.draw_text(self, Vector2(tx + jx, ty), ftxt, 10, tcol, true)
	# Timeline cracks spreading from the top / bottom edges.
	if corrupt > 0.3:
		var nc := int(clampf(round(corrupt * 5.0), 1.0, 5.0))
		for i in nc:
			var h1c: float = absf(fmod(sin(float(i) * 17.13 + tb * 1.3) * 4375.53, 1.0))
			var h2c: float = absf(fmod(sin(float(i) * 63.71 + tb * 1.1) * 9173.17, 1.0))
			var from_top := i % 2 == 0
			var cur := Vector2(h1c * 600.0 + 20.0, 2.0 if from_top else 478.0)
			var pts := PackedVector2Array([cur])
			for k in 4:
				cur += Vector2((h2c - 0.5) * 34.0 + sin(float(k) * 2.1 + time * 3.0 + float(i)) * 8.0,
					(1.0 if from_top else -1.0) * (10.0 + h1c * 12.0))
				pts.append(cur)
			draw_polyline(pts, Color(1.0, 0.3, 0.35, 0.3 + 0.4 * corrupt), 1.5)
			draw_polyline(pts, Color(0.4, 0.9, 1.0, 0.15 + 0.3 * corrupt), 1.0)
	if corrupt > 0.55 and fmod(time, 0.4) < 0.05:
		draw_rect(Rect2(0, 0, 640, 480), Color(1.0, 0.15, 0.15, 0.05))
