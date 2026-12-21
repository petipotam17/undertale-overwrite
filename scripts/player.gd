extends CharacterBody2D
## Overworld player (Frisk-like new human). 4-direction movement, collisions and animations.

const SPEED := 112.0
const SPRITE_DIR := "res://assets/overworld/frisk/"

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
	rect.size = Vector2(14, 10)
	shape.shape = rect
	shape.position = Vector2(0, -5)
	add_child(shape)

	_anim = AnimatedSprite2D.new()
	_anim.position = Vector2(0, -15)
	_anim.sprite_frames = _build_frames()
	add_child(_anim)
	_play_idle()


func _build_frames() -> SpriteFrames:
	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")
	var sets := {
		"down": ["spr_maincharad_0", "spr_maincharad_1", "spr_maincharad_2", "spr_maincharad_3"],
		"up": ["spr_maincharau_0", "spr_maincharau_1", "spr_maincharau_2", "spr_maincharau_3"],
		"left": ["spr_maincharal_0", "spr_maincharal_1"],
		"right": ["spr_maincharar_0", "spr_maincharar_1"],
	}
	for dir in sets.keys():
		sf.add_animation(dir)
		sf.set_animation_speed(dir, 7.0)
		sf.set_animation_loop(dir, true)
		for name in sets[dir]:
			var path: String = SPRITE_DIR + name + ".png"
			if ResourceLoader.exists(path):
				sf.add_frame(dir, load(path))
	return sf


func _play_idle() -> void:
	if _anim == null:
		return
	_anim.stop()
	_anim.animation = facing
	_anim.frame = 0


func set_facing(dir: String) -> void:
	if dir in ["down", "up", "left", "right"]:
		facing = dir
		if _anim != null:
			_play_idle()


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
		if _anim.animation != facing or not _anim.is_playing():
			_anim.play(facing)
		walk_time += delta
	else:
		velocity = Vector2.ZERO
		_play_idle()
	move_and_slide()
	# Safety clamp inside the screen.
	position.x = clampf(position.x, 8.0, 632.0)
	position.y = clampf(position.y, 8.0, 474.0)
