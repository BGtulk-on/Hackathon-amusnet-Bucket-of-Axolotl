extends Node2D

signal cleared

const ORI: PackedScene = preload("res://core/player/player.tscn")
const LEVEL_MUSIC: AudioStreamMP3 = preload("res://assets/music/2level.mp3")
const LEVEL_MUSIC_DB: float = -8.0
const MUSIC_FADE_IN_SECONDS: float = 1.0
const SELECTOR: Script = preload("res://assets/environments/modular/terrain_expansion/terrain_selector.gd")
const SPIKE_ART: Texture2D = preload("res://assets/environments/modular/details/spikes/stalagmites_12.png")
const LEVEL_3_SCENE_PATH: String = "res://levels/level_3/level_3.tscn"
const CELL: float = 50.0
const ORIGIN: Vector2 = Vector2(40.0, 10.0)
## The butterfly's route (Room 1 guide): along the lower hall, up past the platforms,
## then back left through the upper hall. It waits at the last point: the level's end.
const BUTTERFLY_ROUTE: PackedVector2Array = [
	Vector2(110, 470), Vector2(136, 473), Vector2(189, 506), Vector2(228, 536),
	Vector2(268, 542), Vector2(320, 519), Vector2(399, 497), Vector2(452, 510),
	Vector2(491, 539), Vector2(531, 539), Vector2(610, 499), Vector2(689, 486),
	Vector2(794, 510), Vector2(873, 499), Vector2(912, 473), Vector2(926, 407),
	Vector2(928, 328), Vector2(965, 269), Vector2(1031, 249), Vector2(1090, 210),
	Vector2(1103, 177), Vector2(1070, 164), Vector2(1004, 168), Vector2(912, 173),
	Vector2(807, 138), Vector2(728, 128), Vector2(662, 151), Vector2(583, 177),
	Vector2(531, 184), Vector2(452, 171), Vector2(373, 134), Vector2(268, 157),
	Vector2(189, 144), Vector2(149, 131), Vector2(129, 111), Vector2(120, 82),
]
## Glow mushrooms the butterfly lights as it passes. The tilted one stands on a rock
## ledge by the pillar's right face.
const GLOW_MUSHROOMS: Array[Dictionary] = [
	{"pos": Vector2(499, 610), "scale_mul": 0.95},
	{"pos": Vector2(936, 560), "scale_mul": 1.05, "flip": true},
	{"pos": Vector2(1035, 445), "scale_mul": 0.85},
	{"pos": Vector2(902, 256), "rot": 0.3, "scale_mul": 0.85},
	{"pos": Vector2(1004, 210), "scale_mul": 0.9, "flip": true},
	{"pos": Vector2(567, 260), "scale_mul": 1.0},
]
## Wall arms: [wall face position, faces right, first throw delay].
const WALL_ARMS: Array[Array] = [
	[Vector2(340, 236), true, 0.0],
	[Vector2(590, 286), true, 0.6],
	[Vector2(1190, 280), false, 0.3],
	[Vector2(1190, 528), false, 0.0],
	[Vector2(690, 586), false, 0.8],
	[Vector2(390, 636), false, 0.4],
]
## Touching this area under the waiting butterfly ends the level.
const GOAL: Rect2 = Rect2(90, 60, 110, 150)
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

@export var spawn_position: Vector2 = Vector2(142.0, 634.0)
## Optional variant. The campaign stairs run without spore mushrooms.
@export var spawn_shooters: bool = false

var _player: Player
var _hint: Label
var _finished: bool = false
var _active_flow: Node
var _trail: ButterflyTrail
var _level_music: LevelMusic


func _ready() -> void:
	var flow: Node = get_node_or_null("/root/GameFlow")
	if flow != null and flow.get("current_step") != null:
		_active_flow = flow
	_add_background()
	_add_cave_dressing()
	# The player and the guide provide the main light, with a few dim pools at the seeps.
	var darkness: CanvasModulate = CanvasModulate.new()
	darkness.name = &"DarknessModulate"
	darkness.color = Color.BLACK
	add_child(darkness)
	_build_stone()
	for platform: Rect2 in PLATFORMS:
		_add_surface(platform)
	_build_hud()
	_player = ORI.instantiate() as Player
	_player.position = spawn_position
	_player.died.connect(_on_player_died)
	add_child(_player)
	HeartHud.attach(self, _player)
	_add_trigger(GOAL, _on_exit_entered)
	_add_spikes()
	_trail = ButterflyTrail.new()
	_trail.name = &"ButterflyTrail"
	_trail.route = BUTTERFLY_ROUTE
	_trail.mushrooms = GLOW_MUSHROOMS
	add_child(_trail)
	# The level starts when the butterfly reaches the end: no moving until then.
	_player.set_controls_enabled(false)
	_trail.arrived.connect(func() -> void:
		if not _finished:
			_player.set_controls_enabled(true)
	)
	_add_wall_arms()
	if spawn_shooters:
		_add_shooters()
	CaveRoomEffects.add_stage_overlay(self)
	_start_level_music()


func _add_wall_arms() -> void:
	for entry: Array in WALL_ARMS:
		var arm: WallArm = WallArm.new()
		arm.position = entry[0]
		arm.scale.x = 1.0 if entry[1] else -1.0
		arm.first_shot_delay = entry[2]
		# The level starts when the butterfly reaches the end: until then arms only idle.
		arm.armed = false
		_trail.arrived.connect(func() -> void: arm.armed = true)
		add_child(arm)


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
		# Barely visible in the dark; the purple glow on its tips shows where it is.
		SpikeGlow.dim(tips)
		add_child(tips)
		SpikeGlow.add(self, tips.position + Vector2(cluster_width * 0.5, 8.0), 0.9)
	_add_trigger(Rect2(SPIKES.position + Vector2(3, 22), Vector2(SPIKES.size.x - 6, 20)),
		_on_spikes_entered)


func _add_background() -> void:
	var backdrop: ColorRect = ColorRect.new()
	backdrop.name = &"Background"
	backdrop.size = get_viewport_rect().size
	backdrop.z_index = -10
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.color = Color.BLACK
	# Like Room 1: a plain lit texture, so the darkness hides it except near lights
	# (the shared backdrop shader is unshaded and would stay bright). It uses the
	# shared campaign panorama so every cave matches.
	var art: TextureRect = TextureRect.new()
	art.texture = CaveDressing.CAVERN_PANORAMA
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var tint: Vector3 = CaveDressing.CAVERN_TINT
	art.modulate = Color(tint.x, tint.y, tint.z)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.add_child(art)
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)


func _add_cave_dressing() -> void:
	var detail: CaveDressing = CaveDressing.new()
	detail.roots = [
		Rect2(107, 57, 104, 118), Rect2(304, 57, 120, 163),
		Rect2(478, 57, 118, 162), Rect2(681, 57, 105, 112),
		Rect2(828, 57, 96, 89), Rect2(986, 57, 70, 83),
		Rect2(1118, 57, 71, 110), Rect2(144, 356, 120, 141),
		Rect2(275, 355, 55, 71), Rect2(384, 356, 92, 108),
		Rect2(503, 355, 74, 92), Rect2(580, 356, 109, 132),
		Rect2(745, 356, 90, 87), Rect2(1002, 455, 57, 67),
	]
	detail.moss = [
		Rect2(126, 646, 83, 20), Rect2(255, 648, 91, 17),
		Rect2(421, 597, 63, 18), Rect2(510, 595, 101, 21),
		Rect2(711, 547, 75, 18), Rect2(861, 546, 93, 19),
		Rect2(1004, 549, 52, 15), Rect2(1105, 543, 72, 20),
		Rect2(996, 432, 46, 16), Rect2(976, 312, 48, 17),
		Rect2(1009, 196, 45, 18), Rect2(530, 245, 59, 19),
		Rect2(374, 246, 81, 18), Rect2(173, 196, 78, 17),
	]
	detail.plant_tint = Color("#b3c392", 0.86)
	add_child(detail)
	detail.material = null
	var springs: Array[Vector2] = [Vector2(314, 360), Vector2(792, 360), Vector2(1124, 60)]
	CaveSeepage.add_drips(detail, springs, -10, 0)


func _build_stone() -> void:
	var occupied: Dictionary[Vector2i, bool] = {}
	for area: Rect2i in STONE:
		_add_surface(Rect2(ORIGIN + Vector2(area.position) * CELL, Vector2(area.size) * CELL))
		for x: int in range(area.position.x, area.end.x):
			for y: int in range(area.position.y, area.end.y):
				occupied[Vector2i(x, y)] = true
	var atlas: TileSetAtlasSource = TileSetAtlasSource.new()
	atlas.texture = CaveDressing.STONE_ATLAS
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
	if body != _player or _finished or _player.is_dead():
		return
	_finish("")
	_stop_level_music(1.0)
	# Room 1's white flash from the butterfly, then on to Level 3.
	await _trail.play_flash()
	# The white holds while Vesper offers her blessing.
	await BlessingMenu.ask(self, 2)
	if _active_flow != null:
		_active_flow.call_deferred(&"advance")
	elif cleared.get_connections().is_empty():
		get_tree().change_scene_to_file(LEVEL_3_SCENE_PATH)
	else:
		cleared.emit()


## Out of hearts: the white flash and Vesper's rescue (its own lines for being struck
## down), back to Level 1.
func _on_player_died() -> void:
	_finish("")
	_stop_level_music(0.8)
	LevelDeath.flash_to_rescue(self, _player, "res://levels/level_2/hit_rescue.tscn")


func _start_level_music() -> void:
	if _level_music != null:
		return
	_level_music = LevelMusic.play_for(self, LEVEL_MUSIC, &"Level2Music",
		LEVEL_MUSIC_DB, MUSIC_FADE_IN_SECONDS)


func _stop_level_music(fade_duration: float = 1.0) -> void:
	if _level_music != null:
		_level_music.stop_music(fade_duration)


func _finish(message: String) -> void:
	_finished = true
	_hint.text = message
	_player.set_controls_enabled(false)


func _build_hud() -> void:
	var ui: CanvasLayer = CanvasLayer.new()
	ui.layer = 2
	add_child(ui)
	_hint = Label.new()
	_hint.position = Vector2(345, 26)
	_hint.size = Vector2(590, 30)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Clean HUD: no text on screen while playing.
	_hint.text = ""
	_hint.visible = false
	_hint.add_theme_color_override(&"font_color", Color("#f3ddd0"))
	ui.add_child(_hint)


func _draw() -> void:
	for platform: Rect2 in PLATFORMS:
		CaveDressing.draw_stone_ledge(self, Rect2(platform.position, Vector2(platform.size.x, 26)), 3)
