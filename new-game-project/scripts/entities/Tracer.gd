extends Node2D

const SPEED := 900.0
const RANGE := 32.0

var is_machine_gun_round := true
var direction := Vector2.RIGHT
var _traveled := 0.0


func _ready() -> void:
	queue_redraw()


func launch(aim: Vector2) -> void:
	direction = aim.normalized()
	if direction == Vector2.ZERO:
		queue_free()
		return
	rotation = direction.angle()


func _process(delta: float) -> void:
	if get_tree().paused or direction == Vector2.ZERO:
		return
	var step := SPEED * delta
	if _traveled + step >= RANGE:
		global_position += direction * (RANGE - _traveled)
		queue_free()
		return
	_traveled += step
	global_position += direction * step


func _draw() -> void:
	draw_rect(Rect2(-8, -1.5, 16, 3), Color(1, 0.86, 0.25, 0.45))
	draw_rect(Rect2(-8, -0.5, 16, 1), Color("fff2a8"))
