extends Node2D

const ORI: PackedScene = preload("res://core/player/player.tscn")
const ATLAS: Texture2D = preload("res://assets/Flash_a_Back_Terrain_Expansion/terrain_atlas_47_256.png")
const SELECTOR: Script = preload("res://assets/Flash_a_Back_Terrain_Expansion/terrain_selector.gd")
const VINES: Texture2D = preload("res://assets/Flash_a_Back_Modular_Assets/details/foliage/hanging_vine_03.png")
const LANTERN_MUSHROOM: Texture2D = preload("res://assets/Flash_a_Back_Modular_Assets/details/mushrooms/glowing_mushroom_43.png")
const CELL: float = 50.0
const ORIGIN: Vector2 = Vector2(40.0, 10.0)
const SPAWN: Vector2 = Vector2(152.0, 634.0)
const EXIT: Vector2 = Vector2(161.0, 210.0)
const CLIMB_LEDGE: Texture2D = preload("res://assets/Flash_a_Back_Terrain_Expansion/tiles/isolated_stone_block.png")
const CLIMB_STONES: Array[Rect2] = [Rect2(1080, 428, 70, 16), Rect2(982, 367, 88, 16)]
# Grid coordinates match the reference's descending shelf and lower stair run.
const STONE: Array[Rect2i] = [
	Rect2i(0, 0, 24, 1), Rect2i(0, 1, 1, 13), Rect2i(23, 1, 1, 13),
	Rect2i(1, 4, 5, 3), Rect2i(6, 5, 5, 2), Rect2i(11, 6, 6, 1),
	Rect2i(22, 7, 1, 1),
	Rect2i(1, 13, 6, 1), Rect2i(7, 12, 6, 2), Rect2i(13, 11, 6, 3), Rect2i(19, 10, 4, 4),
]
const CANNONS: Array[Vector3] = [
	Vector3(5.58, 4, 1), Vector3(10.58, 5, 1), Vector3(16.58, 6, 1), Vector3(22.5, 7, -1),
	Vector3(19.42, 10, -1), Vector3(13.42, 11, -1), Vector3(7.42, 12, -1),
]

var _player: Player
var _vitality: Label
var _hint: Label
var _cannons: Array[StairSpellCannon] = []
var _finished: bool = false


func _ready() -> void:
	_build_stone()
	for ledge: Rect2 in CLIMB_STONES:
		_add_surface(ledge, true)
	_build_hud()
	for index: int in range(CANNONS.size()):
		var mount: Vector3 = CANNONS[index]
		var cannon: StairSpellCannon = StairSpellCannon.new()
		cannon.position = ORIGIN + Vector2(mount.x, mount.y) * CELL
		cannon.direction = mount.z
		cannon.interval = 2.73 + float(index % 4) * 0.24
		cannon.initial_delay = float(index % 3) * 0.47
		add_child(cannon)
		_cannons.append(cannon)
	_player = ORI.instantiate() as Player
	_player.position = SPAWN
	_player.health_changed.connect(_on_health_changed)
	_player.died.connect(_on_player_died)
	add_child(_player)
	var health: Health = _player.get_node("Health")
	_on_health_changed(health.current, health.max_health)
	_add_exit()


func _build_stone() -> void:
	var occupied: Dictionary[Vector2i, bool] = {}
	for area: Rect2i in STONE:
		_add_surface(Rect2(ORIGIN + Vector2(area.position) * CELL, Vector2(area.size) * CELL), false)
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


func _add_surface(bounds: Rect2, one_way: bool) -> void:
	var body: StaticBody2D = StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = bounds.get_center()
	var collider: CollisionShape2D = CollisionShape2D.new()
	var rectangle: RectangleShape2D = RectangleShape2D.new()
	rectangle.size = bounds.size
	collider.shape = rectangle
	collider.one_way_collision = one_way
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
	_finish("Stairs cleared · Press Space to replay")
	var flow: Node = get_node_or_null("/root/GameFlow")
	if flow != null and flow.get("current_step") != null:
		flow.call_deferred(&"advance")


func _on_player_died() -> void:
	_finish("Ori fell · Press Space to retry")


func _finish(message: String) -> void:
	_finished = true
	_hint.text = message
	_player.set_controls_enabled(false)
	for cannon: StairSpellCannon in _cannons:
		cannon.stop()
	get_tree().call_group(&"stair_spell", &"queue_free")


func _unhandled_input(event: InputEvent) -> void:
	if _finished and event.is_action_pressed(&"jump"):
		get_tree().reload_current_scene()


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
	_hint.text = "Climb to the exit · Space to jump · F to dash"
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
	for ledge: Rect2 in CLIMB_STONES:
		draw_texture_rect_region(CLIMB_LEDGE, ledge, Rect2(2, 3, 250, 248),
			Color(1.12, 1.09, 1.20))
		draw_line(ledge.position, Vector2(ledge.end.x, ledge.position.y), Color("#ab9ba8"), 1.5, true)
	for point: Vector2 in [Vector2(229, 657), Vector2(395, 307), Vector2(1025, 506)]:
		draw_circle(point + Vector2(0, -12), 22.0, Color("#d9ad78", 0.13), true, -1.0, true)
		draw_texture_rect(LANTERN_MUSHROOM, Rect2(point - Vector2(8, 20), Vector2(16, 20)), false)
	var crown: Vector2 = EXIT - Vector2(0, 45)
	draw_rect(Rect2(EXIT - Vector2(23, 45), Vector2(46, 45)), Color("#271e31"))
	draw_arc(crown, 23.0, PI, TAU, 30, Color("#8db8bc"), 3.0, true)
	for side: float in [-1.0, 1.0]:
		draw_line(crown + Vector2(side * 23.0, 0), EXIT + Vector2(side * 23.0, 0),
			Color("#8db8bc"), 3.0, true)
	draw_circle(crown + Vector2(0, 10), 6.0, Color("#add7d2"), true, -1.0, true)
