extends "res://levels/common/platform_level.gd"

signal cleared

const DEATH_SCREEN: PackedScene = preload("res://levels/level_3/death_screen.tscn")
const VOID_MUSIC: AudioStream = preload("res://assets/music/three_note_descent.mp3")
const ABYSS_ATMOSPHERE: Shader = preload("res://levels/level_3/abyss_atmosphere.gdshader")
const CaveRoof = preload("res://levels/level_3/cave_roof.gd")
const DEATH_LEAD_IN: float = 4.0
const VOID_MIST_Y: float = 1400.0

@onready var _terrain: TileMapLayer = $World/Terrain
@onready var _guide_route: Node2D = $World/Guide/Route

var _death_screen: ColorRect
var _retry: Button
var _void_music: AudioStreamPlayer


func _ready() -> void:
	super()
	CaveRoomEffects.add_ambient_light(self)
	_style_backdrop()
	$World/Background/BackWall.modulate.a = 0.16
	_make_platform(&"DescentShuttle", Vector2i(9, 22), Vector2i(2, 1), Vector2(44, 0), ^"L2Mushroom")
	_make_platform(&"ChasmShuttle", Vector2i(20, 32), Vector2i(2, 1), Vector2(56, 0), ^"NMushroom")
	_make_platform(&"EastLift", Vector2i(27, 17), Vector2i(2, 1), Vector2(0, -48), ^"R2Mushroom")
	_build_ceiling()
	_build_death_screen()
	_void_music = AudioStreamPlayer.new()
	_void_music.stream = VOID_MUSIC
	_void_music.volume_db = -9.0
	add_child(_void_music)
	CaveRoomEffects.add_stage_overlay(self)


func _style_backdrop() -> void:
	var backdrop: ColorRect = $Backdrop
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = ABYSS_ATMOSPHERE
	material.set_shader_parameter(&"panorama", CaveDressing.CAVERN_PANORAMA)
	material.set_shader_parameter(&"cavern_tint", CaveDressing.CAVERN_TINT)
	material.set_shader_parameter(&"void_height", VOID_MIST_Y / backdrop.size.y)
	var aspect: float = backdrop.size.aspect() / CaveDressing.CAVERN_PANORAMA.get_size().aspect()
	material.set_shader_parameter(&"panorama_scale", Vector2(aspect, 1.0))
	backdrop.material = material


func _build_ceiling() -> void:
	var tile_width: int = roundi(float(_terrain.tile_set.tile_size.x) * _terrain.global_scale.x)
	var occupied: Dictionary[Vector2i, bool] = {}
	for cell: Vector2i in _terrain.get_used_cells():
		occupied[cell] = true
	var trap_mounts: Array[Vector3] = []
	var mounts: Node2D = $World/FallingSpikes
	var traps: Node2D = Node2D.new()
	traps.name = &"CeilingTraps"
	add_child(traps)
	for child: Node in mounts.get_children():
		var mount: Marker2D = child as Marker2D
		var point: Vector2 = to_local(mount.global_position)
		var spike: FallingSpike = FallingSpike.new()
		spike.name = mount.name
		spike.size_factor = float(mount.get_meta(&"size_factor"))
		spike.trigger_depth = float(mount.get_meta(&"trigger_depth"))
		spike.position = point + Vector2(0, FallingSpike.MOUNT_OFFSET * spike.size_factor)
		spike.player = _player
		spike.void_y = _kill_zone.global_position.y
		spike.released.connect(CaveSpikeDust.spawn.bind(self, true))
		spike.impacted.connect(CaveSpikeDust.spawn.bind(self))
		CaveRoomEffects.keep_lit(spike)
		traps.add_child(spike)
		trap_mounts.append(Vector3(point.x / tile_width, point.y / tile_width, spike.size_factor))
	var roof: CaveRoof = CaveRoof.new()
	roof.name = &"CaveRoof"
	roof.z_index = -4
	roof.set_terrain(occupied, tile_width, _terrain.get_used_rect().size.x, trap_mounts)
	CaveRoomEffects.keep_lit(roof)
	add_child(roof)


func _physics_process(_delta: float) -> void:
	if not _completed and not _player.is_dead() and _player.position.y >= VOID_MIST_Y and not _void_music.playing:
		_void_music.play()


func _make_platform(platform_name: StringName, first_cell: Vector2i, cells: Vector2i,
		travel: Vector2, mushroom_path: NodePath) -> void:
	var cell_size: Vector2 = Vector2(_terrain.tile_set.tile_size) * _terrain.global_scale
	var origin: Vector2 = to_local(_terrain.to_global(_terrain.map_to_local(first_cell))) - cell_size * 0.5
	var size: Vector2 = Vector2(cells) * cell_size
	var body: AnimatableBody2D = AnimatableBody2D.new()
	body.name = platform_name
	body.position = origin
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)

	var art: TileMapLayer = TileMapLayer.new()
	art.tile_set = _terrain.tile_set
	art.collision_enabled = false
	art.scale = _terrain.global_scale
	body.add_child(art)
	for x: int in range(cells.x):
		for y: int in range(cells.y):
			var local_cell: Vector2i = Vector2i(x, y)
			var cell: Vector2i = first_cell + local_cell
			art.set_cell(local_cell, _terrain.get_cell_source_id(cell), _terrain.get_cell_atlas_coords(cell),
				_terrain.get_cell_alternative_tile(cell))
			_terrain.erase_cell(cell)

	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = size
	var collider: CollisionShape2D = CollisionShape2D.new()
	collider.shape = shape
	collider.position = size * 0.5
	body.add_child(collider)
	_guide_route.get_node(mushroom_path).reparent(body)

	var rail: Line2D = Line2D.new()
	rail.z_index = -2
	rail.width = 3.0
	rail.default_color = Color("#9f805a", 0.55)
	rail.begin_cap_mode = Line2D.LINE_CAP_ROUND
	rail.end_cap_mode = Line2D.LINE_CAP_ROUND
	var center: Vector2 = origin + size * 0.5
	rail.points = PackedVector2Array([center, center + travel])
	add_child(rail)
	var motion: Tween = body.create_tween().set_loops().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	motion.tween_interval(0.7)
	motion.tween_property(body, "position", origin + travel, 1.75).set_trans(Tween.TRANS_SINE)
	motion.tween_interval(0.7)
	motion.tween_property(body, "position", origin, 1.75).set_trans(Tween.TRANS_SINE)


func _on_kill_zone_body_entered(body: Node2D) -> void:
	if body == _player and not _completed:
		_player.force_death()


func _on_player_died() -> void:
	_death_screen.show()
	if not _void_music.playing:
		_void_music.play()
	create_tween().set_ignore_time_scale(true).tween_property(_death_screen, "modulate:a", 1.0, 0.28)
	var countdown: Tween = create_tween().set_ignore_time_scale(true)
	countdown.tween_method(_set_retry_countdown, DEATH_LEAD_IN, 0.0, DEATH_LEAD_IN)
	countdown.tween_callback(_enable_retry)


func _on_goal_body_entered(body: Node2D) -> void:
	if body != _player or _completed or _player.is_dead():
		return
	super(body)
	cleared.emit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"jump"):
		_retry_level()


func _build_death_screen() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 3
	add_child(layer)
	_death_screen = DEATH_SCREEN.instantiate() as ColorRect
	layer.add_child(_death_screen)
	_retry = _death_screen.get_node(^"%Retry") as Button
	_set_retry_countdown(DEATH_LEAD_IN)
	_retry.pressed.connect(_retry_level)


func _set_retry_countdown(seconds: float) -> void:
	_retry.text = "Retry in %d" % ceili(seconds)


func _enable_retry() -> void:
	_retry.text = "Retry · Jump"
	_retry.disabled = false
	_retry.grab_focus()


func _retry_level() -> void:
	if not _death_screen.visible or _retry.disabled:
		return
	_retry.disabled = true
	var flow: Node = get_node_or_null(^"/root/GameFlow")
	if flow != null and flow.has_method(&"retry_current") and flow.get("current_step") != null:
		flow.call_deferred(&"retry_current")
	else:
		get_tree().reload_current_scene()
