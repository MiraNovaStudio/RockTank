extends Node2D

const MOVE_DURATION := 0.12
const BUMP_OUT_DURATION := 0.06
const BUMP_BACK_DURATION := 0.08
const SHOT_COOLDOWN := 0.4
const BARREL_OFFSET := 18.0
const BURST_OFFSET := 4.0
const BURST_RANGE := 8.0
const FORWARD_RANGE := 32.0
const MACHINE_GUN_DPS := 1.5
const MACHINE_GUN_INTERVAL := 0.08
const SHELL_SCENE := preload("res://scenes/shell.tscn")
const TRACER_SCENE := preload("res://scenes/tracer.tscn")

signal died
signal armor_changed(current: int, maximum: int)

const MAX_ARMOR := 10

@export var grid_cell := Vector2i(10, 7)

var armor := MAX_ARMOR

var _tween: Tween
var _pending_item: Node2D
var _repeat_direction := Vector2i.ZERO
var _facing := Vector2i.UP
var _dead := false
var _shot_cooldown := 0.0
var _gun_cooldown := 0.0

@onready var _sprite: Sprite2D = $Sprite2D
@onready var _ray: RayCast2D = $RayCast2D


func _ready() -> void:
	_bind_wasd()
	_bind_shoot()
	_ray.collision_mask = 1
	_ray.collide_with_areas = false
	_ray.collide_with_bodies = true
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_snap_to_cell()


func get_attack_power() -> int:
	return 1


func is_dead() -> bool:
	return _dead


func die() -> void:
	if _dead:
		return
	_dead = true
	died.emit()


func take_hit() -> void:
	if _dead or armor <= 0:
		return
	armor -= 1
	armor_changed.emit(armor, MAX_ARMOR)
	if armor <= 0:
		die()


func refill_armor() -> int:
	if _dead:
		return 0
	var filled := MAX_ARMOR - armor
	if filled <= 0:
		return 0
	armor = MAX_ARMOR
	armor_changed.emit(armor, MAX_ARMOR)
	return filled


func try_shoot() -> void:
	if _dead or get_tree().paused or _shot_cooldown > 0.0 or _facing == Vector2i.ZERO:
		return
	_shot_cooldown = SHOT_COOLDOWN
	var shell := SHELL_SCENE.instantiate() as Node2D
	get_parent().add_child(shell)
	shell.global_position = global_position + Vector2(_facing) * BARREL_OFFSET
	shell.call("launch", Vector2(_facing))


func try_step(direction: Vector2i) -> void:
	if _dead or get_tree().paused or _is_moving() or direction == Vector2i.ZERO:
		return
	_repeat_direction = direction
	_face(direction)
	var target := grid_cell + direction
	var kind := _query_tile(target, direction)
	if kind == Constants.TileType.WALL:
		return
	if kind == Constants.TileType.ENEMY:
		var enemy := _occupant(target, "EnemySpawns")
		if enemy != null and enemy.has_method("kills_on_contact") and bool(enemy.call("kills_on_contact")):
			_move_to(target)
			return
		_bump(target)
		return
	_pending_item = _occupant(target, "ItemSpawns") if kind == Constants.TileType.ITEM else null
	_move_to(target)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo() or not event.is_pressed():
		return
	if event.is_action("shoot"):
		get_viewport().set_input_as_handled()
		try_shoot()
		return
	var direction := _event_direction(event)
	if direction == Vector2i.ZERO:
		return
	try_step(direction)


func _process(delta: float) -> void:
	if _shot_cooldown > 0.0:
		_shot_cooldown = maxf(_shot_cooldown - delta, 0.0)
	if not _dead and not get_tree().paused:
		_machine_gun(delta)
	if _dead or _is_moving():
		return
	if _repeat_direction != Vector2i.ZERO and _direction_pressed(_repeat_direction):
		try_step(_repeat_direction)
		return
	var direction := _held_direction()
	if direction != Vector2i.ZERO:
		try_step(direction)


func _query_tile(target: Vector2i, direction: Vector2i) -> int:
	var blocked_by_tile := _is_wall(target)
	var blocked_by_ray := _ray_hits_wall(direction)
	if blocked_by_tile or blocked_by_ray:
		return Constants.TileType.WALL
	if _occupant(target, "EnemySpawns") != null:
		return Constants.TileType.ENEMY
	if _occupant(target, "ItemSpawns") != null:
		return Constants.TileType.ITEM
	return Constants.TileType.FLOOR


func _is_wall(cell: Vector2i) -> bool:
	if cell.x < 0 or cell.y < 0 or cell.x >= Constants.GRID_WIDTH or cell.y >= Constants.GRID_HEIGHT:
		return true
	var data := _tilemap().get_cell_tile_data(cell)
	if data == null:
		return true
	return data.get_collision_polygons_count(0) > 0


func _ray_hits_wall(direction: Vector2i) -> bool:
	_ray.target_position = Vector2(direction) * Constants.TILE_SIZE
	_ray.enabled = true
	_ray.force_raycast_update()
	return _ray.is_colliding()


func _occupant(cell: Vector2i, container_name: String) -> Node2D:
	var container := get_parent().get_node_or_null(container_name) as Node2D
	if container == null:
		return null
	var tilemap := _tilemap()
	for child in container.get_children():
		if not child is Node2D:
			continue
		var marker := child as Node2D
		var marker_cell := tilemap.local_to_map(tilemap.to_local(marker.global_position))
		if marker_cell == cell:
			return marker
	return null


func _move_to(target: Vector2i) -> void:
	grid_cell = target
	var destination := _position_for_cell(target)
	_tween = create_tween()
	_tween.set_trans(Tween.TRANS_LINEAR)
	_tween.tween_property(self, "position", destination, MOVE_DURATION)
	_tween.finished.connect(_finish_move, CONNECT_ONE_SHOT)


func _bump(target: Vector2i) -> void:
	var enemy := _occupant(target, "EnemySpawns")
	if enemy != null and enemy.has_method("take_damage"):
		enemy.call("take_damage", get_attack_power())
	var origin := _position_for_cell(grid_cell)
	var bumped := origin.lerp(_position_for_cell(target), 0.35)
	_tween = create_tween()
	_tween.set_trans(Tween.TRANS_LINEAR)
	_tween.tween_property(self, "position", bumped, BUMP_OUT_DURATION)
	_tween.tween_property(self, "position", origin, BUMP_BACK_DURATION)
	_tween.finished.connect(_snap_to_cell, CONNECT_ONE_SHOT)


func _finish_move() -> void:
	_snap_to_cell()
	if _pending_item != null and is_instance_valid(_pending_item) and _pending_item.has_method("pickup"):
		_pending_item.call("pickup", self)
	_pending_item = null


func _snap_to_cell() -> void:
	position = _position_for_cell(grid_cell).round()


func _position_for_cell(cell: Vector2i) -> Vector2:
	var tilemap := _tilemap()
	var global_point := tilemap.to_global(tilemap.map_to_local(cell))
	return get_parent().to_local(global_point)


func _face(direction: Vector2i) -> void:
	if direction == Vector2i.ZERO:
		return
	_facing = direction
	_sprite.rotation = Vector2(direction).angle() + PI * 0.5


func _machine_gun(delta: float) -> void:
	if _facing == Vector2i.ZERO or delta <= 0.0:
		return
	var spawns := get_parent().get_node_or_null("EnemySpawns") as Node2D
	if spawns == null:
		return
	var tank_cell := _cell_at(global_position)
	var front := tank_cell + _facing
	var on_square := false
	var in_front := false
	var demons: Array = spawns.get_children()
	for child in demons:
		if child.is_queued_for_deletion() or not child.has_method("take_damage"):
			continue
		var demon := child as Node2D
		var demon_cell := _cell_at(demon.global_position)
		var shares_square := demon_cell == tank_cell or (demon_cell == grid_cell and grid_cell == tank_cell)
		var ahead := demon_cell == front or (demon_cell == grid_cell and grid_cell != tank_cell)
		if not shares_square and not ahead:
			continue
		if shares_square:
			on_square = true
		if ahead:
			in_front = true
		demon.call("take_damage", MACHINE_GUN_DPS * delta)
	if not on_square and not in_front:
		_gun_cooldown = 0.0
		return
	_gun_cooldown -= delta
	if _gun_cooldown > 0.0:
		return
	_gun_cooldown = MACHINE_GUN_INTERVAL
	if in_front:
		_spawn_tracer(Vector2(_facing), BARREL_OFFSET, FORWARD_RANGE)
	if on_square:
		for side in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			_spawn_tracer(Vector2(side), BURST_OFFSET, BURST_RANGE)


func _spawn_tracer(aim: Vector2, offset: float, distance: float) -> void:
	var tracer := TRACER_SCENE.instantiate() as Node2D
	get_parent().add_child(tracer)
	tracer.global_position = global_position + aim * offset
	tracer.z_index = 4
	tracer.call("launch", aim, distance)


func _cell_at(world_point: Vector2) -> Vector2i:
	var tilemap := _tilemap()
	return tilemap.local_to_map(tilemap.to_local(world_point))


func _tilemap() -> TileMapLayer:
	return get_parent().get_node("TileMapLayer") as TileMapLayer


func _is_moving() -> bool:
	return _tween != null and _tween.is_valid() and _tween.is_running()


func _event_direction(event: InputEvent) -> Vector2i:
	if event.is_action("ui_up"):
		return Vector2i.UP
	if event.is_action("ui_down"):
		return Vector2i.DOWN
	if event.is_action("ui_left"):
		return Vector2i.LEFT
	if event.is_action("ui_right"):
		return Vector2i.RIGHT
	return Vector2i.ZERO


func _held_direction() -> Vector2i:
	if Input.is_action_pressed("ui_right"):
		return Vector2i.RIGHT
	if Input.is_action_pressed("ui_left"):
		return Vector2i.LEFT
	if Input.is_action_pressed("ui_down"):
		return Vector2i.DOWN
	if Input.is_action_pressed("ui_up"):
		return Vector2i.UP
	return Vector2i.ZERO


func _direction_pressed(direction: Vector2i) -> bool:
	match direction:
		Vector2i.UP:
			return Input.is_action_pressed("ui_up")
		Vector2i.DOWN:
			return Input.is_action_pressed("ui_down")
		Vector2i.LEFT:
			return Input.is_action_pressed("ui_left")
		Vector2i.RIGHT:
			return Input.is_action_pressed("ui_right")
		_:
			return false


func _bind_wasd() -> void:
	_add_key("ui_up", KEY_W)
	_add_key("ui_down", KEY_S)
	_add_key("ui_left", KEY_A)
	_add_key("ui_right", KEY_D)


func _bind_shoot() -> void:
	if not InputMap.has_action("shoot"):
		InputMap.add_action("shoot")
	_add_key("shoot", KEY_SPACE)
	for event in InputMap.action_get_events("shoot"):
		if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			return
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("shoot", click)


func _add_key(action: StringName, keycode: Key) -> void:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey and (event as InputEventKey).physical_keycode == keycode:
			return
	var key := InputEventKey.new()
	key.physical_keycode = keycode
	InputMap.action_add_event(action, key)
