extends Node2D

signal cleared

const ORI: PackedScene = preload("res://core/player/player.tscn")
const CAVE_PANORAMA: Texture2D = preload("res://levels/level_3/abyss_cavern.webp")
const ABYSS_ATMOSPHERE: Shader = preload("res://levels/level_3/abyss_atmosphere.gdshader")
const ATLAS: Texture2D = preload("res://assets/environments/modular/terrain_expansion/terrain_atlas_47_256.png")
const SELECTOR: Script = preload("res://assets/environments/modular/terrain_expansion/terrain_selector.gd")
const FLOOR_SPIKES: Texture2D = preload("res://assets/environments/modular/details/spikes/stalagmites_12.png")
const CELL: int = 32
const SIZE: Vector2 = Vector2(2848, 720)
const VOID_Y: float = 528.0
const EXIT: Vector2 = Vector2(76, 128)
const STONE: Array[Rect2i] = [
	Rect2i(0, 0, 89, 1), Rect2i(0, 1, 1, 17), Rect2i(88, 1, 1, 17),
	Rect2i(21, 1, 59, 4), Rect2i(21, 5, 9, 3), Rect2i(81, 13, 7, 5),
	Rect2i(1, 4, 3, 1), Rect2i(4, 3, 1, 12), Rect2i(9, 6, 1, 3), Rect2i(9, 11, 1, 4),
]
# The long shelf uses adjoining sections so a strike only breaks the section it hits.
const PLATFORMS: Array[Rect2i] = [
	Rect2i(11, 11, 1, 1), Rect2i(13, 12, 2, 1), Rect2i(17, 13, 2, 1),
	Rect2i(21, 12, 4, 1), Rect2i(25, 12, 4, 1), Rect2i(29, 12, 4, 1),
	Rect2i(41, 12, 4, 1), Rect2i(48, 11, 4, 1), Rect2i(56, 12, 3, 1),
	Rect2i(67, 12, 5, 1), Rect2i(75, 13, 3, 1),
]
const CEILING_TRAPS: Array[Vector2] = [
	Vector2(22, 8), Vector2(24, 8), Vector2(27, 8), Vector2(29, 8),
	Vector2(31.5, 5), Vector2(35.5, 5), Vector2(39, 5), Vector2(42, 5),
	Vector2(50, 5), Vector2(54, 5), Vector2(57.5, 5), Vector2(64, 5),
	Vector2(67.5, 5), Vector2(73.5, 5), Vector2(76.5, 5),
]
const FLOOR_TRAPS: Array[Vector2] = [Vector2(25.5, 12), Vector2(43.5, 12), Vector2(69.5, 12)]

@export var spawn_position: Vector2 = Vector2(2736, 416)

var _player: Player
var _camera: Camera2D
var _hint: Label
var _vitality: Label
var _terrain: TileMapLayer
var _source: int
var _tiles: Dictionary[Vector2i, bool] = {}
var _breakable: Dictionary[StaticBody2D, Rect2i] = {}
var _floor_traps: Dictionary[StaticBody2D, Area2D] = {}
var _flow: Node
var _finished: bool = false


func _ready() -> void:
	var game_flow: Node = get_node_or_null("/root/GameFlow")
	if game_flow != null and game_flow.get("current_step") != null:
		_flow = game_flow
	_add_backdrop()
	_build_terrain()
	_build_hud()
	_player = ORI.instantiate() as Player
	_player.position = spawn_position
	_player.dash_time = 0.22
	_player.health_changed.connect(_on_health_changed)
	_player.died.connect(_on_player_died)
	add_child(_player)
	var health: Health = _player.get_node("Health") as Health
	_on_health_changed(health.current, health.max_health)
	_add_camera()
	_build_hazards()
	_add_trigger(Rect2(EXIT - Vector2(20, 53), Vector2(40, 52)), _on_exit_entered)


func _physics_process(_delta: float) -> void:
	_camera.position.x = _player.position.x
	if not _finished and _player.position.y >= VOID_Y:
		_player.force_death()


func _add_backdrop() -> void:
	var material_override: ShaderMaterial = ShaderMaterial.new()
	material_override.shader = ABYSS_ATMOSPHERE
	material_override.set_shader_parameter(&"void_height", VOID_Y / SIZE.y)
	var backdrop: TextureRect = TextureRect.new()
	backdrop.name = &"CavernBackdrop"
	backdrop.texture = CAVE_PANORAMA
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.size = SIZE
	backdrop.z_index = -20
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.material = material_override
	add_child(backdrop)


func _add_camera() -> void:
	_camera = Camera2D.new()
	_camera.position = Vector2(_player.position.x, SIZE.y * 0.5)
	_camera.limit_right = int(SIZE.x)
	_camera.limit_left = 0
	_camera.position_smoothing_enabled = true
	_camera.position_smoothing_speed = 7.0
	add_child(_camera)
	_camera.make_current()
	_camera.reset_smoothing()


func _build_terrain() -> void:
	for area: Rect2i in STONE:
		_add_stone(area)
	for area: Rect2i in PLATFORMS:
		var body: StaticBody2D = _add_stone(area)
		_breakable[body] = area
	var atlas: TileSetAtlasSource = TileSetAtlasSource.new()
	atlas.texture = ATLAS
	atlas.texture_region_size = Vector2i(256, 256)
	for coords: Vector2i in SELECTOR.COORDS.values():
		atlas.create_tile(coords)
	var tileset: TileSet = TileSet.new()
	tileset.tile_size = Vector2i(256, 256)
	_source = tileset.add_source(atlas)
	_terrain = TileMapLayer.new()
	_terrain.tile_set = tileset
	_terrain.scale = Vector2.ONE * float(CELL) / 256.0
	_terrain.z_index = -5
	add_child(_terrain)
	SELECTOR.paint(_terrain, _tiles, _source)


func _add_stone(area: Rect2i) -> StaticBody2D:
	var body: StaticBody2D = StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = Rect2(area).get_center() * CELL
	body.add_child(_rectangle_collider(Vector2(area.size) * CELL))
	add_child(body)
	for x: int in range(area.position.x, area.end.x):
		for y: int in range(area.position.y, area.end.y):
			_tiles[Vector2i(x, y)] = true
	return body


func _build_hazards() -> void:
	for point: Vector2 in CEILING_TRAPS:
		var spike: FallingSpike = FallingSpike.new()
		spike.position = point * CELL + Vector2(0, 22)
		spike.player = _player
		spike.void_y = VOID_Y
		spike.impacted.connect(_on_spike_impact)
		add_child(spike)
	for point: Vector2 in FLOOR_TRAPS:
		var floor_position: Vector2 = point * CELL
		var trap: Area2D = _add_trigger(
			Rect2(floor_position - Vector2(12, 14), Vector2(24, 14)), _on_floor_spikes_entered)
		var art: Sprite2D = Sprite2D.new()
		art.texture = FLOOR_SPIKES
		art.position.y = -7
		art.scale = Vector2(29, 25) / FLOOR_SPIKES.get_size()
		trap.add_child(art)
		for platform: StaticBody2D in _breakable:
			var cells: Rect2i = _breakable[platform]
			if cells.has_point(Vector2i(point)):
				_floor_traps[platform] = trap
				break


func _rectangle_collider(size: Vector2) -> CollisionShape2D:
	var rectangle: RectangleShape2D = RectangleShape2D.new()
	rectangle.size = size
	var collider: CollisionShape2D = CollisionShape2D.new()
	collider.shape = rectangle
	return collider


func _add_trigger(bounds: Rect2, callback: Callable) -> Area2D:
	var area: Area2D = Area2D.new()
	area.position = bounds.get_center()
	area.collision_layer = 32
	area.collision_mask = 2
	area.add_child(_rectangle_collider(bounds.size))
	area.body_entered.connect(callback)
	add_child(area)
	return area


func _on_spike_impact(surface: StaticBody2D, point: Vector2) -> void:
	if not _breakable.has(surface):
		return
	var cells: Rect2i = _breakable[surface]
	_breakable.erase(surface)
	surface.set_deferred(&"collision_layer", 0)
	surface.queue_free()
	if _floor_traps.has(surface):
		_floor_traps[surface].queue_free()
		_floor_traps.erase(surface)
	for x: int in range(cells.position.x, cells.end.x):
		for y: int in range(cells.position.y, cells.end.y):
			var tile: Vector2i = Vector2i(x, y)
			_terrain.erase_cell(tile)
			_tiles.erase(tile)
	SELECTOR.paint(_terrain, _tiles, _source)
	_scatter_stone(point)


func _scatter_stone(point: Vector2) -> void:
	var debris: CPUParticles2D = CPUParticles2D.new()
	debris.position = point
	debris.emitting = false
	debris.amount = 18
	debris.one_shot = true
	debris.lifetime = 0.55
	debris.explosiveness = 1.0
	debris.direction = Vector2.UP
	debris.spread = 82.0
	debris.gravity = Vector2(0.0, 430.0)
	debris.initial_velocity_min = 45.0
	debris.initial_velocity_max = 210.0
	debris.scale_amount_min = 2.0
	debris.scale_amount_max = 5.0
	debris.color = Color("#756978")
	debris.finished.connect(debris.queue_free)
	add_child(debris)
	debris.emitting = true


func _on_floor_spikes_entered(body: Node2D) -> void:
	if body == _player and not _finished:
		_player.take_damage(1)


func _on_exit_entered(body: Node2D) -> void:
	if body != _player or _finished:
		return
	_finished = true
	_player.set_controls_enabled(false)
	_hint.text = "Level complete" if _flow != null else "Level complete · Press Jump to replay"
	if _flow != null:
		_flow.call_deferred(&"advance")
	else:
		cleared.emit()


func _on_player_died() -> void:
	_finished = true
	_hint.text = "Ori fell · Press Jump to retry"


func _unhandled_input(event: InputEvent) -> void:
	if not _finished or not event.is_action_pressed(&"jump") or event.is_echo():
		return
	if _flow == null:
		get_tree().reload_current_scene()
	elif _player.is_dead():
		_flow.call_deferred(&"retry_current")


func _on_health_changed(current: int, maximum: int) -> void:
	_vitality.text = "VITALITY   %d / %d" % [current, maximum]


func _build_hud() -> void:
	var ui: CanvasLayer = CanvasLayer.new()
	add_child(ui)
	_vitality = Label.new()
	_vitality.position = Vector2(70, 35)
	ui.add_child(_vitality)
	_hint = Label.new()
	_hint.position = Vector2(300, 35)
	_hint.size.x = 680
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.text = "Level 3 · Head left and keep moving under the spikes"
	ui.add_child(_hint)


func _draw() -> void:
	var crown: Vector2 = EXIT - Vector2(0, 34)
	var glow: Color = Color("#91c2c3")
	draw_rect(Rect2(crown - Vector2(18, 0), Vector2(36, 34)), Color("#22232e"))
	draw_arc(crown, 18.0, PI, TAU, 24, glow, 2.5, true)
	for side: float in [-1.0, 1.0]:
		var offset: Vector2 = Vector2(side * 18.0, 0)
		draw_line(crown + offset, EXIT + offset, glow, 2.5, true)
	draw_circle(crown + Vector2(0, 9), 4.5, glow, true, -1.0, true)
