extends Node2D

const ORI: PackedScene = preload("res://core/player/player.tscn")
const ATLAS: Texture2D = preload("res://assets/Flash_a_Back_Terrain_Expansion/terrain_atlas_47_256.png")
const SELECTOR: Script = preload("res://assets/Flash_a_Back_Terrain_Expansion/terrain_selector.gd")
const VINES: Texture2D = preload("res://assets/Flash_a_Back_Modular_Assets/details/foliage/hanging_vine_03.png")
const LANTERN_MUSHROOM: Texture2D = preload("res://assets/Flash_a_Back_Modular_Assets/details/mushrooms/glowing_mushroom_43.png")
const CELL: float = 50.0
const ORIGIN: Vector2 = Vector2(40.0, 10.0)
const EXIT: Vector2 = Vector2(161.0, 210.0)
# Grid coordinates match the reference's descending shelf and lower stair run.
const STONE: Array[Rect2i] = [
	Rect2i(0, 0, 24, 1), Rect2i(0, 1, 1, 13), Rect2i(23, 1, 1, 13),
	Rect2i(1, 4, 5, 3), Rect2i(6, 5, 5, 2), Rect2i(11, 6, 6, 1),
	Rect2i(22, 7, 1, 1),
	Rect2i(1, 13, 6, 1), Rect2i(7, 12, 6, 2), Rect2i(13, 11, 6, 3), Rect2i(19, 10, 4, 4),
]
const UPPER_LANDING_TREAD: int = 5
const PERCH_TREAD: int = 6
const LOWER_APPROACH_TREAD: int = 10
const MUSHROOM_TREADS: Array[int] = [3, 4, 5, PERCH_TREAD, 10, 9, 8]
const MUSHROOM_INSET: float = 24.0
const LOWER_ROUTE_HINT: String = "Level 2 · Climb the lower stairs"
const WALL_JUMP_HINT: String = "Jump into the marked wall · Jump again to kick left"
const EXIT_HINT: String = "Follow the upper stairs to the gate"

@export var spawn_position: Vector2 = Vector2(152.0, 634.0)

var _player: Player
var _vitality: Label
var _hint: Label
var _mushrooms: Array[StairSporeMushroom] = []
var _finished: bool = false
var _active_flow: Node


func _ready() -> void:
	var flow: Node = get_node_or_null("/root/GameFlow")
	if flow != null and flow.get("current_step") != null:
		_active_flow = flow
	_build_stone()
	_mark_kick_wall()
	_build_hud()
	_player = ORI.instantiate() as Player
	_player.set_script(StairPlayer)
	_plant_mushrooms()
	_player.position = spawn_position
	_player.health_changed.connect(_on_health_changed)
	_player.died.connect(_on_player_died)
	add_child(_player)
	var health: Health = _player.get_node("Health")
	_on_health_changed(health.current, health.max_health)
	_add_exit()


func _process(_delta: float) -> void:
	if _finished:
		return
	var upper_floor: float = ORIGIN.y + float(STONE[UPPER_LANDING_TREAD].position.y) * CELL
	var approach: float = ORIGIN.x + float(STONE[LOWER_APPROACH_TREAD].position.x) * CELL
	if _player.is_on_floor() and _player.position.y <= upper_floor + 1.0:
		_hint.text = EXIT_HINT
	elif _player.position.x >= approach:
		_hint.text = WALL_JUMP_HINT
	elif _player.is_on_floor():
		_hint.text = LOWER_ROUTE_HINT


func _plant_mushrooms() -> void:
	for tread_index: int in MUSHROOM_TREADS:
		var tread: Rect2i = STONE[tread_index]
		var mushroom: StairSporeMushroom = StairSporeMushroom.new()
		mushroom.player = _player
		mushroom.facing = 1.0 if tread_index < PERCH_TREAD else -1.0
		mushroom.perch = tread_index == PERCH_TREAD
		mushroom.paired = tread_index < PERCH_TREAD
		var back_x: float = float(tread.position.x if mushroom.facing > 0.0 else tread.end.x)
		mushroom.position = ORIGIN + Vector2(back_x, float(tread.position.y)) * CELL
		mushroom.position.x += mushroom.facing * MUSHROOM_INSET
		mushroom.reach = 150.0 if mushroom.perch else float(tread.size.x) * CELL - MUSHROOM_INSET * 2.0
		add_child(mushroom)
		_mushrooms.append(mushroom)


func _build_stone() -> void:
	var occupied: Dictionary[Vector2i, bool] = {}
	for area: Rect2i in STONE:
		_add_surface(Rect2(ORIGIN + Vector2(area.position) * CELL, Vector2(area.size) * CELL))
		for x: int in range(area.position.x, area.end.x):
			for y: int in range(area.position.y, area.end.y):
				occupied[Vector2i(x, y)] = true
	var atlas: TileSetAtlasSource = TileSetAtlasSource.new()
	atlas.texture = ATLAS
	atlas.texture_region_size = Vector2i(256, 256)
	for coords: Vector2i in SELECTOR.COORDS.values():
		atlas.create_tile(coords)
	var tiles: TileSet = TileSet.new()
	tiles.tile_size = Vector2i(256, 256)
	var source: int = tiles.add_source(atlas)
	var masonry: TileMapLayer = TileMapLayer.new()
	masonry.tile_set = tiles
	masonry.position = ORIGIN
	masonry.scale = Vector2.ONE * CELL / 256.0
	add_child(masonry)
	SELECTOR.paint(masonry, occupied, source)


func _mark_kick_wall() -> void:
	var perch: Rect2i = STONE[PERCH_TREAD]
	var face: Vector2 = ORIGIN + Vector2(perch.position) * CELL
	for offset: float in [11.0, 25.0, 39.0]:
		var tip: Vector2 = face + Vector2(-11.0, offset)
		var mark: Line2D = Line2D.new()
		mark.points = PackedVector2Array([tip + Vector2(7.0, 5.0), tip, tip + Vector2(7.0, -5.0)])
		mark.width = 2.0
		mark.default_color = Color("#9ebdbe")
		mark.antialiased = true
		add_child(mark)


func _add_surface(bounds: Rect2) -> void:
	var body: StaticBody2D = StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = bounds.get_center()
	var collider: CollisionShape2D = CollisionShape2D.new()
	var rectangle: RectangleShape2D = RectangleShape2D.new()
	rectangle.size = bounds.size
	collider.shape = rectangle
	body.add_child(collider)
	add_child(body)


func _add_exit() -> void:
	var trigger: Area2D = Area2D.new()
	trigger.position = EXIT - Vector2(0, 24)
	trigger.collision_layer = 32
	trigger.collision_mask = 2
	var collider: CollisionShape2D = CollisionShape2D.new()
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = Vector2(38, 44)
	collider.shape = shape
	trigger.add_child(collider)
	add_child(trigger)
	trigger.body_entered.connect(_on_exit_entered)


func _on_exit_entered(body: Node2D) -> void:
	if body != _player or _finished:
		return
	if _active_flow != null:
		_finish("Eclipse stirs beyond the gate")
		_active_flow.call_deferred(&"advance")
	else:
		_finish("Stairs cleared · Press Space to replay")


func _on_player_died() -> void:
	_finish("Ori fell · Press Space to retry")


func _finish(message: String) -> void:
	_finished = true
	_hint.text = message
	_player.set_controls_enabled(false)
	for mushroom: StairSporeMushroom in _mushrooms:
		mushroom.stop()


func _unhandled_input(event: InputEvent) -> void:
	if not _finished or not event.is_action_pressed(&"jump"):
		return
	if _active_flow == null:
		get_tree().reload_current_scene()
	elif _player.is_dead():
		_active_flow.call_deferred(&"retry_current")


func _on_health_changed(current: int, maximum: int) -> void:
	_vitality.text = "VITALITY   %d / %d" % [current, maximum]


func _build_hud() -> void:
	var ui: CanvasLayer = CanvasLayer.new()
	add_child(ui)
	_vitality = Label.new()
	_vitality.position = Vector2(106, 30)
	_vitality.add_theme_color_override(&"font_color", Color("#f0d5ce"))
	ui.add_child(_vitality)
	_hint = Label.new()
	_hint.position = Vector2(345, 26)
	_hint.size = Vector2(590, 30)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.text = LOWER_ROUTE_HINT
	_hint.add_theme_color_override(&"font_color", Color("#f3ddd0"))
	ui.add_child(_hint)


func _draw() -> void:
	for band: int in range(30):
		var color: Color = Color("#101019").lerp(Color("#292032"), float(band) / 29.0)
		draw_rect(Rect2(0, band * 24, 1280, 24), color)
	for index: int in range(54):
		var point: Vector2 = Vector2(95 + fposmod(index * 87.7, 1090.0),
			77 + fposmod(index * 71.3, 560.0))
		draw_circle(point, 1.0, Color("#ab8199", 0.27), true, -1.0, true)
	for x: float in [315.0, 765.0, 986.0]:
		draw_texture_rect(VINES, Rect2(x, 55, 52, 105), false, Color("#8f9485", 0.65))
	for point: Vector2 in [Vector2(229, 657), Vector2(1025, 506)]:
		draw_circle(point + Vector2(0, -12), 22.0, Color("#d9ad78", 0.13), true, -1.0, true)
		draw_texture_rect(LANTERN_MUSHROOM, Rect2(point - Vector2(8, 20), Vector2(16, 20)), false)
	var crown: Vector2 = EXIT - Vector2(0, 45)
	draw_rect(Rect2(EXIT - Vector2(23, 45), Vector2(46, 45)), Color("#271e31"))
	draw_arc(crown, 23.0, PI, TAU, 30, Color("#8db8bc"), 3.0, true)
	for side: float in [-1.0, 1.0]:
		draw_line(crown + Vector2(side * 23.0, 0), EXIT + Vector2(side * 23.0, 0),
			Color("#8db8bc"), 3.0, true)
	draw_circle(crown + Vector2(0, 10), 6.0, Color("#add7d2"), true, -1.0, true)
