extends Node2D

const SPEED := 900.0
const RANGE := 32.0

var is_machine_gun_round := true
var direction := Vector2.RIGHT
var travel_range := RANGE
var _traveled := 0.0
var _length := 16.0


func _ready() -> void:
	queue_redraw()


func launch(aim: Vector2, distance: float = RANGE) -> void:
	direction = aim.normalized()
	if direction == Vector2.ZERO:
		queue_free()
		return
	travel_range = distance
	_length = 8.0 if distance < RANGE else 16.0
	rotation = direction.angle()
	queue_redraw()


func _process(delta: float) -> void:
	if get_tree().paused or direction == Vector2.ZERO:
		return
	var step := SPEED * delta
	if _traveled + step >= travel_range:
		global_position += direction * (travel_range - _traveled)
		queue_free()
		return
	_traveled += step
	global_position += direction * step


func _draw() -> void:
	draw_rect(Rect2(-_length * 0.5, -1.5, _length, 3), Color(1, 0.86, 0.25, 0.45))
	draw_rect(Rect2(-_length * 0.5, -0.5, _length, 1), Color("fff2a8"))
