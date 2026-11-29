extends Node2D

var current := 3.0
var maximum := 3


func show_health(value: float, total: int) -> void:
	current = value
	maximum = maxi(total, 1)
	queue_redraw()


func _draw() -> void:
	if maximum > 6:
		_draw_meter()
		return
	var pip_w := 5.0
	var pip_h := 4.0
	var gap := 2.0
	var width := maximum * pip_w + (maximum - 1) * gap
	var origin := Vector2(-width * 0.5, 0)
	draw_rect(Rect2(origin + Vector2(-1, -1), Vector2(width + 2, pip_h + 2)), Color("1a1e28"))
	for i in maximum:
		var pip_origin := origin + Vector2(i * (pip_w + gap), 0)
		draw_rect(Rect2(pip_origin, Vector2(pip_w, pip_h)), Color("3a2a2e"))
		var fill := clampf(current - float(i), 0.0, 1.0)
		if fill <= 0.0:
			continue
		draw_rect(Rect2(pip_origin, Vector2(pip_w * fill, pip_h)), Color("8ee08a"))


func _draw_meter() -> void:
	var width := 40.0
	var height := 5.0
	var origin := Vector2(-width * 0.5, 0)
	draw_rect(Rect2(origin + Vector2(-1, -1), Vector2(width + 2, height + 2)), Color("1a1e28"))
	draw_rect(Rect2(origin, Vector2(width, height)), Color("3a2a2e"))
	var fill := clampf(current / float(maximum), 0.0, 1.0) * width
	if fill <= 0.0:
		return
	draw_rect(Rect2(origin, Vector2(fill, height)), Color("8ee08a"))
