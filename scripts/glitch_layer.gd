extends ColorRect
## Full-screen post-process layer reading Glitch.get_intensity().

var _mat: ShaderMaterial


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/vhs_glitch.gdshader")
	material = _mat
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(_delta: float) -> void:
	if _mat != null:
		_mat.set_shader_parameter("intensity", Glitch.get_intensity())
		_mat.set_shader_parameter("time", Glitch.time)
