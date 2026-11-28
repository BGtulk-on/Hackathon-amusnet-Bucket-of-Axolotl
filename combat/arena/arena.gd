extends Node2D

const PRACTICE_PLAYER: Script = preload("res://combat/arena/practice_player.gd")
const PRACTICE_ENEMY: PackedScene = preload("res://combat/enemy/ash_crawler.tscn")
const SOLIDS: Array[Rect2] = [
	Rect2(0, 620, 1280, 100),
	Rect2(-32, 0, 32, 720),
	Rect2(1280, 0, 32, 720),
]
const UPPER_ISLAND_TRIM: float = 37.0
const ISLANDS: Array[Rect2] = [
	Rect2(272, 498, 148, 16), Rect2(445, 387, 112, 16),
	Rect2(590, 258, 100, 16),
	Rect2(723, 387, 112, 16), Rect2(860, 498, 148, 16),
]

@export var boss_scene: PackedScene
@export var player_scene: PackedScene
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
var _layout_scale: float = 1.0
var _previous_canvas: Vector2i
var _islands: Array[Rect2] = []


func _ready() -> void:
	_layout_scale = 1.5 if challenge_mode else 1.0
	if challenge_mode:
		_previous_canvas = get_window().content_scale_size
		get_window().content_scale_size = Vector2i(1920, 1080)
	for solid: Rect2 in SOLIDS:
		_add_surface(_scale_rect(solid), false)
	_islands.assign(ISLANDS)
	if challenge_mode:
		# Keep the inward edges clear of the widest part of the body and the player capsule.
		_islands[1].size.x -= UPPER_ISLAND_TRIM
		_islands[3].position.x += UPPER_ISLAND_TRIM
		_islands[3].size.x -= UPPER_ISLAND_TRIM
		_islands.append_array([Rect2(95, 561, 92, 14), Rect2(1093, 561, 92, 14)])
	for island: Rect2 in _islands:
		_add_surface(_scale_rect(island), true)

	_add_foreground()
	_setup_hud()
	_player = player_scene.instantiate() as Node2D if player_scene != null else PRACTICE_PLAYER.new()
	_player.position = Vector2(186, 580) * _layout_scale
	if player_scene == null:
		_player.set(&"movement_scale", _layout_scale)
		_player.scale = Vector2.ONE * _layout_scale
	_player.connect(&"health_changed", _on_player_health)
	_player.connect(&"died", _on_player_died)
	if player_scene == null:
		_player.connect(&"echo_changed", _on_echo_changed)
	add_child(_player)

	_boss = boss_scene.instantiate() as Eclipse
	_boss.position = Vector2(640, 620) * _layout_scale
	_boss.scale = Vector2.ONE * _layout_scale
	_boss.challenge_mode = challenge_mode
	_boss.start_automatically = false
	_boss.health_changed.connect(_on_boss_health)
	_boss.died.connect(_on_boss_died)
	_boss.phase_changed.connect(_on_phase_changed)
	_boss.weak_point_sealed.connect(_on_weak_point_sealed)
	_apply_consequences()
	add_child(_boss)
	_boss.start_intro()

	if practice_enemy:
		_enemy = PRACTICE_ENEMY.instantiate() as Node2D
		_enemy.position = Vector2(1020, 600) * _layout_scale
		add_child(_enemy)


func _exit_tree() -> void:
	if challenge_mode:
		get_window().content_scale_size = _previous_canvas


func _scale_rect(rect: Rect2) -> Rect2:
	return Rect2(rect.position * _layout_scale, rect.size * _layout_scale)


func _unhandled_input(event: InputEvent) -> void:
	if player_scene == null and _finished and event.is_action_pressed(&"interact"):
		get_tree().reload_current_scene()


func _apply_consequences() -> void:
	_boss.configure(has_spear, boss_health)


func _add_surface(rect: Rect2, one_way: bool) -> void:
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


func _add_foreground() -> void:
	var ground: Polygon2D = Polygon2D.new()
	var bounds: Rect2 = _scale_rect(SOLIDS[0])
	var right_edge: Vector2 = Vector2(bounds.end.x, bounds.position.y)
	ground.polygon = PackedVector2Array([
		bounds.position, right_edge, bounds.end, Vector2(bounds.position.x, bounds.end.y),
	])
	ground.color = Color("#251b30")
	ground.z_index = 4
	var edge: Line2D = Line2D.new()
	edge.points = PackedVector2Array([bounds.position, right_edge])
	edge.width = 3.0 * _layout_scale
	edge.default_color = Color("#735470")
	ground.add_child(edge)
	add_child(ground)


func _setup_hud() -> void:
	var overlay: CanvasLayer = CanvasLayer.new()
	add_child(overlay)
	_player_hp = _add_meter(overlay, Vector2(44, 51), 160.0, Color("#7eb5a6"))
	_boss_hp = _add_meter(overlay, Vector2(420, 51), 440.0, Color("#bc5975"))
	_add_label(overlay, Vector2(44, 24), Vector2(160, 26), "VITALITY", 14)
	_add_label(overlay, Vector2(420, 17), Vector2(440, 30), "ECLIPSE", 23)
	_status = _add_label(overlay, Vector2(400, 66), Vector2(480, 28), "", 16)
	if player_scene == null:
		_echo_status = _add_label(overlay, Vector2(44, 70), Vector2(290, 46),
			"Dash through a hit to charge Echo", 13)
		_practice_hud = _add_label(overlay, Vector2(220, 658), Vector2(840, 36),
			"A / D  Move     Space  Jump     Left click  Strike     Shift  Dash", 18)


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
		_:
			_status.text = ""


func _on_echo_changed(charged: bool) -> void:
	if _echo_status != null:
		_echo_status.text = "Echo charged · next strike +2" if charged else "Dash through a hit to charge Echo"


func _on_weak_point_sealed() -> void:
	if not _finished:
		_status.text = "%s sealed" % _boss.weak_point_name()
		var strained: String = _boss.strained_limb_name()
		if not strained.is_empty():
			_status.text += " · " + strained


func _on_player_died() -> void:
	if _finished:
		return
	_finished = true
	_boss.stop_attacks()
	_status.text = "You fell"
	if _practice_hud != null:
		_practice_hud.text = "Press R to retry"


func _on_boss_died() -> void:
	_finished = true
	if is_instance_valid(_enemy):
		_enemy.queue_free()
	_player.call(&"set_controls_enabled", false)
	_status.text = "Eclipse defeated"
	if _practice_hud != null:
		_practice_hud.text = "Press R to fight again"
		return
	var flow: Node = get_node_or_null("/root/GameFlow")
	if flow != null and flow.get("current_step") != null:
		flow.call_deferred(&"advance")


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * _layout_scale)
	for band: int in range(36):
		var tint: Color = Color("#0d1421").lerp(Color("#342338"), float(band) / 35.0)
		draw_rect(Rect2(0, band * 20, 1280, 20), tint)
	for index: int in range(80):
		var point: Vector2 = Vector2(fposmod(index * 193.7, 1280.0), fposmod(index * 83.3, 495.0))
		draw_circle(point, 0.7 + float(index % 3) * 0.4, Color("#ae8eaa", 0.22), true, -1.0, true)
	for side: float in [-1.0, 1.0]:
		for tier: int in range(3):
			var x: float = 640.0 + side * (320.0 + tier * 142.0)
			var top: float = 98.0 + tier * 57.0
			draw_rect(Rect2(x - 22, top, 44, 620 - top), Color("#151725"))
			draw_rect(Rect2(x - 24, top, 5, 620 - top), Color("#343044"))
			draw_line(Vector2(x - 29, top), Vector2(x + 29, top), Color("#6f5267", 0.45), 5.0)
			draw_arc(Vector2(x, top + 96), 91.0, PI, TAU, 48, Color("#393044"), 8.0, true)
	draw_circle(Vector2(640, 309), 212.0, Color("#21182f"), true, -1.0, true)
	draw_circle(Vector2(640, 309), 164.0, Color("#2c1d39"), true, -1.0, true)
	draw_arc(Vector2(640, 309), 214.0, 0.0, TAU, 100, Color("#a07b84", 0.32), 1.5, true)
	for ray: int in range(40):
		var direction: Vector2 = Vector2.from_angle(float(ray) * TAU / 40.0)
		draw_line(Vector2(640, 309) + direction * 220, Vector2(640, 309) + direction * 228,
			Color("#b48a85", 0.30), 1.5, true)
	for index: int in range(15):
		var x: float = float(index) * 97.0
		var height: float = 72.0 + 33.0 * float(index % 5)
		draw_colored_polygon(PackedVector2Array([
			Vector2(x - 62, 620), Vector2(x - 12, 620 - height),
			Vector2(x + 34, 643 - height), Vector2(x + 67, 620),
		]), Color("#221a31"))
	for island: Rect2 in _islands:
		draw_colored_polygon(PackedVector2Array([
			island.position, Vector2(island.end.x, island.position.y),
			island.end - Vector2(14, 0), island.get_center() + Vector2(11, 33),
			Vector2(island.position.x + 20, island.end.y + 13),
		]), Color("#46334d"))
		draw_line(island.position, Vector2(island.end.x, island.position.y),
			Color("#d4b7a5"), 3.0, true)
		var center: Vector2 = island.get_center()
		draw_colored_polygon(PackedVector2Array([
			island.position + Vector2(9, 5), center + Vector2(-6, 20),
			Vector2(island.position.x + 20, island.end.y + 13),
		]), Color("#6d4b64"))
		draw_line(island.position + Vector2(6, 5), Vector2(island.end.x - 6, island.position.y + 5),
			Color("#87727e"), 2.0, true)
		for mark: int in range(3):
			var x: float = center.x - 15 + mark * 15
			draw_line(Vector2(x, center.y + 2), Vector2(x + 3, center.y + 9),
				Color("#c1a98f", 0.50), 1.5, true)
