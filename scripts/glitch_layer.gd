extends ColorRect
## Full-screen post-process layer reading Glitch.get_intensity().

var _mat: ShaderMaterial


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/vhs_glitch.gdshader")
	material = _mat
	position = Vector2.ZERO
	size = Vector2(640, 480)


func _process(_delta: float) -> void:
	if _mat != null:
		_mat.set_shader_parameter("intensity", Glitch.get_intensity())
		_mat.set_shader_parameter("time", Glitch.time)
