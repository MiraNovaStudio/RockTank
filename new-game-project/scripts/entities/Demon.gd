extends Node2D

signal defeated

const MOVE_DURATION := 0.34
const STEP_PAUSE := 0.2
const TOUCH_DISTANCE := 20.0
const HIT_COOLDOWN := 0.5
const MAX_HP := 3

@export var grid_cell := Vector2i(3, 3)

var _hp := MAX_HP
var _tween: Tween
var _next_step_msec := 0
var _next_hit_msec := 0

@onready var _sprite: Sprite2D = $Sprite2D
@onready var _health_bar: Node2D = $HealthBar


func _ready() -> void:
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_fit_sprite(32.0)
	_snap_to_cell()
	_show_health()


func kills_on_contact() -> bool:
	return true


func take_damage(amount: int) -> void:
	if amount <= 0 or _hp <= 0:
		return
	_hp -= amount
	_show_health()
	if _hp <= 0:
		defeated.emit()
		queue_free()
		return
	_flash()


func _process(_delta: float) -> void:
	if get_tree().paused:
		return
	_touch_player()
	if _is_moving() or Time.get_ticks_msec() < _next_step_msec:
		return
	_step_toward_player()


func _touch_player() -> void:
	var player := _player()
	if player == null or not player.has_method("take_hit") or bool(player.call("is_dead")):
		return
	if global_position.distance_to((player as Node2D).global_position) > TOUCH_DISTANCE:
		return
	if Time.get_ticks_msec() < _next_hit_msec:
		return
	_next_hit_msec = Time.get_ticks_msec() + int(HIT_COOLDOWN * 1000.0)
	player.call("take_hit")


func _step_toward_player() -> void:
	var player := _player()
	if player == null:
		return
	_sprite.flip_h = (player as Node2D).global_position.x < global_position.x
	var player_cell: Vector2i = player.get("grid_cell")
	var delta := player_cell - grid_cell
	for step in _chase_steps(delta):
		var target := grid_cell + step
		if not _is_wall(target):
			_move_to(target)
			return
	_next_step_msec = Time.get_ticks_msec() + int(STEP_PAUSE * 1000.0)


func _chase_steps(delta: Vector2i) -> Array[Vector2i]:
	var horizontal := Vector2i(signi(delta.x), 0)
	var vertical := Vector2i(0, signi(delta.y))
	var ordered: Array[Vector2i] = [vertical, horizontal]
	if absi(delta.x) >= absi(delta.y):
		ordered = [horizontal, vertical]
	var steps: Array[Vector2i] = []
	for step in ordered:
		if step != Vector2i.ZERO:
			steps.append(step)
	return steps


func _move_to(target: Vector2i) -> void:
	grid_cell = target
	var destination := _position_for_cell(target)
	_tween = create_tween()
	_tween.set_trans(Tween.TRANS_LINEAR)
	_tween.tween_property(self, "position", destination, MOVE_DURATION)
	_tween.finished.connect(_finish_move, CONNECT_ONE_SHOT)


func _finish_move() -> void:
	_snap_to_cell()
	_next_step_msec = Time.get_ticks_msec() + int(STEP_PAUSE * 1000.0)


func _snap_to_cell() -> void:
	position = _position_for_cell(grid_cell).round()


func _position_for_cell(cell: Vector2i) -> Vector2:
	var tilemap := _tilemap()
	var global_point := tilemap.to_global(tilemap.map_to_local(cell))
	return get_parent().to_local(global_point)


func _is_wall(cell: Vector2i) -> bool:
	if cell.x < 0 or cell.y < 0 or cell.x >= Constants.GRID_WIDTH or cell.y >= Constants.GRID_HEIGHT:
		return true
	var data := _tilemap().get_cell_tile_data(cell)
	if data == null:
		return true
	return data.get_collision_polygons_count(0) > 0


func _tilemap() -> TileMapLayer:
	return get_parent().get_parent().get_node("TileMapLayer") as TileMapLayer


func _player() -> Node:
	return get_parent().get_parent().get_node("Player")


func _is_moving() -> bool:
	return _tween != null and _tween.is_valid() and _tween.is_running()


func _fit_sprite(pixels: float) -> void:
	if _sprite.texture == null:
		return
	var width := float(_sprite.texture.get_width())
	if width <= 0.0:
		return
	_sprite.scale = Vector2.ONE * (pixels / width)


func _show_health() -> void:
	if _health_bar != null and _health_bar.has_method("show_health"):
		_health_bar.call("show_health", _hp, MAX_HP)


func _flash() -> void:
	_sprite.modulate = Color("fff1c9")
	var tween := create_tween()
	tween.tween_property(_sprite, "modulate", Color.WHITE, 0.12)
