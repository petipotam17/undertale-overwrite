class_name UiKit
extends RefCounted
## Shared drawing / UI helpers (colors, pixel font, textures, labels).

const W := 640
const H := 480
const WHITE := Color(1, 1, 1)
const BLACK := Color(0, 0, 0)
const ORANGE := Color("ff7f27")
const YELLOW := Color("ffff00")
const RED := Color("ff0000")
const DARK_RED := Color("7a0000")
const GREY := Color(0.62, 0.62, 0.62)
const DIM := Color(0.42, 0.42, 0.42)
const CYAN := Color("00d6ff")
const PINK := Color("ff6fb5")
const GREEN := Color("3ddc84")

static var _font: FontFile
static var _tex_cache: Dictionary = {}


static func clear_cache() -> void:
	# Free the static texture/font cache so Godot exits without leaked resources.
	_tex_cache.clear()
	_font = null


static func font() -> FontFile:
	if _font == null:
		_font = load("res://assets/fonts/VCR_OSD_MONO.ttf")
		if _font != null:
			_font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
			_font.hinting = TextServer.HINTING_NONE
			_font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	return _font


static func tex(path: String) -> Texture2D:
	if not _tex_cache.has(path):
		var t: Texture2D = null
		if ResourceLoader.exists(path):
			t = load(path)
		_tex_cache[path] = t
	return _tex_cache[path]


static func make_label(text: String, size: int = 16, color: Color = WHITE, outlined: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if outlined:
		l.add_theme_color_override("font_outline_color", BLACK)
		l.add_theme_constant_override("outline_size", 4)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Desaturate a color according to a 0..1 saturation factor.
static func sat(c: Color, saturation: float) -> Color:
	var g := c.get_luminance()
	return Color(lerpf(g, c.r, saturation), lerpf(g, c.g, saturation), lerpf(g, c.b, saturation), c.a)


## Draw text with an optional black outline (pixel font).
static func draw_text(ci: CanvasItem, pos: Vector2, text: String, size: int = 16, color: Color = WHITE, outline: bool = false, align: int = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0) -> void:
	var f := font()
	if f == null:
		return
	if outline:
		ci.draw_string_outline(f, pos, text, align, width, size, 4, BLACK)
	ci.draw_string(f, pos, text, align, width, size, color)


## Draw a centered text (pos.x is the center).
static func draw_text_center(ci: CanvasItem, pos: Vector2, text: String, size: int = 16, color: Color = WHITE, outline: bool = false) -> void:
	# Godot draws centered text inside a box of `width` starting at pos.x, so
	# shift the origin to x=0 to center on the 640px screen.
	draw_text(ci, Vector2(pos.x - 320.0, pos.y), text, size, color, outline, HORIZONTAL_ALIGNMENT_CENTER, 640.0)


## Draw the 5x5 pixel-art heart (red soul) without textures. `big` doubles it.
static func draw_heart(ci: CanvasItem, center: Vector2, color: Color = RED, scale_px: int = 2) -> void:
	# 9x8 heart mask (classic Undertale-like shape)
	var rows := [
		"0110110",
		"1111111",
		"1111111",
		"0111110",
		"0011100",
		"0001000",
	]
	var s := float(scale_px)
	var ox := center.x - 7.0 * s * 0.5
	var oy := center.y - 6.0 * s * 0.5
	for r in rows.size():
		var row: String = rows[r]
		for c in row.length():
			if row[c] == "1":
				ci.draw_rect(Rect2(ox + c * s, oy + r * s, s, s), color)


## Draw the Undertale-style rounded battle box border.
static func draw_battle_box(ci: CanvasItem, rect: Rect2, color: Color = WHITE, thickness: float = 4.0, cracked: bool = false) -> void:
	ci.draw_rect(rect, BLACK)
	# thick outer border
	ci.draw_rect(Rect2(rect.position.x, rect.position.y, rect.size.x, thickness), color)
	ci.draw_rect(Rect2(rect.position.x, rect.end.y - thickness, rect.size.x, thickness), color)
	ci.draw_rect(Rect2(rect.position.x, rect.position.y, thickness, rect.size.y), color)
	ci.draw_rect(Rect2(rect.end.x - thickness, rect.position.y, thickness, rect.size.y), color)


## HP bar (yellow fill on dark background), 24 px wide units.
static func draw_hp_bar(ci: CanvasItem, pos: Vector2, hp: int, max_hp: int, width: int = 100) -> void:
	ci.draw_rect(Rect2(pos.x, pos.y, width, 12), Color(0.25, 0.02, 0.02))
	var ratio := clampf(float(hp) / float(max(1, max_hp)), 0.0, 1.0)
	var fill_w := int(round(width * ratio))
	if fill_w > 0:
		ci.draw_rect(Rect2(pos.x, pos.y, fill_w, 12), Color(1.0, 0.95, 0.1))
	# pixel notch
	ci.draw_rect(Rect2(pos.x + 2, pos.y + 2, max(0, fill_w - 4), 2), Color(1.0, 1.0, 0.45))
