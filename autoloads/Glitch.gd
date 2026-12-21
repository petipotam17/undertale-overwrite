extends Node
## Global post-process control. The VHS/chromatic shader reads get_intensity().

var pulse_amount := 0.0
var pulse_time := 0.0
var pulse_duration := 0.0
var time := 0.0
var enabled := true
## Extra additive intensity set by the current scene (boss, echo).
var scene_boost := 0.0
## When >= 0, replaces the stability-driven corruption (used by the title screen).
var base_override := -1.0


func _process(delta: float) -> void:
	time += delta
	scene_boost = move_toward(scene_boost, 0.0, delta * 0.6)
	if pulse_time > 0.0:
		pulse_time = maxf(0.0, pulse_time - delta)
		if pulse_time <= 0.0:
			pulse_amount = 0.0


func pulse(strength: float = 0.8, duration: float = 0.4) -> void:
	pulse_amount = maxf(pulse_amount, strength)
	pulse_duration = maxf(duration, 0.01)
	pulse_time = maxf(pulse_time, duration)


func boost(amount: float) -> void:
	scene_boost = maxf(scene_boost, amount)


func get_intensity() -> float:
	if not enabled:
		return 0.0
	var corruption := SaveConflict.get_corruption() if base_override < 0.0 else base_override
	var p := 0.0
	if pulse_time > 0.0 and pulse_duration > 0.0:
		p = pulse_amount * (pulse_time / pulse_duration) * 0.8
	return clampf(corruption * 0.85 + p + scene_boost, 0.0, 1.5)
