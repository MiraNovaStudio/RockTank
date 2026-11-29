extends Node2D

@export var grid_cell := Vector2i.ZERO

@onready var _sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_fit_sprite(24.0)
	_snap_to_cell()


func pickup(player: Node) -> void:
	var filled := 0
	if player != null and player.has_method("refill_armor"):
		filled = int(player.call("refill_armor"))
	var room := get_parent().get_parent()
	if filled > 0 and room != null and room.has_method("show_armor_gain"):
		room.call("show_armor_gain", filled, global_position)
	queue_free()


func _snap_to_cell() -> void:
	var tilemap := _tilemap()
	var global_point := tilemap.to_global(tilemap.map_to_local(grid_cell))
	position = get_parent().to_local(global_point).round()


func _tilemap() -> TileMapLayer:
	return get_parent().get_parent().get_node("TileMapLayer") as TileMapLayer


func _fit_sprite(pixels: float) -> void:
	if _sprite.texture == null:
		return
	var width := float(_sprite.texture.get_width())
	if width <= 0.0:
		return
	_sprite.scale = Vector2.ONE * (pixels / width)
