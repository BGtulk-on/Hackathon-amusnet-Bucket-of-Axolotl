@tool
class_name Room1
extends Node2D

signal goal_reached

const TerrainSelector = preload("res://assets/environments/modular/terrain_expansion/terrain_selector.gd")
const ATLAS_SOURCE_ID: int = 0
const WALL_CHECK_DISTANCE: float = 24.0
const WORLD_COLLISION_MASK: int = 1
const ROOM_BOUNDS: Rect2i = Rect2i(0, 0, 1344, 816)

# 28x17 layout matching the user's exact Room 1 map (48x48 px per cell at scale 0.1875, matching Player 40px height / 96px jump)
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

var _player: Node2D = null
var _goal_triggered: bool = false
var _wall_kick_timer: float = 0.0
var _wall_kick_dir: float = 0.0
var _last_wall_normal_x: float = 0.0
var _inertia_vel_x: float = 0.0
var _down_bounce_cooldown: float = 0.0


func _ready() -> void:
	if _tile_map != null and _tile_map.get_used_cells().is_empty():
		_build_terrain()

	if Engine.is_editor_hint():
		if _darkness != null:
			_darkness.visible = false
		return

	process_physics_priority = 10
	if _darkness != null:
		_darkness.visible = true

	_configure_camera()
	_spawn_or_place_player()
	_setup_prompt_hover()

	if _goal_zone != null:
		_goal_zone.body_entered.connect(_on_goal_zone_body_entered)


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

	_handle_wall_climb(delta)
	_handle_stopping_inertia(delta)
	_handle_down_slash_bounce(delta)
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


func _handle_down_slash_bounce(delta: float) -> void:
	if not (_player is CharacterBody2D):
		return
	if _down_bounce_cooldown > 0.0:
		_down_bounce_cooldown -= delta
		return
	if Input.is_action_just_pressed("attack_down"):
		var body: CharacterBody2D = _player as CharacterBody2D
		if not _has_ground_below_for_pogo(body):
			return
		_down_bounce_cooldown = 0.35
		body.velocity.y = -580.0
		_last_wall_normal_x = 0.0
		var sm: StateMachine = _player.get_node_or_null("StateMachine") as StateMachine
		if sm != null:
			sm.transition_to(&"AttackDown")


func _has_ground_below_for_pogo(body: CharacterBody2D) -> bool:
	if body.is_on_floor():
		return true
	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	var origin: Vector2 = body.global_position + Vector2(0.0, -4.0)
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
		origin,
		origin + Vector2(0.0, 44.0),
		WORLD_COLLISION_MASK
	)
	query.exclude = [body.get_rid()]
	return not space.intersect_ray(query).is_empty()


func _handle_stopping_inertia(delta: float) -> void:
	if not (_player is CharacterBody2D):
		return
	var body: CharacterBody2D = _player as CharacterBody2D
	var sprite: AnimatedSprite2D = _player.get_node_or_null("Visual/Sprite") as AnimatedSprite2D
	var input_x: float = Input.get_axis("move_left", "move_right")

	if not is_zero_approx(input_x):
		_inertia_vel_x = body.velocity.x
		if sprite != null:
			sprite.speed_scale = 1.0
		return

	if _wall_kick_timer > 0.0 or not body.is_on_floor() or body.is_on_wall():
		_inertia_vel_x = 0.0
		if sprite != null:
			sprite.speed_scale = 1.0
		return

	if absf(_inertia_vel_x) > 12.0:
		_inertia_vel_x = move_toward(_inertia_vel_x, 0.0, 1250.0 * delta)
		var collision: KinematicCollision2D = body.move_and_collide(Vector2(_inertia_vel_x * delta, 0.0))
		if collision != null:
			_inertia_vel_x = 0.0
		if _player.has_method("play_visual"):
			_player.call("play_visual", &"run")
		if sprite != null:
			sprite.speed_scale = clampf(absf(_inertia_vel_x) / 320.0, 0.35, 1.0)
	elif not is_zero_approx(_inertia_vel_x):
		_inertia_vel_x = 0.0
		if sprite != null:
			sprite.speed_scale = 1.0
		if _player.has_method("play_visual"):
			_player.call("play_visual", &"idle")


func _handle_wall_climb(delta: float) -> void:
	if not (_player is CharacterBody2D):
		return
	var body: CharacterBody2D = _player as CharacterBody2D

	if body.is_on_floor():
		_last_wall_normal_x = 0.0

	if _wall_kick_timer > 0.0:
		_wall_kick_timer -= delta
		body.velocity.x = _wall_kick_dir * 460.0

	if body.is_on_wall_only():
		var wall_normal_x: float = body.get_wall_normal().x
		if body.velocity.y > 85.0:
			body.velocity.y = 85.0
		if Input.is_action_just_pressed("jump") and not is_equal_approx(wall_normal_x, _last_wall_normal_x):
			_last_wall_normal_x = wall_normal_x
			body.velocity.y = -660.0
			_wall_kick_dir = wall_normal_x
			_wall_kick_timer = 0.15
			body.velocity.x = _wall_kick_dir * 460.0
			_trigger_wall_jump_visuals(_wall_kick_dir)


func _trigger_wall_jump_visuals(dir_x: float) -> void:
	var sm: StateMachine = _player.get_node_or_null("StateMachine") as StateMachine
	if sm != null:
		sm.transition_to(&"Jump")
	elif _player.has_method("play_visual"):
		_player.call("play_visual", &"jump")
	var visual: Node2D = _player.get_node_or_null("Visual") as Node2D
	if visual != null and not is_zero_approx(dir_x):
		visual.scale.x = absf(visual.scale.x) * signf(dir_x)


func _detect_nearby_wall_normal_x(body: CharacterBody2D) -> float:
	if body.is_on_wall_only():
		return body.get_wall_normal().x

	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	var origin: Vector2 = body.global_position + Vector2(0.0, -20.0)
	for dir_x: float in [-1.0, 1.0]:
		var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
			origin,
			origin + Vector2(dir_x * WALL_CHECK_DISTANCE, 0.0),
			WORLD_COLLISION_MASK
		)
		query.exclude = [body.get_rid()]
		var hit: Dictionary = space.intersect_ray(query)
		if not hit.is_empty():
			return -dir_x
	return 0.0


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
		_player.set("jump_cut_multiplier", 1.0)
		_player.set("jump_velocity", -660.0)
		_player.set("gravity", 1650.0)
		_player.set("speed", 320.0)
		_attach_player_light(_player)
		if _player.has_method("respawn_at"):
			_player.call("respawn_at", get_spawn_position())
		else:
			_player.global_position = get_spawn_position()
		_camera.zoom = Vector2(1.25, 1.25)
		_camera.global_position = _player.global_position


func _attach_player_light(target_player: Node2D) -> void:
	var grad: Gradient = Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.38, 0.72, 1.0])
	grad.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 0.9),
		Color(0.92, 0.95, 1.0, 0.52),
		Color(0.80, 0.86, 0.95, 0.14),
		Color(0.0, 0.0, 0.0, 0.0),
	])
	var light_tex: GradientTexture2D = GradientTexture2D.new()
	light_tex.gradient = grad
	light_tex.width = 256
	light_tex.height = 256
	light_tex.fill = GradientTexture2D.FILL_RADIAL
	light_tex.fill_from = Vector2(0.5, 0.5)
	light_tex.fill_to = Vector2(1.0, 0.5)

	var light: PointLight2D = PointLight2D.new()
	light.position = Vector2(0.0, -20.0)
	light.texture = light_tex
	light.texture_scale = 1.75
	light.energy = 1.15
	light.color = Color(0.94, 0.96, 1.0, 1.0)
	light.range_z_max = 0
	target_player.add_child(light)

	var aura_mat: CanvasItemMaterial = CanvasItemMaterial.new()
	aura_mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	var aura: Sprite2D = Sprite2D.new()
	aura.position = Vector2(0.0, -20.0)
	aura.texture = light_tex
	aura.scale = Vector2(0.32, 0.32)
	aura.modulate = Color(1.0, 1.0, 1.0, 0.12)
	aura.material = aura_mat
	aura.show_behind_parent = true
	aura.z_index = -2
	target_player.add_child(aura)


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
