extends Node2D

signal cleared

const ORI: PackedScene = preload("res://core/player/player.tscn")
const VOID_MUSIC: AudioStream = preload("res://assets/music/three_note_descent.mp3")
const CAVE_PANORAMA: Texture2D = preload("res://assets/environments/backdrops/abyss_cavern.webp")
const ABYSS_ATMOSPHERE: Shader = preload("res://levels/level_3/abyss_atmosphere.gdshader")
const CaveRoof = preload("res://levels/level_3/cave_roof.gd")
const StoneFormation = preload("res://levels/level_3/stone_formation.gd")
const ATLAS: Texture2D = preload("res://assets/environments/modular/terrain_expansion/terrain_atlas_47_256.png")
const SELECTOR: Script = preload("res://assets/environments/modular/terrain_expansion/terrain_selector.gd")
const FLOOR_SPIKES: Texture2D = preload("res://assets/environments/modular/details/spikes/stalagmites_12.png")
const SMALL_SLAB: Texture2D = preload("res://assets/environments/modular/terrain/pieces/platform_short.png")
const MEDIUM_SLAB: Texture2D = preload("res://assets/environments/modular/terrain/pieces/platform_medium.png")
const LARGE_SLAB: Texture2D = preload("res://assets/environments/modular/terrain/pieces/platform_long.png")
const CHASM_ROCK: Texture2D = preload("res://assets/environments/modular/details/rocks/rocks_09.png")
const CELL: int = 32
const ROOM_WIDTH: int = 109
const VIEW_HEIGHT: float = 720.0
const VOID_MIST_Y: float = 528.0
const VOID_DEATH_Y: float = 1200.0
const DEATH_MUSIC_LEAD_IN: float = 4.0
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
	Rect2i(45, 12, 2, 1), Rect2i(48, 11, 4, 1), Rect2i(55, 12, 1, 1),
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
const FLOOR_TRAPS: Array[Vector2] = [Vector2(25.5, 12), Vector2(46.5, 12), Vector2(71.5, 12)]
const POGO_CRYSTALS: Array[Vector2] = [Vector2(2004, 418), Vector2(1228, 418)]

@export var spawn_position: Vector2 = Vector2(3408, 416)

var _player: Player
var _camera: Camera2D
var _hint: Label
var _vitality: Label
var _hud: CanvasLayer
var _death_screen: ColorRect
var _retry_button: Button
var _void_music: AudioStreamPlayer
var _void_music_fade: Tween
var _in_void: bool = false
var _dust_texture: GradientTexture2D
var _flow: Node
var _finished: bool = false


func _ready() -> void:
	var game_flow: Node = get_node_or_null("/root/GameFlow")
	if game_flow != null and game_flow.get("current_step") != null:
		_flow = game_flow
	_add_backdrop()
	CaveRoomEffects.add_ambient_light(self)
	_build_terrain()
	_build_hud()
	_build_death_screen()
	_void_music = AudioStreamPlayer.new()
	_void_music.name = &"VoidMusic"
	_void_music.stream = VOID_MUSIC
	add_child(_void_music)
	_player = ORI.instantiate() as Player
	_player.position = spawn_position
	_player.dash_invulnerable = true
	_player.pogo_velocity = -710.0
	var health: Health = _player.get_node("Health") as Health
	health.max_health = 3
	_player.health_changed.connect(_on_health_changed)
	_player.died.connect(_on_player_died)
	add_child(_player)
	_on_health_changed(health.current, health.max_health)
	_add_camera()
	_build_hazards()
	var seal: CrystalSeal = CrystalSeal.new()
	seal.name = &"CrystalSeal"
	seal.position = Vector2(102, 80)
	seal.shattered.connect(_scatter_stone)
	add_child(seal)
	_add_trigger(Rect2(EXIT - Vector2(20, 53), Vector2(40, 52)), _on_exit_entered)


func _physics_process(_delta: float) -> void:
	_camera.position.x = _player.position.x
	_camera.offset.y = clampf(_player.position.y - VOID_MIST_Y, 0.0, CHASM_SCROLL)
	if _finished:
		return
	if _player.position.y >= VOID_DEATH_Y:
		_player.force_death()
		return
	_update_void_music(_player.position.y >= VOID_MIST_Y)
	if _player.position.x < 410.0:
		_hint.text = "Wall-jump up the pillar, then strike the crystal seal"
	elif _player.position.x < 2390.0:
		_hint.text = "Down Slash above a crystal, then Dash from the bounce"


func _update_void_music(in_void: bool) -> void:
	if in_void == _in_void:
		return
	_in_void = in_void
	if _void_music_fade != null:
		_void_music_fade.kill()
	if in_void:
		_void_music.volume_db = -9.0
		_void_music.play()
	else:
		_void_music_fade = create_tween()
		_void_music_fade.tween_property(_void_music, "volume_db", -48.0, 0.24)
		_void_music_fade.tween_callback(_void_music.stop)


func _add_backdrop() -> void:
	var material_override: ShaderMaterial = ShaderMaterial.new()
	material_override.shader = ABYSS_ATMOSPHERE
	material_override.set_shader_parameter(&"void_height", VOID_MIST_Y / VIEW_HEIGHT)
	material_override.set_shader_parameter(&"cavern_height", VIEW_HEIGHT / BACKDROP_SIZE.y)
	var backdrop: TextureRect = TextureRect.new()
	backdrop.name = &"CavernBackdrop"
	backdrop.texture = CAVE_PANORAMA
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.size = BACKDROP_SIZE
	backdrop.z_index = -20
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.material = material_override
	add_child(backdrop)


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
	atlas.texture = ATLAS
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
	CaveRoomEffects.keep_lit(roof)
	add_child(roof)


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
	var slab: Sprite2D = Sprite2D.new()
	slab.name = &"Slab"
	slab.texture = SMALL_SLAB
	if area.size.x >= 5:
		slab.texture = LARGE_SLAB
	elif area.size.x >= 3:
		slab.texture = MEDIUM_SLAB
	slab.centered = false
	var width: float = float(area.size.x * CELL)
	slab.position = Vector2(-width * 0.5, -CELL * 0.5)
	slab.scale = Vector2(width, clampf(width * 0.40, 24.0, 46.0)) / slab.texture.get_size()
	slab.modulate = Color("#d3dce0")
	body.add_child(slab)


func _build_hazards() -> void:
	for point: Vector3 in CEILING_TRAPS:
		var spike: FallingSpike = FallingSpike.new()
		spike.size_factor = point.z
		spike.position = Vector2(point.x, point.y) * CELL + Vector2(0, FallingSpike.MOUNT_OFFSET * point.z)
		spike.player = _player
		spike.void_y = VOID_DEATH_Y
		CaveRoomEffects.keep_lit(spike)
		spike.impacted.connect(_puff_dust)
		spike.released.connect(_puff_dust.bind(true))
		add_child(spike)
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
		art.modulate = Color("#9d9eab")
		CaveRoomEffects.keep_lit(art)
		trap.add_child(art)


func _add_pogo_crystal(point: Vector2) -> void:
	var crystal: Hitbox = Hitbox.new()
	crystal.position = point
	crystal.collision_layer = 16
	crystal.collision_mask = 0
	crystal.monitoring = false
	crystal.pogo_able = true
	var slash_target: CollisionShape2D = _rectangle_collider(Vector2(34, 44))
	slash_target.position.y = 11
	crystal.add_child(slash_target)
	var contact: Hitbox = Hitbox.new()
	contact.collision_layer = 0
	contact.collision_mask = 2
	contact.damage = 2
	contact.hit_while_overlapping = true
	contact.add_child(_rectangle_collider(Vector2(10, 25)))
	crystal.add_child(contact)
	CaveRoomEffects.keep_lit(crystal)
	crystal.draw.connect(_draw_pogo_stone.bind(crystal))
	add_child(crystal)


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


func _puff_dust(point: Vector2, from_roof: bool = false) -> void:
	if _dust_texture == null:
		var falloff: Gradient = Gradient.new()
		falloff.colors = PackedColorArray([Color.WHITE, Color(1.0, 1.0, 1.0, 0.0)])
		_dust_texture = GradientTexture2D.new()
		_dust_texture.width = 32
		_dust_texture.height = 32
		_dust_texture.gradient = falloff
		_dust_texture.fill = GradientTexture2D.FILL_RADIAL
		_dust_texture.fill_from = Vector2(0.5, 0.5)
		_dust_texture.fill_to = Vector2(1.0, 0.5)
	var fade: Gradient = Gradient.new()
	var density: float = 0.46 if from_roof else 0.40
	fade.colors = PackedColorArray([Color("#b3b3b3", density), Color("#838383", 0.0)])
	var dust: CPUParticles2D = CPUParticles2D.new()
	dust.name = &"RoofDust" if from_roof else &"ImpactDust"
	dust.position = point + Vector2(0, 2 if from_roof else -3)
	dust.z_index = 2
	dust.texture = _dust_texture
	dust.color_ramp = fade
	dust.emitting = false
	dust.amount = 44 if from_roof else 18
	dust.one_shot = true
	dust.lifetime = 1.24 if from_roof else 0.68
	dust.explosiveness = 0.84 if from_roof else 0.90
	dust.direction = Vector2.DOWN if from_roof else Vector2.UP
	dust.spread = 56.0 if from_roof else 75.0
	dust.gravity = Vector2(0, 85 if from_roof else -24)
	dust.initial_velocity_min = 26.0 if from_roof else 38.0
	dust.initial_velocity_max = 172.0 if from_roof else 108.0
	dust.scale_amount_min = 0.82 if from_roof else 0.45
	dust.scale_amount_max = 2.4 if from_roof else 1.15
	var expansion: Curve = Curve.new()
	expansion.add_point(Vector2(0, 0.48))
	expansion.add_point(Vector2(1, 1.0))
	dust.scale_amount_curve = expansion
	dust.finished.connect(dust.queue_free)
	CaveRoomEffects.keep_lit(dust)
	add_child(dust)
	dust.emitting = true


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
		_player.take_damage(2)


func _on_exit_entered(body: Node2D) -> void:
	if body != _player or _finished:
		return
	_finished = true
	_update_void_music(false)
	_player.set_controls_enabled(false)
	_hint.text = "Level complete" if _flow != null else "Level complete · Press Jump to replay"
	if _flow != null:
		_flow.call_deferred(&"advance")
	else:
		cleared.emit()


func _on_player_died() -> void:
	_finished = true
	_hud.hide()
	_death_screen.show()
	if _void_music_fade != null:
		_void_music_fade.kill()
	_void_music.volume_db = -9.0
	if not _void_music.playing:
		_void_music.play()
	var appearance: Tween = create_tween().set_ignore_time_scale(true)
	appearance.tween_property(_death_screen, "modulate:a", 1.0, 0.28)
	var wait: Tween = create_tween().set_ignore_time_scale(true)
	wait.tween_method(_update_retry_countdown, DEATH_MUSIC_LEAD_IN, 0.0, DEATH_MUSIC_LEAD_IN)
	wait.tween_callback(_enable_retry)


func _update_retry_countdown(seconds: float) -> void:
	_retry_button.text = "Retry in %d" % ceili(seconds)


func _enable_retry() -> void:
	_retry_button.text = "Retry · Jump"
	_retry_button.disabled = false
	_retry_button.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if not _finished or not event.is_action_pressed(&"jump") or event.is_echo():
		return
	if _player.is_dead():
		_retry_level()
	elif _flow == null:
		get_tree().reload_current_scene()


func _retry_level() -> void:
	if not _death_screen.visible or _retry_button.disabled:
		return
	_retry_button.disabled = true
	if _flow == null:
		get_tree().reload_current_scene()
	else:
		_flow.call_deferred(&"retry_current")


func _on_health_changed(current: int, maximum: int) -> void:
	_vitality.text = "VITALITY   %d / %d" % [current, maximum]


func _build_hud() -> void:
	_hud = CanvasLayer.new()
	add_child(_hud)
	_vitality = Label.new()
	_vitality.position = Vector2(70, 35)
	_hud.add_child(_vitality)
	_hint = Label.new()
	_hint.position = Vector2(300, 35)
	_hint.size.x = 680
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.text = "Level 3 · Head left and dash past the falling spikes"
	_hud.add_child(_hint)
	CaveRoomEffects.add_controls(_hud)


func _build_death_screen() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.name = &"DeathOverlay"
	layer.layer = 3
	add_child(layer)
	_death_screen = ColorRect.new()
	_death_screen.name = &"DeathScreen"
	_death_screen.color = Color("#0d0b12", 0.92)
	_death_screen.modulate.a = 0.0
	_death_screen.hide()
	layer.add_child(_death_screen)
	_death_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center: CenterContainer = CenterContainer.new()
	_death_screen.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var content: VBoxContainer = VBoxContainer.new()
	content.add_theme_constant_override(&"separation", 26)
	center.add_child(content)
	var title: Label = Label.new()
	title.text = "Ori fell"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override(&"font_size", 54)
	title.add_theme_color_override(&"font_color", Color("#efdfe2"))
	content.add_child(title)
	_retry_button = Button.new()
	_retry_button.name = &"Retry"
	_retry_button.text = "Retry in %d" % int(DEATH_MUSIC_LEAD_IN)
	_retry_button.custom_minimum_size = Vector2(220, 48)
	_retry_button.add_theme_font_size_override(&"font_size", 22)
	_retry_button.disabled = true
	_retry_button.pressed.connect(_retry_level)
	content.add_child(_retry_button)


func _draw() -> void:
	for bounds: Rect2 in [
		Rect2(185, 652, 256, 158), Rect2(708, 630, 345, 187), Rect2(1300, 658, 315, 143),
		Rect2(1995, 642, 267, 166), Rect2(2810, 656, 312, 133), Rect2(3178, 635, 222, 156),
	]:
		draw_texture_rect(CHASM_ROCK, bounds, false, Color("#414555", 0.55))
	var crown: Vector2 = EXIT - Vector2(0, 34)
	var glow: Color = Color("#b9aac9")
	draw_rect(Rect2(crown - Vector2(18, 0), Vector2(36, 34)), Color("#22232e"))
	draw_arc(crown, 18.0, PI, TAU, 24, glow, 2.5, true)
	for side: float in [-1.0, 1.0]:
		var offset: Vector2 = Vector2(side * 18.0, 0)
		draw_line(crown + offset, EXIT + offset, glow, 2.5, true)
	draw_circle(crown + Vector2(0, 9), 4.5, glow, true, -1.0, true)
