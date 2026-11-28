@tool
class_name Room1
extends Node2D

signal goal_reached

const TerrainSelector = preload("res://assets/environments/modular/terrain_expansion/terrain_selector.gd")
const CAVE_GALLERY: Texture2D = preload("res://assets/environments/backdrops/cave_gallery.webp")
const ATLAS_SOURCE_ID: int = 0
const ROOM_BOUNDS: Rect2i = Rect2i(0, 0, 1344, 816)

# 28x17 layout matching the user's exact Room 1 map (48x48 px per cell at scale 0.1875)
const MAP_LAYOUT: Array[String] = [
	"#########...................", # 0  top-left alcove ceiling
	"#.......####################", # 1  top-left alcove + main ceiling
	"#..........###........####.#", # 2  goal alcove + ceiling vaults
	"#..###.....................#", # 3  platform 1 (top-left)
	"#..........................#", # 4
	"#......###.................#", # 5  platform 2
	"#..........###....###.#....#", # 6  platform 3 | platform 5 | vertical wall top
	"#..............###....#....#", # 7  platform 4 | vertical wall
	"#.....................#....#", # 8  vertical wall
	"#.....#################....#", # 9  upper horizontal floor + T-junction
	"#.....#...............#....#", # 10 left downward hook | vertical wall
	"#.....................#....#", # 11 vertical wall
	"#.....................#....#", # 12 vertical wall
	"#.....................#....#", # 13 vertical wall bottom
	"#..........................#", # 14 lower hall
	"#..........................#", # 15 spawn (x=2) -> lower hall
	"############################", # 16 bottom floor
]

@export var player_scene: PackedScene
@export var camera_follow_smoothing: float = 8.0
@export var rebuild_from_layout: bool = false:
	set(value):
		rebuild_from_layout = false
		if is_inside_tree():
			_build_terrain()

@onready var _tile_map: TileMapLayer = %TerrainLayer
@onready var _spawn_point: Marker2D = %SpawnPoint
@onready var _goal_zone: Area2D = %GoalZone
@onready var _camera: Camera2D = %PreviewCamera
@onready var _darkness: CanvasModulate = %DarknessModulate
@onready var _world_prompts: Node2D = %WorldPrompts
@onready var _background: ColorRect = $Background

var _player: Node2D = null
var _goal_triggered: bool = false


func _ready() -> void:
	CaveDressing.set_backdrop(_background, CAVE_GALLERY, Vector3(0.80, 0.82, 0.88))
	_add_cave_dressing()

	if _tile_map != null and _tile_map.get_used_cells().is_empty():
		_build_terrain()

	if Engine.is_editor_hint():
		if _darkness != null:
			_darkness.visible = false
		return

	if _darkness != null:
		_darkness.color = Color("#4d5063")
		_darkness.visible = true

	_configure_camera()
	_spawn_or_place_player()
	_setup_prompt_hover()

	if _goal_zone != null:
		_goal_zone.body_entered.connect(_on_goal_zone_body_entered)


func _add_cave_dressing() -> void:
	var detail: CaveDressing = CaveDressing.new()
	detail.pillars = [
		Rect2(97, 541, 86, 227), Rect2(332, 498, 112, 270),
		Rect2(571, 523, 104, 245), Rect2(830, 473, 122, 295),
		Rect2(1189, 475, 104, 293), Rect2(407, 243, 73, 189),
		Rect2(960, 216, 82, 216),
	]
	detail.roots = [
		Rect2(38, 48, 99, 117), Rect2(260, 48, 111, 144),
		Rect2(517, 96, 118, 112), Rect2(791, 96, 106, 153),
		Rect2(1183, 144, 91, 144), Rect2(305, 528, 103, 132),
		Rect2(503, 480, 136, 126), Rect2(687, 480, 115, 137),
		Rect2(979, 480, 90, 118),
	]
	detail.rubble = [
		Rect2(54, 734, 70, 34), Rect2(199, 742, 46, 26), Rect2(363, 735, 74, 33),
		Rect2(570, 733, 83, 35), Rect2(875, 732, 105, 36), Rect2(1235, 735, 59, 33),
		Rect2(876, 401, 58, 31), Rect2(678, 410, 48, 22),
	]
	detail.moss = [
		Rect2(155, 756, 74, 17), Rect2(290, 753, 80, 20), Rect2(487, 756, 111, 14),
		Rect2(720, 755, 102, 18), Rect2(1057, 751, 106, 18),
		Rect2(446, 420, 87, 16), Rect2(931, 419, 86, 15), Rect2(782, 323, 63, 17),
	]
	detail.mushrooms = [
		Vector3(83, 768, 17), Vector3(188, 768, 21), Vector3(319, 768, 24),
		Vector3(512, 768, 22), Vector3(688, 768, 16), Vector3(805, 768, 20),
		Vector3(953, 768, 26), Vector3(1176, 768, 21), Vector3(1271, 768, 16),
		Vector3(318, 432, 15), Vector3(501, 432, 19), Vector3(761, 432, 13),
		Vector3(969, 432, 17), Vector3(365, 240, 12), Vector3(832, 336, 13),
	]
	add_child(detail)


func _setup_prompt_hover() -> void:
	if _world_prompts == null:
		return
	for group_node: Node in _world_prompts.get_children():
		if not (group_node is Control):
			continue
		var group: Control = group_node as Control
		var glow: TextureRect = group.find_child("HoverGlow", true, false) as TextureRect
		if glow != null:
			glow.modulate.a = 0.0
		group.mouse_filter = Control.MOUSE_FILTER_PASS
		group.mouse_entered.connect(_on_prompt_group_hover.bind(group, glow, true))
		group.mouse_exited.connect(_on_prompt_group_hover.bind(group, glow, false))


func _on_prompt_group_hover(group: Control, glow: TextureRect, hovered: bool) -> void:
	var target_glow: float = 1.0 if hovered else 0.0
	var target_rgb: float = 1.35 if hovered else 1.0
	var tween: Tween = create_tween().set_parallel(true)
	if glow != null:
		tween.tween_property(glow, "modulate:a", target_glow, 0.18).set_trans(Tween.TRANS_SINE)
	tween.tween_property(group, "modulate:r", target_rgb, 0.18).set_trans(Tween.TRANS_SINE)
	tween.tween_property(group, "modulate:g", target_rgb, 0.18).set_trans(Tween.TRANS_SINE)
	tween.tween_property(group, "modulate:b", target_rgb, 0.18).set_trans(Tween.TRANS_SINE)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or _player == null or _camera == null:
		return

	_update_world_prompts_proximity()

	var target: Vector2 = _player.global_position
	_camera.global_position = _camera.global_position.lerp(target, minf(camera_follow_smoothing * delta, 1.0))


func _update_world_prompts_proximity() -> void:
	if _world_prompts == null or _player == null:
		return
	for group_node: Node in _world_prompts.get_children():
		if not (group_node is Control):
			continue
		var group: Control = group_node as Control
		var center: Vector2 = group.global_position + group.size * 0.5
		var dist: float = _player.global_position.distance_to(center)
		var t: float = clampf(inverse_lerp(280.0, 120.0, dist), 0.0, 1.0)
		group.modulate.a = t * 0.72


func _configure_camera() -> void:
	if _camera == null:
		return
	_camera.make_current()
	_camera.limit_left = ROOM_BOUNDS.position.x
	_camera.limit_top = ROOM_BOUNDS.position.y
	_camera.limit_right = ROOM_BOUNDS.end.x
	_camera.limit_bottom = ROOM_BOUNDS.end.y
	if _player != null:
		_camera.zoom = Vector2(1.25, 1.25)
		_camera.global_position = get_spawn_position()


func _spawn_or_place_player() -> void:
	var existing: Node = get_tree().get_first_node_in_group("player")
	if existing is Node2D:
		_player = existing as Node2D
	elif player_scene != null:
		var inst: Node = player_scene.instantiate()
		if inst is Node2D:
			_player = inst as Node2D
			add_child(_player)

	if _player != null:
		if _player.has_method("respawn_at"):
			_player.call("respawn_at", get_spawn_position())
		else:
			_player.global_position = get_spawn_position()
		_camera.zoom = Vector2(1.25, 1.25)
		_camera.global_position = _player.global_position


func _on_goal_zone_body_entered(body: Node2D) -> void:
	if _goal_triggered:
		return
	if not body.is_in_group("player"):
		return

	_goal_triggered = true
	goal_reached.emit()

	var game_flow: Node = get_node_or_null("/root/GameFlow")
	if game_flow != null and game_flow.has_method("advance"):
		if _player != null and _player.has_method("set_controls_enabled"):
			_player.call("set_controls_enabled", false)
		game_flow.call("advance")
	else:
		print("[Room1] Goal reached (standalone mode — GameFlow autoload not found).")


func _build_terrain() -> void:
	if _tile_map == null:
		return

	_tile_map.clear()
	var solid_cells: Dictionary = {}
	var height: int = MAP_LAYOUT.size()
	var width: int = MAP_LAYOUT[0].length()

	for y: int in range(height):
		for x: int in range(width):
			if MAP_LAYOUT[y][x] == "#":
				solid_cells[Vector2i(x, y)] = true

	TerrainSelector.paint(_tile_map, solid_cells, ATLAS_SOURCE_ID)


func get_spawn_position() -> Vector2:
	return _spawn_point.global_position if _spawn_point != null else Vector2(120.0, 768.0)
