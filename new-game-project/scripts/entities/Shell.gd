extends Node2D

const SPEED := 340.0
const HIT_RADIUS := 18.0

var direction := Vector2.ZERO

@onready var _sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_fit_sprite(16.0)


func launch(aim: Vector2) -> void:
	direction = aim.normalized()
	if direction == Vector2.ZERO:
		queue_free()
		return
	rotation = direction.angle()


func _process(delta: float) -> void:
	if get_tree().paused or direction == Vector2.ZERO:
		return
	var next := global_position + direction * SPEED * delta
	if _blocked(next):
		queue_free()
		return
	global_position = next
	if _hit_demon():
		queue_free()


func _hit_demon() -> bool:
	var spawns := get_parent().get_node_or_null("EnemySpawns")
	if spawns == null:
		return false
	for child in spawns.get_children():
		if not child.has_method("take_damage"):
			continue
		var demon := child as Node2D
		if global_position.distance_to(demon.global_position) > HIT_RADIUS:
			continue
		demon.call("take_damage", 1)
		return true
	return false


func _blocked(point: Vector2) -> bool:
	var tilemap := _tilemap()
	if tilemap == null:
		return true
	var cell := tilemap.local_to_map(tilemap.to_local(point))
	if cell.x < 0 or cell.y < 0 or cell.x >= Constants.GRID_WIDTH or cell.y >= Constants.GRID_HEIGHT:
		return true
	var data := tilemap.get_cell_tile_data(cell)
	if data == null:
		return true
	return data.get_collision_polygons_count(0) > 0


func _tilemap() -> TileMapLayer:
	var room := get_parent()
	if room == null:
		return null
	return room.get_node_or_null("TileMapLayer") as TileMapLayer


func _fit_sprite(pixels: float) -> void:
	if _sprite.texture == null:
		return
	var width := float(_sprite.texture.get_width())
	if width <= 0.0:
		return
	_sprite.scale = Vector2.ONE * (pixels / width)
