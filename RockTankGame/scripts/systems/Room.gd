extends Node2D
class_name Room

const DEMON_SCENE := preload("res://scenes/demon.tscn")
const SUPER_DEMON_SCENE := preload("res://scenes/super_demon.tscn")
const HEALTH_PACK_SCENE := preload("res://scenes/health_pack.tscn")
const PACK_INTERVAL := 60.0
const SUPER_CHANCE := 0.1
const SCORE_COLOR := Color(0.98, 0.96, 0.9, 1)
const SUPER_SCORE_COLOR := Color("ff3b3b")
const ARMOR_GAIN_COLOR := Color("8cf0a4")

@export var room_id: String = "room_0_0"
@export var exits: Dictionary = {
	"north": "",
	"south": "",
	"east": "",
	"west": "",
}

var finished := false
var score := 0
var _pack_wait := 0.0

@onready var _outcome: CanvasLayer = $Outcome
@onready var _score_label: Label = $HUD/ScoreLabel
@onready var _armor_meter: Control = $HUD/ArmorRow/ArmorMeter


func _ready() -> void:
	var player := $Player
	player.connect("died", _on_player_died)
	player.connect("armor_changed", _on_armor_changed)
	_on_armor_changed(player.get("armor"), 10)
	for child in $EnemySpawns.get_children():
		_connect_demon(child)
	_show_score()


func _process(delta: float) -> void:
	if finished:
		return
	_pack_wait += delta
	if _pack_wait < PACK_INTERVAL:
		return
	_pack_wait = 0.0
	_spawn_health_pack()


func _on_player_died() -> void:
	if finished:
		return
	finished = true
	($PauseMenu as CanvasLayer).visible = false
	get_viewport().gui_release_focus()
	get_tree().paused = true
	_outcome.call("show_death", score)


func _on_demon_defeated(points: int, at: Vector2) -> void:
	score += points
	_show_score()
	_fly_label("+%d" % points, at, SUPER_SCORE_COLOR if points >= 4 else SCORE_COLOR, _score_label.get_global_rect().get_center(), 28 if points >= 4 else 22)
	if finished:
		return
	if points == 1 and randf() < SUPER_CHANCE:
		_spawn_super_demon()
		return
	_spawn_demons(randi_range(1, 3))


func show_armor_gain(amount: int, world_at: Vector2) -> void:
	if amount <= 0:
		return
	_fly_label("+%d" % amount, world_at, ARMOR_GAIN_COLOR, _armor_meter.get_global_rect().get_center(), 22)


func _fly_label(text: String, world_at: Vector2, color: Color, target_center: Vector2, font_size: int) -> void:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.text = text
	label.z_index = 6
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.08, 0.08, 0.12))
	label.add_theme_constant_override("outline_size", 6)
	$HUD.add_child(label)
	var text_size := label.get_minimum_size()
	label.size = text_size
	label.position = world_at - text_size * 0.5
	var target := target_center - text_size * 0.5
	var tween := label.create_tween()
	tween.set_trans(Tween.TRANS_QUAD)
	tween.set_ease(Tween.EASE_IN)
	tween.tween_interval(0.12)
	tween.tween_property(label, "position", target, 0.45)
	tween.tween_callback(label.queue_free)


func _connect_demon(demon: Node) -> void:
	demon.connect("defeated", _on_demon_defeated)


func _spawn_demons(count: int) -> void:
	var blocked := _blocked_cells()
	var open := _open_cells(blocked)
	open.shuffle()
	var spawned := 0
	for cell in open:
		if spawned >= count:
			return
		var demon := DEMON_SCENE.instantiate()
		demon.grid_cell = cell
		$EnemySpawns.add_child(demon)
		_connect_demon(demon)
		spawned += 1


func _spawn_super_demon() -> void:
	var open := _open_cells(_blocked_cells())
	if open.is_empty():
		return
	open.shuffle()
	var demon := SUPER_DEMON_SCENE.instantiate()
	demon.grid_cell = open[0]
	$EnemySpawns.add_child(demon)
	_connect_demon(demon)


func _blocked_cells() -> Dictionary:
	var blocked := {}
	var player := $Player
	blocked[player.get("grid_cell")] = true
	var tilemap := $TileMapLayer as TileMapLayer
	var visual: Vector2i = tilemap.local_to_map(tilemap.to_local((player as Node2D).global_position))
	blocked[visual] = true
	for child in $EnemySpawns.get_children():
		if child.is_queued_for_deletion():
			continue
		blocked[child.get("grid_cell")] = true
	for child in $ItemSpawns.get_children():
		if child.is_queued_for_deletion():
			continue
		blocked[child.get("grid_cell")] = true
	return blocked


func _open_cells(blocked: Dictionary) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y in Constants.GRID_HEIGHT:
		for x in Constants.GRID_WIDTH:
			var cell := Vector2i(x, y)
			if blocked.has(cell) or _is_wall(cell):
				continue
			cells.append(cell)
	return cells


func _is_wall(cell: Vector2i) -> bool:
	if cell.x < 0 or cell.y < 0 or cell.x >= Constants.GRID_WIDTH or cell.y >= Constants.GRID_HEIGHT:
		return true
	var data := ($TileMapLayer as TileMapLayer).get_cell_tile_data(cell)
	if data == null:
		return true
	return data.get_collision_polygons_count(0) > 0


func _spawn_health_pack() -> void:
	var open := _open_cells(_blocked_cells())
	if open.is_empty():
		return
	open.shuffle()
	var pack := HEALTH_PACK_SCENE.instantiate()
	pack.grid_cell = open[0]
	$ItemSpawns.add_child(pack)


func _on_armor_changed(current: int, maximum: int) -> void:
	_armor_meter.call("set_armor", current, maximum)


func _show_score() -> void:
	_score_label.text = "Score %d" % score
