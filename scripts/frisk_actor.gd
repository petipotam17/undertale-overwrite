extends AnimatedSprite2D
## Frisk in the overworld: the original game's overworld sprites, shown at 2x
## (nearest) with walking animations in the 4 directions. Used in the Last
## Corridor (the real Frisk) and anywhere Frisk's shape must be animated.

const SPRITE_DIR := "res://assets/overworld/frisk/"
const FRAMES := {
	"down": ["spr_maincharad_0", "spr_maincharad_1", "spr_maincharad_2", "spr_maincharad_3"],
	"up": ["spr_maincharau_0", "spr_maincharau_1", "spr_maincharau_2", "spr_maincharau_3"],
	"left": ["spr_maincharal_0", "spr_maincharal_1"],
	"right": ["spr_maincharar_0", "spr_maincharar_1"],
}
const SCALE := 2

var facing_dir := "left"


func _ready() -> void:
	sprite_frames = build_frames()
	scale = Vector2(SCALE, SCALE)
	# Frames are 20x30; centered at y=-30 puts the feet on the parent origin.
	position = Vector2(0, -30)
	play("idle_" + facing_dir)


static func build_frames() -> SpriteFrames:
	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")
	for dir: String in ["down", "up", "left", "right"]:
		var idle_name: String = "idle_" + dir
		sf.add_animation(idle_name)
		sf.set_animation_speed(idle_name, 4.0)
		sf.set_animation_loop(idle_name, true)
		var walk_name: String = "walk_" + dir
		sf.add_animation(walk_name)
		sf.set_animation_speed(walk_name, 8.0)
		sf.set_animation_loop(walk_name, true)
		for k in FRAMES[dir].size():
			var path: String = SPRITE_DIR + str(FRAMES[dir][k]) + ".png"
			if not ResourceLoader.exists(path):
				continue
			var tex: Texture2D = load(path)
			if k == 0:
				sf.add_frame(idle_name, tex)
			sf.add_frame(walk_name, tex)
	return sf


func face(dir: String) -> void:
	if not FRAMES.has(dir):
		return
	facing_dir = dir
	play("idle_" + dir)


func walk(dir: String) -> void:
	if not FRAMES.has(dir):
		return
	facing_dir = dir
	play("walk_" + dir)
