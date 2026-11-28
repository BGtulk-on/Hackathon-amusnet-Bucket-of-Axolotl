@tool
class_name Room1
extends Node2D

signal goal_reached

const TerrainSelector = preload("res://assets/environments/modular/terrain_expansion/terrain_selector.gd")
const BUTTERFLY_FRAMES: SpriteFrames = preload("res://presentation/menu/butterfly_frames.tres")
const WHITE_FLASHBACK_SHADER: Shader = preload("res://presentation/menu/white_flashback.gdshader")
const GUBA_GLOW_TEX: Texture2D = preload("res://assets/environments/gubi_glow/guba_glow.png")
const RUINED_ARCH: Texture2D = preload("res://assets/environments/modular/details/architecture/ruined_arch.png")
const LEVEL_2_SCENE_PATH: String = "res://levels/level_2/level_2.tscn"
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
@export var butterfly_flight_seconds: float = 12.0
@export var rebuild_from_layout: bool = false:
	set(value):
		rebuild_from_layout = false
		if is_inside_tree():
			_build_terrain()

@onready var _tile_map: TileMapLayer = %TerrainLayer
@onready var _spawn_point: Marker2D = %SpawnPoint
@onready var _goal_point: Marker2D = %GoalPoint
@onready var _goal_zone: Area2D = %GoalZone
@onready var _camera: Camera2D = %PreviewCamera
@onready var _darkness: CanvasModulate = %DarknessModulate
@onready var _world_prompts: Node2D = %WorldPrompts
@onready var _background: ColorRect = $Background

var _player: Node2D = null
var _goal_triggered: bool = false
var _butterfly_curve: Curve2D = null
var _butterfly_node: Node2D = null
var _butterfly_sprite: AnimatedSprite2D = null
var _butterfly_waiting: bool = false
var _butterfly_hover_time: float = 0.0
var _butterfly_wait_pos: Vector2 = Vector2(79.0, 87.0)
var _guide_mushrooms: Array[Dictionary] = []
var _mushroom_pulse_time: float = 0.0


func _ready() -> void:
	_setup_shaded_backdrop()
	_add_cave_dressing()

	if _tile_map != null and _tile_map.get_used_cells().is_empty():
		_build_terrain()

	if Engine.is_editor_hint():
		if _darkness != null:
			_darkness.visible = false
		return

	if _darkness != null:
		_darkness.color = Color(0, 0, 0, 1)
		_darkness.visible = true

	_configure_camera()
	_spawn_or_place_player()
	HeartHud.attach(self, _player, -1, true)
	# The level starts when the butterfly reaches the end: no moving until then.
	_set_player_controls(false)
	_setup_prompt_hover()
	_setup_guide_mushrooms()
	_start_butterfly_guide()

	if _goal_zone != null:
		_goal_zone.body_entered.connect(_on_goal_zone_body_entered)
	CaveRoomEffects.add_stage_overlay(self)


func _setup_shaded_backdrop() -> void:
	if _background == null:
		return
	_background.material = null
	_background.color = Color(0, 0, 0, 1)
	var tex_rect: TextureRect = _background.get_node_or_null(^"BackdropTexture") as TextureRect
	if tex_rect == null:
		tex_rect = TextureRect.new()
		tex_rect.name = &"BackdropTexture"
		tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tex_rect.material = null
		var tint: Vector3 = CaveDressing.CAVERN_TINT
		tex_rect.modulate = Color(tint.x, tint.y, tint.z)
		tex_rect.texture = CaveDressing.CAVERN_PANORAMA
		_background.add_child(tex_rect)
		tex_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _add_cave_dressing() -> void:
	# A ruined arch marks the far end of the lower hall, behind the route.
	var arch: Sprite2D = Sprite2D.new()
	arch.name = &"OvergrownArch"
	arch.texture = RUINED_ARCH
	arch.centered = false
	arch.position = Vector2(1108, 638)
	arch.scale = Vector2(144, 130) / RUINED_ARCH.get_size()
	arch.z_index = -7
	arch.modulate = Color("#a4a2b0")
	add_child(arch)

	var detail: CaveDressing = CaveDressing.new()
	detail.pillars = [
		Rect2(97, 541, 86, 227), Rect2(332, 498, 112, 270),
		Rect2(571, 523, 104, 245), Rect2(830, 473, 122, 295),
		Rect2(1189, 475, 104, 293), Rect2(407, 243, 73, 189),
		Rect2(960, 216, 82, 216),
	]
	detail.roots = [
		Rect2(38, 48, 99, 117), Rect2(260, 48, 111, 144),
		Rect2(451, 92, 65, 77), Rect2(542, 139, 106, 100),
		Rect2(695, 92, 69, 87), Rect2(791, 92, 106, 153),
		Rect2(943, 92, 85, 100), Rect2(1070, 139, 82, 108),
		Rect2(1183, 139, 91, 144),
		Rect2(303, 522, 63, 132), Rect2(383, 475, 75, 79),
		Rect2(503, 475, 136, 126), Rect2(687, 475, 115, 137),
		Rect2(843, 474, 54, 98), Rect2(979, 475, 78, 114),
		Rect2(1153, 642, 63, 75),
	]
	detail.rubble = [
		Rect2(53, 734, 70, 34), Rect2(199, 742, 46, 26),
		Rect2(338, 733, 92, 35), Rect2(453, 749, 42, 19),
		Rect2(570, 725, 103, 43), Rect2(751, 743, 61, 25),
		Rect2(875, 724, 105, 44), Rect2(1004, 743, 54, 25),
		Rect2(1092, 744, 52, 24), Rect2(1225, 735, 69, 33),
		Rect2(169, 127, 42, 17), Rect2(390, 216, 63, 24),
		Rect2(562, 268, 54, 20), Rect2(920, 269, 54, 19),
		Rect2(751, 315, 56, 21), Rect2(357, 408, 56, 24),
		Rect2(678, 410, 48, 22), Rect2(876, 401, 58, 31),
	]
	detail.moss = [
		Rect2(154, 755, 74, 18), Rect2(270, 753, 83, 20),
		Rect2(376, 740, 45, 13), Rect2(487, 753, 111, 18),
		Rect2(606, 735, 58, 15), Rect2(714, 751, 102, 21),
		Rect2(846, 754, 62, 17), Rect2(943, 741, 43, 14),
		Rect2(1057, 751, 106, 21), Rect2(1195, 751, 83, 21),
		Rect2(1138, 633, 67, 18),
		Rect2(221, 132, 60, 15), Rect2(343, 226, 81, 18),
		Rect2(531, 275, 62, 17), Rect2(889, 273, 89, 20),
		Rect2(782, 322, 63, 18), Rect2(446, 418, 87, 17),
		Rect2(552, 419, 71, 16), Rect2(781, 419, 63, 17),
		Rect2(931, 417, 86, 18),
	]
	detail.stone_tint = Color("#a1aec0", 0.82)
	detail.plant_tint = Color("#b8cc91", 0.89)
	add_child(detail)
	detail.material = null
	_add_dressing_lights()


func _add_dressing_lights() -> void:
	var falloff: Gradient = Gradient.new()
	falloff.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	falloff.colors = PackedColorArray([Color.WHITE, Color(1.0, 1.0, 1.0, 0.43), Color.TRANSPARENT])
	var glow: GradientTexture2D = GradientTexture2D.new()
	glow.gradient = falloff
	glow.width = 224
	glow.height = 224
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(1.0, 0.5)

	var lighting: Node2D = Node2D.new()
	lighting.name = &"DressingLights"
	add_child(lighting)
	var placements: Array[Vector2] = [
		Vector2(591, 501), Vector2(857, 115), Vector2(1012, 510), Vector2(1174, 666),
	]
	for placement: Vector2 in placements:
		var light: PointLight2D = PointLight2D.new()
		light.position = placement
		light.texture = glow
		light.color = Color("#b7c3a0")
		light.energy = 0.60
		light.range_z_min = -7
		light.range_z_max = 0
		lighting.add_child(light)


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

	_mushroom_pulse_time += delta
	for entry: Dictionary in _guide_mushrooms:
		if bool(entry["pulsing"]):
			var light: PointLight2D = entry["light"] as PointLight2D
			if light != null:
				light.energy = 1.12 + sin(_mushroom_pulse_time * 1.9 + float(entry["phase"])) * 0.08

	if _butterfly_waiting and _butterfly_node != null:
		_butterfly_hover_time += delta
		_butterfly_node.global_position = _butterfly_wait_pos + Vector2(0.0, sin(_butterfly_hover_time * 2.6) * 5.0)

	# While the butterfly shows the way the camera follows it, then eases back to the hero.
	var target: Vector2 = _player.global_position
	if not _butterfly_waiting and _butterfly_node != null and not _goal_triggered:
		target = _butterfly_node.global_position
	_camera.global_position = _camera.global_position.lerp(target, minf(camera_follow_smoothing * delta, 1.0))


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
	if _player != null and _player.has_method("set_controls_enabled"):
		_player.call("set_controls_enabled", false)
	_play_flashback_and_advance()


func _setup_guide_mushrooms() -> void:
	_guide_mushrooms.clear()
	var placements: Array[Dictionary] = [
		{"pos": Vector2(300.0, 768.0), "t": 0.08, "rot": 0.0, "scale_mul": 0.92, "flip": false, "phase": 0.0},
		{"pos": Vector2(720.0, 768.0), "t": 0.22, "rot": 0.0, "scale_mul": 1.05, "flip": true, "phase": 0.9},
		{"pos": Vector2(1180.0, 768.0), "t": 0.38, "rot": 0.0, "scale_mul": 0.88, "flip": false, "phase": 1.7},
		{"pos": Vector2(1103.0, 520.0), "t": 0.50, "rot": 0.45, "scale_mul": 0.84, "flip": false, "phase": 2.4},
		{"pos": Vector2(1080.0, 288.0), "t": 0.62, "rot": 0.0, "scale_mul": 0.96, "flip": true, "phase": 3.1},
		{"pos": Vector2(890.0, 288.0), "t": 0.72, "rot": 0.0, "scale_mul": 1.12, "flip": false, "phase": 3.9},
		{"pos": Vector2(630.0, 288.0), "t": 0.82, "rot": 0.0, "scale_mul": 0.90, "flip": true, "phase": 4.6},
		{"pos": Vector2(370.0, 240.0), "t": 0.91, "rot": 0.0, "scale_mul": 0.82, "flip": false, "phase": 5.3},
	]
	var glow_grad: Gradient = Gradient.new()
	glow_grad.offsets = PackedFloat32Array([0.0, 0.40, 0.75, 1.0])
	glow_grad.colors = PackedColorArray([
		Color(1.0, 0.86, 1.0, 1.0),
		Color(0.82, 0.54, 1.0, 0.62),
		Color(0.52, 0.26, 0.88, 0.20),
		Color(0.0, 0.0, 0.0, 0.0),
	])
	var glow_tex: GradientTexture2D = GradientTexture2D.new()
	glow_tex.gradient = glow_grad
	glow_tex.width = 192
	glow_tex.height = 192
	glow_tex.fill = GradientTexture2D.FILL_RADIAL
	glow_tex.fill_from = Vector2(0.5, 0.5)
	glow_tex.fill_to = Vector2(1.0, 0.5)

	var base_scale: float = 34.0 / maxf(float(GUBA_GLOW_TEX.get_height()), 1.0)
	var tex_offset: Vector2 = Vector2(0.0, -GUBA_GLOW_TEX.get_height() * 0.36)
	for entry: Dictionary in placements:
		var holder: Node2D = Node2D.new()
		holder.position = entry["pos"] as Vector2
		holder.rotation = float(entry["rot"])
		holder.z_index = -1
		if not is_zero_approx(holder.rotation):
			WallMushroomRock.attach(holder, signf(holder.rotation))

		var scale_mul: float = float(entry["scale_mul"])
		var main_scale: float = base_scale * scale_mul
		var flip_h: bool = bool(entry["flip"])

		var sprite_mat: CanvasItemMaterial = CanvasItemMaterial.new()
		sprite_mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED

		var main_sprite: Sprite2D = Sprite2D.new()
		main_sprite.texture = GUBA_GLOW_TEX
		main_sprite.offset = tex_offset
		main_sprite.scale = Vector2(main_scale, main_scale)
		main_sprite.flip_h = flip_h
		main_sprite.material = sprite_mat
		main_sprite.modulate = Color(1.0, 1.0, 1.0, 0.0)
		holder.add_child(main_sprite)

		var light: PointLight2D = PointLight2D.new()
		light.position = Vector2(0.0, -12.0)
		light.texture = glow_tex
		light.texture_scale = 1.3
		light.energy = 0.0
		light.color = Color(0.88, 0.68, 1.0, 1.0)
		light.range_z_max = 0
		holder.add_child(light)
		var spores: CPUParticles2D = ButterflyTrail.make_spores()
		holder.add_child(spores)

		add_child(holder)
		var sprites: Array[Sprite2D] = [main_sprite]
		var target_scales: Array[float] = [main_scale]
		_guide_mushrooms.append({
			"node": holder,
			"sprites": sprites,
			"target_scales": target_scales,
			"light": light,
			"spores": spores,
			"trigger_t": float(entry["t"]),
			"phase": float(entry["phase"]),
			"lit": false,
			"pulsing": false,
		})


func _light_up_mushroom(entry: Dictionary) -> void:
	var sprites: Array[Sprite2D] = entry["sprites"] as Array[Sprite2D]
	var target_scales: Array[float] = entry["target_scales"] as Array[float]
	var light: PointLight2D = entry["light"] as PointLight2D
	(entry["spores"] as CPUParticles2D).emitting = true
	var tween: Tween = create_tween().set_parallel(true)
	for i: int in range(sprites.size()):
		var sprite: Sprite2D = sprites[i]
		var ts: float = target_scales[i]
		if sprite != null:
			sprite.scale = Vector2(ts * 0.55, ts * 0.55)
			tween.tween_property(sprite, "modulate:a", 0.92, 0.6).set_trans(Tween.TRANS_SINE)
			tween.tween_property(sprite, "scale", Vector2(ts, ts), 0.6) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if light != null:
		tween.tween_property(light, "energy", 1.15, 0.6).set_trans(Tween.TRANS_SINE)
	tween.chain().tween_callback(func() -> void:
		entry["pulsing"] = true
	)


func _start_butterfly_guide() -> void:
	_butterfly_waiting = false
	_butterfly_hover_time = 0.0
	if _goal_point != null:
		_butterfly_wait_pos = _goal_point.global_position

	_butterfly_curve = Curve2D.new()
	var route_points: Array[Vector2] = [
		Vector2(200.0, 670.0),
		Vector2(330.0, 650.0),
		Vector2(520.0, 685.0),
		Vector2(660.0, 605.0),
		Vector2(830.0, 665.0),
		Vector2(980.0, 685.0),
		Vector2(1140.0, 725.0),
		Vector2(1200.0, 640.0),
		Vector2(1185.0, 480.0),
		Vector2(1160.0, 320.0),
		Vector2(1080.0, 245.0),
		Vector2(920.0, 235.0),
		Vector2(780.0, 275.0),
		Vector2(630.0, 230.0),
		Vector2(420.0, 195.0),
		Vector2(230.0, 120.0),
		_butterfly_wait_pos,
	]
	for idx: int in range(route_points.size()):
		var pt: Vector2 = route_points[idx]
		var tangent: Vector2 = Vector2.ZERO
		if idx > 0 and idx < route_points.size() - 1:
			tangent = (route_points[idx + 1] - route_points[idx - 1]) * 0.25
		_butterfly_curve.add_point(pt, -tangent, tangent)

	_butterfly_node = Node2D.new()
	_butterfly_node.z_index = 5
	_butterfly_node.modulate = Color(1.0, 1.0, 1.0, 0.0)

	var aura_grad: Gradient = Gradient.new()
	aura_grad.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	aura_grad.colors = PackedColorArray([
		Color(0.9, 0.96, 1.0, 0.85),
		Color(0.75, 0.88, 1.0, 0.3),
		Color(0.0, 0.0, 0.0, 0.0),
	])
	var aura_tex: GradientTexture2D = GradientTexture2D.new()
	aura_tex.gradient = aura_grad
	aura_tex.width = 160
	aura_tex.height = 160
	aura_tex.fill = GradientTexture2D.FILL_RADIAL
	aura_tex.fill_from = Vector2(0.5, 0.5)
	aura_tex.fill_to = Vector2(1.0, 0.5)

	var unshaded: CanvasItemMaterial = CanvasItemMaterial.new()
	unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED

	var aura: Sprite2D = Sprite2D.new()
	aura.texture = aura_tex
	aura.scale = Vector2(0.85, 0.85)
	aura.modulate = Color(0.85, 0.94, 1.0, 0.35)
	aura.material = unshaded
	_butterfly_node.add_child(aura)

	var light: PointLight2D = PointLight2D.new()
	light.texture = aura_tex
	light.texture_scale = 1.25
	light.energy = 0.95
	light.color = Color(0.92, 0.96, 1.0, 1.0)
	light.range_z_max = 0
	_butterfly_node.add_child(light)

	_butterfly_sprite = AnimatedSprite2D.new()
	_butterfly_sprite.sprite_frames = BUTTERFLY_FRAMES
	_butterfly_sprite.animation = &"fly"
	_butterfly_sprite.scale = Vector2(0.24, 0.24)
	_butterfly_sprite.material = unshaded
	_butterfly_sprite.play(&"fly")
	_butterfly_node.add_child(_butterfly_sprite)

	add_child(_butterfly_node)
	_set_butterfly_flight_t(0.0)

	var fade_in: Tween = create_tween()
	fade_in.tween_property(_butterfly_node, "modulate:a", 1.0, 0.45).set_trans(Tween.TRANS_SINE)

	var fly_tween: Tween = create_tween()
	fly_tween.tween_method(_set_butterfly_flight_t, 0.0, 1.0, butterfly_flight_seconds) \
		.set_trans(Tween.TRANS_LINEAR)
	fly_tween.tween_callback(func() -> void:
		_butterfly_waiting = true
		if _butterfly_node != null:
			_butterfly_node.global_position = _butterfly_wait_pos
		if _butterfly_sprite != null:
			_butterfly_sprite.rotation = 0.0
		if not _goal_triggered:
			_set_player_controls(true)
	)


func _set_player_controls(enabled: bool) -> void:
	if _player != null and _player.has_method("set_controls_enabled"):
		_player.call("set_controls_enabled", enabled)


func _set_butterfly_flight_t(t: float) -> void:
	if _butterfly_node == null or _butterfly_curve == null:
		return
	var length: float = _butterfly_curve.get_baked_length()
	var pos: Vector2 = _butterfly_curve.sample_baked(t * length)
	var next_pos: Vector2 = _butterfly_curve.sample_baked(minf(t + 0.005, 1.0) * length)
	_butterfly_node.global_position = pos
	var vel: Vector2 = next_pos - pos
	if vel.length_squared() > 0.001 and _butterfly_sprite != null:
		_butterfly_sprite.rotation = lerpf(_butterfly_sprite.rotation, clampf(vel.x * 0.04, -0.35, 0.35), 0.25)
		if absf(vel.x) > 0.5:
			_butterfly_sprite.flip_h = vel.x < -0.5

	for entry: Dictionary in _guide_mushrooms:
		if not bool(entry["lit"]) and t >= float(entry["trigger_t"]):
			entry["lit"] = true
			_light_up_mushroom(entry)


func _play_flashback_and_advance() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 20
	add_child(layer)

	var overlay: ColorRect = ColorRect.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = WHITE_FLASHBACK_SHADER
	var vp_size: Vector2 = get_viewport_rect().size
	var origin_world: Vector2 = _butterfly_node.global_position if _butterfly_node != null else _butterfly_wait_pos
	var screen_pos: Vector2 = get_viewport().get_canvas_transform() * origin_world
	if vp_size.x > 0.0 and vp_size.y > 0.0:
		var uv: Vector2 = screen_pos / vp_size
		mat.set_shader_parameter(&"origin_uv", Vector2(clampf(uv.x, 0.0, 1.0), clampf(uv.y, 0.0, 1.0)))
	mat.set_shader_parameter(&"progress", 0.0)
	overlay.material = mat
	layer.add_child(overlay)
	WhiteFlash.play_sfx(get_tree())

	var flash_tween: Tween = create_tween()
	flash_tween.tween_property(mat, "shader_parameter/progress", 1.0, 0.9) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await flash_tween.finished
	await get_tree().create_timer(0.35).timeout
	# The white holds while Vesper offers her blessing.
	await BlessingMenu.ask(self, 1)

	var game_flow: Node = get_node_or_null("/root/GameFlow")
	if game_flow != null and game_flow.get("current_step") != null and game_flow.has_method("advance"):
		game_flow.call("advance")
	elif not goal_reached.get_connections().is_empty():
		# The campaign runner listens and opens Level 2; emitting only now lets the
		# white flash finish first (emitting on touch cut it off).
		goal_reached.emit()
	else:
		get_tree().change_scene_to_file(LEVEL_2_SCENE_PATH)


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
