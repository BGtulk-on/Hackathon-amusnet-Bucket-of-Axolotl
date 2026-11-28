extends Node2D

signal opening_trial_ended(won: bool)

enum Difficulty { ECLIPSE, CATACLYSM }

const ECLIPSE_SANCTUARY: Texture2D = preload("res://assets/environments/backdrops/eclipse_sanctuary.webp")
const FLOOR_TILE: Texture2D = preload("res://assets/environments/modular/terrain_expansion/tiles/floor_top.png")
const FLOOR_LEFT: Texture2D = preload("res://assets/environments/modular/terrain_expansion/tiles/outer_corner_top_left.png")
const FLOOR_RIGHT: Texture2D = preload("res://assets/environments/modular/terrain_expansion/tiles/outer_corner_top_right.png")
const LEDGE_BLOCK: Texture2D = preload("res://assets/environments/modular/terrain_expansion/tiles/isolated_stone_block.png")
const LEDGE_TILE: Texture2D = preload("res://assets/environments/modular/terrain_expansion/tiles/platform_top_bottom.png")
const LEDGE_LEFT: Texture2D = preload("res://assets/environments/modular/terrain_expansion/tiles/platform_cap_left.png")
const LEDGE_RIGHT: Texture2D = preload("res://assets/environments/modular/terrain_expansion/tiles/platform_cap_right.png")
const CEILING_TILE: Texture2D = preload("res://assets/environments/modular/terrain_expansion/tiles/ceiling_bottom.png")
const SCONCE: Script = preload("res://combat/arena/chamber_sconce.gd")
const BACK_STONE: Texture2D = preload("res://assets/environments/modular/terrain_expansion/tiles/stone_fill.png")
const FLASHBACK_SHADER: Shader = preload("res://combat/arena/flashback.gdshader")
const FLASHBACK_TIME: float = 4.0
const TRIAL_DIRECT_DAMAGE_SCALE: float = 0.5
const BACK_ARCH: Texture2D = preload("res://assets/environments/modular/details/architecture/ruined_arch.png")
const VINE_SHORT: Texture2D = preload("res://assets/environments/modular/details/foliage/hanging_vine_06.png")
const MOSS: Texture2D = preload("res://assets/environments/modular/details/foliage/moss_patch_24.png")
const ROCKS: Texture2D = preload("res://assets/environments/modular/details/rocks/rocks_06.png")
const WALL_LEFT: Texture2D = preload("res://assets/environments/modular/terrain_expansion/tiles/wall_right.png")
const WALL_RIGHT: Texture2D = preload("res://assets/environments/modular/terrain_expansion/tiles/wall_left.png")
const VINES: Texture2D = preload("res://assets/environments/modular/details/foliage/hanging_vine_03.png")
const MUSHROOM: Texture2D = preload("res://assets/environments/modular/details/mushrooms/glowing_mushroom_43.png")

const PRACTICE_PLAYER: Script = preload("res://combat/arena/practice_player.gd")
const PRACTICE_ENEMY: PackedScene = preload("res://combat/enemy/ash_crawler.tscn")
const SOLIDS: Array[Rect2] = [
	Rect2(0, 620, 1280, 100),
	Rect2(0, 50, 37, 670),
	Rect2(1243, 50, 37, 670),
	Rect2(0, 0, 1280, 50),
]
const FLOOR_EDGES: Array[float] = [0.0, 185.0, 339.0, 493.0, 787.0, 941.0, 1095.0, 1280.0]
const BREAKABLE_FLOOR: Array[int] = [1, 2, 4, 5]
const BREAKABLE_ISLANDS: Array[int] = [0, 1, 3, 4, 5, 6]
const COLLAPSE_WARNING: float = 1.20
const LIFT_POSITIONS: Array[Vector2] = [Vector2(235, 573), Vector2(1045, 573)]
const BELL_POSITION: Vector2 = Vector2(640, 224)
const UPPER_ISLAND_TRIM: float = 37.0
const ISLANDS: Array[Rect2] = [
	Rect2(272, 498, 148, 16), Rect2(445, 387, 112, 16),
	Rect2(590, 258, 100, 16),
	Rect2(723, 387, 112, 16), Rect2(860, 498, 148, 16),
]

@export var difficulty: Difficulty = Difficulty.ECLIPSE
@export var cinematic_intro: bool = true
@export var opening_trial: bool = false
@export var boss_scene: PackedScene
@export var player_scene: PackedScene = preload("res://core/player/player.tscn")
@export var boss_health: int = 24
@export var challenge_mode: bool = true
@export var has_spear: bool = false
@export var practice_enemy: bool = false

var _boss: Eclipse
var _player: Node2D
var _enemy: Node2D
var _practice_hud: Label
var _boss_hp: ProgressBar
var _player_hp: ProgressBar
var _status: Label
var _echo_status: Label
var _finished: bool = false
var _opening_cinematic: bool = false
var _hud: CanvasLayer
var _layout_scale: float = 1.0
var _previous_canvas: Vector2i
var _islands: Array[Rect2] = []
var _island_bodies: Array[StaticBody2D] = []
var _floor_bodies: Array[StaticBody2D] = []
var _floor_art: Array[Node2D] = []
var _remaining_islands: Array[int] = []
var _remaining_floor: Array[int] = []
var _marked_island: int = -1
var _marked_floor: int = -1
var _collapse_timer: float = 4.0
var _collapse_warning: bool = false
var _collapse_status: Label
var _interaction_hint: Label
var _lifts: Array[ChamberLift] = []
var _bell_rung: bool = false
var _bell_pulse: float = 0.0
var _debris: Array[Rect2] = []
var _debris_time: float = 0.0


func _ready() -> void:
	if difficulty == Difficulty.CATACLYSM:
		challenge_mode = true
	_layout_scale = 1.5 if challenge_mode else 1.0
	if challenge_mode:
		_previous_canvas = get_window().content_scale_size
		get_window().content_scale_size = Vector2i(1920, 1080)
	_add_background()
	_add_cave_dressing()
	for index: int in range(1, SOLIDS.size()):
		_add_surface(_scale_rect(SOLIDS[index]), false)
	_islands.assign(ISLANDS)
	if challenge_mode:
		# Keep the inward edges clear of the widest part of the body and the player capsule.
		_islands[1].size.x -= UPPER_ISLAND_TRIM
		_islands[3].position.x += UPPER_ISLAND_TRIM
		_islands[3].size.x -= UPPER_ISLAND_TRIM
		_islands.append_array([Rect2(95, 561, 92, 14), Rect2(1093, 561, 92, 14)])
	if difficulty == Difficulty.CATACLYSM:
		_islands.append_array([Rect2(318, 511, 86, 14), Rect2(876, 511, 86, 14),
			Rect2(482, 390, 38, 10), Rect2(760, 390, 38, 10)])
	for island: Rect2 in _islands:
		_island_bodies.append(_add_surface(_scale_rect(island), true))
	if difficulty == Difficulty.CATACLYSM:
		_remaining_floor.assign(BREAKABLE_FLOOR)
		_remaining_islands.assign(BREAKABLE_ISLANDS)
		_remaining_floor.shuffle()
		_remaining_islands.shuffle()
		for index: int in range(FLOOR_EDGES.size() - 1):
			var tile: Rect2 = _scale_rect(_floor_tile(index))
			_floor_bodies.append(_add_surface(tile, false))
			_floor_art.append(_add_foreground(tile))
	else:
		_add_surface(_scale_rect(SOLIDS[0]), false)
		_add_foreground(_scale_rect(SOLIDS[0]))
	if challenge_mode:
		for anchor: Vector2 in LIFT_POSITIONS:
			var lift: ChamberLift = ChamberLift.new()
			lift.layout_scale = _layout_scale
			lift.position = anchor * _layout_scale
			add_child(lift)
			_lifts.append(lift)
	for x: float in [402.0, 878.0]:
		var sconce: Node2D = SCONCE.new()
		sconce.position = Vector2(x, 298.0) * _layout_scale
		sconce.scale = Vector2.ONE * _layout_scale
		add_child(sconce)
	_setup_hud()
	_player = player_scene.instantiate() as Node2D if player_scene != null else PRACTICE_PLAYER.new()
	_player.position = Vector2(186, 580) * _layout_scale
	if _player is Player:
		_setup_ori(_player as Player)
	elif player_scene == null:
		_player.set(&"movement_scale", _layout_scale)
		_player.scale = Vector2.ONE * _layout_scale
	_player.connect(&"health_changed", _on_player_health)
	_player.connect(&"died", _on_player_died)
	if _player.has_signal(&"echo_changed"):
		_player.connect(&"echo_changed", _on_echo_changed)
	add_child(_player)
	if _player is ArenaOri:
		var hp: Health = _player.get_node("Health")
		_on_player_health(hp.current, hp.max_health)

	_boss = boss_scene.instantiate() as Eclipse
	_boss.position = Vector2(640, 620) * _layout_scale
	_boss.scale = Vector2.ONE * _layout_scale
	_boss.challenge_mode = challenge_mode
	_boss.cataclysm = difficulty == Difficulty.CATACLYSM
	if opening_trial:
		_boss.direct_damage_scale = TRIAL_DIRECT_DAMAGE_SCALE
	_boss.start_automatically = false
	_boss.health_changed.connect(_on_boss_health)
	_boss.died.connect(_on_boss_died)
	_boss.phase_changed.connect(_on_phase_changed)
	_boss.weak_point_sealed.connect(_on_weak_point_sealed)
	_boss.weak_point_reopened.connect(_on_weak_point_reopened)
	_apply_consequences()
	add_child(_boss)
	if cinematic_intro:
		_play_flashback()
	else:
		_boss.start_intro()

	if practice_enemy:
		_enemy = PRACTICE_ENEMY.instantiate() as Node2D
		_enemy.position = Vector2(1020, 600) * _layout_scale
		add_child(_enemy)


func _setup_ori(ori: Player) -> void:
	ori.set_script(ArenaOri)
	ori.scale = Vector2.ONE * _layout_scale
	ori.collision_mask |= 4
	ori.speed = 285.0 * _layout_scale
	ori.jump_velocity = -585.0 * _layout_scale
	ori.gravity = 1050.0 * _layout_scale
	ori.max_fall_speed *= _layout_scale
	ori.dash_speed *= _layout_scale
	ori.pogo_velocity *= _layout_scale
	ori.dash_invulnerable = true
	var hp: Health = ori.get_node("Health")
	hp.max_health = 6
	var interaction: InputEventKey = InputEventKey.new()
	interaction.physical_keycode = KEY_G
	if not InputMap.has_action(&"interact"):
		InputMap.add_action(&"interact")
	if not InputMap.action_has_event(&"interact", interaction):
		InputMap.action_add_event(&"interact", interaction)


func _player_center() -> Vector2:
	if _player is ArenaOri:
		return (_player as ArenaOri).combat_center()
	return _player.global_position


func _exit_tree() -> void:
	if challenge_mode:
		get_window().content_scale_size = _previous_canvas


func _scale_rect(rect: Rect2) -> Rect2:
	return Rect2(rect.position * _layout_scale, rect.size * _layout_scale)


func _unhandled_input(event: InputEvent) -> void:
	if _opening_cinematic:
		return
	var interact: bool = event.is_action_pressed(&"interact")
	if _finished and (interact or event.is_action_pressed(&"jump")):
		if opening_trial or (is_in_group(&"campaign_arena") and _boss.current_health == 0):
			return
		if get_tree().current_scene == self:
			get_tree().reload_current_scene()
		return
	if _finished or not challenge_mode or not interact:
		return
	for lift: ChamberLift in _lifts:
		if is_instance_valid(lift) and lift.can_board(_player_center()):
			lift.depart()
			get_viewport().set_input_as_handled()
			return
	if _can_ring_bell() and _boss.arm_bell_opening():
		_bell_rung = true
		var pulse: Tween = create_tween()
		pulse.tween_method(func(strength: float) -> void:
			_bell_pulse = strength
			queue_redraw(), 1.0, 0.0, 0.72)
		get_viewport().set_input_as_handled()


func _can_ring_bell() -> bool:
	var offset: Vector2 = to_local(_player_center()) / _layout_scale - BELL_POSITION
	return not _bell_rung and absf(offset.x) < 30.0 and absf(offset.y) < 25.0


func _update_interaction_hint() -> void:
	if _finished:
		_interaction_hint.text = ""
		return
	for lift: ChamberLift in _lifts:
		if is_instance_valid(lift) and lift.can_board(_player_center()):
			_interaction_hint.text = "R   Move the lift" if player_scene == null else "G   Move the lift"
			return
	if _can_ring_bell():
		_interaction_hint.text = "R   Ring the ritual bell" if player_scene == null else "G   Ring the ritual bell"
	elif _boss.has_bell_opening():
		_interaction_hint.text = "Ritual bell · next opening lasts longer"
	else:
		_interaction_hint.text = ""


func _apply_consequences() -> void:
	_boss.configure(has_spear, boss_health)


func _physics_process(delta: float) -> void:
	if _opening_cinematic:
		return
	if _interaction_hint != null:
		_update_interaction_hint()
	if difficulty != Difficulty.CATACLYSM:
		return
	if _debris_time > 0.0:
		_debris_time = maxf(0.0, _debris_time - delta)
		queue_redraw()
	if _finished:
		return
	if _player.position.y > 674.0 * _layout_scale:
		_player.call(&"force_death")
		return
	_collapse_timer -= delta
	if _collapse_timer > 0.0:
		return
	if _collapse_warning:
		_break_marked_terrain()
	elif not _remaining_islands.is_empty():
		_warn_terrain_break()


func _floor_tile(index: int) -> Rect2:
	var left: float = FLOOR_EDGES[index]
	return Rect2(left, SOLIDS[0].position.y, FLOOR_EDGES[index + 1] - left, SOLIDS[0].size.y)


func _warn_terrain_break() -> void:
	_marked_island = _remaining_islands.pop_back()
	if not _remaining_floor.is_empty():
		_marked_floor = _remaining_floor.pop_back()
		if _marked_floor in [1, 5]:
			var lift_index: int = 0 if _marked_floor == 1 else 1
			_lifts[lift_index].modulate = Color(1.45, 0.63, 0.57)
	_collapse_warning = true
	_collapse_timer = COLLAPSE_WARNING
	_collapse_status.text = "Marked terrain is collapsing"
	queue_redraw()


func _break_marked_terrain() -> void:
	_debris.assign([_islands[_marked_island]])
	_debris_time = 0.64
	_island_bodies[_marked_island].queue_free()
	_island_bodies[_marked_island] = null
	if _marked_floor >= 0:
		_debris.append(_floor_tile(_marked_floor))
		_floor_bodies[_marked_floor].queue_free()
		_floor_bodies[_marked_floor] = null
		_floor_art[_marked_floor].queue_free()
		_floor_art[_marked_floor] = null
		if _marked_floor in [1, 5]:
			var lift_index: int = 0 if _marked_floor == 1 else 1
			var lift: ChamberLift = _lifts[lift_index]
			var stone: Rect2 = Rect2(lift.position / _layout_scale - Vector2(32, 0), Vector2(64, 13))
			_debris.append(stone)
			lift.queue_free()
			_lifts[lift_index] = null
	for debris: Rect2 in _debris:
		var lip: Vector2 = Vector2(debris.get_center().x, debris.position.y) * _layout_scale
		CombatBurst.spawn(self, to_global(lip), Color("#dc9774"),
			debris.size.x * 0.55 * _layout_scale, 0.88, true)
	_marked_island = -1
	_marked_floor = -1
	_collapse_warning = false
	_collapse_timer = 3.9 if _boss.is_desperate() else 5.3
	_collapse_status.text = ""
	queue_redraw()


func _switch_difficulty(path: String) -> void:
	get_tree().change_scene_to_file(path)


func _add_surface(rect: Rect2, one_way: bool) -> StaticBody2D:
	var surface: StaticBody2D = StaticBody2D.new()
	surface.position = rect.get_center()
	surface.collision_mask = 0
	var collider: CollisionShape2D = CollisionShape2D.new()
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = rect.size
	collider.shape = shape
	collider.one_way_collision = one_way
	surface.add_child(collider)
	add_child(surface)
	return surface


func _add_foreground(bounds: Rect2) -> Node2D:
	var ground: Node2D = Node2D.new()
	ground.position = bounds.position
	ground.z_index = 4
	add_child(ground)
	var columns: int = maxi(2, roundi(bounds.size.x / (94.0 * _layout_scale)))
	var width: float = bounds.size.x / columns
	for index: int in range(columns):
		var tile: Sprite2D = Sprite2D.new()
		tile.texture = FLOOR_TILE
		if index == 0:
			tile.texture = FLOOR_LEFT
		elif index == columns - 1:
			tile.texture = FLOOR_RIGHT
		tile.centered = false
		tile.region_enabled = true
		tile.region_rect = Rect2(0, 3, 256, 253)
		tile.scale = Vector2(width, bounds.size.y) / tile.region_rect.size
		tile.position.x = width * index
		tile.modulate = Color(1.22, 1.20, 1.32)
		ground.add_child(tile)
	var edge: Line2D = Line2D.new()
	edge.points = PackedVector2Array([Vector2.ZERO, Vector2(bounds.size.x, 0)])
	edge.width = 1.5 * _layout_scale
	edge.default_color = Color("#a397a5", 0.65)
	ground.add_child(edge)
	if bounds.position.x < 1.0 or bounds.end.x > 1279.0 * _layout_scale:
		var detail: Sprite2D = Sprite2D.new()
		detail.texture = ROCKS
		detail.scale = Vector2.ONE * (48.0 * _layout_scale / ROCKS.get_width())
		detail.position = Vector2(bounds.size.x - 72.0 * _layout_scale, 21.0 * _layout_scale)
		if bounds.position.x < 1.0:
			detail.position.x = 62.0 * _layout_scale
		detail.modulate = Color("#a598a6", 0.85)
		ground.add_child(detail)
	return ground


func _play_flashback() -> void:
	_opening_cinematic = true
	_player.call(&"set_controls_enabled", false)
	_hud.hide()
	var layer: CanvasLayer = CanvasLayer.new()
	layer.name = "StartFlashback"
	layer.layer = 1
	add_child(layer)

	var effect: ColorRect = _add_screen_rect(layer)
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = FLASHBACK_SHADER
	effect.material = material
	var tween: Tween = layer.create_tween()
	tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_method(func(progress: float) -> void:
		material.set_shader_parameter(&"progress", progress), 0.0, 1.0, FLASHBACK_TIME)
	tween.tween_callback(layer.queue_free)
	tween.tween_callback(_finish_flashback)


func _play_defeat_memory() -> void:
	_hud.hide()
	var layer: CanvasLayer = CanvasLayer.new()
	layer.name = &"DefeatMemory"
	layer.layer = 10
	add_child(layer)

	var recollection: ColorRect = _add_screen_rect(layer)
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = FLASHBACK_SHADER
	material.set_shader_parameter(&"progress", 0.60)
	recollection.material = material
	var flash: ColorRect = _add_screen_rect(layer)
	flash.color = Color("#f7f8ff")

	var tween: Tween = layer.create_tween().set_ignore_time_scale(true)
	tween.tween_property(flash, "color:a", 0.0, 0.36)
	tween.parallel().tween_method(
		func(progress: float) -> void: material.set_shader_parameter(&"progress", progress),
		0.60, 0.16, 1.30)
	tween.tween_callback(func() -> void: flash.color = Color(0.0, 0.0, 0.0, 0.0))
	tween.tween_property(flash, "color:a", 1.0, 0.26)
	await tween.finished
	if opening_trial_ended.get_connections().is_empty():
		_add_label(layer, Vector2(365, 325), Vector2(550, 70), "The memory fades", 24)
	opening_trial_ended.emit(false)


func _add_screen_rect(layer: CanvasLayer) -> ColorRect:
	var overlay: ColorRect = ColorRect.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return overlay


func _finish_flashback() -> void:
	_opening_cinematic = false
	_hud.show()
	_player.call(&"set_controls_enabled", true)
	_boss.start_intro()


func _setup_hud() -> void:
	_hud = CanvasLayer.new()
	var overlay: CanvasLayer = _hud
	overlay.layer = 2
	add_child(overlay)
	_player_hp = _add_meter(overlay, Vector2(44, 51), 160.0, Color("#7eb5a6"))
	_boss_hp = _add_meter(overlay, Vector2(420, 51), 440.0, Color("#bc5975"))
	_add_label(overlay, Vector2(44, 24), Vector2(160, 26), "VITALITY", 14)
	var title: String = "CATACLYSM" if difficulty == Difficulty.CATACLYSM else "ECLIPSE"
	_add_label(overlay, Vector2(420, 17), Vector2(440, 30), title, 23)
	_status = _add_label(overlay, Vector2(400, 66), Vector2(480, 28), "", 16)
	if difficulty == Difficulty.CATACLYSM:
		_collapse_status = _add_label(overlay, Vector2(400, 94), Vector2(480, 28), "", 16)
		_collapse_status.add_theme_color_override(&"font_color", Color("#ffb19b"))
	if opening_trial:
		_add_label(overlay, Vector2(335, 94), Vector2(610, 26), "One attempt · Direct strikes deal half damage", 15)
	if challenge_mode and not opening_trial:
		var button: Button = Button.new()
		var cataclysm: bool = difficulty == Difficulty.CATACLYSM
		button.text = "I · Eclipse" if cataclysm else "II · Cataclysm"
		button.position = Vector2(1065, 26) * _layout_scale
		button.custom_minimum_size = Vector2(165, 36) * _layout_scale
		button.add_theme_font_size_override(&"font_size", 23)
		button.focus_mode = Control.FOCUS_NONE
		button.add_to_group(&"arena_difficulty_picker")
		var path: String = "res://combat/arena/arena.tscn" if cataclysm else "res://combat/arena/cataclysm.tscn"
		button.pressed.connect(_switch_difficulty.bind(path))
		overlay.add_child(button)
	if challenge_mode:
		_interaction_hint = _add_label(overlay, Vector2(395, 625), Vector2(490, 29), "", 16)
		_interaction_hint.add_theme_color_override(&"font_color", Color("#ffe2a8"))
	_echo_status = _add_label(overlay, Vector2(44, 70), Vector2(290, 46),
		"Dash through a hit to charge Echo", 13)
	var controls: String = "A / D  Move     Space  Jump     Left click  Strike     Shift  Dash"
	if player_scene != null:
		controls = "A / D  Move     %s  Jump     %s  Strike     %s  Down Slash     %s  Dash" % [
			CaveRoomEffects.bindings(&"jump"), CaveRoomEffects.bindings(&"attack"),
			CaveRoomEffects.bindings(&"attack_down"), CaveRoomEffects.bindings(&"dash"),
		]
	_practice_hud = _add_label(overlay, Vector2(220, 658), Vector2(840, 36), controls, 18)


func _add_meter(parent: Node, point: Vector2, width: float, color: Color) -> ProgressBar:
	var meter: ProgressBar = ProgressBar.new()
	var fill: StyleBoxFlat = StyleBoxFlat.new()
	var background: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = color
	background.bg_color = Color("#392d47")
	meter.add_theme_stylebox_override(&"fill", fill)
	meter.add_theme_stylebox_override(&"background", background)
	meter.show_percentage = false
	meter.position = point * _layout_scale
	meter.size = Vector2(width, 10) * _layout_scale
	parent.add_child(meter)
	return meter


func _add_label(parent: Node, point: Vector2, dimensions: Vector2, caption: String,
		font_size: int) -> Label:
	var label: Label = Label.new()
	label.position = point * _layout_scale
	label.size = dimensions * _layout_scale
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", roundi(font_size * _layout_scale))
	label.add_theme_color_override(&"font_color", Color("#f2d9c7"))
	label.text = caption
	parent.add_child(label)
	return label


func _on_boss_health(current: int, maximum: int) -> void:
	_boss_hp.max_value = maximum
	_boss_hp.value = current


func _on_player_health(current: int, maximum: int) -> void:
	_player_hp.max_value = maximum
	if current < _player_hp.value:
		CombatBurst.spawn(self, _player.global_position, Color("#e6a2ac"), 39.0 * _layout_scale, 0.36)
	_player_hp.value = current


func _on_phase_changed(phase: int) -> void:
	if _finished:
		return
	match phase:
		Eclipse.Phase.JAB_WINDUP:
			_status.text = "Two thrusts incoming" if _boss.has_follow_up() else "Dodge the marked line"
		Eclipse.Phase.FEINT:
			_status.text = "Feint · watch for the real line"
		Eclipse.Phase.PINCER_WINDUP, Eclipse.Phase.PINCER:
			_status.text = "Pincer · clear the crossing tentacles"
		Eclipse.Phase.ECHO_WINDUP:
			_status.text = "Dodge the second thrust"
		Eclipse.Phase.FAULT_WINDUP:
			_status.text = "Jump over the burrowing tentacle"
		Eclipse.Phase.RIFT_WINDUP, Eclipse.Phase.RIFT:
			_status.text = "Rift Rain · dodge the summoned tentacles"
		Eclipse.Phase.SWEEP_WINDUP, Eclipse.Phase.SWEEP:
			_status.text = "Crosslash · change height between tentacle sweeps"
		Eclipse.Phase.RECOVER:
			_status.text = "%s exposed" % _boss.weak_point_name()
		Eclipse.Phase.CAST, Eclipse.Phase.ORB:
			if _boss.is_delayed_cast():
				_status.text = "Delayed orb · strike while it charges or on approach"
			else:
				_status.text = "Strike the orb to send it back"
		Eclipse.Phase.STAGGERED:
			_status.text = "Staggered · %s exposed" % _boss.weak_point_name().to_lower()
			CombatBurst.spawn(self, _boss.crown_position(), Color("#ffd591"), 94.0 * _layout_scale, 0.72)
		_:
			_status.text = ""


func _on_echo_changed(charged: bool) -> void:
	if _echo_status != null:
		var guide: String = "Echo · S + click to rupture · W + Shift to rise" if player_scene == null \
			else "Echo · Down + %s to rupture · Up + %s to rise" % [
				CaveRoomEffects.bindings(&"attack"), CaveRoomEffects.bindings(&"dash"),
			]
		_echo_status.text = guide if charged else "Dash through a hit to charge Echo"


func _on_weak_point_reopened() -> void:
	if not _finished:
		_status.text = "Echo rupture · %s exposed" % _boss.weak_point_name().to_lower()
		CombatBurst.spawn(self, _boss.weak_point_position(), Color("#9be6ef"), 57.0 * _layout_scale, 0.56)


func _on_weak_point_sealed() -> void:
	if not _finished:
		_status.text = "%s sealed" % _boss.weak_point_name()
		CombatBurst.spawn(self, _boss.weak_point_position(), Color("#ffcf89"), 52.0 * _layout_scale, 0.40)
		var strained: String = _boss.strained_limb_name()
		if not strained.is_empty():
			_status.text += " · " + strained


func _on_player_died() -> void:
	if _finished:
		return
	_finished = true
	_boss.stop_attacks()
	if opening_trial:
		_play_defeat_memory.call_deferred()
		return
	_status.text = "You fell"
	if _practice_hud != null:
		_practice_hud.text = "Press R to retry" if player_scene == null else "Press Jump to retry"


func _on_boss_died() -> void:
	if _finished:
		return
	_finished = true
	if is_instance_valid(_enemy):
		_enemy.queue_free()
	_player.call(&"set_controls_enabled", false)
	_status.text = "Cataclysm defeated" if difficulty == Difficulty.CATACLYSM else "Eclipse defeated"
	CombatBurst.spawn(self, _boss.crown_position(), Color("#f4cf9b"), 148.0 * _layout_scale, 1.24)
	CombatBurst.spawn(self, _boss.global_position - Vector2(0, 55 * _layout_scale),
		Color("#a786ab"), 138.0 * _layout_scale, 1.08, true)
	if opening_trial:
		_practice_hud.text = "A blessing altar awaits in the cavern"
		await get_tree().create_timer(1.35, true, false, true).timeout
		opening_trial_ended.emit(true)
		return
	if _practice_hud != null:
		if is_in_group(&"campaign_arena"):
			_practice_hud.text = "Run complete" if difficulty == Difficulty.CATACLYSM else "Continuing to Room 1"
		else:
			_practice_hud.text = "Press R to fight again" if player_scene == null else "Press Jump to fight again"
	var flow: Node = get_node_or_null("/root/GameFlow")
	if flow != null and flow.get("current_step") != null:
		flow.call_deferred(&"advance")


func _add_background() -> void:
	var backdrop: ColorRect = ColorRect.new()
	backdrop.name = &"Background"
	backdrop.size = Vector2(1280, 720) * _layout_scale
	backdrop.z_index = -10
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tint: Vector3 = Vector3(0.79, 0.83, 0.92)
	if difficulty == Difficulty.CATACLYSM:
		tint = Vector3(0.88, 0.76, 0.92)
	CaveDressing.set_backdrop(backdrop, ECLIPSE_SANCTUARY, tint)
	add_child(backdrop)


func _add_cave_dressing() -> void:
	var detail: CaveDressing = CaveDressing.new()
	detail.scale = Vector2.ONE * _layout_scale
	detail.stone_tint = Color("#94a4b4", 0.75)
	detail.mushroom_tint = Color("#e4bd7c")
	detail.pillars = [
		Rect2(67, 389, 76, 228), Rect2(143, 337, 114, 281), Rect2(318, 426, 59, 192),
		Rect2(914, 433, 67, 185), Rect2(1047, 337, 107, 281), Rect2(1163, 419, 79, 199),
	]
	detail.roots = [
		Rect2(38, 49, 88, 130), Rect2(145, 49, 118, 170), Rect2(275, 49, 93, 157),
		Rect2(363, 49, 121, 120), Rect2(533, 49, 69, 78), Rect2(701, 49, 92, 100),
		Rect2(836, 49, 106, 124), Rect2(933, 49, 118, 165), Rect2(1101, 49, 137, 184),
	]
	detail.rubble = [
		Rect2(41, 587, 73, 33), Rect2(101, 594, 57, 26), Rect2(187, 591, 85, 29),
		Rect2(300, 593, 94, 27), Rect2(886, 585, 108, 35), Rect2(1008, 590, 88, 30),
		Rect2(1111, 594, 63, 26), Rect2(1175, 582, 65, 38),
	]
	detail.moss = [
		Rect2(43, 602, 86, 18), Rect2(122, 607, 64, 14),
		Rect2(1100, 606, 64, 15), Rect2(1164, 601, 78, 20),
	]
	detail.mushrooms = [
		Vector3(59, 620, 18), Vector3(111, 620, 24), Vector3(148, 620, 13),
		Vector3(163, 561, 19), Vector3(201, 346, 17), Vector3(355, 601, 16),
		Vector3(929, 594, 17), Vector3(1105, 346, 17), Vector3(1164, 561, 20),
		Vector3(1139, 620, 16), Vector3(1196, 620, 25), Vector3(1230, 620, 12),
	]
	add_child(detail)


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * _layout_scale)
	# A subdued halo keeps Eclipse visible against the chamber's dark interior.
	for ring: int in range(18):
		var radius: float = 278.0 - ring * 11.0
		draw_circle(Vector2(640, 349), radius, Color("#a36388", 0.016), true, -1.0, true)
	for index: int in range(44):
		var point: Vector2 = Vector2(55 + fposmod(index * 193.7, 1170.0),
			92 + fposmod(index * 83.3, 490.0))
		draw_circle(point, 0.65 + float(index % 3) * 0.32, Color("#a58d99", 0.16), true, -1.0, true)
	_draw_chamber_details()
	_draw_eclipse_relief()
	_draw_chamber_frame()
	if challenge_mode:
		_draw_chamber_interactables()
	for index: int in range(_islands.size()):
		if not is_instance_valid(_island_bodies[index]):
			continue
		# The narrow survivors sit just below the original upper ledges.
		if (index == 9 and is_instance_valid(_island_bodies[1])) \
				or (index == 10 and is_instance_valid(_island_bodies[3])):
			continue
		_draw_island(_islands[index], index)
	if difficulty == Difficulty.CATACLYSM:
		draw_rect(Rect2(37, 620, 1206, 100), Color("#170d19"))
		for band: int in range(4):
			draw_rect(Rect2(37, 620 + band * 25, 1206, 25),
				Color("#b93927", float(band + 1) * 0.07))
	if _debris_time > 0.0:
		_draw_debris()
	if _collapse_warning:
		_draw_break_warning(_islands[_marked_island])
		if _marked_floor >= 0:
			_draw_break_warning(_floor_tile(_marked_floor))


func _draw_chamber_details() -> void:
	for side: float in [-1.0, 1.0]:
		var x: float = 640.0 + side * 398.0
		var recess: Rect2 = Rect2(x - 100.0, 186.0, 200.0, 355.0)
		draw_texture_rect(BACK_ARCH, recess, false, Color("#665c72", 0.46))
		for course: int in range(5):
			var y: float = 303.0 + course * 37.0
			var reach: float = 64.0 - course * 6.0
			draw_line(Vector2(x - reach, y), Vector2(x + reach, y),
				Color("#594759", 0.18), 1.0)
		var fringe_x: float = 640.0 + side * 505.0 - 34.0
		draw_texture_rect(VINE_SHORT, Rect2(fringe_x, 49.0, 68.0, 93.0), false,
			Color("#777869", 0.74))

func _draw_eclipse_relief() -> void:
	var center: Vector2 = Vector2(640.0, 300.0)
	var vault: PackedVector2Array = PackedVector2Array([Vector2(457, 617), Vector2(457, 299)])
	for index: int in range(29):
		var angle: float = lerpf(PI, TAU, float(index) / 28.0)
		var curve: Vector2 = Vector2(cos(angle) * 182.0, sin(angle) * 185.0)
		vault.append(center + curve)
	vault.append(Vector2(823, 617))
	var uvs: PackedVector2Array = PackedVector2Array()
	for point: Vector2 in vault:
		uvs.append(Vector2((point.x - 457.0) / 366.0, (point.y - 115.0) / 502.0))
	draw_polygon(vault, PackedColorArray([Color("#7b6573")]), uvs, BACK_STONE)
	draw_polyline(vault, Color("#574553", 0.77), 2.0, true)

	for side: float in [-1.0, 1.0]:
		var x: float = center.x + side * 183.0
		draw_texture_rect(BACK_STONE, Rect2(x - 14, 303, 28, 302), false, Color("#675864"))
		draw_line(Vector2(x + side * 11, 304), Vector2(x + side * 11, 605),
			Color("#857068", 0.42), 1.5, true)
		for y: float in [312.0, 579.0, 597.0]:
			draw_line(Vector2(x - 16, y), Vector2(x + 16, y),
				Color("#6d5352", 0.61), 3.0, true)

	var seal: Vector2 = Vector2(640.0, 210.0)
	draw_circle(seal, 37.0, Color("#140e19", 0.71), true, -1.0, true)
	draw_arc(seal, 43.0, 0.0, TAU, 64, Color("#946f60", 0.59), 2.0, true)
	draw_arc(seal, 34.0, 0.0, TAU, 64, Color("#ab8166", 0.65), 3.0, true)
	draw_circle(seal + Vector2(6, -2), 30.0, Color("#342636"), true, -1.0, true)
	for index: int in range(16):
		var direction: Vector2 = Vector2.from_angle(float(index) * TAU / 16.0)
		draw_line(seal + direction * 47.0, seal + direction * 52.0,
			Color("#ac846b", 0.45), 1.5, true)
	for radius: float in [199.0, 213.0]:
		draw_arc(center, radius, PI * 1.12, PI * 1.88, 40, Color("#ad7b86", 0.20), 1.5, true)
	for index: int in range(9):
		var direction: Vector2 = Vector2.from_angle(PI * (1.17 + index * 0.0825))
		draw_line(center + direction * 202.0, center + direction * 210.0,
			Color("#ad7b86", 0.25), 2.0, true)


func _draw_chamber_interactables() -> void:
	for index: int in range(LIFT_POSITIONS.size()):
		if not is_instance_valid(_lifts[index]):
			continue
		var anchor: Vector2 = LIFT_POSITIONS[index]
		var crown: Vector2 = anchor - Vector2(0, ChamberLift.TRAVEL + 12.0)
		for offset: float in [-26.0, 26.0]:
			draw_line(crown + Vector2(offset, 0), anchor + Vector2(offset, 13),
				Color("#897066", 0.42), 2.0, true)
			for y: int in range(8):
				var link: Vector2 = crown + Vector2(offset, 8 + y * 23)
				draw_arc(link, 3.5, 0.0, TAU, 12, Color("#9f8073", 0.36), 1.0, true)
		draw_line(crown + Vector2(-32, 0), crown + Vector2(32, 0),
			Color("#a98568", 0.65), 4.0, true)

	if _bell_pulse > 0.0:
		var radius: float = lerpf(63.0, 12.0, _bell_pulse)
		draw_arc(BELL_POSITION, radius, 0.0, TAU, 40,
			Color("#e4b981", _bell_pulse * 0.75), 2.0, true)
	var bronze: Color = Color("#68524a") if _bell_rung else Color("#b68c65")
	draw_line(BELL_POSITION + Vector2(0, -23), BELL_POSITION + Vector2(0, -12),
		bronze, 2.0, true)
	draw_colored_polygon(PackedVector2Array([
		BELL_POSITION + Vector2(-6, -10), BELL_POSITION + Vector2(6, -10),
		BELL_POSITION + Vector2(9, 2), BELL_POSITION + Vector2(13, 7),
		BELL_POSITION + Vector2(-13, 7), BELL_POSITION + Vector2(-9, 2),
	]), bronze)
	draw_circle(BELL_POSITION + Vector2(0, 9), 2.5, bronze.lightened(0.22), true, -1.0, true)


func _draw_chamber_frame() -> void:
	for row: int in range(10):
		var y: float = SOLIDS[1].position.y + row * 67.0
		draw_texture_rect(WALL_LEFT, Rect2(0, y, SOLIDS[1].size.x, 67), false, Color("#8d8494"))
		draw_texture_rect(WALL_RIGHT, Rect2(SOLIDS[2].position.x, y, SOLIDS[2].size.x, 67),
			false, Color("#8d8494"))
	var span: Rect2 = SOLIDS[3]
	var tile_width: float = span.size.x / 20.0
	for column: int in range(20):
		var tile: Rect2 = Rect2(column * tile_width, 0.0, tile_width, span.size.y)
		draw_texture_rect(CEILING_TILE, tile, false, Color("#8d8494"))
	for vine: Rect2 in [Rect2(258, span.end.y - 3, 92, 134), Rect2(928, span.end.y - 3, 69, 109)]:
		draw_texture_rect(VINES, vine, false, Color("#8e9388"))


func _draw_island(island: Rect2, index: int) -> void:
	var blocks: int = maxi(1, roundi(island.size.x / 37.0))
	var width: float = island.size.x / blocks
	var height: float = island.size.y + 6.0
	for block: int in range(blocks):
		var texture: Texture2D = LEDGE_TILE
		if blocks == 1:
			texture = LEDGE_BLOCK
		elif block == 0:
			texture = LEDGE_LEFT
		elif block == blocks - 1:
			texture = LEDGE_RIGHT
		var stone: Rect2 = Rect2(island.position + Vector2(block * width, 0.0), Vector2(width, height))
		draw_texture_rect_region(texture, stone, Rect2(0, 3, 256, 249), Color(1.40, 1.33, 1.47))
	draw_line(island.position, Vector2(island.end.x, island.position.y),
		Color("#cbb9aa", 0.82), 1.5, true)
	if island.size.x > 65.0:
		var edge_x: float = island.end.x - 29.0
		draw_texture_rect(MOSS, Rect2(edge_x, island.position.y + 3, 24, 13), false,
			Color("#a0a29b", 0.65))
	if index in [0, 4, 5, 6]:
		var x: float = island.position.x + island.size.x * 0.24
		draw_circle(Vector2(x + 8, island.position.y - 14), 15.0,
			Color("#e8c382", 0.13), true, -1.0, true)
		draw_texture_rect(MUSHROOM, Rect2(x, island.position.y - 18, 17, 18), false)


func _draw_debris() -> void:
	var progress: float = 1.0 - _debris_time / 0.64
	for rect: Rect2 in _debris:
		for index: int in range(14):
			var point: Vector2 = Vector2(rect.position.x + (float(index) + 0.5) * rect.size.x / 14.0,
				rect.position.y)
			point += Vector2(float(index - 7) * 4.0 * progress,
				progress * progress * (90.0 + index * 6.0) - sin(progress * PI) * (9 + index % 5 * 5))
			var color: Color = Color("#ffa477").lerp(Color("#533346"), progress)
			draw_circle(point, 2.0 + index % 4, Color(color, 1.0 - progress), true, -1.0, true)


func _draw_break_warning(rect: Rect2) -> void:
	var bounds: Rect2 = Rect2(rect.position - Vector2(0, 25), Vector2(rect.size.x, 25))
	draw_rect(bounds, Color("#ff573d", 0.22))
	draw_rect(bounds, Color("#ff926d"), false, 2.0)
	for index: int in range(1, 7):
		var x: float = rect.position.x + rect.size.x * float(index) / 7.0
		draw_line(Vector2(x - 5, rect.position.y - 21), Vector2(x + 5, rect.position.y - 5),
			Color("#ffc28b"), 2.0, true)
