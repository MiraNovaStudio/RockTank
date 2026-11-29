extends Node2D

signal defeated(points: int, at: Vector2)

const MOVE_DURATION := 0.34
const STEP_PAUSE := 0.2
const TOUCH_DISTANCE := 20.0
const CONTACT_INTERVAL := 1.0
const MAX_HP := 3
const SUPER_HP := 12
const NORMAL_SIZE := 32.0
const SUPER_SIZE := 48.0

@export var grid_cell := Vector2i(3, 3)
@export var super_demon := false

var score_points := 1

var _hp := float(MAX_HP)
var _tween: Tween
var _next_step_msec := 0
var _contact_time := 0.0
var _in_contact := false

@onready var _sprite: Sprite2D = $Sprite2D
@onready var _health_bar: Node2D = $HealthBar


func _ready() -> void:
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if super_demon:
		_hp = float(SUPER_HP)
		score_points = 4
	var pixels := SUPER_SIZE if super_demon else NORMAL_SIZE
	_fit_sprite(pixels)
	_health_bar.position = Vector2(0, -pixels * 0.5 - 8.0)
	_snap_to_cell()
	_show_health()


func kills_on_contact() -> bool:
	return true


func take_damage(amount: float) -> void:
	if amount <= 0.0 or _hp <= 0.0:
		return
	_hp = maxf(_hp - amount, 0.0)
	_show_health()
	if _hp <= 0.0:
		defeated.emit(score_points, global_position)
		queue_free()
		return
	if amount >= 1.0:
		_flash()


func _process(delta: float) -> void:
	if get_tree().paused:
		return
	_touch_player(delta)
	if _is_moving() or Time.get_ticks_msec() < _next_step_msec:
		return
	_step_toward_player()


func _touch_player(delta: float) -> void:
	var player := _player()
	if player == null or not player.has_method("take_hit") or bool(player.call("is_dead")):
		_end_contact()
		return
	if not _is_touching(player):
		_end_contact()
		return
	if not _in_contact:
		_in_contact = true
		_contact_time = 0.0
		player.call("take_hit")
		if bool(player.call("is_dead")):
			return
	_contact_time += delta
	while _contact_time >= CONTACT_INTERVAL:
		_contact_time -= CONTACT_INTERVAL
		player.call("take_hit")
		if bool(player.call("is_dead")):
			return


func _is_touching(player: Node) -> bool:
	var body := player as Node2D
	if global_position.distance_to(body.global_position) <= TOUCH_DISTANCE:
		return true
	var demon_cell := _cell_at(global_position)
	if _cell_at(body.global_position) == demon_cell:
		return true
	var committed: Vector2i = player.get("grid_cell")
	return committed == demon_cell


func _end_contact() -> void:
	_in_contact = false
	_contact_time = 0.0


func _cell_at(world_point: Vector2) -> Vector2i:
	var tilemap := _tilemap()
	return tilemap.local_to_map(tilemap.to_local(world_point))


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
		_health_bar.call("show_health", _hp, SUPER_HP if super_demon else MAX_HP)


func _flash() -> void:
	_sprite.modulate = Color("fff1c9")
	var tween := create_tween()
	tween.tween_property(_sprite, "modulate", Color.WHITE, 0.12)
