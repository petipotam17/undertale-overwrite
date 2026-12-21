extends Control
## Death sequence: GAME OVER, then the two saves clash (timeline conflict), then
## "* But it refused." — Determination forces the LOAD.

signal done

var _t := 0.0
var _total := 4.9
var _finished := false
var _conflict_started := false
var _typed := 0.0
var _refuse_played := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2.ZERO
	size = Vector2(640, 480)
	visible = true
	_t = 0.0
	_finished = false
	_conflict_started = false
	_typed = 0.0
	_refuse_played = false
	Audio.stop_music()
	Audio.play_music("gameover")


func _process(delta: float) -> void:
	if _finished:
		return
	_t += delta
	# At 1.0s the two saves start fighting over the timeline.
	if not _conflict_started and _t >= 1.0:
		_conflict_started = true
		SaveConflict.timeline_conflict()
	# "* ..." then "* But it refused." (typewriter)
	if _t >= 2.5:
		_typed = minf(_typed + delta * 18.0, 26.0)
	if not _refuse_played and _t >= 3.4:
		_refuse_played = true
		Audio.play_sfx("refuse")
		Glitch.pulse(0.7, 0.6)
	if _t >= _total:
		_finished = true
		done.emit()
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(0, 0, 640, 480), Color(0, 0, 0))
	if _t < 1.0:
		# GAME OVER
		var go := UiKit.tex("res://assets/battle/ui/gameoverbg.png")
		var shake := Vector2(sin(_t * 60.0) * 3.0 * (1.0 - _t), 0)
		if go != null:
			draw_texture_rect(go, Rect2(0 + shake.x, 96, 640, 240), false, Color(1, 1, 1, clampf(_t * 4.0, 0.0, 1.0)))
		else:
			UiKit.draw_text_center(self, Vector2(320, 200), "GAME OVER", 44, UiKit.WHITE)
		var hb := UiKit.tex("res://assets/battle/ui/heartbreak_0.png")
		if hb != null:
			draw_texture_rect(hb, Rect2(320 - 40, 300, 80, 80), false)
		else:
			UiKit.draw_heart(self, Vector2(320, 340), Color(0.7, 0, 0), 5)
		UiKit.draw_text_center(self, Vector2(320, 438), "Your soul shatters...", 14, UiKit.GREY)
	elif _t < 2.5:
		# TIMELINE CONFLICT: player_save vs frisk_save
		var ct := _t - 1.0
		var a := clampf(ct * 3.0, 0.0, 1.0)
		for k in 10:
			var by := fmod(sin(float(k) * 12.9898 + floor(_t * 20.0) * 3.3) * 43758.5453, 1.0)
			draw_rect(Rect2(0, absf(by) * 480.0, 640, 3), Color(1.0, 0.15, 0.15, 0.35 * a))
		UiKit.draw_text_center(self, Vector2(320 + sin(_t * 50.0) * 2.0, 150), "TIMELINE CONFLICT", 30, Color(1, 0.9, 0.9, a))
		UiKit.draw_text_center(self, Vector2(320, 178), "two saves are fighting over the same file", 13, Color(0.8, 0.8, 0.8, a))
		# Left card: player's save. Right card: Frisk's save. They slide and clash.
		var slide := clampf(ct * 1.2, 0.0, 1.0)
		var lx := 20.0 + slide * 100.0
		var rx := 620.0 - 250.0 - slide * 100.0
		draw_rect(Rect2(lx, 230, 250, 96), Color(0.04, 0.08, 0.1, 0.95))
		draw_rect(Rect2(lx, 230, 250, 3), UiKit.CYAN)
		draw_rect(Rect2(lx, 323, 250, 3), UiKit.CYAN)
		UiKit.draw_text(self, Vector2(lx + 14, 260), "player_save", 17, UiKit.CYAN)
		UiKit.draw_text(self, Vector2(lx + 14, 286), "YOU  LV 1  %s" % GameState.format_time(), 14, UiKit.WHITE)
		UiKit.draw_text(self, Vector2(lx + 14, 308), "stability %d%%" % int(round(SaveConflict.determination_stability)), 12, UiKit.GREY)

		draw_rect(Rect2(rx, 230, 250, 96), Color(0.1, 0.03, 0.03, 0.95))
		draw_rect(Rect2(rx, 230, 250, 3), UiKit.RED)
		draw_rect(Rect2(rx, 323, 250, 3), UiKit.RED)
		UiKit.draw_text(self, Vector2(rx + 14, 260), "frisk_save", 17, Color(1.0, 0.3, 0.3))
		UiKit.draw_text(self, Vector2(rx + 14, 286), "FRISK  %s" % SaveConflict.frisk_stats_line(), 14, UiKit.WHITE)
		UiKit.draw_text(self, Vector2(rx + 14, 308), "determination 99", 12, UiKit.GREY)

		# Clash spark between the two cards.
		var cx := (lx + 250.0 + rx) * 0.5
		if ct > 0.45:
			for k in 7:
				var ang := k * 0.9 + _t * 9.0
				draw_line(Vector2(cx, 278), Vector2(cx + cos(ang) * (14 + 10 * sin(_t * 30.0 + k)), 278 + sin(ang) * (18 + 10 * sin(_t * 30.0 + k))), Color(1.0, 0.9, 0.5, 0.9), 2.0)
		UiKit.draw_text_center(self, Vector2(320, 388), "* But it refused." if _t > 2.0 else "* ...", 17, Color(1, 1, 1, 1.0 if _t > 2.0 else 0.0))
	else:
		# "* ..." then "* But it refused."
		var line1 := "* ..."
		var line2 := "* But it refused."
		var chars := int(_typed)
		if chars > 0:
			UiKit.draw_text(self, Vector2(150, 220), line1.substr(0, mini(chars, line1.length())), 22, UiKit.WHITE)
		if chars > line1.length():
			var shown := chars - line1.length()
			var txt := line2.substr(0, mini(shown, line2.length()))
			var jit := Vector2(sin(_t * 33.0) * 1.2, 0) if shown < line2.length() else Vector2.ZERO
			UiKit.draw_text(self, Vector2(150 + jit.x, 262), txt, 24, Color(1.0, 0.95, 0.85))
		UiKit.draw_text_center(self, Vector2(320, 380), "Determination forces the LOAD.", 13, UiKit.GREY)
