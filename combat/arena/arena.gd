extends Node2D

signal opening_trial_ended(won: bool)

enum Difficulty { ECLIPSE, CATACLYSM }

const FLASHBACK_SHADER: Shader = preload("res://combat/arena/flashback.gdshader")
const FLASHBACK_TIME: float = 4.0
const TRIAL_DIRECT_DAMAGE_SCALE: float = 0.5
const PRACTICE_PLAYER: Script = preload("res://combat/arena/practice_player.gd")
const PRACTICE_ENEMY: PackedScene = preload("res://combat/enemy/ash_crawler.tscn")
const COLLAPSE_WARNING: float = 1.20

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
# Ledges, floor sections and lifts of this mode, in tree order; Cataclysm nulls broken ones.
var _island_bodies: Array[ArenaLedge] = []
var _floor_bodies: Array[FloorSection] = []
var _remaining_islands: Array[int] = []
var _remaining_floor: Array[int] = []
var _marked_island: int = -1
var _marked_floor: int = -1
var _collapse_timer: float = 4.0
var _collapse_warning: bool = false
var _collapse_status: Label
var _interaction_hint: Label
var _lifts: Array[ChamberLift] = []
var _debris: Array[Rect2] = []
var _debris_time: float = 0.0

@onready var _layout: Node2D = $Layout
@onready var _backdrop: TextureRect = $Layout/Backdrop
@onready var _bell: RitualBell = $Layout/RitualBell
@onready var _spawn: Marker2D = $Layout/PlayerSpawn
@onready var _boss_anchor: Marker2D = $Layout/BossAnchor


func _ready() -> void:
	if difficulty == Difficulty.CATACLYSM:
		challenge_mode = true
	_layout_scale = 1.5 if challenge_mode else 1.0
	if challenge_mode:
		_previous_canvas = get_window().content_scale_size
		get_window().content_scale_size = Vector2i(1920, 1080)
	# The layout is authored in 1280x720 space; challenge modes play it at 1920x1080.
	_layout.scale = Vector2.ONE * _layout_scale
	_setup_backdrop()
	_setup_terrain()
	_setup_hud()
	_player = player_scene.instantiate() as Node2D if player_scene != null else PRACTICE_PLAYER.new()
	_player.position = to_local(_spawn.global_position)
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
	_boss.position = to_local(_boss_anchor.global_position)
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
		_enemy.position = to_local(_layout.to_global(Vector2(1020, 600)))
		add_child(_enemy)


func _setup_backdrop() -> void:
	var tint: Vector3 = Vector3(0.79, 0.83, 0.92)
	if difficulty == Difficulty.CATACLYSM:
		tint = Vector3(0.88, 0.76, 0.92)
	var shader_material: ShaderMaterial = ShaderMaterial.new()
	shader_material.shader = CaveDressing.BACKDROP
	shader_material.set_shader_parameter(&"panorama", _backdrop.texture)
	shader_material.set_shader_parameter(&"tint", tint)
	_backdrop.material = shader_material


## Keeps the ledges, lifts and bell that belong to this mode and collects what Cataclysm can break.
func _setup_terrain() -> void:
	var mode: int = ArenaLedge.Mode.STANDARD
	if difficulty == Difficulty.CATACLYSM:
		mode = ArenaLedge.Mode.CATACLYSM
	elif challenge_mode:
		mode = ArenaLedge.Mode.ECLIPSE
	for child: Node in _layout.get_node("Ledges").get_children():
		var ledge: ArenaLedge = child as ArenaLedge
		if ledge != null and ledge.includes(mode):
			_island_bodies.append(ledge)
		else:
			_discard(child)
	for child: Node in _layout.get_node("Floor").get_children():
		if child is FloorSection:
			_floor_bodies.append(child as FloorSection)
	for child: Node in _layout.get_children():
		if child is ChamberLift:
			if challenge_mode:
				_lifts.append(child as ChamberLift)
			else:
				_discard(child)
	if not challenge_mode:
		_discard(_bell)
		_bell = null
	if difficulty != Difficulty.CATACLYSM:
		return
	for index: int in range(_island_bodies.size()):
		if _island_bodies[index].breakable:
			_remaining_islands.append(index)
	for index: int in range(_floor_bodies.size()):
		var section: FloorSection = _floor_bodies[index]
		# Any section can end up beside a gap, so every one shows its corner stones.
		section.left_cap = true
		section.right_cap = true
		if section.breakable:
			_remaining_floor.append(index)
	_remaining_floor.shuffle()
	_remaining_islands.shuffle()


func _discard(node: Node) -> void:
	node.get_parent().remove_child(node)
	node.queue_free()


## The lift standing on section, if it is still there.
func _lift_on(section: FloorSection) -> ChamberLift:
	for lift: ChamberLift in _lifts:
		if is_instance_valid(lift) and lift.get_node_or_null(lift.floor_section) == section:
			return lift
	return null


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
		_bell.ring()
		get_viewport().set_input_as_handled()


func _can_ring_bell() -> bool:
	return _bell != null and _bell.can_ring(_layout.to_local(_player_center()))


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


func _warn_terrain_break() -> void:
	_marked_island = _remaining_islands.pop_back()
	if not _remaining_floor.is_empty():
		_marked_floor = _remaining_floor.pop_back()
		var lift: ChamberLift = _lift_on(_floor_bodies[_marked_floor])
		if lift != null:
			lift.modulate = Color(1.45, 0.63, 0.57)
	_collapse_warning = true
	_collapse_timer = COLLAPSE_WARNING
	_collapse_status.text = "Marked terrain is collapsing"
	queue_redraw()


func _break_marked_terrain() -> void:
	var ledge: ArenaLedge = _island_bodies[_marked_island]
	_debris.assign([ledge.get_rect()])
	_debris_time = 0.64
	ledge.queue_free()
	_island_bodies[_marked_island] = null
	if _marked_floor >= 0:
		var section: FloorSection = _floor_bodies[_marked_floor]
		_debris.append(section.get_rect())
		var lift: ChamberLift = _lift_on(section)
		if lift != null:
			_debris.append(Rect2(lift.position - Vector2(32, 0), Vector2(64, 13)))
			_lifts[_lifts.find(lift)] = null
			lift.queue_free()
		section.queue_free()
		_floor_bodies[_marked_floor] = null
	for debris: Rect2 in _debris:
		var lip: Vector2 = Vector2(debris.get_center().x, debris.position.y) * _layout_scale
		CombatBurst.spawn(self, to_global(lip), Color("#dc9774"),
			debris.size.x * 0.55 * _layout_scale, 0.88, true)
	# Narrow survivors tucked under the broken ledge are drawn from now on.
	for survivor: ArenaLedge in _island_bodies:
		if is_instance_valid(survivor):
			survivor.queue_redraw()
	_marked_island = -1
	_marked_floor = -1
	_collapse_warning = false
	_collapse_timer = 3.9 if _boss.is_desperate() else 5.3
	_collapse_status.text = ""
	queue_redraw()


func _switch_difficulty(path: String) -> void:
	get_tree().change_scene_to_file(path)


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
		Eclipse.Phase.ECHO_WINDUP:
			_status.text = "Dodge the second thrust"
		Eclipse.Phase.FAULT_WINDUP:
			_status.text = "Step out of the marked column"
		Eclipse.Phase.RIFT_WINDUP, Eclipse.Phase.RIFT:
			_status.text = "Rift Rain · dodge the summoned tentacles"
		Eclipse.Phase.SWEEP_WINDUP, Eclipse.Phase.SWEEP:
			_status.text = "Crosslash · stay low under the sweep"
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


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * _layout_scale)
	if difficulty == Difficulty.CATACLYSM:
		draw_rect(Rect2(37, 620, 1206, 100), Color("#170d19"))
		for band: int in range(4):
			draw_rect(Rect2(37, 620 + band * 25, 1206, 25), Color("#b93927", float(band + 1) * 0.07))
	if _debris_time > 0.0:
		_draw_debris()
	if _collapse_warning:
		_draw_break_warning(_island_bodies[_marked_island].get_rect())
		if _marked_floor >= 0:
			_draw_break_warning(_floor_bodies[_marked_floor].get_rect())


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
