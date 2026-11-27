class_name Eclipse
extends Node2D

signal health_changed(current: int, maximum: int)
signal died
signal phase_changed(phase: int)

enum Phase {
	INTRO, REST, JAB_WINDUP, JAB, CAST, ORB, RECOVER, STAGGERED, DEFEATED,
	ECHO_WINDUP, FAULT_WINDUP, FAULT,
}
enum Attack { JAB, ORB, FAULT, DOUBLE_JAB, DELAYED_ORB }

const ORB_SCENE: PackedScene = preload("res://combat/attacks/cinder_orb.tscn")
const CROWN: Vector2 = Vector2(0, -287)
const REACH: float = 618.0
const LOCK_TIME: float = 0.48
const JAB_ROOT: Vector2 = Vector2(-57, -92)
const JAB_WIDTH: float = 34.0
const FAULT_HALF_WIDTH: float = 77.0
const FAULT_HEIGHT: float = 72.0
const FAULT_LOCK_TIME: float = 0.63
const INK: Color = Color("#181424")
const SHELL: Color = Color("#59415e")
const FLESH: Color = Color("#ad758d")
const AMBER: Color = Color("#ffb76b")
const CYAN: Color = Color("#82e4ff")
const VIOLET: Color = Color("#d9a0ff")
const CRIMSON: Color = Color("#ff7e84")

@export_range(1, 100) var max_health: int = 12
@export var start_automatically: bool = true

var current_health: int
var _phase: Phase = Phase.INTRO
var _remaining: float = 0.0
var _duration: float = 1.0
var _target: Node2D
var _direction: Vector2 = Vector2.LEFT
var _attack_shape: RectangleShape2D = RectangleShape2D.new()
var _opening_attacks: int = 0
var _attack: Attack = Attack.JAB
var _random: RandomNumberGenerator = RandomNumberGenerator.new()
var _echo_pending: bool = false
var _late_pattern_shown: bool = false
var _fault_x: float
var _landed_hit: bool = false
var _has_spear: bool = false
var _orb: CinderOrb
var _clock: float = 0.0
var _hurt_flash: float = 0.0
var _started: bool = false

@onready var _crown_hurtbox: Area2D = $CrownHurtbox


func _ready() -> void:
	_random.randomize()
	current_health = max_health
	_report_health()
	if start_automatically:
		start_intro()


func configure(has_spear: bool, maximum: int) -> void:
	_has_spear = has_spear
	max_health = maxi(maximum, 1)
	current_health = max_health
	if is_node_ready():
		_report_health()


func start_intro() -> void:
	if _started or not is_node_ready():
		return
	_started = true
	_opening_attacks = 0
	_late_pattern_shown = false
	_enter(Phase.INTRO, 1.15)


func stop_attacks() -> void:
	_started = false
	if is_instance_valid(_orb):
		_orb.queue_free()
		_orb = null
	if _phase != Phase.DEFEATED:
		_enter(Phase.REST, 0.0)


func take_damage(amount: int) -> void:
	if is_crown_open():
		_apply_damage(amount)


func is_crown_open() -> bool:
	return _phase == Phase.RECOVER or _phase == Phase.STAGGERED


func is_desperate() -> bool:
	return current_health * 2 <= max_health


func has_follow_up() -> bool:
	return _echo_pending


func is_delayed_cast() -> bool:
	return _attack == Attack.DELAYED_ORB


func crown_position() -> Vector2:
	return to_global(CROWN)


func receive_return(orb: CinderOrb) -> void:
	if orb != _orb or _phase == Phase.DEFEATED:
		return
	_orb = null
	_enter(Phase.STAGGERED, 2.25)
	_apply_damage(4 if _has_spear else 3)
	_emit_event(&"camera_shake_requested", [7.0, 0.2])


func _physics_process(delta: float) -> void:
	_clock += delta
	_hurt_flash = maxf(0.0, _hurt_flash - delta)
	queue_redraw()
	if not _started or _phase == Phase.DEFEATED:
		return
	if not is_instance_valid(_target):
		_target = get_tree().get_first_node_in_group(&"player") as Node2D
	if not is_instance_valid(_target):
		return

	_remaining = maxf(_remaining - delta, 0.0)
	match _phase:
		Phase.JAB_WINDUP, Phase.ECHO_WINDUP:
			if _remaining > LOCK_TIME:
				_aim_jab()
		Phase.JAB:
			if not _landed_hit:
				_check_jab_hit()
		Phase.FAULT_WINDUP:
			if _remaining > FAULT_LOCK_TIME:
				_aim_fault()
		Phase.FAULT:
			if not _landed_hit:
				var center: Vector2 = Vector2(_fault_x, -FAULT_HEIGHT * 0.5)
				_check_attack_hit(Vector2(FAULT_HALF_WIDTH * 2.0, FAULT_HEIGHT),
					Transform2D(0.0, center), 2)
	if _remaining <= 0.0:
		_advance_phase()


func _advance_phase() -> void:
	match _phase:
		Phase.INTRO, Phase.STAGGERED:
			_enter(Phase.REST, 1.3)
		Phase.REST:
			_begin_attack(_choose_attack())
		Phase.JAB_WINDUP, Phase.ECHO_WINDUP:
			_landed_hit = false
			_enter(Phase.JAB, 0.19)
			_emit_event(&"camera_shake_requested", [3.0, 0.14])
		Phase.JAB:
			if _echo_pending:
				_echo_pending = false
				_aim_jab()
				_enter(Phase.ECHO_WINDUP, 0.83)
			else:
				_enter(Phase.RECOVER, 1.95)
		Phase.FAULT_WINDUP:
			_landed_hit = false
			_enter(Phase.FAULT, 0.26)
			_emit_event(&"camera_shake_requested", [5.0, 0.18])
		Phase.FAULT:
			_enter(Phase.RECOVER, 2.05)
		Phase.CAST:
			_launch_orb()
			_enter(Phase.ORB, 0.0)
		Phase.ORB:
			if not is_instance_valid(_orb):
				_enter(Phase.REST, 1.3)
		Phase.RECOVER:
			_enter(Phase.REST, 1.05)


func _choose_attack() -> Attack:
	if _opening_attacks < 2:
		_opening_attacks += 1
		return Attack.JAB if _opening_attacks == 1 else Attack.ORB

	var target_position: Vector2 = to_local(_target.global_position)
	var can_jab: bool = _attack != Attack.JAB and _attack != Attack.DOUBLE_JAB
	var can_cast: bool = _attack != Attack.ORB and _attack != Attack.DELAYED_ORB
	if is_desperate() and not _late_pattern_shown:
		_late_pattern_shown = true
		if can_jab and (not can_cast or absf(target_position.x) < 385.0):
			return Attack.DOUBLE_JAB
		return Attack.DELAYED_ORB

	var candidates: Array[Attack] = []
	if can_jab:
		candidates.append(Attack.JAB)
		# An elevated player is exposed to the thrust and safe from a ground strike.
		if target_position.y < -110.0:
			candidates.append(Attack.JAB)
		if is_desperate():
			candidates.append(Attack.DOUBLE_JAB)
	if can_cast:
		candidates.append(Attack.ORB)
		if absf(target_position.x) > 430.0:
			candidates.append(Attack.ORB)
		if is_desperate():
			candidates.append(Attack.DELAYED_ORB)
	if _attack != Attack.FAULT and target_position.y >= -80.0:
		candidates.append_array([Attack.FAULT, Attack.FAULT])
	return candidates[_random.randi_range(0, candidates.size() - 1)]


func _begin_attack(attack: Attack) -> void:
	_attack = attack
	_echo_pending = attack == Attack.DOUBLE_JAB
	match attack:
		Attack.JAB, Attack.DOUBLE_JAB:
			_aim_jab()
			_enter(Phase.JAB_WINDUP, 0.94)
		Attack.ORB, Attack.DELAYED_ORB:
			_enter(Phase.CAST, 1.02)
		Attack.FAULT:
			_aim_fault()
			_enter(Phase.FAULT_WINDUP, 1.05)


func _enter(phase: Phase, seconds: float) -> void:
	_phase = phase
	_duration = seconds
	_remaining = seconds
	_crown_hurtbox.set_deferred(&"monitorable", is_crown_open())
	phase_changed.emit(phase)
	_emit_event(&"boss_phase_changed", [phase])


func _aim_jab() -> void:
	_direction = JAB_ROOT.direction_to(to_local(_target.global_position))
	if _direction.is_zero_approx():
		_direction = Vector2.LEFT


func _jab_extension() -> float:
	return REACH * minf(1.0, (_duration - _remaining) / 0.065)


func _check_jab_hit() -> void:
	var length: float = _jab_extension()
	if length <= 0.0:
		return
	var center: Vector2 = JAB_ROOT + _direction * length * 0.5
	_check_attack_hit(Vector2(length, JAB_WIDTH), Transform2D(_direction.angle(), center), 2)


func _aim_fault() -> void:
	_fault_x = to_local(_target.global_position).x


func _check_attack_hit(size: Vector2, local_transform: Transform2D, damage: int) -> void:
	_attack_shape.size = size
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = _attack_shape
	query.collision_mask = 2
	query.transform = global_transform * local_transform
	for hit: Dictionary in get_world_2d().direct_space_state.intersect_shape(query):
		if hit[&"collider"] == _target:
			_landed_hit = true
			_target.call(&"take_damage", damage)
			return


func _cast_tip() -> Vector2:
	return Vector2(119.0, -148.0 + sin(_clock * 5.0) * 5.0)


func _launch_orb() -> void:
	_orb = ORB_SCENE.instantiate() as CinderOrb
	add_child(_orb)
	_orb.launch(to_global(_cast_tip()), self, _target, is_delayed_cast())


func _apply_damage(amount: int) -> void:
	if amount <= 0 or current_health <= 0:
		return
	current_health = maxi(0, current_health - amount)
	_hurt_flash = 0.18
	_report_health()
	if current_health == 0:
		_enter(Phase.DEFEATED, 1.0)
		$RootedBody/CollisionShape2D.set_deferred(&"disabled", true)
		if is_instance_valid(_orb):
			_orb.queue_free()
		died.emit()
		_emit_event(&"boss_defeated", [])


func _report_health() -> void:
	health_changed.emit(current_health, max_health)
	_emit_event(&"boss_health_changed", [current_health, max_health])


func _emit_event(event: StringName, arguments: Array) -> void:
	var events: Node = get_node_or_null("/root/Events")
	if events != null and events.has_signal(event):
		events.callv(&"emit_signal", [event] + arguments)


func _draw() -> void:
	var fallen: bool = _phase == Phase.DEFEATED
	var palette: Color = SHELL.darkened(0.43) if fallen else SHELL
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.25))
	draw_circle(Vector2.ZERO, 119.0, INK)
	draw_set_transform(Vector2.ZERO)
	_draw_tentacles(fallen)

	for index: int in range(9):
		var height: float = float(index) / 8.0
		var center: Vector2 = Vector2(sin(height * TAU - _clock * 1.5) * height * 6.0,
			-lerpf(21.0, 283.0, height) + sin(_clock * 2.5) * height * 4.0)
		var radius: float = lerpf(77.0, 48.0, height) + sin(height * PI) * 5.0
		draw_circle(center, radius + 5.0, INK, true, -1.0, true)
		draw_circle(center, radius, palette.lerp(INK, fmod(float(index), 3.0) * 0.12),
			true, -1.0, true)
		draw_arc(center, radius * 0.79, 0.22, 2.75, 20, FLESH.darkened(0.35), 4.0, true)

	var glow: Color = CRIMSON if is_desperate() else Color("#db80a3")
	if fallen:
		glow = Color("#463649")
	if is_crown_open():
		glow = Color("#ffdc86").lerp(Color.WHITE, _hurt_flash / 0.18)
		draw_arc(CROWN, 36.0 + sin(_clock * 11.0) * 3.0, 0.0, TAU, 40, glow, 2.0, true)
	draw_circle(CROWN, 26.0, INK, true, -1.0, true)
	draw_colored_polygon(PackedVector2Array([
		CROWN + Vector2(-23, 0), CROWN + Vector2(0, -13),
		CROWN + Vector2(23, 0), CROWN + Vector2(0, 13),
	]), glow)
	draw_line(CROWN + Vector2(0, -9), CROWN + Vector2(0, 9), INK, 4.0, true)
	if _phase in [Phase.JAB_WINDUP, Phase.ECHO_WINDUP]:
		_draw_jab_tell()
	elif _phase in [Phase.FAULT_WINDUP, Phase.FAULT]:
		_draw_fault()


func _draw_tentacles(fallen: bool) -> void:
	var jab_root: Vector2 = Vector2(-36, -42)
	var jab_tip: Vector2 = Vector2(-133, -83.0 + sin(_clock * 3.0) * 8.0)
	var jab_joint: Vector2 = Vector2(-109, -18)
	var magic_tip: Vector2 = Vector2(119, -110.0 + cos(_clock * 3.0) * 9.0)
	if _phase in [Phase.JAB_WINDUP, Phase.ECHO_WINDUP]:
		jab_tip = JAB_ROOT - _direction * 29.0 + Vector2(-83, -25)
		jab_joint = Vector2(-164, -38)
	elif _phase == Phase.JAB:
		jab_tip = JAB_ROOT + _direction * _jab_extension()
		jab_joint = JAB_ROOT
		draw_line(JAB_ROOT, jab_tip, Color(_jab_color(), 0.55), JAB_WIDTH, true)
	elif _phase in [Phase.FAULT_WINDUP, Phase.FAULT]:
		var locked: bool = _phase == Phase.FAULT or _remaining <= FAULT_LOCK_TIME
		jab_tip = Vector2(-145, -8) if locked else Vector2(-125, -119)
		jab_joint = Vector2(-156, -55)
	elif _phase == Phase.RECOVER and _attack != Attack.FAULT:
		var recoil: float = maxf(1.0 - (_duration - _remaining) / 0.22, 0.0)
		jab_tip = jab_tip.lerp(JAB_ROOT + _direction * REACH, recoil)
		jab_joint = jab_joint.lerp(JAB_ROOT, recoil)
	elif _phase == Phase.CAST:
		magic_tip = _cast_tip()

	_draw_limb(jab_root, jab_joint, jab_tip, SHELL if fallen else FLESH, 23.0)
	_draw_limb(Vector2(31, -35), Vector2(143, -24),
		magic_tip, SHELL, 17.0)
	var claw_color: Color = FLESH
	if _phase in [Phase.JAB_WINDUP, Phase.ECHO_WINDUP, Phase.JAB]:
		claw_color = _jab_color()
	elif _phase in [Phase.FAULT_WINDUP, Phase.FAULT]:
		claw_color = CRIMSON
	draw_circle(jab_tip, 9.0, claw_color, true, -1.0, true)
	if _phase == Phase.JAB_WINDUP and _echo_pending:
		draw_arc(jab_tip, 16.0, 0.0, TAU, 24, claw_color, 2.0, true)
		draw_arc(jab_tip, 23.0, 0.0, TAU, 24, claw_color, 2.0, true)
	draw_circle(magic_tip, 9.0, INK, true, -1.0, true)
	if _phase == Phase.CAST:
		var progress: float = 1.0 - _remaining / _duration
		var charge: Color = VIOLET if is_delayed_cast() else CYAN
		draw_arc(magic_tip, 40.0 - 18.0 * progress, 0.0, TAU, 42, charge, 2.0, true)
		draw_circle(magic_tip, 5.0 + 12.0 * progress, charge, true, -1.0, true)
		if is_delayed_cast():
			draw_arc(magic_tip, 48.0, 0.0, TAU, 42, charge, 2.0, true)
	elif not fallen:
		draw_circle(magic_tip, 5.0, CYAN.darkened(0.30), true, -1.0, true)


func _jab_color() -> Color:
	return VIOLET if _attack == Attack.DOUBLE_JAB else AMBER


func _draw_jab_tell() -> void:
	var color: Color = Color(_jab_color(), 0.92 if _remaining <= LOCK_TIME else 0.43)
	var endpoint: Vector2 = JAB_ROOT + _direction * REACH
	var wing: Vector2 = _direction.orthogonal() * 11.0
	draw_line(JAB_ROOT, endpoint, Color(_jab_color(), 0.17), JAB_WIDTH, true)
	draw_dashed_line(JAB_ROOT, endpoint, color, 3.0, 15.0, true, true)
	_draw_chevron(endpoint, wing, color)
	if _echo_pending:
		_draw_chevron(endpoint - _direction * 25.0, wing, color)


func _draw_chevron(point: Vector2, wing: Vector2, color: Color) -> void:
	draw_line(point, point - _direction * 18.0 + wing, color, 3.0, true)
	draw_line(point, point - _direction * 18.0 - wing, color, 3.0, true)


func _draw_fault() -> void:
	var start: Vector2 = Vector2(_fault_x - FAULT_HALF_WIDTH, -2.0)
	var end: Vector2 = Vector2(_fault_x + FAULT_HALF_WIDTH, -2.0)
	if _phase == Phase.FAULT_WINDUP:
		var locked: bool = _remaining <= FAULT_LOCK_TIME
		var color: Color = Color(CRIMSON, 0.95 if locked else 0.55)
		draw_rect(Rect2(start.x, -16.0, FAULT_HALF_WIDTH * 2.0, 14.0),
			Color(CRIMSON, 0.23 if locked else 0.12))
		draw_line(start, end, color, 3.0, true)
		for index: int in range(7):
			var point: Vector2 = start.lerp(end, float(index) / 6.0)
			draw_line(point, point + Vector2(7, -9), color, 2.0, true)
		return
	draw_rect(Rect2(start.x, -FAULT_HEIGHT, FAULT_HALF_WIDTH * 2.0, FAULT_HEIGHT),
		Color(CRIMSON, 0.22))
	for index: int in range(9):
		var point: Vector2 = start.lerp(end, float(index) / 8.0)
		var height: float = FAULT_HEIGHT - float(index % 3) * 11.0
		draw_colored_polygon(PackedVector2Array([
			point - Vector2(8, 0), point + Vector2(3, -height), point + Vector2(8, 0),
		]), Color(CRIMSON, 0.87))


func _draw_limb(root: Vector2, joint: Vector2, tip: Vector2, color: Color,
		width: float) -> void:
	var points: PackedVector2Array = PackedVector2Array()
	for index: int in range(19):
		var weight: float = float(index) / 18.0
		points.append(root.bezier_interpolate(joint, joint.lerp(tip, 0.60), tip, weight))
	draw_polyline(points, INK, width + 7.0, true)
	draw_polyline(points, color, width, true)
