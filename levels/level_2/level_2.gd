extends Node2D

signal cleared

const ORI: PackedScene = preload("res://core/player/player.tscn")
const STAIR_GROTTO: Texture2D = preload("res://assets/environments/backdrops/stair_grotto.webp")
const ATLAS: Texture2D = preload("res://assets/environments/modular/terrain_expansion/terrain_atlas_47_256.png")
const SELECTOR: Script = preload("res://assets/environments/modular/terrain_expansion/terrain_selector.gd")
const PLATFORM_ART: Texture2D = preload("res://assets/environments/modular/terrain/pieces/platform_short.png")
const SPIKE_ART: Texture2D = preload("res://assets/environments/modular/details/spikes/stalagmites_12.png")
const CELL: float = 50.0
const ORIGIN: Vector2 = Vector2(40.0, 10.0)
const EXIT: Vector2 = Vector2(142.0, 210.0)
const PILLAR: Rect2i = Rect2i(16, 4, 1, 5)
const PILLAR_RIGHT: float = ORIGIN.x + (PILLAR.position.x + PILLAR.size.x) * CELL
const STONE: Array[Rect2i] = [
	Rect2i(0, 0, 24, 1), Rect2i(0, 1, 1, 13), Rect2i(23, 1, 1, 13),
	Rect2i(1, 4, 5, 3), Rect2i(6, 5, 5, 2), Rect2i(11, 6, 5, 1),
	PILLAR,
	Rect2i(1, 13, 6, 1), Rect2i(7, 12, 6, 2), Rect2i(13, 11, 10, 3),
]
const PLATFORMS: Array[Rect2] = [
	Rect2(975, 210, 88, 13), Rect2(975, 325, 88, 13), Rect2(987, 445, 88, 13),
]
const SPIKES: Rect2 = Rect2(700, 267, 130, 43)
const SPORE_MUSHROOM_PATH: String = "res://levels/obstacles/spore_mushroom.tscn"
## Spore mushrooms: [position, direction, delay, on_wall]. Floor ones stand at the foot
## of a step; the wall one hangs on the right wall.
const SHOOTERS: Array[Array] = [
	[Vector2(365, 260), 1, 0.0],
	[Vector2(612, 310), 1, 1.1],
	[Vector2(1190, 292), -1, 0.5, true],
	[Vector2(1165, 560), -1, 0.0],
	[Vector2(668, 610), -1, 1.2],
]
const LOWER_ROUTE_HINT: String = "Level 2 · Climb the lower stairs"
const WALL_JUMP_HINT: String = "Hold toward the pillar until you slide, then jump again"
const EXIT_HINT: String = "Clear the spikes and follow the upper stairs to the gate"

@export var spawn_position: Vector2 = Vector2(142.0, 634.0)
## Off only for route tests that walk Ori through without dodging.
@export var spawn_shooters: bool = true

var _player: Player
var _vitality: Label
var _hint: Label
var _finished: bool = false
var _active_flow: Node


func _ready() -> void:
	var flow: Node = get_node_or_null("/root/GameFlow")
	if flow != null and flow.get("current_step") != null:
		_active_flow = flow
	_add_background()
	_add_cave_dressing()
	CaveRoomEffects.add_ambient_light(self)
	_build_stone()
	for platform: Rect2 in PLATFORMS:
		_add_surface(platform)
	_build_hud()
	_player = ORI.instantiate() as Player
	_player.position = spawn_position
	_player.health_changed.connect(_on_health_changed)
	_player.died.connect(_on_player_died)
	add_child(_player)
	var health: Health = _player.get_node("Health")
	_on_health_changed(health.current, health.max_health)
	_add_trigger(Rect2(EXIT - Vector2(19, 46), Vector2(38, 44)), _on_exit_entered)
	_add_spikes()
	if spawn_shooters:
		_add_shooters()
	var vision: LimitedVision = LimitedVision.new()
	vision.name = &"LimitedVision"
	add_child(vision)


func _add_shooters() -> void:
	var scene: PackedScene = load(SPORE_MUSHROOM_PATH)
	for entry: Array in SHOOTERS:
		var shooter: SporeMushroom = scene.instantiate() as SporeMushroom
		shooter.position = entry[0]
		shooter.direction = entry[1]
		shooter.first_shot_delay = entry[2]
		shooter.on_wall = entry.size() > 3 and entry[3]
		add_child(shooter)


func _add_spikes() -> void:
	var cluster_width: float = SPIKES.size.x / 3.0
	for index: int in range(3):
		var tips: Sprite2D = Sprite2D.new()
		tips.texture = SPIKE_ART
		tips.centered = false
		tips.position = SPIKES.position + Vector2(cluster_width * index, 0)
		tips.scale = Vector2(cluster_width, SPIKES.size.y) / SPIKE_ART.get_size()
		tips.modulate = Color("#9d9eab")
		CaveRoomEffects.keep_lit(tips)
		add_child(tips)
	_add_trigger(Rect2(SPIKES.position + Vector2(3, 22), Vector2(SPIKES.size.x - 6, 20)),
		_on_spikes_entered)


func _process(_delta: float) -> void:
	if _finished:
		return
	if _player.is_on_floor() and _player.position.x < PILLAR_RIGHT and _player.position.y <= SPIKES.end.y + 1.0:
		_hint.text = EXIT_HINT
	elif _player.position.x >= PILLAR_RIGHT:
		_hint.text = WALL_JUMP_HINT
	elif _player.is_on_floor():
		_hint.text = LOWER_ROUTE_HINT


func _add_background() -> void:
	var backdrop: ColorRect = ColorRect.new()
	backdrop.name = &"Background"
	backdrop.size = get_viewport_rect().size
	backdrop.z_index = -10
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	CaveDressing.set_backdrop(backdrop, STAIR_GROTTO, Vector3(0.72, 0.76, 0.82))
	add_child(backdrop)


func _add_cave_dressing() -> void:
	var detail: CaveDressing = CaveDressing.new()
	detail.pillars = [
		Rect2(117, 474, 84, 186), Rect2(229, 389, 124, 271),
		Rect2(444, 416, 99, 194), Rect2(541, 401, 98, 209),
		Rect2(716, 370, 111, 190), Rect2(1051, 401, 95, 159),
	]
	detail.roots = [
		Rect2(107, 60, 104, 118), Rect2(304, 60, 120, 163),
		Rect2(478, 60, 118, 162), Rect2(681, 60, 105, 112),
		Rect2(828, 60, 96, 89), Rect2(1118, 60, 71, 110),
		Rect2(144, 360, 120, 141), Rect2(384, 360, 92, 108),
		Rect2(580, 360, 109, 132), Rect2(754, 360, 90, 87),
	]
	detail.rubble = [
		Rect2(99, 630, 61, 30), Rect2(280, 628, 60, 32), Rect2(417, 580, 63, 30),
		Rect2(478, 577, 79, 33), Rect2(733, 531, 67, 29), Rect2(884, 533, 68, 27),
		Rect2(1042, 529, 73, 31), Rect2(228, 182, 72, 28), Rect2(468, 238, 66, 22),
	]
	detail.moss = [
		Rect2(197, 641, 102, 21), Rect2(433, 594, 102, 18), Rect2(567, 596, 77, 17),
		Rect2(745, 547, 111, 15), Rect2(1059, 545, 76, 16),
		Rect2(220, 193, 79, 19), Rect2(433, 246, 77, 16), Rect2(644, 294, 52, 18),
	]
	add_child(detail)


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


func _add_surface(bounds: Rect2, one_way: bool = false) -> void:
	var body: StaticBody2D = StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = bounds.get_center()
	var collider: CollisionShape2D = CollisionShape2D.new()
	collider.one_way_collision = one_way
	var rectangle: RectangleShape2D = RectangleShape2D.new()
	rectangle.size = bounds.size
	collider.shape = rectangle
	body.add_child(collider)
	add_child(body)


func _add_trigger(bounds: Rect2, on_entered: Callable) -> void:
	var trigger: Area2D = Area2D.new()
	trigger.position = bounds.get_center()
	trigger.collision_layer = 32
	trigger.collision_mask = 2
	var collider: CollisionShape2D = CollisionShape2D.new()
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = bounds.size
	collider.shape = shape
	trigger.add_child(collider)
	add_child(trigger)
	trigger.body_entered.connect(on_entered)


func _on_spikes_entered(body: Node2D) -> void:
	if body == _player and not _finished:
		_player.take_damage(1)


func _on_exit_entered(body: Node2D) -> void:
	if body != _player or _finished:
		return
	if _active_flow != null:
		_finish("Eclipse stirs beyond the gate")
		_active_flow.call_deferred(&"advance")
	else:
		_finish("Stairs cleared")
		cleared.emit()


func _on_player_died() -> void:
	_finish("Ori fell · Press Space to retry")


func _finish(message: String) -> void:
	_finished = true
	_hint.text = message
	_player.set_controls_enabled(false)


func _unhandled_input(event: InputEvent) -> void:
	if not _finished or not _player.is_dead() or not event.is_action_pressed(&"jump"):
		return
	if _active_flow == null:
		get_tree().reload_current_scene()
	else:
		_active_flow.call_deferred(&"retry_current")


func _on_health_changed(current: int, maximum: int) -> void:
	_vitality.text = "VITALITY   %d / %d" % [current, maximum]


func _build_hud() -> void:
	var ui: CanvasLayer = CanvasLayer.new()
	ui.layer = 2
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
	for platform: Rect2 in PLATFORMS:
		draw_texture_rect(PLATFORM_ART, Rect2(platform.position, Vector2(platform.size.x, 26)), false)
