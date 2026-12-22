extends Node
## Global post-process control. The VHS/chromatic shader reads get_intensity().
## Pass P1: the glitch only exists near a violet fragment / torn timeline zone.
## The overworld sets `proximity` (0..1) every frame from the distance to the
## nearest rift echo; everywhere else (plain walking, dialogs, menus, battles,
## title, ending) `proximity` is 0 and get_intensity() returns exactly 0.

var enabled := true
var time := 0.0
## 0..1 proximity to a violet fragment, written by the overworld only.
var proximity := 0.0
# Legacy fields, kept so old callers do not break; they no longer add glitch.
var pulse_amount := 0.0
var pulse_time := 0.0
var pulse_duration := 0.0
var scene_boost := 0.0
var base_override := -1.0


func _process(delta: float) -> void:
	time += delta
	scene_boost = move_toward(scene_boost, 0.0, delta * 0.6)
	if pulse_time > 0.0:
		pulse_time = maxf(0.0, pulse_time - delta)
		if pulse_time <= 0.0:
			pulse_amount = 0.0


func pulse(strength: float = 0.8, duration: float = 0.4) -> void:
	# No-op since pass P1: only a violet fragment can glitch the screen.
	pulse_amount = maxf(pulse_amount, strength)
	pulse_duration = maxf(duration, 0.01)
	pulse_time = maxf(pulse_time, duration)


func boost(amount: float) -> void:
	# No-op since pass P1 (kept for compatibility).
	scene_boost = maxf(scene_boost, amount)


func get_intensity() -> float:
	if not enabled:
		return 0.0
	return clampf(proximity, 0.0, 1.0)
