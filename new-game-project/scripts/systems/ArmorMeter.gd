extends Control

var current := 10
var maximum := 10


func set_armor(value: int, total: int) -> void:
	current = value
	maximum = maxi(total, 1)
	queue_redraw()


func _draw() -> void:
	var pip_w := 8.0
	var pip_h := 12.0
	var gap := 2.0
	var width := maximum * pip_w + (maximum - 1) * gap
	var y := 2.0
	if size.y > pip_h:
		y = (size.y - pip_h) * 0.5
	draw_rect(Rect2(Vector2(-2, y - 2), Vector2(width + 4, pip_h + 4)), Color("1a1e28"))
	for i in maximum:
		var color := Color("7eb0d6") if i < current else Color("3a4254")
		draw_rect(Rect2(Vector2(i * (pip_w + gap), y), Vector2(pip_w, pip_h)), color)
