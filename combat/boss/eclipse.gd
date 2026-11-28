class_name Eclipse
extends Node2D

signal health_changed(current: int, maximum: int)
signal died
signal phase_changed(phase: int)
signal weak_point_sealed
signal weak_point_reopened

enum Phase {
	INTRO, REST, JAB_WINDUP, JAB, CAST, ORB, RECOVER, STAGGERED, DEFEATED,
	ECHO_WINDUP, FAULT_WINDUP, FAULT, RIFT_WINDUP, RIFT, SWEEP_WINDUP, SWEEP,
	FEINT,
}
enum Attack { JAB, ORB, FAULT, DOUBLE_JAB, DELAYED_ORB, RIFT, SWEEP, FEINT }
enum WeakPoint { NONE, CROWN, LEFT_FLANK, RIGHT_FLANK, LEFT_ROOT, RIGHT_ROOT, LEFT_TIP, RIGHT_TIP }

const ORB_SCENE: PackedScene = preload("res://combat/attacks/cinder_orb.tscn")
const CROWN: Vector2 = Vector2(0, -287)
const WEAK_POINT_POSITIONS: Array[Vector2] = [
	Vector2.ZERO, CROWN, Vector2(-105, -166), Vector2(105, -166),
	Vector2(-152, -39), Vector2(152, -39), Vector2(-207, -79), Vector2(207, -79),
]
const WEAK_POINT_NAMES: Array[String] = [
	"", "Crown", "Left flank", "Right flank", "Left tentacle root", "Right tentacle root",
	"Left tentacle tip", "Right tentacle tip",
]
const WEAK_POINT_RADIUS: Array[float] = [0.0, 32.0, 24.0, 24.0, 22.0, 22.0, 24.0, 24.0]
const WEAK_POINT_BONUS: Array[int] = [0, 2, 1, 1, 1, 1, 0, 0]
const REACH: float = 618.0
const LOCK_TIME: float = 0.48
# The whip arm grows from the shoulder stub of the no-left-arm painting
# (whip_arm/boss_body_no_left_arm*.png). The thrust leaves from here.
const LEFT_SHOULDER: Vector2 = Vector2(-50, -178)
# Shoulder stubs of the fully armless painting (stretched arms/boss_body.png), used while both
# arms act: the sweep and the right weak points.
const ARMLESS_LEFT_SHOULDER: Vector2 = Vector2(-58, -212)
const RIGHT_SHOULDER: Vector2 = Vector2(66, -218)
# The whip's resting curve hangs out to the left like the old painted blade arm; the right arm's
# rest copies the idle painting's raised hand.
const LEFT_REST_JOINT: Vector2 = Vector2(-150, -205)
const LEFT_REST_TIP: Vector2 = Vector2(-262, -112)
const RIGHT_REST_JOINT: Vector2 = Vector2(122, -292)
const RIGHT_REST_TIP: Vector2 = Vector2(128, -380)
const JAB_ROOT: Vector2 = LEFT_SHOULDER
const JAB_WIDTH: float = 34.0
# The Fault column matches the painted floor arm's shaft (FloorArm node, 1.3x scale).
const FAULT_HALF_WIDTH: float = 30.0
const FAULT_HEIGHT: float = 320.0
const FAULT_LOCK_TIME: float = 0.63
const FLOOR_ARM_FRAME_TIME: float = 0.1
# Painted orb centres in the cast frames, in boss space (Body: 1.85x scale, offset (-3, -128)).
const CAST_HAND: Vector2 = Vector2(94, -408)
const RIFT_TIP: Vector2 = Vector2(104, -398)
# The painted ball is thrown from the hand to the orb's launch point over the end of CAST.
const CAST_DROP: float = 0.22
const CAST_BALL_SCALE: Array[float] = [1.5, 1.44]
const CAST_BALL_OFFSET: Array[Vector2] = [Vector2(-4, 11), Vector2(-14, 8)]
# arm_shaft.png is 24 px tall but only 17 px of it is painted limb.
const ARM_ART_RATIO: float = 24.0 / 17.0
# The whip spike frames (whip_arm_frames.tres) are drawn along WhipArm, stretched end to end.
# The painted tip stops at 86% of the frame, so the line runs past the intended tip by the rest.
const WHIP_FRAMES: SpriteFrames = preload("res://combat/boss/whip_arm_frames.tres")
const WHIP_PAINTED_FRACTION: float = 0.86
# Width keeps the frame near its painted proportions (length = 2 x width) within these limits;
# at full reach the shaft (18 of 128 px) matches the 34 px jab hitbox.
const WHIP_MIN_WIDTH: float = 150.0
const WHIP_MAX_WIDTH: float = 242.0
# Spike frame indices in erupt order: 0-4 rise, 5 full, 6-8 hold, 9-10 retract.
const WHIP_RISE: Array[int] = [1, 2, 3, 4, 5]
const WHIP_HOLD: Array[int] = [5, 6, 7, 8]
const WHIP_RETRACTED: int = 10
const FALLEN_TINT: Color = Color(0.42, 0.38, 0.47)
const INK: Color = Color("#181424")
const AMBER: Color = Color("#ffb76b")
const CYAN: Color = Color("#82e4ff")
const VIOLET: Color = Color("#d9a0ff")
const CRIMSON: Color = Color("#ff7e84")
const RIFT_COLOR: Color = Color("#eea7fb")
const SWEEP_COLOR: Color = Color("#ff9f5f")
const RIFT_BEAT: float = 0.57
const SWEEP_BEAT: float = 0.85
const PATTERN_ACTIVE: float = 0.19
const BODY_OUTLINE: Array[Vector2] = [
	Vector2(-67, 0), Vector2(-76, -42), Vector2(-64, -205), Vector2(-48, -300),
	Vector2(-30, -331), Vector2(30, -331), Vector2(48, -300), Vector2(64, -205),
	Vector2(76, -42), Vector2(67, 0),
]
const CONTACT_OUTLINE: Array[Vector2] = [
	Vector2(-72, -1), Vector2(-81, -42), Vector2(-69, -205), Vector2(-63, -247),
	Vector2(63, -247), Vector2(69, -205), Vector2(81, -42), Vector2(72, -1),
]

@export_range(1, 100) var max_health: int = 12
@export var start_automatically: bool = true
@export var challenge_mode: bool = false
@export var cataclysm: bool = false

var current_health: int
var direct_damage_scale: float = 1.0
var _direct_damage_remainder: float = 0.0
var _phase: Phase = Phase.INTRO
var _remaining: float = 0.0
var _duration: float = 1.0
var _target: Node2D
var _direction: Vector2 = Vector2.LEFT
var _attack_shape: RectangleShape2D = RectangleShape2D.new()
var _limb_shape: CapsuleShape2D = CapsuleShape2D.new()
var _contact_shape: ConvexPolygonShape2D = ConvexPolygonShape2D.new()
var _opening_attacks: int = 0
var _attack: Attack = Attack.JAB
var _random: RandomNumberGenerator = RandomNumberGenerator.new()
var _echo_pending: bool = false
var _late_pattern_shown: bool = false
var _fault_x: float
var _landed_hit: bool = false
var _contact_remaining: float = 0.0
var _weak_point: WeakPoint = WeakPoint.NONE
var _previous_weak_point: WeakPoint = WeakPoint.NONE
var _weak_point_spent: bool = false
var _follow_up_opening: bool = false
var _bell_opening: bool = false
var _flank_strained: bool = false
var _strained_limb: int = 0
var _weak_point_shape: CircleShape2D
var _strikes: Array[Rect2] = []
var _strike_index: int = 0
var _has_spear: bool = false
var _orb: CinderOrb
var _clock: float = 0.0
var _hurt_flash: float = 0.0
var _started: bool = false

# The spike frames rotated so each frame's base (bottom edge) starts the WhipArm line.
static var _whip_textures: Array[Texture2D] = []

@onready var _weak_point_hurtbox: Area2D = $CrownHurtbox
@onready var _body: AnimatedSprite2D = $Body
@onready var _whip_arm: Line2D = $WhipArm
@onready var _magic_arm: Line2D = $MagicArm
@onready var _floor_arm: AnimatedSprite2D = $FloorArm
@onready var _cast_ball: AnimatedSprite2D = $CastBall


func _ready() -> void:
	_random.randomize()
	# The painted art draws behind this node so the telegraphs in _draw() stay on top. WhipArm
	# sits before Body in the tree, so the spike's base tucks under the shoulder stub.
	for art: CanvasItem in [_whip_arm, _magic_arm, _body, _floor_arm, _cast_ball]:
		art.show_behind_parent = true
	_load_whip_textures()
	if challenge_mode:
		_fit_rooted_body()
		var collider: CollisionShape2D = _weak_point_hurtbox.get_node("CollisionShape2D")
		_weak_point_shape = collider.shape.duplicate() as CircleShape2D
		collider.shape = _weak_point_shape
	current_health = max_health
	_report_health()
	if start_automatically:
		start_intro()


func _fit_rooted_body() -> void:
	var body: CollisionShape2D = $RootedBody/CollisionShape2D
	var shape: ConvexPolygonShape2D = ConvexPolygonShape2D.new()
	shape.points = PackedVector2Array(BODY_OUTLINE)
	body.position = Vector2.ZERO
	body.shape = shape
	var contact_points: PackedVector2Array = PackedVector2Array()
	for point: Vector2 in CONTACT_OUTLINE:
		contact_points.append(point * global_scale)
	_contact_shape.points = contact_points


func configure(has_spear: bool, maximum: int) -> void:
	_has_spear = has_spear
	max_health = maxi(maximum, 1)
	current_health = max_health
	_direct_damage_remainder = 0.0
	if is_node_ready():
		_report_health()


func start_intro() -> void:
	if _started or not is_node_ready():
		return
	_started = true
	_opening_attacks = 0
	_late_pattern_shown = false
	_previous_weak_point = WeakPoint.NONE
	_strained_limb = 0
	_flank_strained = false
	_enter(Phase.INTRO, 1.15)


func stop_attacks() -> void:
	_started = false
	if is_instance_valid(_orb):
		_orb.queue_free()
		_orb = null
	if _phase != Phase.DEFEATED:
		_enter(Phase.REST, 0.0)


func take_damage(amount: int) -> void:
	_strike_weak_point(amount, false)


func take_echo_damage(amount: int) -> void:
	_strike_weak_point(amount, true)


func _strike_weak_point(amount: int, empowered: bool) -> void:
	if amount <= 0 or not is_weak_point_open():
		return
	if challenge_mode:
		_weak_point_spent = true
		_weak_point_hurtbox.set_deferred(&"monitorable", false)
		amount += WEAK_POINT_BONUS[_weak_point]
		match _weak_point:
			WeakPoint.LEFT_ROOT, WeakPoint.LEFT_TIP:
				_strained_limb = -1
			WeakPoint.RIGHT_ROOT, WeakPoint.RIGHT_TIP:
				_strained_limb = 1
			WeakPoint.LEFT_FLANK, WeakPoint.RIGHT_FLANK:
				_flank_strained = true
		weak_point_sealed.emit()
	var scaled_damage: float = float(amount) * direct_damage_scale + _direct_damage_remainder
	var whole_damage: int = floori(scaled_damage)
	_direct_damage_remainder = scaled_damage - float(whole_damage)
	_apply_damage(whole_damage)
	if challenge_mode and empowered and not _follow_up_opening and current_health > 0:
		_open_echo_follow_up()


func _open_echo_follow_up() -> void:
	_follow_up_opening = true
	var hit_point: WeakPoint = _weak_point
	var on_left: bool = WEAK_POINT_POSITIONS[hit_point].x < 0.0
	if hit_point == WeakPoint.CROWN and is_instance_valid(_target):
		on_left = to_local(_target_center()).x < 0.0
	var root: WeakPoint = WeakPoint.LEFT_ROOT if on_left else WeakPoint.RIGHT_ROOT
	var flank: WeakPoint = WeakPoint.LEFT_FLANK if on_left else WeakPoint.RIGHT_FLANK
	_weak_point = flank if hit_point == root or hit_point == WeakPoint.CROWN else root
	_previous_weak_point = _weak_point
	_weak_point_spent = false
	_enter(_phase, 1.34 if cataclysm else 1.72)
	weak_point_reopened.emit()


func is_weak_point_open() -> bool:
	if _phase != Phase.RECOVER and _phase != Phase.STAGGERED:
		return false
	return not challenge_mode or (_weak_point != WeakPoint.NONE and not _weak_point_spent)


func is_crown_open() -> bool:
	return is_weak_point_open() and (not challenge_mode or _weak_point == WeakPoint.CROWN)


func strained_limb_name() -> String:
	if _strained_limb < 0:
		return "Jab tentacle strained"
	if _strained_limb > 0:
		return "Magic tentacle strained"
	return "Next windup slowed" if _flank_strained else ""


func weak_point_name() -> String:
	if not challenge_mode:
		return WEAK_POINT_NAMES[WeakPoint.CROWN]
	return WEAK_POINT_NAMES[_weak_point]


func _pick_weak_point(target_position: Vector2) -> void:
	var on_left: bool = target_position.x < 0.0
	var near_root: WeakPoint = WeakPoint.LEFT_ROOT if on_left else WeakPoint.RIGHT_ROOT
	var near_flank: WeakPoint = WeakPoint.LEFT_FLANK if on_left else WeakPoint.RIGHT_FLANK
	var near_tip: WeakPoint = WeakPoint.LEFT_TIP if on_left else WeakPoint.RIGHT_TIP
	var options: Array[WeakPoint] = [near_root, near_flank, near_tip]
	if absf(target_position.x) < 315.0 and target_position.y <= -115.0:
		options.append(WeakPoint.CROWN)
	if absf(target_position.x) < 110.0 and target_position.y <= -230.0:
		options.append(WeakPoint.RIGHT_FLANK if on_left else WeakPoint.LEFT_FLANK)
	options.erase(_previous_weak_point)
	for point: WeakPoint in options.duplicate():
		if absf(WEAK_POINT_POSITIONS[point].y - target_position.y) < 115.0:
			options.append(point)
	_weak_point = options[_random.randi_range(0, options.size() - 1)]
	_previous_weak_point = _weak_point
	_weak_point_spent = false


func arm_bell_opening() -> bool:
	if not _started or _phase == Phase.DEFEATED:
		return false
	_bell_opening = true
	return true


func has_bell_opening() -> bool:
	return _bell_opening


func _expose_weak_point(phase: Phase, normal_seconds: float) -> void:
	if not challenge_mode:
		_enter(phase, normal_seconds)
		return
	if _weak_point == WeakPoint.NONE:
		_pick_weak_point(to_local(_target_center()))
	var distance: float = to_local(_target_center()).distance_to(
		WEAK_POINT_POSITIONS[_weak_point])
	var minimum: float = 1.22 if phase == Phase.RECOVER else 1.52
	if cataclysm:
		minimum -= 0.30
	var seconds: float = clampf(minimum + maxf(distance - 105.0, 0.0) / 335.0, minimum, 2.55)
	if _bell_opening:
		seconds += 0.85
		_bell_opening = false
	_enter(phase, seconds)


func is_desperate() -> bool:
	return current_health * 2 <= max_health


func has_follow_up() -> bool:
	return _echo_pending


func is_delayed_cast() -> bool:
	return _attack == Attack.DELAYED_ORB


func weak_point_position() -> Vector2:
	if challenge_mode and _weak_point != WeakPoint.NONE:
		return to_global(WEAK_POINT_POSITIONS[_weak_point])
	return crown_position()


func crown_position() -> Vector2:
	return to_global(CROWN)


func receive_return(orb: CinderOrb) -> void:
	if orb != _orb or _phase == Phase.DEFEATED:
		return
	_orb = null
	_expose_weak_point(Phase.STAGGERED, 2.25)
	_apply_damage(4 if _has_spear else 3)
	_emit_event(&"camera_shake_requested", [7.0, 0.2])


func _physics_process(delta: float) -> void:
	_clock += delta
	_hurt_flash = maxf(0.0, _hurt_flash - delta)
	queue_redraw()
	_update_visuals()
	if not _started or _phase == Phase.DEFEATED:
		return
	if not is_instance_valid(_target):
		_target = get_tree().get_first_node_in_group(&"player") as Node2D
	if not is_instance_valid(_target):
		return

	if challenge_mode:
		_check_contact(delta)
		if not _started:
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
				_check_attack_hit(Vector2(FAULT_HALF_WIDTH * 2.0, FAULT_HEIGHT),
					Transform2D(0.0, Vector2(_fault_x, -FAULT_HEIGHT * 0.5)), _attack_damage())
		Phase.RIFT, Phase.SWEEP:
			_check_pattern()
	if _started and _remaining <= 0.0:
		_advance_phase()


func _advance_phase() -> void:
	match _phase:
		Phase.INTRO, Phase.STAGGERED:
			_enter(Phase.REST, _random.randf_range(0.40, 0.79) if challenge_mode else 1.3)
		Phase.REST:
			_begin_attack(_choose_attack())
		Phase.FEINT:
			_aim_jab()
			_enter(Phase.JAB_WINDUP, _random.randf_range(0.66, 0.97))
		Phase.JAB_WINDUP, Phase.ECHO_WINDUP:
			_landed_hit = false
			_enter(Phase.JAB, 0.19)
			_emit_event(&"camera_shake_requested", [3.0, 0.14])
		Phase.JAB:
			if _echo_pending:
				_echo_pending = false
				_aim_jab()
				_enter(Phase.ECHO_WINDUP, 0.72 if challenge_mode else 0.83)
			else:
				_expose_weak_point(Phase.RECOVER, 1.95)
		Phase.FAULT_WINDUP:
			_landed_hit = false
			_enter(Phase.FAULT, 0.26)
			_emit_event(&"camera_shake_requested", [5.0, 0.18])
		Phase.FAULT:
			_expose_weak_point(Phase.RECOVER, 2.05)
		Phase.RIFT_WINDUP:
			_enter(Phase.RIFT, _strikes.size() * RIFT_BEAT)
		Phase.SWEEP_WINDUP:
			_enter(Phase.SWEEP, _strikes.size() * SWEEP_BEAT)
		Phase.RIFT, Phase.SWEEP:
			_expose_weak_point(Phase.RECOVER, 1.20)
		Phase.CAST:
			_launch_orb()
			_enter(Phase.ORB, 0.0)
		Phase.ORB:
			if not is_instance_valid(_orb):
				if challenge_mode:
					_expose_weak_point(Phase.RECOVER, 1.20)
				else:
					_enter(Phase.REST, 1.3)
		Phase.RECOVER:
			if cataclysm:
				_enter(Phase.REST, _random.randf_range(0.10, 0.30))
			else:
				_enter(Phase.REST, _random.randf_range(0.30, 0.80) if challenge_mode else 1.05)


func _choose_attack() -> Attack:
	if challenge_mode and _strained_limb != 0:
		var available: Array[Attack]
		if _strained_limb < 0:
			available = [Attack.ORB, Attack.DELAYED_ORB, Attack.RIFT]
		else:
			available = [Attack.JAB, Attack.DOUBLE_JAB, Attack.FAULT, Attack.FEINT]
		if not is_desperate():
			available.erase(Attack.DELAYED_ORB)
			available.erase(Attack.DOUBLE_JAB)
		available.erase(_attack)
		return available[_random.randi_range(0, available.size() - 1)]
	if not challenge_mode and _opening_attacks < 2:
		_opening_attacks += 1
		return Attack.JAB if _opening_attacks == 1 else Attack.ORB

	var target_position: Vector2 = to_local(_target_center())
	var can_jab: bool = (challenge_mode and _opening_attacks == 0) or \
		not _attack in [Attack.JAB, Attack.DOUBLE_JAB, Attack.FEINT]
	var can_cast: bool = _attack != Attack.ORB and _attack != Attack.DELAYED_ORB
	if not challenge_mode and is_desperate() and not _late_pattern_shown:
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
	if challenge_mode:
		if can_jab:
			candidates.append(Attack.FEINT)
		if _attack != Attack.RIFT:
			candidates.append(Attack.RIFT)
			if target_position.y < -130.0:
				candidates.append(Attack.RIFT)
		if _attack != Attack.SWEEP:
			candidates.append(Attack.SWEEP)
	return candidates[_random.randi_range(0, candidates.size() - 1)]


func _begin_attack(attack: Attack) -> void:
	_strained_limb = 0
	_follow_up_opening = false
	if challenge_mode:
		_pick_weak_point(to_local(_target_center()))
	_attack = attack
	if challenge_mode:
		_opening_attacks += 1
	_echo_pending = attack == Attack.DOUBLE_JAB
	match attack:
		Attack.FEINT:
			_aim_jab()
			_enter(Phase.FEINT, _random.randf_range(0.30, 0.58))
		Attack.JAB, Attack.DOUBLE_JAB:
			_aim_jab()
			_enter(Phase.JAB_WINDUP, _random.randf_range(0.75, 1.04) if challenge_mode else 0.94)
		Attack.ORB, Attack.DELAYED_ORB:
			_enter(Phase.CAST, _random.randf_range(0.73, 1.17) if challenge_mode else 1.02)
		Attack.FAULT:
			_aim_fault()
			_enter(Phase.FAULT_WINDUP, 0.96 if challenge_mode else 1.05)
		Attack.RIFT, Attack.SWEEP:
			_begin_pattern(attack)


func _begin_pattern(attack: Attack) -> void:
	var target: Vector2 = to_local(_target_center())
	_strikes.clear()
	_strike_index = -1
	_landed_hit = false
	if attack == Attack.RIFT:
		var center: float = clampf(target.x, -606.0, 606.0)
		var flank: float = -1.0 if center > 0.0 else 1.0
		if absf(center) < 325.0 and _random.randf() < 0.5:
			flank *= -1.0
		var first_offset: float = 142.0 if _random.randf() < 0.5 else 276.0
		for offset: float in [0.0, flank * first_offset, flank * (418.0 - first_offset)]:
			_strikes.append(Rect2(center + offset - 32.0, -490.0, 64.0, 490.0))
		_enter(Phase.RIFT_WINDUP, 0.72)
	else:
		# One sweep through the middle band, whipped out from both shoulders. Standing on the
		# floor stays under it.
		_strikes.assign([Rect2(-640.0, -250.0, 1280.0, 180.0)])
		_enter(Phase.SWEEP_WINDUP, 0.77)


func _check_pattern() -> void:
	var elapsed: float = _duration - _remaining
	var beat: float = RIFT_BEAT if _phase == Phase.RIFT else SWEEP_BEAT
	var index: int = mini(int(elapsed / beat), _strikes.size() - 1)
	if index != _strike_index:
		_strike_index = index
		_landed_hit = false
		_emit_event(&"camera_shake_requested", [4.5, 0.12])
	if not _landed_hit and elapsed - index * beat < PATTERN_ACTIVE:
		var strike: Rect2 = _strikes[index]
		_check_limb_paths(_pattern_paths(strike, elapsed - index * beat),
			24.0 if _phase == Phase.RIFT else minf(42.0, strike.size.y * 0.40))


func _check_limb_paths(paths: Array[PackedVector2Array], width: float) -> void:
	if _landed_hit:
		return
	for path: PackedVector2Array in paths:
		for index: int in range(1, path.size()):
			var start: Vector2 = to_global(path[index - 1])
			var end: Vector2 = to_global(path[index])
			_limb_shape.radius = width * absf(global_scale.x) * 0.5
			_limb_shape.height = start.distance_to(end) + _limb_shape.radius * 2.0
			var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
			query.shape = _limb_shape
			query.collision_mask = 2
			query.transform = Transform2D(start.angle_to_point(end) + PI * 0.5, (start + end) * 0.5)
			for hit: Dictionary in get_world_2d().direct_space_state.intersect_shape(query):
				if hit[&"collider"] == _target:
					_landed_hit = true
					_target.call(&"take_damage", _attack_damage())
					return


func _attack_damage() -> int:
	if cataclysm:
		return 6
	return 3 if challenge_mode else 2


func _check_contact(delta: float) -> void:
	_contact_remaining = maxf(0.0, _contact_remaining - delta)
	if _contact_remaining > 0.0 or _phase == Phase.INTRO:
		return
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = _contact_shape
	query.collision_mask = 2
	query.transform = Transform2D(global_rotation, global_position)
	var touching: bool = false
	for hit: Dictionary in get_world_2d().direct_space_state.intersect_shape(query):
		touching = touching or hit[&"collider"] == _target
	if touching:
		_contact_remaining = 0.28
		if _target.has_method(&"take_contact_damage"):
			_target.call(&"take_contact_damage", 1)
		else:
			_target.call(&"take_damage", 1)


func _enter(phase: Phase, seconds: float) -> void:
	if _flank_strained and phase in [
		Phase.JAB_WINDUP, Phase.CAST, Phase.FAULT_WINDUP, Phase.RIFT_WINDUP,
		Phase.SWEEP_WINDUP, Phase.FEINT,
	]:
		seconds += 0.32
		_flank_strained = false
	_phase = phase
	_duration = seconds
	_remaining = seconds
	if challenge_mode:
		if phase in [Phase.INTRO, Phase.REST, Phase.DEFEATED]:
			_weak_point = WeakPoint.NONE
		if _weak_point != WeakPoint.NONE:
			_weak_point_hurtbox.set_deferred(&"position", WEAK_POINT_POSITIONS[_weak_point])
			_weak_point_shape.set_deferred(&"radius", WEAK_POINT_RADIUS[_weak_point])
	_weak_point_hurtbox.set_deferred(&"monitorable", is_weak_point_open())
	phase_changed.emit(phase)
	_emit_event(&"boss_phase_changed", [phase])


func _target_center() -> Vector2:
	return (_target as ArenaOri).combat_center() if _target is ArenaOri else _target.global_position


func _aim_jab() -> void:
	_direction = JAB_ROOT.direction_to(to_local(_target_center()))
	if _direction.is_zero_approx():
		_direction = Vector2.LEFT


func _jab_extension() -> float:
	return REACH * minf(1.0, (_duration - _remaining) / 0.065)


func _check_jab_hit() -> void:
	var length: float = _jab_extension()
	if length <= 0.0:
		return
	var center: Vector2 = JAB_ROOT + _direction * length * 0.5
	_check_attack_hit(Vector2(length, JAB_WIDTH), Transform2D(_direction.angle(), center), _attack_damage())


func _aim_fault() -> void:
	_fault_x = to_local(_target_center()).x


func _check_attack_hit(size: Vector2, local_transform: Transform2D, damage: int) -> void:
	if _overlaps_target(size, local_transform):
		_landed_hit = true
		_target.call(&"take_damage", damage)


func _overlaps_target(size: Vector2, local_transform: Transform2D) -> bool:
	_attack_shape.size = size * global_scale.abs()
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = _attack_shape
	query.collision_mask = 2
	query.transform = Transform2D(global_rotation + local_transform.get_rotation(),
		to_global(local_transform.origin))
	for hit: Dictionary in get_world_2d().direct_space_state.intersect_shape(query):
		if hit[&"collider"] == _target:
			return true
	return false


func _cast_tip() -> Vector2:
	return Vector2(119.0, -148.0 + sin(_clock * 5.0) * 5.0)


func _launch_orb() -> void:
	_cast_ball.visible = false
	_orb = ORB_SCENE.instantiate() as CinderOrb
	add_child(_orb)
	_orb.launch(to_global(_cast_tip()), self, _target, is_delayed_cast(), absf(global_scale.x))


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


func _update_visuals() -> void:
	var fallen: bool = _phase == Phase.DEFEATED
	var armless: bool = not fallen and _armless_body()
	if fallen:
		_show_body_frame(&"body_no_left", 0)
	elif _phase == Phase.CAST and _remaining <= CAST_DROP:
		_show_body_frame(&"idle", 0)
	elif _phase == Phase.CAST:
		var progress: float = 1.0 - (_remaining - CAST_DROP) / maxf(_duration - CAST_DROP, 0.001)
		_show_body_frame(&"cast_purple" if is_delayed_cast() else &"cast_blue", floori(progress * 8.0))
	elif _phase in [Phase.RIFT_WINDUP, Phase.RIFT]:
		_show_body_frame(&"cast_purple", 7)
	elif armless:
		_show_body_frame(&"body", 0)
	elif _body.animation != &"body_no_left" or not _body.is_playing():
		_body.play(&"body_no_left")

	var tint: Color = Color.WHITE
	if fallen:
		tint = FALLEN_TINT
	elif is_desperate():
		tint = Color.WHITE.lerp(Color("#ffaaaf"), 0.25 + sin(_clock * 6.0) * 0.25)
	tint = tint.lerp(Color(2.2, 2.2, 2.2), _hurt_flash / 0.18)
	for art: CanvasItem in [_body, _whip_arm, _magic_arm]:
		art.modulate = tint
	_update_whip()
	_update_magic_arm(armless)
	_update_floor_arm()
	_update_cast_ball()


## Throws the painted ball from the raised hand down to where CinderOrb launches, shrinking it to
## the projectile's size, so the orb appears exactly where the ball lands.
func _update_cast_ball() -> void:
	_cast_ball.visible = _phase == Phase.CAST and _remaining <= CAST_DROP
	if not _cast_ball.visible:
		return
	var purple: int = 1 if is_delayed_cast() else 0
	var animation: StringName = &"purple_loop" if purple else &"blue_loop"
	if _cast_ball.animation != animation or not _cast_ball.is_playing():
		_cast_ball.play(animation)
	var throw: float = ease(1.0 - _remaining / CAST_DROP, 2.0)
	var end_scale: float = CinderOrb.PURPLE_ART_SCALE if purple else CinderOrb.BLUE_ART_SCALE
	_cast_ball.position = CAST_HAND.lerp(_cast_tip(), throw)
	_cast_ball.scale = Vector2.ONE * lerpf(CAST_BALL_SCALE[purple], end_scale, throw)
	_cast_ball.offset = CAST_BALL_OFFSET[purple]


func _show_body_frame(animation: StringName, frame: int) -> void:
	if _body.animation != animation:
		_body.animation = animation
	if _body.is_playing():
		_body.pause()
	_body.frame = clampi(frame, 0, _body.sprite_frames.get_frame_count(animation) - 1)


## The no-left-arm painting carries the raised right arm. Only when the right arm acts too (the
## sweep and the right weak points) does Eclipse switch to the fully armless painting.
func _armless_body() -> bool:
	if _phase in [Phase.SWEEP_WINDUP, Phase.SWEEP]:
		return true
	return challenge_mode and _phase in [Phase.RECOVER, Phase.STAGGERED] \
		and _weak_point in [WeakPoint.RIGHT_ROOT, WeakPoint.RIGHT_TIP]


static func _load_whip_textures() -> void:
	if not _whip_textures.is_empty():
		return
	for index: int in range(WHIP_FRAMES.get_frame_count(&"spike")):
		var image: Image = WHIP_FRAMES.get_frame_texture(&"spike", index).get_image()
		image.decompress()
		# Clockwise turns the frame's bottom edge (the spike's base) into the left edge, which
		# STRETCH maps to the start of the line.
		image.rotate_90(CLOCKWISE)
		_whip_textures.append(ImageTexture.create_from_image(image))


## The left arm is always the painted spike growing out of the shoulder stub, except while a
## cast painting shows its own left arm.
func _update_whip() -> void:
	var cast_painting: bool = _phase in [Phase.CAST, Phase.RIFT_WINDUP, Phase.RIFT]
	_whip_arm.visible = not cast_painting
	if cast_painting:
		return
	var points: PackedVector2Array
	if _sweep_active():
		var strike: Rect2 = _strikes[_strike_index]
		points = _pattern_paths(strike, _duration - _remaining - _strike_index * SWEEP_BEAT)[0]
	else:
		var pose: PackedVector2Array = _tentacle_pose()
		points = _limb_points(pose[0], pose[1], pose[2])
	_set_whip(points, _whip_frame())


func _whip_frame() -> int:
	if _phase == Phase.DEFEATED:
		return WHIP_RETRACTED
	if _phase == Phase.JAB:
		# The painted spike grows with the hitbox over the jab's extension.
		var grown: float = clampf((_duration - _remaining) / 0.065, 0.0, 1.0)
		return WHIP_RISE[mini(WHIP_RISE.size() - 1, floori(grown * WHIP_RISE.size()))]
	if _phase == Phase.RECOVER and _attack in [Attack.JAB, Attack.DOUBLE_JAB] \
			and _duration - _remaining < 0.22:
		return WHIP_HOLD[1 + mini(2, floori((_duration - _remaining) / 0.22 * 3.0))]
	if _phase in [Phase.INTRO, Phase.REST, Phase.ORB, Phase.RECOVER, Phase.STAGGERED]:
		return WHIP_HOLD[floori(_clock * 6.0) % WHIP_HOLD.size()]
	return WHIP_HOLD[0]


## Lays the spike frame along points so its painted tip lands on the last point.
func _set_whip(points: PackedVector2Array, frame: int) -> void:
	var length: float = 0.0
	for index: int in range(1, points.size()):
		length += points[index - 1].distance_to(points[index])
	var overshoot: float = length * (1.0 / WHIP_PAINTED_FRACTION - 1.0)
	points.append(points[-1] + points[-2].direction_to(points[-1]) * overshoot)
	_whip_arm.points = points
	_whip_arm.width = clampf((length + overshoot) * 0.5, WHIP_MIN_WIDTH, WHIP_MAX_WIDTH)
	_whip_arm.texture = _whip_textures[clampi(frame, 0, _whip_textures.size() - 1)]


func _update_magic_arm(armless: bool) -> void:
	if not armless:
		_magic_arm.visible = false
		return
	var points: PackedVector2Array
	var width: float = 17.0
	if _sweep_active():
		var strike: Rect2 = _strikes[_strike_index]
		points = _pattern_paths(strike, _duration - _remaining - _strike_index * SWEEP_BEAT)[1]
		width = minf(42.0, strike.size.y * 0.40)
	else:
		var pose: PackedVector2Array = _tentacle_pose()
		points = _limb_points(pose[3], pose[4], pose[5])
	_set_arm(_magic_arm, points, width)


func _set_arm(arm: Line2D, points: PackedVector2Array, hit_width: float) -> void:
	arm.visible = points.size() >= 2
	if not arm.visible:
		return
	arm.points = points
	arm.width = hit_width * ARM_ART_RATIO
	var tip: Sprite2D = arm.get_node("Tip")
	var heading: Vector2 = points[-2].direction_to(points[-1])
	tip.position = points[-1]
	tip.rotation = heading.angle()
	tip.flip_v = heading.x < 0.0


func _sweep_active() -> bool:
	if _phase != Phase.SWEEP or _strike_index < 0 or _strike_index >= _strikes.size():
		return false
	return _duration - _remaining - _strike_index * SWEEP_BEAT < PATTERN_ACTIVE


## Plays the floor arm in step with Fault: ground glow in the lock window, the rise while the
## column hits, then the retraction during the recovery.
func _update_floor_arm() -> void:
	var frame: int = -1
	if _phase == Phase.FAULT_WINDUP and _remaining <= FAULT_LOCK_TIME:
		frame = 0 if _remaining > FAULT_LOCK_TIME * 0.5 else 1
	elif _phase == Phase.FAULT:
		frame = mini(2 + floori((1.0 - _remaining / maxf(_duration, 0.001)) * 4.0), 5)
	elif _phase == Phase.RECOVER and _attack == Attack.FAULT:
		frame = 6 + floori((_duration - _remaining) / FLOOR_ARM_FRAME_TIME)
	_floor_arm.visible = frame >= 0 and frame < _floor_arm.sprite_frames.get_frame_count(&"erupt")
	if _floor_arm.visible:
		_floor_arm.position = Vector2(_fault_x, 0.0)
		_floor_arm.frame = frame


func _draw() -> void:
	var fallen: bool = _phase == Phase.DEFEATED
	if is_crown_open():
		var glow: Color = Color("#ffdc86").lerp(Color.WHITE, _hurt_flash / 0.18)
		draw_arc(CROWN, 36.0 + sin(_clock * 11.0) * 3.0, 0.0, TAU, 40, glow, 2.0, true)
	if _phase in [Phase.JAB_WINDUP, Phase.ECHO_WINDUP, Phase.JAB, Phase.FAULT_WINDUP, Phase.FAULT]:
		var jab_tip: Vector2 = _tentacle_pose()[2]
		var fault: bool = _phase in [Phase.FAULT_WINDUP, Phase.FAULT]
		var claw_color: Color = CRIMSON if fault else _jab_color()
		if _phase == Phase.JAB:
			draw_line(JAB_ROOT, jab_tip, Color(claw_color, 0.30), JAB_WIDTH, true)
		draw_circle(jab_tip, 13.0, Color(claw_color, 0.40), true, -1.0, true)
		if _phase == Phase.JAB_WINDUP and _echo_pending:
			draw_arc(jab_tip, 16.0, 0.0, TAU, 24, claw_color, 2.0, true)
			draw_arc(jab_tip, 23.0, 0.0, TAU, 24, claw_color, 2.0, true)
	elif _phase == Phase.CAST and _remaining > CAST_DROP:
		var progress: float = 1.0 - _remaining / _duration
		var charge: Color = VIOLET if is_delayed_cast() else CYAN
		draw_arc(CAST_HAND, 52.0 - 18.0 * progress, 0.0, TAU, 42, charge, 2.0, true)
		if is_delayed_cast():
			draw_arc(CAST_HAND, 60.0, 0.0, TAU, 42, charge, 2.0, true)
	if _phase in [Phase.JAB_WINDUP, Phase.ECHO_WINDUP, Phase.FEINT]:
		_draw_jab_tell()
	elif _phase in [Phase.FAULT_WINDUP, Phase.FAULT]:
		_draw_fault()
	elif _phase in [Phase.RIFT_WINDUP, Phase.RIFT, Phase.SWEEP_WINDUP, Phase.SWEEP]:
		_draw_pattern()
	if challenge_mode and not fallen:
		for side: float in [-1.0, 1.0]:
			var edge: PackedVector2Array = PackedVector2Array()
			for index: int in range(4):
				var point: Vector2 = CONTACT_OUTLINE[index]
				edge.append(Vector2(absf(point.x) * side, point.y))
			draw_polyline(edge, Color(CRIMSON, 0.28), 2.0, true)
	if challenge_mode and _weak_point != WeakPoint.NONE:
		_draw_weak_point()
	if _strained_limb != 0:
		var scar: Vector2 = Vector2(118 * _strained_limb, -65)
		draw_line(scar - Vector2(9, 9), scar + Vector2(9, 9), CRIMSON, 3.0, true)
		draw_line(scar + Vector2(-9, 9), scar + Vector2(9, -9), CRIMSON, 3.0, true)


func _draw_weak_point() -> void:
	var point: Vector2 = WEAK_POINT_POSITIONS[_weak_point]
	var radius: float = WEAK_POINT_RADIUS[_weak_point]
	var open: bool = is_weak_point_open()
	var color: Color = Color("#ffe29d") if open else Color("#d0b5a5")
	if _weak_point_spent:
		draw_arc(point, radius * 0.64, 0.15, PI * 0.9, 18, Color(color, 0.45), 2.0, true)
		return
	if open:
		var pulse: float = 2.0 + sin(_clock * 13.0) * 2.0
		draw_circle(point, radius + pulse, Color(color, 0.18), true, -1.0, true)
		draw_arc(point, radius, 0.0, TAU, 36, color, 3.0, true)
		draw_circle(point, radius * 0.36, color, true, -1.0, true)
		var remaining: float = _remaining / _duration
		draw_arc(point, radius + 6.0, -PI / 2.0, -PI / 2.0 + TAU * remaining,
			36, Color(color, 0.70), 2.0, true)
	else:
		for quadrant: int in range(4):
			var angle: float = PI * 0.5 * quadrant + PI * 0.15
			draw_arc(point, radius, angle, angle + PI * 0.18, 8, color, 2.0, true)
		draw_circle(point, 4.0, color, true, -1.0, true)


## Returns the jab limb's root, joint and tip, then the magic limb's root, joint and tip.
func _tentacle_pose() -> PackedVector2Array:
	# Both limbs grow from the painted shoulder stubs; the whip hangs out to the left at rest
	# and the right arm rests in the idle painting's raised pose.
	var left_root: Vector2 = ARMLESS_LEFT_SHOULDER if _armless_body() else LEFT_SHOULDER
	var jab_joint: Vector2 = LEFT_REST_JOINT + Vector2(0, sin(_clock * 3.0) * 4.0)
	var jab_tip: Vector2 = LEFT_REST_TIP + Vector2(0, sin(_clock * 3.0) * 8.0)
	var magic_joint: Vector2 = RIGHT_REST_JOINT + Vector2(cos(_clock * 3.0) * 4.0, 0)
	var magic_tip: Vector2 = RIGHT_REST_TIP + Vector2(0, cos(_clock * 3.0) * 9.0)
	if _phase in [Phase.JAB_WINDUP, Phase.ECHO_WINDUP]:
		# The whip is cocked up beside the head, leaning away from the aim, then snaps forward.
		jab_tip = JAB_ROOT + Vector2(-60, -195) - _direction * 40.0
		jab_joint = JAB_ROOT + Vector2(-112, -62)
	elif _phase == Phase.FEINT:
		jab_tip = JAB_ROOT + Vector2(-52, -172) - _direction * 36.0
		jab_joint = JAB_ROOT + Vector2(-104, -55)
	elif _phase == Phase.JAB:
		jab_tip = JAB_ROOT + _direction * _jab_extension()
		jab_joint = JAB_ROOT
	elif _phase in [Phase.FAULT_WINDUP, Phase.FAULT]:
		var locked: bool = _phase == Phase.FAULT or _remaining <= FAULT_LOCK_TIME
		var entry: float = clampf(_fault_x, -156.0, 156.0)
		jab_tip = Vector2(entry, -5) if locked else Vector2(-150, -262)
		jab_joint = Vector2(-150, -120)
	elif _phase in [Phase.SWEEP_WINDUP, Phase.SWEEP]:
		# Both arms cocked overhead, ready to whip out through the middle band.
		jab_joint = Vector2(-150, -250)
		jab_tip = Vector2(-118, -300)
		magic_joint = Vector2(150, -255)
		magic_tip = Vector2(122, -305)
	elif _phase == Phase.RECOVER and _attack in [Attack.JAB, Attack.DOUBLE_JAB]:
		var recoil: float = maxf(1.0 - (_duration - _remaining) / 0.22, 0.0)
		jab_tip = jab_tip.lerp(JAB_ROOT + _direction * REACH, recoil)
		jab_joint = jab_joint.lerp(JAB_ROOT, recoil)

	if challenge_mode and _phase in [Phase.RECOVER, Phase.STAGGERED]:
		match _weak_point:
			WeakPoint.LEFT_ROOT, WeakPoint.LEFT_TIP:
				jab_tip = WEAK_POINT_POSITIONS[_weak_point]
				jab_joint = Vector2(-150, -150)
			WeakPoint.RIGHT_ROOT, WeakPoint.RIGHT_TIP:
				magic_tip = WEAK_POINT_POSITIONS[_weak_point]
				magic_joint = Vector2(150, -150)
	return PackedVector2Array([left_root, jab_joint, jab_tip, RIGHT_SHOULDER, magic_joint, magic_tip])


func _jab_color() -> Color:
	return VIOLET if _attack == Attack.DOUBLE_JAB else AMBER


func _draw_jab_tell() -> void:
	var color: Color = Color(_jab_color(), 0.92 if _remaining <= LOCK_TIME else 0.43)
	if _phase == Phase.FEINT:
		color = Color(VIOLET, 0.40)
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
		Color(CRIMSON, 0.16))


func _draw_pattern() -> void:
	var rift: bool = _phase in [Phase.RIFT_WINDUP, Phase.RIFT]
	var windup: bool = _phase in [Phase.RIFT_WINDUP, Phase.SWEEP_WINDUP]
	var color: Color = RIFT_COLOR if rift else SWEEP_COLOR
	var beat: float = RIFT_BEAT if rift else SWEEP_BEAT
	var elapsed: float = _duration - _remaining
	for index: int in range(_strikes.size()):
		if not windup and index < _strike_index:
			continue
		var strike: Rect2 = _strikes[index]
		var active: bool = not windup and index == _strike_index \
			and elapsed - index * beat < PATTERN_ACTIVE
		if not windup and index == _strike_index and not active:
			continue
		var opacity: float = 0.035 if active else (0.065 if index <= _strike_index + 1 else 0.025)
		draw_rect(strike, Color(color, opacity))
		draw_rect(strike, Color(color, minf(1.0, opacity * 3.5)), false, 2.0)
		if rift:
			var gate: Vector2 = Vector2(strike.get_center().x, strike.position.y + 6.0)
			draw_arc(gate, strike.size.x * 0.43, 0.0, TAU, 30, color, 3.0, true)
			if active or index == _strike_index + 1:
				_draw_rift_tether(gate, color, active)
			if active:
				_draw_attack_paths(_pattern_paths(strike, elapsed - index * beat), RIFT_COLOR, 24.0)
		elif not active and index == _strike_index + 1:
			var lane: float = strike.get_center().y
			draw_dashed_line(Vector2(strike.position.x, lane), Vector2(strike.end.x, lane),
				Color(SWEEP_COLOR, 0.70), 3.0, 17.0, true, true)


func _rift_cast_tip() -> Vector2:
	return RIFT_TIP


func _draw_rift_tether(gate: Vector2, color: Color, active: bool) -> void:
	var tip: Vector2 = _rift_cast_tip()
	var arch: Vector2 = Vector2(lerpf(tip.x, gate.x, 0.52), gate.y - 34.0)
	var points: PackedVector2Array = PackedVector2Array()
	for index: int in range(17):
		var weight: float = float(index) / 16.0
		points.append(tip.bezier_interpolate(arch, arch, gate, weight))
	draw_polyline(points, Color(color, 0.68 if active else 0.37), 3.0, true)


func _pattern_paths(strike: Rect2, elapsed: float) -> Array[PackedVector2Array]:
	var paths: Array[PackedVector2Array] = []
	if _phase == Phase.RIFT:
		var gate: Vector2 = Vector2(strike.get_center().x, strike.position.y + 6.0)
		var reach: float = lerpf(0.87, 1.0, clampf(elapsed / 0.08, 0.0, 1.0))
		var tip: Vector2 = gate.lerp(Vector2(gate.x, -10.0), reach)
		var bend: float = sin(_clock * 18.0) * 19.0
		paths.append(_limb_points(gate, gate.lerp(tip, 0.54) + Vector2(bend, 0), tip))
	else:
		var reach: float = lerpf(0.88, 1.0, clampf(elapsed / 0.08, 0.0, 1.0))
		for side: float in [-1.0, 1.0]:
			var root: Vector2 = ARMLESS_LEFT_SHOULDER if side < 0.0 else RIGHT_SHOULDER
			var lane: float = strike.get_center().y
			var joint: Vector2 = Vector2(150.0 * side, lane + strike.size.y * 0.15)
			var tip: Vector2 = Vector2(strike.size.x * 0.5 * reach * side, lane)
			paths.append(_limb_points(root, joint, tip))
	return paths


func _limb_points(root: Vector2, joint: Vector2, tip: Vector2) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for index: int in range(19):
		var weight: float = float(index) / 18.0
		points.append(root.bezier_interpolate(joint, joint.lerp(tip, 0.60), tip, weight))
	return points


func _draw_attack_paths(paths: Array[PackedVector2Array], color: Color, width: float) -> void:
	for points: PackedVector2Array in paths:
		_draw_limb_points(points, color, width)


func _draw_limb_points(points: PackedVector2Array, color: Color, width: float) -> void:
	draw_polyline(points, INK, width + 4.0, true)
	draw_polyline(points, color.darkened(0.24), width, true)
	draw_polyline(points, color, width * 0.64, true)
	draw_polyline(points, color.lightened(0.28), maxf(width * 0.13, 1.0), true)
	for index: int in range(3, points.size() - 1, 3):
		var normal: Vector2 = (points[index + 1] - points[index - 1]).normalized().orthogonal()
		var point: Vector2 = points[index] + normal * width * 0.20
		draw_circle(point, maxf(width * 0.11, 1.2), color.darkened(0.45), true, -1.0, true)
	draw_circle(points[-1], width * 0.5, color, true, -1.0, true)
