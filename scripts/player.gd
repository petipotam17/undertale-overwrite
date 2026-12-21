extends CharacterBody2D
## Overworld player: Nova, the Pixellab-generated human. 64x64 frames shown 1:1
## (bigger than Frisk's 20x30 sprites at 2x), AnimatedSprite2D with idle and walk
## in the 4 directions from the Pixellab animation set.

const SPEED := 118.0
const SPRITE_DIR := "res://assets/player/nova/"
const DIR_SUFFIX := {"down": "south", "up": "north", "left": "west", "right": "east"}
const FRAME_SIZE := 64
const FEET_OFFSET_Y := -28  # feet sit at y=60 inside the 64x64 frame

var facing := "down"
var can_move := true
var _anim: AnimatedSprite2D
var walk_time := 0.0


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	z_index = 5
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(18, 12)
	shape.shape = rect
	shape.position = Vector2(0, -6)
	add_child(shape)

	_anim = AnimatedSprite2D.new()
	_anim.name = "Nova"
	_anim.position = Vector2(0, FEET_OFFSET_Y)
	_anim.sprite_frames = _build_frames()
	add_child(_anim)
	_play_idle()


func _build_frames() -> SpriteFrames:
	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")
	for dir in ["down", "up", "left", "right"]:
		var suffix: String = DIR_SUFFIX[dir]
		for anim in ["idle", "walk"]:
			var anim_name: String = anim + "_" + dir
			sf.add_animation(anim_name)
			sf.set_animation_speed(anim_name, 6.0 if anim == "idle" else 11.0)
			sf.set_animation_loop(anim_name, true)
			var count := 5 if anim == "idle" else 8
			for i in count:
				var path := "%s%s_%s_%d.png" % [SPRITE_DIR, anim, suffix, i]
				if ResourceLoader.exists(path):
					sf.add_frame(anim_name, load(path))
			if sf.get_frame_count(anim_name) == 0:
				# Fallback: the static rotation frame.
				var rot := "%srotation_%s.png" % [SPRITE_DIR, suffix]
				if ResourceLoader.exists(rot):
					sf.add_frame(anim_name, load(rot))
	return sf


func _play_idle() -> void:
	if _anim == null:
		return
	var want := "idle_" + facing
	if _anim.animation != want or not _anim.is_playing():
		_anim.play(want)


func set_facing(dir: String) -> void:
	if dir in ["down", "up", "left", "right"]:
		facing = dir
		if _anim != null:
			_anim.play("idle_" + facing)


func _physics_process(delta: float) -> void:
	if not can_move:
		velocity = Vector2.ZERO
		_play_idle()
		return
	var v := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if v.length() > 0.15:
		velocity = v * SPEED
		if absf(v.x) >= absf(v.y):
			facing = "right" if v.x > 0 else "left"
		else:
			facing = "down" if v.y > 0 else "up"
		var want := "walk_" + facing
		if _anim.animation != want or not _anim.is_playing():
			_anim.play(want)
		walk_time += delta
	else:
		velocity = Vector2.ZERO
		_play_idle()
	move_and_slide()
	# Safety clamp inside the screen.
	position.x = clampf(position.x, 18.0, 622.0)
	position.y = clampf(position.y, 24.0, 474.0)
