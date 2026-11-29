extends Node2D

signal cleared

const ORI: PackedScene = preload("res://core/player/player.tscn")
const DEATH_SCREEN: PackedScene = preload("res://levels/common/death_screen.tscn")
const LEVEL_MUSIC: AudioStreamMP3 = preload("res://assets/music/3level.mp3")
const LEVEL_MUSIC_DB: float = -8.0
const MUSIC_FADE_IN_SECONDS: float = 1.0
const ABYSS_ATMOSPHERE: Shader = preload("res://levels/level_3/abyss_atmosphere.gdshader")
const CaveRoof = preload("res://levels/level_3/cave_roof.gd")
const StoneFormation = preload("res://levels/level_3/stone_formation.gd")
const SELECTOR: Script = preload("res://assets/environments/modular/terrain_expansion/terrain_selector.gd")
const FLOOR_SPIKES: Texture2D = preload("res://assets/environments/modular/details/spikes/stalagmites_12.png")
const CHASM_ROCK: Texture2D = preload("res://assets/environments/modular/details/rocks/rocks_09.png")
const CELL: int = 32
const ROOM_WIDTH: int = 109
const VIEW_HEIGHT: float = 720.0
const VOID_MIST_Y: float = 528.0
const VOID_DEATH_Y: float = 1200.0
const CHASM_SCROLL: float = VOID_DEATH_Y - VOID_MIST_Y
const BACKDROP_SIZE: Vector2 = Vector2(ROOM_WIDTH * CELL, VIEW_HEIGHT + CHASM_SCROLL)
const EXIT: Vector2 = Vector2(76, 128)
const STONE: Array[Rect2i] = [
	Rect2i(0, 0, ROOM_WIDTH, 1), Rect2i(0, 1, 1, 17), Rect2i(ROOM_WIDTH - 1, 1, 1, 17),
	Rect2i(21, 1, 59, 4), Rect2i(21, 5, 9, 3),
	Rect2i(90, 1, 18, 3), Rect2i(97, 4, 11, 1), Rect2i(104, 13, 4, 5),
	Rect2i(1, 4, 3, 1), Rect2i(4, 3, 1, 12), Rect2i(9, 6, 1, 3), Rect2i(9, 11, 1, 4),
]
const PLATFORMS: Array[Rect2i] = [
	Rect2i(11, 11, 1, 1), Rect2i(13, 12, 2, 1), Rect2i(17, 13, 2, 1),
	Rect2i(21, 12, 4, 1), Rect2i(25, 12, 4, 1), Rect2i(29, 12, 3, 1),
	Rect2i(45, 12, 2, 1), Rect2i(48, 11, 4, 1), Rect2i(53, 12, 3, 1),
	Rect2i(69, 12, 3, 1), Rect2i(75, 13, 3, 1), Rect2i(81, 13, 7, 1),
	Rect2i(90, 13, 2, 1), Rect2i(94, 11, 3, 1), Rect2i(99, 12, 3, 1),
]
# Grid X, ceiling row, and the pillar's size relative to the standard trap.
const CEILING_TRAPS: Array[Vector3] = [
	Vector3(22, 8, 0.74), Vector3(24, 8, 1.08), Vector3(27, 8, 1.32), Vector3(29, 8, 0.81),
	Vector3(31.5, 5, 1.23), Vector3(35.5, 5, 0.68), Vector3(40.5, 5, 1.45), Vector3(41.8, 5, 0.87),
	Vector3(50, 5, 1.10), Vector3(53, 5, 0.75), Vector3(55.35, 5, 0.94), Vector3(65.7, 5, 1.45),
	Vector3(70.5, 5, 1.24), Vector3(73.5, 5, 0.72), Vector3(76.5, 5, 1.0),
	Vector3(91, 4, 0.82), Vector3(95.5, 4, 1.32), Vector3(100.5, 5, 1.09),
	Vector3(14.3, 1, 1.38), Vector3(11.5, 1, 0.87), Vector3(46.4, 5, 0.96),
]
# (The trap that sat at 25.5 on the long platform under four ceiling spikes is gone.)
const FLOOR_TRAPS: Array[Vector2] = [Vector2(46.5, 12), Vector2(71.5, 12)]
const POGO_CRYSTALS: Array[Vector2] = [Vector2(2004, 418), Vector2(1228, 418)]
const LEVEL_4_SCENE_PATH: String = "res://levels/room_4/parkour_level_4.tscn"
## Falling into the void: Vesper catches the hero and sends him back to Level 1.
const VOID_RESCUE_SCENE_PATH: String = "res://levels/level_3/void_rescue.tscn"
## The butterfly's route (Room 1 guide), from above the spawn on the right, along the
## chasm, then up and left over the wall into the exit alcove where it waits.
const BUTTERFLY_ROUTE: PackedVector2Array = [
	Vector2(3418, 192), Vector2(3392, 227), Vector2(3348, 279), Vector2(3305, 305),
	Vector2(3244, 310), Vector2(3174, 296), Vector2(3087, 262), Vector2(3035, 256),
	Vector2(2965, 262), Vector2(2878, 276), Vector2(2790, 305), Vector2(2686, 328),
	Vector2(2581, 337), Vector2(2476, 328), Vector2(2389, 314), Vector2(2337, 309),
	Vector2(2267, 296), Vector2(2163, 288), Vector2(2093, 293), Vector2(2006, 314),
	Vector2(1910, 340), Vector2(1831, 331), Vector2(1744, 296), Vector2(1648, 270),
	Vector2(1535, 274), Vector2(1430, 288), Vector2(1343, 300), Vector2(1221, 331),
	Vector2(1134, 323), Vector2(1046, 293), Vector2(977, 288), Vector2(872, 305),
	Vector2(767, 317), Vector2(663, 331), Vector2(523, 335), Vector2(419, 323),
	Vector2(384, 296), Vector2(375, 244), Vector2(380, 174), Vector2(358, 140),
	Vector2(296, 131), Vector2(209, 113), Vector2(140, 91), Vector2(96, 78), Vector2(60, 80),
]
## Glow mushrooms on the drawn spots: platform tops, the exit ledge, and one on a rock
## ledge by the short wall at x = 320, leaning away from it.
const GLOW_MUSHROOMS: Array[Dictionary] = [
	{"pos": Vector2(3040, 352), "scale_mul": 0.9},
	{"pos": Vector2(2705, 416), "scale_mul": 1.05, "flip": true},
	{"pos": Vector2(2420, 416), "scale_mul": 0.9},
	{"pos": Vector2(1780, 384), "scale_mul": 1.0, "flip": true},
	{"pos": Vector2(1452, 384), "scale_mul": 0.85},
	{"pos": Vector2(1000, 384), "scale_mul": 0.95, "flip": true},
	{"pos": Vector2(685, 384), "scale_mul": 1.0},
	{"pos": Vector2(430, 384), "scale_mul": 0.9, "flip": true},
	{"pos": Vector2(332, 223), "rot": 0.3, "scale_mul": 0.85},
	{"pos": Vector2(100, 128), "scale_mul": 0.9},
]

@export var spawn_position: Vector2 = Vector2(3408, 416)

var _player: Player
var _camera: Camera2D
var _hint: Label
var _hud: CanvasLayer
var _death_screen: CaveDeathScreen
var _flow: Node
var _finished: bool = false
var _trail: ButterflyTrail
var _spikes: Array[FallingSpike] = []
var _level_music: LevelMusic


func _ready() -> void:
	var game_flow: Node = get_node_or_null("/root/GameFlow")
	if game_flow != null and game_flow.get("current_step") != null:
		_flow = game_flow
	_add_backdrop()
	_add_cave_dressing()
	# The ceiling seeps light the stone and vines. The guide lights the route below.
	var darkness: CanvasModulate = CanvasModulate.new()
	darkness.name = &"DarknessModulate"
	darkness.color = Color.BLACK
	add_child(darkness)
	_build_terrain()
	_build_hud()
	_build_death_screen()
	_player = ORI.instantiate() as Player
	_player.position = spawn_position
	_player.dash_invulnerable = true
	_player.pogo_velocity = -710.0
	_player.died.connect(_on_player_died)
	add_child(_player)
	# The way on is to the left: start facing it, not the wall behind.
	_player.facing = -1.0
	# Hearts carried over from the earlier levels (full hearts when run alone).
	HeartHud.attach(self, _player)
	_add_camera()
	_build_hazards()
	var finish: Area2D = _add_trigger(Rect2(EXIT - Vector2(20, 53), Vector2(40, 52)), _on_exit_entered)
	finish.name = &"Finish"
	_add_butterfly_trail()
	CaveRoomEffects.add_stage_overlay(self)
	_start_level_music()


## Room 1's guide: the butterfly flies the route and lights the mushrooms. The level
## starts when it reaches the end: until then the player can't move and no stalactite
## falls.
func _add_butterfly_trail() -> void:
	_trail = ButterflyTrail.new()
	_trail.name = &"ButterflyTrail"
	_trail.route = BUTTERFLY_ROUTE
	_trail.mushrooms = GLOW_MUSHROOMS
	add_child(_trail)
	_player.set_controls_enabled(false)
	for spike: FallingSpike in _spikes:
		spike.armed = false
	_trail.arrived.connect(_on_butterfly_arrived)


func _on_butterfly_arrived() -> void:
	for spike: FallingSpike in _spikes:
		if is_instance_valid(spike):
			spike.armed = true
	if not _finished:
		_player.set_controls_enabled(true)


func _physics_process(_delta: float) -> void:
	# While the butterfly shows the way the camera follows it; its smoothing then
	# carries the view back to the hero.
	if not _trail.has_arrived() and not _finished:
		_camera.position.x = _trail.butterfly_position().x
		_camera.offset.y = 0.0
	else:
		_camera.position.x = _player.position.x
		_camera.offset.y = clampf(_player.position.y - VOID_MIST_Y, 0.0, CHASM_SCROLL)
	if _finished:
		return
	if _player.position.y >= VOID_DEATH_Y:
		_rescue_from_void()
		return


func _add_backdrop() -> void:
	var material_override: ShaderMaterial = ShaderMaterial.new()
	# The shared shader is unshaded (Level 4 wants that); this copy lets the darkness
	# and the lights shade the cavern, as in Room 1.
	var lit_atmosphere: Shader = Shader.new()
	lit_atmosphere.code = ABYSS_ATMOSPHERE.code.replace("render_mode unshaded;", "")
	material_override.shader = lit_atmosphere
	material_override.set_shader_parameter(&"panorama", CaveDressing.CAVERN_PANORAMA)
	material_override.set_shader_parameter(&"cavern_tint", CaveDressing.CAVERN_TINT)
	material_override.set_shader_parameter(&"void_height", VOID_MIST_Y / VIEW_HEIGHT)
	material_override.set_shader_parameter(&"cavern_height", VIEW_HEIGHT / BACKDROP_SIZE.y)
	var backdrop: ColorRect = ColorRect.new()
	backdrop.name = &"CavernBackdrop"
	backdrop.size = BACKDROP_SIZE
	backdrop.z_index = -20
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.material = material_override
	add_child(backdrop)


func _add_cave_dressing() -> void:
	var detail: CaveDressing = CaveDressing.new()
	detail.roots = [
		Rect2(151, 29, 94, 87), Rect2(481, 29, 84, 90),
		Rect2(785, 253, 73, 96), Rect2(961, 157, 86, 88),
		Rect2(1177, 157, 96, 113), Rect2(1356, 157, 72, 78),
		Rect2(1513, 157, 70, 76), Rect2(1813, 157, 103, 105),
		Rect2(1961, 157, 78, 74), Rect2(2318, 157, 114, 98),
		Rect2(2530, 157, 75, 78), Rect2(2684, 29, 101, 94),
		Rect2(2926, 125, 110, 101), Rect2(3202, 157, 96, 74),
		Rect2(3356, 157, 68, 77),
	]
	detail.moss = [
		Rect2(40, 116, 65, 15), Rect2(113, 116, 15, 13),
		Rect2(420, 369, 50, 18), Rect2(555, 371, 48, 16),
		Rect2(690, 368, 80, 20), Rect2(878, 371, 43, 16),
		Rect2(943, 370, 61, 17), Rect2(1444, 371, 29, 16),
		Rect2(1544, 337, 89, 19), Rect2(1724, 367, 61, 21),
		Rect2(2212, 370, 43, 17), Rect2(2413, 401, 78, 19),
		Rect2(2602, 398, 90, 22), Rect2(2731, 402, 72, 18),
		Rect2(2887, 403, 42, 17), Rect2(3017, 339, 74, 17),
		Rect2(3179, 369, 72, 18), Rect2(3337, 400, 94, 20),
	]
	detail.plant_tint = Color("#b3c392", 0.86)
	add_child(detail)
	detail.material = null
	var springs: Array[Vector2] = [
		Vector2(521, 32), Vector2(820, 256), Vector2(1225, 160),
		Vector2(1864, 160), Vector2(2400, 160), Vector2(2970, 128),
	]
	CaveSeepage.add_drips(detail, springs, -20, -4)


func _add_camera() -> void:
	_camera = Camera2D.new()
	_camera.position = Vector2(_player.position.x, VIEW_HEIGHT * 0.5)
	_camera.limit_right = int(BACKDROP_SIZE.x)
	_camera.limit_left = 0
	_camera.position_smoothing_enabled = true
	_camera.position_smoothing_speed = 7.0
	add_child(_camera)
	_camera.make_current()
	_camera.reset_smoothing()


func _build_terrain() -> void:
	var occupied: Dictionary[Vector2i, bool] = {}
	for area: Rect2i in STONE:
		_add_surface(area)
		for x: int in range(area.position.x, area.end.x):
			for y: int in range(area.position.y, area.end.y):
				occupied[Vector2i(x, y)] = true
	for area: Rect2i in PLATFORMS:
		_add_platform(area)
	var atlas: TileSetAtlasSource = TileSetAtlasSource.new()
	atlas.texture = CaveDressing.STONE_ATLAS
	atlas.texture_region_size = Vector2i(256, 256)
	for coords: Vector2i in SELECTOR.COORDS.values():
		atlas.create_tile(coords)
	var tileset: TileSet = TileSet.new()
	tileset.tile_size = Vector2i(256, 256)
	var source: int = tileset.add_source(atlas)
	var terrain: TileMapLayer = TileMapLayer.new()
	terrain.tile_set = tileset
	terrain.scale = Vector2.ONE * float(CELL) / 256.0
	terrain.z_index = -5
	add_child(terrain)
	SELECTOR.paint(terrain, occupied, source)
	var roof: CaveRoof = CaveRoof.new()
	roof.name = &"CaveRoof"
	roof.z_index = -4
	roof.set_terrain(occupied, CELL, ROOM_WIDTH, CEILING_TRAPS)
	add_child(roof)  # shaded: the ceiling stays dark until a light reaches it


func _add_surface(area: Rect2i) -> StaticBody2D:
	var body: StaticBody2D = StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = Rect2(area).get_center() * CELL
	body.add_child(_rectangle_collider(Vector2(area.size) * CELL))
	add_child(body)
	return body


func _add_platform(area: Rect2i) -> void:
	var body: StaticBody2D = _add_surface(area)
	var slab: Node2D = Node2D.new()
	slab.name = &"Slab"
	var size: Vector2 = Vector2(area.size) * CELL
	slab.draw.connect(CaveDressing.draw_stone_ledge.bind(slab, Rect2(-size * 0.5, size), area.size.x))
	body.add_child(slab)


func _build_hazards() -> void:
	for point: Vector3 in CEILING_TRAPS:
		var spike: FallingSpike = FallingSpike.new()
		spike.size_factor = point.z
		spike.position = Vector2(point.x, point.y) * CELL + Vector2(0, FallingSpike.MOUNT_OFFSET * point.z)
		spike.player = _player
		spike.void_y = VOID_DEATH_Y
		# Shaded like the roof around it, so the traps can't be told apart in the dark.
		spike.impacted.connect(CaveSpikeDust.spawn.bind(self))
		spike.released.connect(CaveSpikeDust.spawn.bind(self, true))
		add_child(spike)
		_spikes.append(spike)
	for point: Vector2 in POGO_CRYSTALS:
		_add_pogo_crystal(point)
	for point: Vector2 in FLOOR_TRAPS:
		var floor_position: Vector2 = point * CELL
		var trap: Area2D = _add_trigger(
			Rect2(floor_position - Vector2(12, 14), Vector2(24, 14)), _on_floor_spikes_entered)
		var art: Sprite2D = Sprite2D.new()
		art.texture = FLOOR_SPIKES
		art.position.y = -5
		art.scale = Vector2(29, 25) / FLOOR_SPIKES.get_size()
		# Barely visible in the dark; the purple glow on its tips shows where it is.
		SpikeGlow.dim(art)
		trap.add_child(art)
		SpikeGlow.add(trap, Vector2(0, -16), 0.7)


func _add_pogo_crystal(point: Vector2) -> void:
	var crystal: Hitbox = Hitbox.new()
	crystal.position = point
	crystal.collision_layer = 16
	crystal.collision_mask = 0
	crystal.monitoring = false
	crystal.pogo_able = true
	# The down-slash target is much bigger than the stone's tip so the pogo is easy to
	# hit; the art is unchanged.
	var slash_target: CollisionShape2D = _rectangle_collider(Vector2(84, 90))
	slash_target.position.y = 12
	crystal.add_child(slash_target)
	var contact: Hitbox = Hitbox.new()
	contact.collision_layer = 0
	contact.collision_mask = 2
	contact.damage = 1  # every hit costs half a heart
	contact.hit_while_overlapping = true
	contact.add_child(_rectangle_collider(Vector2(10, 25)))
	crystal.add_child(contact)
	CaveRoomEffects.keep_lit(crystal)
	crystal.draw.connect(_draw_pogo_stone.bind(crystal))
	add_child(crystal)
	# The three stalagmite tips (see _draw_pogo_stone).
	SpikeGlow.add(crystal, Vector2(0, -21), 0.9)
	SpikeGlow.add(crystal, Vector2(-28, 107), 0.6)
	SpikeGlow.add(crystal, Vector2(36, 144), 0.6)


func _draw_pogo_stone(crystal: Hitbox) -> void:
	StoneFormation.draw_stalagmite(crystal, Vector2(-28, 107), Vector2(82, 228))
	StoneFormation.draw_stalagmite(crystal, Vector2(36, 144), Vector2(68, 193))
	StoneFormation.draw_stalagmite(crystal, Vector2(0, -21), Vector2(148, 375))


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


func _on_floor_spikes_entered(body: Node2D) -> void:
	if body == _player and not _finished:
		_player.take_damage(1)  # every hit costs half a heart


func _on_exit_entered(body: Node2D) -> void:
	if body != _player or _finished or _player.is_dead():
		return
	_finished = true
	_player.set_controls_enabled(false)
	_stop_level_music(1.0)
	# Room 1's white flash from the butterfly, then on to Level 4.
	await _trail.play_flash()
	# The white holds while Vesper offers her blessing.
	await BlessingMenu.ask(self, 3)
	if _flow != null:
		_flow.call_deferred(&"advance")
	elif cleared.get_connections().is_empty():
		get_tree().change_scene_to_file(LEVEL_4_SCENE_PATH)
	else:
		cleared.emit()


## Falling into the void is not a death: the white flash takes the screen and
## Vesper's rescue scene plays, which sends the hero back to Level 1.
func _rescue_from_void() -> void:
	_finished = true
	_player.set_controls_enabled(false)
	_stop_level_music(0.9)
	LevelDeath.flash_to_rescue(self, _player, VOID_RESCUE_SCENE_PATH)


## Out of hearts: the white flash and Vesper's rescue (its own lines for being struck
## down), back to Level 1.
func _on_player_died() -> void:
	_finished = true
	_hud.hide()
	_stop_level_music(0.8)
	LevelDeath.flash_to_rescue(self, _player, "res://levels/level_3/hit_rescue.tscn")


func _start_level_music() -> void:
	if _level_music != null:
		return
	_level_music = LevelMusic.play_for(self, LEVEL_MUSIC, &"Level3Music",
		LEVEL_MUSIC_DB, MUSIC_FADE_IN_SECONDS)


func _stop_level_music(fade_duration: float = 1.0) -> void:
	if _level_music != null:
		_level_music.stop_music(fade_duration)


func _restart_level() -> void:
	if _flow == null:
		get_tree().reload_current_scene()
	else:
		_flow.call_deferred(&"retry_current")


func _build_hud() -> void:
	_hud = CanvasLayer.new()
	add_child(_hud)
	_hint = Label.new()
	_hint.position = Vector2(300, 35)
	_hint.size.x = 680
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.hide()
	_hud.add_child(_hint)


func _build_death_screen() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.name = &"DeathOverlay"
	layer.layer = 3
	add_child(layer)
	_death_screen = DEATH_SCREEN.instantiate() as CaveDeathScreen
	layer.add_child(_death_screen)
	_death_screen.restart_requested.connect(_restart_level)


func _draw() -> void:
	for bounds: Rect2 in [
		Rect2(185, 652, 256, 158), Rect2(708, 630, 345, 187), Rect2(1300, 658, 315, 143),
		Rect2(1995, 642, 267, 166), Rect2(2810, 656, 312, 133), Rect2(3178, 635, 222, 156),
	]:
		draw_texture_rect(CHASM_ROCK, bounds, false, Color("#414555", 0.55))
