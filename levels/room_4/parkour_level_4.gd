extends "res://levels/common/platform_level.gd"

signal cleared

const DEATH_SCREEN: PackedScene = preload("res://levels/common/death_screen.tscn")
const LEVEL_MUSIC: AudioStreamMP3 = preload("res://assets/music/4level.mp3")
const LEVEL_MUSIC_DB: float = -8.0
const MUSIC_FADE_IN_SECONDS: float = 1.0
const ABYSS_ATMOSPHERE: Shader = preload("res://levels/level_3/abyss_atmosphere.gdshader")
const CaveRoof = preload("res://levels/level_3/cave_roof.gd")
const VOID_MIST_Y: float = 1400.0
const BOSS_SCENE_PATH: String = "res://combat/arena/cataclysm.tscn"
## Falling into the void: Vesper catches the hero and sends him back to Level 1. Its
## dialogue carries on from Level 3's rescue.
const VOID_RESCUE_SCENE_PATH: String = "res://levels/room_4/void_rescue.tscn"
## The butterfly's route (Room 1 guide), in this node's units (the World node is
## scaled 0.5): from beside the spawn round the left shafts, across the bottom, a
## loop over the chasm, up the right side, then back to the exit above the goal.
const BUTTERFLY_ROUTE: PackedVector2Array = [
	Vector2(680, 90), Vector2(690, 110), Vector2(688, 150), Vector2(670, 200),
	Vector2(640, 250), Vector2(612, 300), Vector2(570, 330), Vector2(500, 345),
	Vector2(420, 350), Vector2(350, 348), Vector2(300, 320), Vector2(270, 270),
	Vector2(258, 200), Vector2(245, 150), Vector2(210, 125), Vector2(150, 115),
	Vector2(110, 140), Vector2(85, 200), Vector2(68, 280), Vector2(65, 350),
	Vector2(68, 430), Vector2(90, 490), Vector2(98, 560), Vector2(70, 620),
	Vector2(55, 680), Vector2(70, 760), Vector2(110, 830), Vector2(150, 875),
	Vector2(200, 885), Vector2(260, 868), Vector2(330, 845), Vector2(420, 815),
	Vector2(480, 808), Vector2(530, 830), Vector2(570, 880), Vector2(620, 940),
	Vector2(690, 1000), Vector2(760, 1050), Vector2(830, 1080), Vector2(900, 1100),
	Vector2(960, 1110), Vector2(1020, 1105), Vector2(1060, 1075), Vector2(1070, 1010),
	Vector2(1055, 960), Vector2(1020, 910), Vector2(960, 893), Vector2(915, 910),
	Vector2(905, 960), Vector2(925, 1000), Vector2(990, 1000), Vector2(1040, 950),
	Vector2(1065, 870), Vector2(1075, 810), Vector2(1110, 780), Vector2(1170, 750),
	Vector2(1210, 710), Vector2(1225, 650), Vector2(1220, 580), Vector2(1200, 550),
	Vector2(1140, 545), Vector2(1060, 545), Vector2(1000, 530), Vector2(965, 480),
	Vector2(945, 420), Vector2(935, 350), Vector2(925, 250), Vector2(920, 150),
	Vector2(928, 105), Vector2(960, 90), Vector2(1010, 88), Vector2(1045, 98),
	Vector2(1065, 118),
]
## Glow mushrooms on the drawn spots (surfaces read from the terrain). Two stand on rock
## ledges by the walls, leaning away from them; "ride" ones move with that moving platform.
const GLOW_MUSHROOMS: Array[Dictionary] = [
	{"pos": Vector2(750, 310), "rot": -0.3, "scale_mul": 0.85},
	{"pos": Vector2(497, 440), "scale_mul": 0.9},
	{"pos": Vector2(385, 480), "scale_mul": 1.0, "flip": true},
	{"pos": Vector2(172, 278), "rot": 0.3, "scale_mul": 0.85},
	{"pos": Vector2(190, 1000), "scale_mul": 0.95},
	{"pos": Vector2(420, 880), "scale_mul": 0.9, "flip": true, "ride": ^"DescentShuttle"},
	{"pos": Vector2(603, 1040), "scale_mul": 1.0},
	{"pos": Vector2(1170, 1160), "scale_mul": 0.9, "flip": true},
	{"pos": Vector2(1320, 800), "scale_mul": 0.95},
	{"pos": Vector2(1318, 560), "scale_mul": 1.0, "flip": true},
	{"pos": Vector2(1113, 680), "scale_mul": 0.9, "ride": ^"EastLift"},
]

@onready var _terrain: TileMapLayer = $World/Terrain
@onready var _guide_route: Node2D = $World/Guide/Route

var _death_screen: CaveDeathScreen
var _trail: ButterflyTrail
var _arms: Array[WallArm] = []
var _spikes: Array[FallingSpike] = []
var _level_music: LevelMusic


func _ready() -> void:
	# The spawn ledge has a wall on its left: start facing right, into the level.
	start_facing = 1
	super()
	# Hearts carried over from the earlier levels (full hearts when run alone).
	HeartHud.attach(self, _player)
	# The guide lights the route through the dark shafts and past the ceiling seeps.
	var darkness: CanvasModulate = CanvasModulate.new()
	darkness.name = &"DarknessModulate"
	darkness.color = Color.BLACK
	add_child(darkness)
	_style_backdrop()
	$World/Background/BackWall.modulate.a = 0.16
	_make_platform(&"DescentShuttle", Vector2i(9, 22), Vector2i(2, 1), Vector2(44, 0), ^"L2Mushroom")
	_make_platform(&"ChasmShuttle", Vector2i(20, 32), Vector2i(2, 1), Vector2(56, 0), ^"NMushroom")
	_make_platform(&"EastLift", Vector2i(27, 17), Vector2i(2, 1), Vector2(0, -48), ^"R2Mushroom")
	_build_ceiling()
	_add_cave_dressing()
	_build_death_screen()
	for spike: Node in find_children("*", "Node2D", true, false):
		if spike.scene_file_path == "res://levels/obstacles/floor_spike.tscn":
			# Barely visible in the dark; the purple glow on its tips shows where it is.
			SpikeGlow.dim(spike.get_node(^"Sprite") as CanvasItem)
			# The spike lives in the World node (scaled 0.5), so its glow is drawn larger.
			SpikeGlow.add(spike as Node2D, Vector2(0, -52), 1.4)
	_replace_guide()
	_replace_turrets_with_arms()
	CaveRoomEffects.add_stage_overlay(self)
	_start_level_music()


## The scene's placeholder guide and turrets give way to the guide and wall arms of
## the earlier levels.
func _replace_guide() -> void:
	# Some were moved onto the moving platforms, so look through the whole level.
	for node: Node in find_children("*", "", true, false):
		if node is GlowMushroom:
			node.queue_free()
	$World/Guide.queue_free()
	_trail = ButterflyTrail.new()
	_trail.name = &"ButterflyTrail"
	_trail.route = BUTTERFLY_ROUTE
	_trail.mushrooms = GLOW_MUSHROOMS
	add_child(_trail)
	for index: int in range(GLOW_MUSHROOMS.size()):
		var ride: NodePath = GLOW_MUSHROOMS[index].get("ride", ^"")
		if not ride.is_empty():
			_trail.get_mushroom(index).reparent(get_node(ride))
	# The level starts when the butterfly reaches the end: no moving, no throwing and
	# no falling stalactites until then.
	_player.set_controls_enabled(false)
	for spike: FallingSpike in _spikes:
		spike.armed = false
	_trail.arrived.connect(_on_butterfly_arrived)


func _replace_turrets_with_arms() -> void:
	var delay: float = 0.0
	for turret: Node2D in $World/Turrets.get_children():
		var arm: WallArm = WallArm.new()
		arm.position = to_local(turret.global_position)
		# Turrets face +X away from their wall; arms flip for walls on the right.
		arm.scale.x = 1.0 if cos(turret.global_rotation) > 0.0 else -1.0
		arm.first_shot_delay = delay
		arm.armed = false
		delay = fmod(delay + 0.35, 1.2)
		add_child(arm)
		_arms.append(arm)
	$World/Turrets.queue_free()


func _on_butterfly_arrived() -> void:
	for arm: WallArm in _arms:
		arm.armed = true
	for spike: FallingSpike in _spikes:
		if is_instance_valid(spike):
			spike.armed = true
	if not _completed:
		_player.set_controls_enabled(true)


func _process(_delta: float) -> void:
	# While the butterfly shows the way the camera follows it; the camera's smoothing
	# then carries the view back to the hero.
	if _trail != null and not _trail.has_arrived() and not _completed:
		_camera.global_position = _trail.butterfly_position()
	else:
		super(_delta)


func _style_backdrop() -> void:
	var backdrop: ColorRect = $Backdrop
	var material: ShaderMaterial = ShaderMaterial.new()
	# A lit copy of the (unshaded) shared shader, so the darkness covers the cavern.
	var lit_atmosphere: Shader = Shader.new()
	lit_atmosphere.code = ABYSS_ATMOSPHERE.code.replace("render_mode unshaded;", "")
	material.shader = lit_atmosphere
	material.set_shader_parameter(&"panorama", CaveDressing.CAVERN_PANORAMA)
	material.set_shader_parameter(&"cavern_tint", CaveDressing.CAVERN_TINT)
	material.set_shader_parameter(&"void_height", VOID_MIST_Y / backdrop.size.y)
	var aspect: float = backdrop.size.aspect() / CaveDressing.CAVERN_PANORAMA.get_size().aspect()
	material.set_shader_parameter(&"panorama_scale", Vector2(aspect, 1.0))
	backdrop.material = material


func _add_cave_dressing() -> void:
	# These use the same level coordinates as the butterfly route and the ceiling.
	var detail: CaveDressing = CaveDressing.new()
	detail.roots = [
		Rect2(76, 37, 90, 78), Rect2(260, 37, 101, 101),
		Rect2(566, 37, 87, 82), Rect2(897, 37, 72, 80),
		Rect2(1247, 37, 112, 108), Rect2(1035, 237, 107, 108),
		Rect2(164, 397, 67, 105), Rect2(371, 517, 61, 67),
		Rect2(267, 717, 108, 107), Rect2(460, 717, 50, 68),
		Rect2(680, 677, 93, 123), Rect2(792, 677, 45, 74),
		Rect2(1138, 957, 97, 116), Rect2(1289, 837, 61, 77),
		Rect2(1127, 1197, 65, 94),
	]
	detail.moss = [
		Rect2(498, 147, 75, 17), Rect2(970, 188, 88, 16),
		Rect2(1106, 187, 74, 17), Rect2(1254, 307, 72, 17),
		Rect2(169, 348, 61, 16), Rect2(370, 467, 64, 17),
		Rect2(1290, 546, 61, 17),
		Rect2(1290, 786, 64, 18), Rect2(1151, 904, 68, 20),
		Rect2(55, 984, 66, 20), Rect2(157, 986, 72, 18),
		Rect2(569, 1025, 66, 19), Rect2(1328, 1026, 61, 17),
		Rect2(1129, 1146, 65, 17),
	]
	detail.plant_tint = Color("#b3c392", 0.86)
	add_child(detail)
	detail.material = null
	var springs: Array[Vector2] = [
		Vector2(312, 40), Vector2(1082, 240), Vector2(195, 400),
		Vector2(328, 720), Vector2(728, 680), Vector2(1190, 960),
	]
	CaveSeepage.add_drips(detail, springs, -11, 0)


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
		# Shaded like the roof around it, so the traps can't be told apart in the dark.
		traps.add_child(spike)
		_spikes.append(spike)
		trap_mounts.append(Vector3(point.x / tile_width, point.y / tile_width, spike.size_factor))
	var roof: CaveRoof = CaveRoof.new()
	roof.name = &"CaveRoof"
	roof.z_index = -4
	roof.set_terrain(occupied, tile_width, _terrain.get_used_rect().size.x, trap_mounts)
	add_child(roof)  # shaded: the ceiling stays dark until a light reaches it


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


## Falling into the void is not a death: the white flash takes the screen and
## Vesper's rescue scene plays, which sends the hero back to Level 1.
func _on_kill_zone_body_entered(body: Node2D) -> void:
	if body != _player or _completed or _player.is_dead():
		return
	_completed = true
	_player.set_controls_enabled(false)
	_stop_level_music(0.9)
	LevelDeath.flash_to_rescue(self, _player, VOID_RESCUE_SCENE_PATH)


## Out of hearts: the white flash and Vesper's rescue (its own lines for being struck
## down), back to Level 1.
func _on_player_died() -> void:
	if _completed:
		return
	_completed = true
	_stop_level_music(0.8)
	LevelDeath.flash_to_rescue(self, _player, "res://levels/room_4/hit_rescue.tscn")


func _on_goal_body_entered(body: Node2D) -> void:
	if body != _player or _completed or _player.is_dead():
		return
	_completed = true
	_player.set_controls_enabled(false)
	_stop_level_music(1.0)
	# Room 1's white flash from the butterfly, then on to the boss fight.
	await _trail.play_flash()
	# The white holds while Vesper offers her blessing.
	await BlessingMenu.ask(self, 4)
	var flow: Node = get_node_or_null(^"/root/GameFlow")
	if flow != null and flow.has_method(&"advance") and flow.get("current_step") != null:
		flow.call_deferred(&"advance")
	elif cleared.get_connections().is_empty():
		get_tree().change_scene_to_file(BOSS_SCENE_PATH)
	else:
		cleared.emit()


func _start_level_music() -> void:
	if _level_music != null:
		return
	_level_music = LevelMusic.play_for(self, LEVEL_MUSIC, &"Level4Music",
		LEVEL_MUSIC_DB, MUSIC_FADE_IN_SECONDS)


func _stop_level_music(fade_duration: float = 1.0) -> void:
	if _level_music != null:
		_level_music.stop_music(fade_duration)


func _build_death_screen() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 3
	add_child(layer)
	_death_screen = DEATH_SCREEN.instantiate() as CaveDeathScreen
	layer.add_child(_death_screen)
	_death_screen.restart_requested.connect(_restart_level)


func _restart_level() -> void:
	var flow: Node = get_node_or_null(^"/root/GameFlow")
	if flow != null and flow.has_method(&"retry_current") and flow.get("current_step") != null:
		flow.call_deferred(&"retry_current")
	else:
		get_tree().reload_current_scene()
