class_name Eclipse
extends Node2D

signal health_changed(current: int, maximum: int)
signal died
signal phase_changed(phase: int)
## The hand from the earth tore out the floor around global_x (half_width each side, in global
## px). The arena removes that floor for the rest of the fight, never under Eclipse itself.
signal floor_stolen(global_x: float, half_width: float)

enum Phase {
	INTRO, REST, JAB_WINDUP, JAB, CAST, ORB, RECOVER, STAGGERED, DEFEATED,
	FAULT_WINDUP, FAULT, SWEEP_WINDUP, SWEEP, STEAL_WINDUP, STEAL,
}
enum Attack { JAB, ORB, DELAYED_ORB, FAULT, STEAL, SWEEP }

const ORB_SCENE: PackedScene = preload("res://combat/attacks/cinder_orb.tscn")
const VULNERABLE_OUTLINE_SHADER: Shader = preload("res://combat/boss/vulnerable_outline.gdshader")
const NO_BLADE_FRAMES: SpriteFrames = preload("res://combat/boss/eclipse_frames_no_blade.tres")
const FLOOR_ARM_NO_BLADE_FRAMES: SpriteFrames = preload("res://combat/boss/floor_arm_frames_no_blade.tres")
const EMERGE_DURATION: float = 1.35
const CROWN: Vector2 = Vector2(0, -287)
const REACH: float = 618.0
const LOCK_TIME: float = 0.48
# The whip arm grows from behind the shoulder stub of the no-left-arm painting
# (whip_arm/boss_body_no_left_arm*.png), tucked slightly inside the torso so the base never shows.
const LEFT_SHOULDER: Vector2 = Vector2(-42, -181)
# Shoulder stubs of the fully armless painting (stretched arms/boss_body.png), used while both
# arms act (Sweep), tucked inside the torso behind Body.
const ARMLESS_LEFT_SHOULDER: Vector2 = Vector2(-52, -214)
const RIGHT_SHOULDER: Vector2 = Vector2(54, -220)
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
const STEAL_SINK_FRAME_TIME: float = 0.1
# Tile Steal: a hand rises from the floor where the player stands, then tears out 3 tiles of it.
# It never reaches under Eclipse: the rubble at its feet spans about 130 px either side.
const STEAL_FRAMES: SpriteFrames = preload("res://combat/boss/tile_steal_frames.tres")
const STEAL_NO_BLADE_FRAMES: SpriteFrames = preload("res://combat/boss/tile_steal_frames_no_blade.tres")
const STEAL_HALF_WIDTH: float = 60.0
const STEAL_MIN_DISTANCE: float = 130.0 + STEAL_HALF_WIDTH
const STEAL_MAX_USES: int = 3
const STEAL_HAND_SCALE: float = 0.8
# In the 182x362 tile_steal frames, the hook's inner grip sits near y = 140 (41 px above centre),
# so offsetting by +41 puts the hook right over the top lip of the floor (y = 0) while the arm
# extends down across the floor slab.
const STEAL_HAND_OFFSET_Y: float = 41.0
const STEAL_DRAG_DISTANCE: float = 150.0
# Hand frames: 0-3 rise, 4-8 grip, 9-10 sink back.
const STEAL_RISE: int = 4
const STEAL_GRIP_END: int = 9
# Painted orb centres in the cast frames, in boss space (Body: 1.85x scale, offset (-3, -128)).
const CAST_HAND: Vector2 = Vector2(94, -408)
# The painted ball is thrown from the hand to the orb's launch point over the end of CAST.
const CAST_DROP: float = 0.22
const CAST_BALL_SCALE: Array[float] = [1.5, 1.44]
const CAST_BALL_OFFSET: Array[Vector2] = [Vector2(-4, 11), Vector2(-14, 8)]
# arm_shaft.png is 24 px tall but only 17 px of it is painted limb.
const ARM_ART_RATIO: float = 24.0 / 17.0
# The whip spike frames (whip_arm_frames.tres) are drawn along WhipArm, stretched end to end.
# The painted tip stops at 86% of the frame, so the line runs past the intended tip by the rest.
const WHIP_FRAMES: SpriteFrames = preload("res://combat/boss/whip_arm_frames.tres")
const WHIP_NO_BLADE_FRAMES: SpriteFrames = preload("res://combat/boss/whip_arm_frames_no_blade.tres")
const WHIP_PAINTED_FRACTION: float = 0.86
# Width keeps the frame near its painted proportions (length = 2 x width) within these limits;
# at full reach the shaft (18 of 128 px) matches the 34 px jab hitbox.
const WHIP_MIN_WIDTH: float = 150.0
const WHIP_MAX_WIDTH: float = 242.0
# Spike frame indices in erupt order: 0-4 rise, 5 full, 6-8 hold, 9-10 retract.
const WHIP_RISE: Array[int] = [1, 2, 3, 4, 5]
const WHIP_HOLD: Array[int] = [5, 6, 7, 8]
const WHIP_RETRACTED: int = 10
# Each arm's part of the hurtbox: capsules laid along the curve the arm is drawn on.
const ARM_HURT_SEGMENTS: int = 5
# Arms ease toward each new pose instead of snapping (about 0.12 s to settle); the jab and its
# recoil stay instant. The bend point may not bulge more than this share of the arm's chord.
const POSE_EASE: float = 25.0
const ELBOW_REACH: float = 0.6
# The claw tip's painted base: 12 px thick, centred 60.5 px down its left edge.
const CLAW_BASE: Vector2 = Vector2(0, 60.5)
const CLAW_BASE_THICKNESS: float = 12.0
const FALLEN_TINT: Color = Color(0.42, 0.38, 0.47)
const SWEEP_BEAT: float = 0.85
const PATTERN_ACTIVE: float = 0.19
const BODY_OUTLINE: Array[Vector2] = [
	Vector2(-118, 0), Vector2(-118, -38), Vector2(-90, -215), Vector2(-35, -360),
	Vector2(78, -360), Vector2(112, -215), Vector2(132, -38), Vector2(132, 0),
]
const CONTACT_OUTLINE: Array[Vector2] = [
	Vector2(-123, -1), Vector2(-123, -40), Vector2(-95, -215), Vector2(-42, -305),
	Vector2(84, -305), Vector2(117, -215), Vector2(137, -40), Vector2(137, -1),
]

@export_range(1, 100) var max_health: int = 12
@export var start_automatically: bool = true
@export var challenge_mode: bool = false
@export var cataclysm: bool = false
## Damage of every hit that lands while Eclipse is open, whatever part of it is struck.
@export_range(1, 20) var hit_damage: int = 2

var current_health: int
var direct_damage_scale: float = 1.0
## Multiplies the damage a reflected orb deals (the final fight counts health in
## larger units, see Blessings.BOSS_HEALTH).
var damage_unit: int = 1
## True for this run only when the player chose the Boss Weapon blessing:
## swaps Eclipse's body textures to the no-blade set and nerfs its attack damage.
var weapon_stolen: bool = false
var can_steal_at: Callable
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
var _late_pattern_shown: bool = false
var _fault_x: float
var _steal_x: float
var _stolen_xs: Array[float] = []
var _steal_hand: AnimatedSprite2D
var _landed_hit: bool = false
var _contact_remaining: float = 0.0
# Eclipse takes one hit per opening (RECOVER or STAGGERED).
var _window_spent: bool = false
var _whip_hurt: Array[CollisionShape2D] = []
# Eased (joint, tip) of each arm; the roots stay pinned to the painted shoulder stubs.
var _left_pose: PackedVector2Array = PackedVector2Array()
var _right_pose: PackedVector2Array = PackedVector2Array()
var _pose_target: PackedVector2Array = PackedVector2Array()
var _armless: bool = false
var _right_returning: bool = false
var _magic_hurt: Array[CollisionShape2D] = []
var _strikes: Array[Rect2] = []
var _strike_index: int = 0
var _has_spear: bool = false
var _orb: CinderOrb
var _clock: float = 0.0
var _hurt_flash: float = 0.0
var _vulnerable_glow: float = 0.0
var _outline_material: ShaderMaterial
var _started: bool = false
var _submerged: bool = false
var _emerge_burst_spawned: bool = false
var _collapse_burst_spawned: bool = false

# The spike frames rotated so each frame's base (bottom edge) starts the WhipArm line.
static var _whip_textures: Array[Texture2D] = []
static var _whip_no_blade_textures: Array[Texture2D] = []

@onready var _hurtbox: Area2D = $Hurtbox
@onready var _body: AnimatedSprite2D = $Body
@onready var _whip_arm: Line2D = $WhipArm
@onready var _magic_arm: Line2D = $MagicArm
@onready var _floor_arm: AnimatedSprite2D = $FloorArm
@onready var _cast_ball: AnimatedSprite2D = $CastBall


func _ready() -> void:
	_random.randomize()
	# The painted art draws behind this node.
	for art: CanvasItem in [_whip_arm, _magic_arm, _body, _floor_arm, _cast_ball]:
		art.show_behind_parent = true
	_setup_vulnerable_outline()
	_load_whip_textures()
	_build_arm_hurt_shapes()
	_build_joints()
	_build_steal_hand()
	if challenge_mode:
		_fit_rooted_body()
	_apply_weapon_stolen_visuals()
	current_health = max_health
	_report_health()
	if start_automatically:
		start_intro()
	else:
		_set_submerged(true)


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


func _build_arm_hurt_shapes() -> void:
	for arm: Array[CollisionShape2D] in [_whip_hurt, _magic_hurt]:
		for index: int in range(ARM_HURT_SEGMENTS):
			var piece: CollisionShape2D = CollisionShape2D.new()
			piece.shape = CapsuleShape2D.new()
			piece.disabled = true
			_hurtbox.add_child(piece)
			arm.append(piece)


## Lays the arm's capsules along the painted part of its line so the arm itself can be struck.
func _fit_arm_hurt(pieces: Array[CollisionShape2D], arm: Line2D, shown: bool) -> void:
	var points: PackedVector2Array = arm.get_meta(&"hurt_points", PackedVector2Array())
	var active: bool = shown and points.size() >= 2
	var radius: float = arm.get_meta(&"hurt_radius", 12.0)
	for index: int in range(pieces.size()):
		var piece: CollisionShape2D = pieces[index]
		piece.set_deferred(&"disabled", not active)
		if not active:
			continue
		var last: int = points.size() - 1
		var start: Vector2 = points[roundi(float(index) / pieces.size() * last)]
		var end: Vector2 = points[roundi(float(index + 1) / pieces.size() * last)]
		var capsule: CapsuleShape2D = piece.shape as CapsuleShape2D
		capsule.radius = radius
		capsule.height = start.distance_to(end) + radius * 2.0
		piece.position = (start + end) * 0.5
		piece.rotation = start.angle_to_point(end) + PI * 0.5


func configure(has_spear: bool, maximum: int) -> void:
	_has_spear = has_spear
	max_health = maxi(maximum, 1)
	current_health = max_health
	_direct_damage_remainder = 0.0
	if is_node_ready():
		_report_health()


func set_weapon_stolen(stolen: bool) -> void:
	weapon_stolen = stolen
	if is_node_ready():
		_apply_weapon_stolen_visuals()


func _apply_weapon_stolen_visuals() -> void:
	if not weapon_stolen or _body == null:
		return
	var current_anim: StringName = _body.animation
	var was_playing: bool = _body.is_playing()
	_body.sprite_frames = NO_BLADE_FRAMES
	if was_playing and _body.sprite_frames.has_animation(current_anim):
		_body.play(current_anim)
	if _floor_arm != null:
		_floor_arm.sprite_frames = FLOOR_ARM_NO_BLADE_FRAMES
	if _steal_hand != null:
		_steal_hand.sprite_frames = STEAL_NO_BLADE_FRAMES


func start_intro() -> void:
	if _started or not is_node_ready():
		return
	_started = true
	_submerged = false
	_emerge_burst_spawned = false
	$RootedBody/CollisionShape2D.set_deferred(&"disabled", true)
	_opening_attacks = 0
	_late_pattern_shown = false
	_stolen_xs.clear()
	_enter(Phase.INTRO, EMERGE_DURATION)
	_emit_event(&"camera_shake_requested", [10.0, 0.70])


func stop_attacks() -> void:
	_started = false
	if is_instance_valid(_orb):
		_orb.queue_free()
		_orb = null
	if _phase != Phase.DEFEATED:
		_enter(Phase.REST, 0.0)


## Any part of Eclipse (trunk, head, whip or right arm) can be hit once per opening, and every hit
## deals hit_damage whatever struck it.
func take_damage(amount: int) -> void:
	if amount <= 0 or not is_vulnerable():
		return
	_window_spent = true
	_hurtbox.set_deferred(&"monitorable", false)
	var scaled_damage: float = float(hit_damage) * direct_damage_scale + _direct_damage_remainder
	var whole_damage: int = floori(scaled_damage)
	_direct_damage_remainder = scaled_damage - float(whole_damage)
	_apply_damage(whole_damage)


## Open after an attack (RECOVER) or a reflected orb (STAGGERED), until hit once.
func is_vulnerable() -> bool:
	return _phase in [Phase.RECOVER, Phase.STAGGERED] and not _window_spent


## Opens Eclipse for one hit. Challenge modes use one fixed window length for every attack.
func _open_window(phase: Phase, normal_seconds: float) -> void:
	var seconds: float = normal_seconds
	if challenge_mode:
		seconds = 1.45 if phase == Phase.RECOVER else 1.75
		if cataclysm:
			seconds -= 0.30
	_enter(phase, seconds)


func is_desperate() -> bool:
	return current_health * 2 <= max_health


func is_delayed_cast() -> bool:
	return _attack == Attack.DELAYED_ORB


## Damage from outside the fight's rules (Echo's falling stones): lands even when
## the boss is not open to hits.
func deal_damage(amount: int) -> void:
	_apply_damage(amount)


func crown_position() -> Vector2:
	return to_global(CROWN)


func receive_return(orb: CinderOrb) -> void:
	if orb != _orb or _phase == Phase.DEFEATED:
		return
	_orb = null
	_open_window(Phase.STAGGERED, 2.25)
	_apply_damage((4 if _has_spear else 3) * damage_unit)
	_emit_event(&"camera_shake_requested", [7.0, 0.2])


func _physics_process(delta: float) -> void:
	# Stillness (a blessing) slows the boss's world; the player keeps full speed.
	delta *= Blessings.world_time_scale
	for sprite: AnimatedSprite2D in [_body, _cast_ball, _steal_hand]:
		if is_instance_valid(sprite):
			sprite.speed_scale = Blessings.world_time_scale
	_clock += delta
	_hurt_flash = maxf(0.0, _hurt_flash - delta)
	if _phase == Phase.DEFEATED:
		_remaining = maxf(_remaining - delta, 0.0)
		_update_visuals(delta)
		return
	if not _started:
		_update_visuals(delta)
		return
	if not is_instance_valid(_target):
		_target = get_tree().get_first_node_in_group(&"player") as Node2D
	if not is_instance_valid(_target):
		_update_visuals(delta)
		return

	if challenge_mode and _phase != Phase.INTRO:
		_check_contact(delta)
		if not _started:
			_update_visuals(delta)
			return
	_remaining = maxf(_remaining - delta, 0.0)
	match _phase:
		Phase.JAB_WINDUP:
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
				var height: float = _fault_height()
				_check_attack_hit(Vector2(FAULT_HALF_WIDTH * 2.0, height),
					Transform2D(0.0, Vector2(_fault_x, -height * 0.5)), _attack_damage())
		Phase.SWEEP:
			_check_pattern()
	if _started and _remaining <= 0.0 and (_phase != Phase.ORB or not is_instance_valid(_orb)):
		_advance_phase()
	_update_visuals(delta)


func _advance_phase() -> void:
	match _phase:
		Phase.INTRO, Phase.STAGGERED:
			_enter(Phase.REST, _random.randf_range(0.40, 0.79) if challenge_mode else 1.3)
		Phase.REST:
			_begin_attack(_choose_attack())
		Phase.JAB_WINDUP:
			_landed_hit = false
			_enter(Phase.JAB, 0.19)
			_emit_event(&"camera_shake_requested", [3.0, 0.14])
		Phase.JAB:
			_open_window(Phase.RECOVER, 1.95)
		Phase.FAULT_WINDUP:
			_landed_hit = false
			_enter(Phase.FAULT, 0.26)
			_emit_event(&"camera_shake_requested", [5.0, 0.18])
		Phase.FAULT:
			_open_window(Phase.RECOVER, 2.05)
		Phase.STEAL_WINDUP:
			_stolen_xs.append(_steal_x)
			_enter(Phase.STEAL, 0.45)
			floor_stolen.emit(to_global(Vector2(_steal_x, 0.0)).x, STEAL_HALF_WIDTH * absf(global_scale.x))
			_emit_event(&"camera_shake_requested", [6.0, 0.22])
		Phase.STEAL:
			_open_window(Phase.RECOVER, 1.9)
		Phase.SWEEP_WINDUP:
			var sweep_duration: float = maxf(float(_strikes.size() - 1) * SWEEP_BEAT, 0.0) + PATTERN_ACTIVE + 0.08
			_enter(Phase.SWEEP, sweep_duration)
		Phase.SWEEP:
			_open_window(Phase.RECOVER, 1.20)
		Phase.CAST:
			_launch_orb()
			_enter(Phase.ORB, 0.0)
		Phase.ORB:
			if not is_instance_valid(_orb):
				if challenge_mode:
					_open_window(Phase.RECOVER, 1.20)
				else:
					_enter(Phase.REST, 1.3)
		Phase.RECOVER:
			if cataclysm:
				_enter(Phase.REST, _random.randf_range(0.10, 0.30))
			else:
				_enter(Phase.REST, _random.randf_range(0.30, 0.80) if challenge_mode else 1.05)


func _choose_attack() -> Attack:
	if not challenge_mode and _opening_attacks < 2:
		_opening_attacks += 1
		return Attack.JAB if _opening_attacks == 1 else Attack.ORB

	var target_position: Vector2 = to_local(_target_center())
	var can_jab: bool = (challenge_mode and _opening_attacks == 0) or _attack != Attack.JAB
	var can_cast: bool = _attack != Attack.ORB and _attack != Attack.DELAYED_ORB
	if not challenge_mode and is_desperate() and not _late_pattern_shown:
		_late_pattern_shown = true
		if can_cast:
			return Attack.DELAYED_ORB

	var candidates: Array[Attack] = []
	if can_jab:
		candidates.append(Attack.JAB)
		# An elevated player is exposed to the thrust and safe from a ground strike.
		if target_position.y < -110.0:
			candidates.append(Attack.JAB)
	if can_cast:
		candidates.append(Attack.ORB)
		if absf(target_position.x) > 430.0:
			candidates.append(Attack.ORB)
		# The purple orb shows up now and then from the start, and often once Eclipse is desperate.
		candidates.append(Attack.DELAYED_ORB)
		if is_desperate():
			candidates.append_array([Attack.DELAYED_ORB, Attack.DELAYED_ORB])
	if _attack != Attack.FAULT and target_position.y >= -80.0:
		candidates.append_array([Attack.FAULT, Attack.FAULT])
	# The hand from the earth steals floor under a grounded player clear of Eclipse's own ground.
	if _attack != Attack.STEAL and _can_steal(target_position):
		candidates.append(Attack.STEAL)
	if _attack != Attack.SWEEP:
		candidates.append(Attack.SWEEP)
	return candidates[_random.randi_range(0, candidates.size() - 1)]


func _can_steal(target_position: Vector2) -> bool:
	if _stolen_xs.size() >= STEAL_MAX_USES or target_position.y < -80.0:
		return false
	if absf(target_position.x) < STEAL_MIN_DISTANCE:
		return false
	for prev_x: float in _stolen_xs:
		if absf(target_position.x - prev_x) < STEAL_HALF_WIDTH * 2.0:
			return false
	if can_steal_at.is_valid():
		var global_x: float = to_global(Vector2(target_position.x, 0.0)).x
		return bool(can_steal_at.call(global_x, STEAL_HALF_WIDTH * absf(global_scale.x)))
	return true


func _begin_attack(attack: Attack) -> void:
	_attack = attack
	if challenge_mode:
		_opening_attacks += 1
	match attack:
		Attack.JAB:
			_aim_jab()
			_enter(Phase.JAB_WINDUP, _random.randf_range(0.75, 1.04) if challenge_mode else 0.94)
		Attack.ORB, Attack.DELAYED_ORB:
			_enter(Phase.CAST, _random.randf_range(0.73, 1.17) if challenge_mode else 1.02)
		Attack.FAULT:
			_aim_fault()
			_enter(Phase.FAULT_WINDUP, 0.96 if challenge_mode else 1.05)
		Attack.SWEEP:
			_begin_sweep()
		Attack.STEAL:
			# The hand rises where the player stood, never closer than Eclipse's own ground.
			var target_x: float = to_local(_target_center()).x
			var side: float = 1.0 if target_x >= 0.0 else -1.0
			_steal_x = side * maxf(absf(target_x), STEAL_MIN_DISTANCE)
			_enter(Phase.STEAL_WINDUP, 0.95 if challenge_mode else 1.05)


## One sweep through the middle band, whipped out from both shoulders. Standing on the floor
## stays under it.
func _begin_sweep() -> void:
	_strikes.assign([Rect2(-640.0, -250.0, 1280.0, 180.0)])
	_strike_index = -1
	_landed_hit = false
	_enter(Phase.SWEEP_WINDUP, 0.77)


func _check_pattern() -> void:
	var elapsed: float = _duration - _remaining
	var beat: float = SWEEP_BEAT
	var index: int = mini(int(elapsed / beat), _strikes.size() - 1)
	if index != _strike_index:
		_strike_index = index
		_landed_hit = false
		_emit_event(&"camera_shake_requested", [4.5, 0.12])
	if not _landed_hit and elapsed - index * beat < PATTERN_ACTIVE:
		var strike: Rect2 = _strikes[index]
		_check_limb_paths(_pattern_paths(strike, elapsed - index * beat), minf(42.0, strike.size.y * 0.40))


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
	return 1 if weapon_stolen else 2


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
	_phase = phase
	_duration = seconds
	_remaining = seconds
	if phase in [Phase.RECOVER, Phase.STAGGERED]:
		_window_spent = false
	_hurtbox.set_deferred(&"monitorable", is_vulnerable())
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


func _fault_height() -> float:
	var rise: float = clampf((_duration - _remaining) / 0.12, 0.0, 1.0)
	return lerpf(48.0, FAULT_HEIGHT, rise)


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


## Orbs leave from the painted ball in the raised hand.
func _cast_tip() -> Vector2:
	return CAST_HAND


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
		_collapse_burst_spawned = false
		_enter(Phase.DEFEATED, EMERGE_DURATION)
		$RootedBody/CollisionShape2D.set_deferred(&"disabled", true)
		if is_instance_valid(_orb):
			_orb.queue_free()
		_emit_event(&"camera_shake_requested", [14.0, 0.75])
		died.emit()
		_emit_event(&"boss_defeated", [])


func _report_health() -> void:
	health_changed.emit(current_health, max_health)
	_emit_event(&"boss_health_changed", [current_health, max_health])


func _emit_event(event: StringName, arguments: Array) -> void:
	var events: Node = get_node_or_null("/root/Events")
	if events != null and events.has_signal(event):
		events.callv(&"emit_signal", [event] + arguments)


func _update_visuals(delta: float) -> void:
	if _submerged:
		for node: CanvasItem in [_body, _whip_arm, _magic_arm, _floor_arm, _cast_ball]:
			if node != null:
				node.visible = false
		return
	var emerging: bool = _phase == Phase.INTRO
	_body.visible = true
	var fallen: bool = _phase == Phase.DEFEATED
	var sweeping: bool = _phase in [Phase.SWEEP_WINDUP, Phase.SWEEP]
	if sweeping:
		_right_returning = true
	# After Crosslash the drawn right arm eases back to the painted pose before the body swaps.
	_armless = not fallen and (sweeping or _right_returning)
	_pose_target = _tentacle_pose()
	_ease_poses(delta)
	if _right_returning and not sweeping and _right_settled():
		_right_returning = false
	var armless: bool = _armless
	var idle_pose: bool = _uses_idle_animation(armless)
	if emerging:
		_update_emerge_visuals()
	elif fallen:
		_update_collapse_visuals()
	elif _phase == Phase.CAST and _remaining <= CAST_DROP:
		_show_body_frame(&"idle", 0)
	elif _phase == Phase.CAST:
		var progress: float = 1.0 - (_remaining - CAST_DROP) / maxf(_duration - CAST_DROP, 0.001)
		_show_body_frame(&"cast_purple" if is_delayed_cast() else &"cast_blue", floori(progress * 8.0))
	elif armless:
		_show_body_frame(&"body", 0)
	elif idle_pose:
		if _body.animation != &"idle" or not _body.is_playing():
			_body.play(&"idle")
	elif _body.animation != &"body_no_left" or not _body.is_playing():
		_body.play(&"body_no_left")

	var tint: Color = Color.WHITE
	if not fallen and is_desperate():
		tint = Color.WHITE.lerp(Color("#ffaaaf"), 0.25 + sin(_clock * 6.0) * 0.25)
	tint = tint.lerp(Color(2.2, 2.2, 2.2), _hurt_flash / 0.18)
	for art: CanvasItem in [_body, _whip_arm, _magic_arm]:
		art.modulate = tint
	_update_vulnerable_outline(delta)
	_update_whip(idle_pose)
	_update_magic_arm(armless)
	if emerging or fallen:
		_whip_arm.visible = false
		_magic_arm.visible = false
	_fit_arm_hurt(_whip_hurt, _whip_arm, not emerging and not fallen and _phase != Phase.CAST)
	# The right arm is either drawn (Crosslash) or painted raised on the body; both can be struck.
	_fit_arm_hurt(_magic_hurt, _magic_arm, not emerging and not fallen)
	_update_floor_arm()
	_update_steal_hand()
	_update_cast_ball()


func _uses_idle_animation(armless: bool) -> bool:
	if armless or _phase == Phase.DEFEATED or _phase == Phase.CAST:
		return false
	if _phase in [Phase.INTRO, Phase.REST, Phase.ORB, Phase.STAGGERED]:
		return true
	if _phase == Phase.RECOVER:
		var jab_recoil: bool = _attack == Attack.JAB and _duration - _remaining < 0.22
		return not jab_recoil
	return false


func _set_submerged(submerged: bool) -> void:
	_submerged = submerged
	$RootedBody/CollisionShape2D.set_deferred(&"disabled", submerged)


## Plays the hand-drawn emerge frame sequence on _body during Phase.INTRO.
func _update_emerge_visuals() -> void:
	var progress: float = clampf((_duration - _remaining) / maxf(_duration, 0.001), 0.0, 1.0)
	var frame_count: int = _body.sprite_frames.get_frame_count(&"emerge")
	var frame_idx: int = mini(floori(progress * float(frame_count)), frame_count - 1)
	_show_body_frame(&"emerge", frame_idx)
	if not _emerge_burst_spawned and progress >= 0.45:
		_emerge_burst_spawned = true
		_emit_event(&"camera_shake_requested", [22.0, 0.85])
		var parent_node: Node = get_parent()
		if parent_node != null:
			CombatBurst.spawn(parent_node, global_position, Color("#8a2b3e"), 104.0 * absf(global_scale.x), 0.72, true)
			CombatBurst.spawn(parent_node, global_position, Color("#565b6b"), 82.0 * absf(global_scale.x), 0.56, true)
	if progress >= 0.70:
		var rooted_shape: CollisionShape2D = $RootedBody/CollisionShape2D
		if rooted_shape.disabled:
			_push_target_clear_of_body()
			rooted_shape.set_deferred(&"disabled", false)


## Plays the emerge sequence in reverse on defeat, leaving only frame 0 (the hole) behind.
func _update_collapse_visuals() -> void:
	var progress: float = clampf((_duration - _remaining) / maxf(_duration, 0.001), 0.0, 1.0)
	var frame_count: int = _body.sprite_frames.get_frame_count(&"emerge")
	var frame_idx: int = maxi(frame_count - 1 - floori(progress * float(frame_count)), 0)
	_show_body_frame(&"emerge", frame_idx)
	if not _collapse_burst_spawned and progress >= 0.45:
		_collapse_burst_spawned = true
		_emit_event(&"camera_shake_requested", [22.0, 0.85])
		var parent_node: Node = get_parent()
		if parent_node != null:
			CombatBurst.spawn(parent_node, global_position, Color("#8a2b3e"), 104.0 * absf(global_scale.x), 0.72, true)
			CombatBurst.spawn(parent_node, global_position, Color("#565b6b"), 82.0 * absf(global_scale.x), 0.56, true)


func _push_target_clear_of_body() -> void:
	if not is_instance_valid(_target):
		return
	var local_target: Vector2 = to_local(_target_center())
	if local_target.x > -132.0 and local_target.x < 146.0 and local_target.y > -365.0:
		var side: float = -1.0 if local_target.x <= 7.0 else 1.0
		var safe_global_x: float = to_global(Vector2(side * 150.0, 0.0)).x
		_target.global_position.x = safe_global_x


func _setup_vulnerable_outline() -> void:
	_outline_material = ShaderMaterial.new()
	_outline_material.shader = VULNERABLE_OUTLINE_SHADER
	for art: CanvasItem in [_body, _whip_arm, _magic_arm, _magic_arm.get_node("Tip") as CanvasItem]:
		art.material = _outline_material


func _update_vulnerable_outline(delta: float) -> void:
	if _outline_material == null:
		return
	var target: float = 1.0 if is_vulnerable() else 0.0
	_vulnerable_glow = move_toward(_vulnerable_glow, target, delta * 7.5)
	var pulse: float = 0.78 + 0.22 * sin(_clock * 8.0)
	_outline_material.set_shader_parameter(&"glow_strength", _vulnerable_glow * pulse)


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
	_cast_ball.position = CAST_HAND
	_cast_ball.scale = Vector2.ONE * lerpf(CAST_BALL_SCALE[purple], end_scale, throw)
	_cast_ball.offset = CAST_BALL_OFFSET[purple]


func _show_body_frame(animation: StringName, frame: int) -> void:
	if _body.animation != animation:
		_body.animation = animation
	if _body.is_playing():
		_body.pause()
	_body.frame = clampi(frame, 0, _body.sprite_frames.get_frame_count(animation) - 1)


func _build_joints() -> void:
	# Draw both arms behind Body so their bases tuck cleanly under the painted shoulder stubs.
	move_child(_whip_arm, 0)
	move_child(_magic_arm, 0)
	# The claw grows to the shaft's painted thickness and its base tucks over the shaft's end.
	var claw: Sprite2D = _magic_arm.get_node("Tip")
	claw.centered = false
	claw.scale = Vector2.ONE * (17.0 / CLAW_BASE_THICKNESS)
	claw.offset = Vector2(-6.0, -CLAW_BASE.y)


func _ease_poses(delta: float) -> void:
	var target_left: PackedVector2Array = PackedVector2Array([_pose_target[1], _pose_target[2]])
	var target_right: PackedVector2Array = PackedVector2Array([_pose_target[4], _pose_target[5]])
	var weight: float = 1.0 - exp(-POSE_EASE * delta)
	var strike: bool = _phase == Phase.JAB or (_phase == Phase.RECOVER
		and _attack == Attack.JAB and _duration - _remaining < 0.22)
	_left_pose = _blend_pose(_left_pose, target_left, 1.0 if strike else weight)
	_right_pose = _blend_pose(_right_pose, target_right, weight)


static func _blend_pose(current: PackedVector2Array, target: PackedVector2Array,
		weight: float) -> PackedVector2Array:
	if current.size() != target.size():
		return target
	var blended: PackedVector2Array = PackedVector2Array()
	for index: int in range(target.size()):
		blended.append(current[index].lerp(target[index], weight))
	return blended


func _right_settled() -> bool:
	return _right_pose.size() == 2 and _right_pose[0].distance_to(_pose_target[4]) < 4.0 \
		and _right_pose[1].distance_to(_pose_target[5]) < 4.0


## The curve from a shoulder through the eased bend to the tip. The bend stays between the
## shoulder and the tip and within ELBOW_REACH of the chord, so the arm never folds backwards.
func _arm_curve(root: Vector2, pose: PackedVector2Array) -> PackedVector2Array:
	var joint: Vector2 = pose[0]
	var tip: Vector2 = pose[1]
	var chord: Vector2 = tip - root
	var span: float = chord.length()
	if span > 1.0:
		var along: float = clampf((joint - root).dot(chord) / (span * span), 0.0, 1.0)
		var foot: Vector2 = root + chord * along
		var bulge: Vector2 = (joint - foot).limit_length(span * ELBOW_REACH)
		joint = foot + bulge
	return _limb_points(root, joint, tip)


static func _load_whip_textures() -> void:
	if _whip_textures.is_empty():
		for index: int in range(WHIP_FRAMES.get_frame_count(&"spike")):
			var image: Image = WHIP_FRAMES.get_frame_texture(&"spike", index).get_image()
			image.decompress()
			# Clockwise turns the frame's bottom edge (the spike's base) into the left edge, which
			# STRETCH maps to the start of the line.
			image.rotate_90(CLOCKWISE)
			_whip_textures.append(ImageTexture.create_from_image(image))
	if _whip_no_blade_textures.is_empty():
		for index: int in range(WHIP_NO_BLADE_FRAMES.get_frame_count(&"spike")):
			var image: Image = WHIP_NO_BLADE_FRAMES.get_frame_texture(&"spike", index).get_image()
			image.decompress()
			image.rotate_90(CLOCKWISE)
			_whip_no_blade_textures.append(ImageTexture.create_from_image(image))


## The left arm is the painted spike growing out of the shoulder stub while attacking; when idle
## or casting, the body painting carries its own left arm.
func _update_whip(idle_pose: bool) -> void:
	var hide_whip: bool = _phase == Phase.CAST or idle_pose
	_whip_arm.visible = not hide_whip
	if hide_whip:
		if idle_pose:
			_whip_arm.set_meta(&"hurt_points", _limb_points(LEFT_SHOULDER, LEFT_REST_JOINT, LEFT_REST_TIP))
			_whip_arm.set_meta(&"hurt_radius", 15.0)
		return
	var points: PackedVector2Array
	if _sweep_active():
		var strike: Rect2 = _strikes[_strike_index]
		points = _pattern_paths(strike, _duration - _remaining - _strike_index * SWEEP_BEAT)[0]
		# The crack sets the pose, so the arm eases back from where the sweep left it.
		_left_pose = PackedVector2Array([points[points.size() / 2], points[-1]])
	else:
		points = _arm_curve(_pose_target[0], _left_pose)
	_set_whip(points, _whip_frame())


func _whip_frame() -> int:
	if _phase == Phase.DEFEATED:
		return WHIP_RETRACTED
	if _phase == Phase.JAB:
		# The painted spike grows with the hitbox over the jab's extension.
		var grown: float = clampf((_duration - _remaining) / 0.065, 0.0, 1.0)
		return WHIP_RISE[mini(WHIP_RISE.size() - 1, floori(grown * WHIP_RISE.size()))]
	if _phase == Phase.RECOVER and _attack == Attack.JAB \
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
	_whip_arm.set_meta(&"hurt_points", points.duplicate())
	points.append(points[-1] + points[-2].direction_to(points[-1]) * overshoot)
	_whip_arm.points = points
	_whip_arm.width = clampf((length + overshoot) * 0.5, WHIP_MIN_WIDTH, WHIP_MAX_WIDTH)
	# The painted shaft is 18 of the frame's 128 px.
	_whip_arm.set_meta(&"hurt_radius", _whip_arm.width * 9.0 / 128.0 + 4.0)
	var textures: Array[Texture2D] = _whip_no_blade_textures if weapon_stolen else _whip_textures
	_whip_arm.texture = textures[clampi(frame, 0, textures.size() - 1)]


func _update_magic_arm(armless: bool) -> void:
	if not armless:
		_magic_arm.visible = false
		# The paintings carry the right arm raised; its hurt shape follows that curve.
		_magic_arm.set_meta(&"hurt_points", _limb_points(RIGHT_SHOULDER, RIGHT_REST_JOINT, RIGHT_REST_TIP))
		_magic_arm.set_meta(&"hurt_radius", 15.0)
		return
	var points: PackedVector2Array
	var width: float = 17.0
	if _sweep_active():
		var strike: Rect2 = _strikes[_strike_index]
		points = _pattern_paths(strike, _duration - _remaining - _strike_index * SWEEP_BEAT)[1]
		width = minf(42.0, strike.size.y * 0.40)
		_right_pose = PackedVector2Array([points[points.size() / 2], points[-1]])
	else:
		points = _arm_curve(_pose_target[3], _right_pose)
	_set_arm(_magic_arm, points, width)


func _set_arm(arm: Line2D, points: PackedVector2Array, hit_width: float) -> void:
	arm.visible = points.size() >= 2
	if not arm.visible:
		return
	arm.points = points
	arm.width = hit_width * ARM_ART_RATIO
	arm.set_meta(&"hurt_points", points)
	arm.set_meta(&"hurt_radius", hit_width * 0.5 + 2.0)
	var tip: Sprite2D = arm.get_node("Tip")
	var heading: Vector2 = points[-2].direction_to(points[-1])
	tip.position = points[-1]
	tip.rotation = heading.angle()
	tip.flip_v = heading.x < 0.0
	# The claw's painted base matches the shaft's painted thickness.
	tip.scale = Vector2.ONE * (hit_width / CLAW_BASE_THICKNESS)


func _sweep_active() -> bool:
	if _phase != Phase.SWEEP or _strike_index < 0 or _strike_index >= _strikes.size():
		return false
	return _duration - _remaining - _strike_index * SWEEP_BEAT < PATTERN_ACTIVE


func _build_steal_hand() -> void:
	_steal_hand = AnimatedSprite2D.new()
	_steal_hand.name = &"StealHand"
	_steal_hand.sprite_frames = STEAL_FRAMES
	_steal_hand.animation = &"steal"
	_steal_hand.scale = Vector2.ONE * STEAL_HAND_SCALE
	# Position the hook right over the top edge of the floor slab while the shaft spans below.
	_steal_hand.offset = Vector2(0.0, STEAL_HAND_OFFSET_Y)
	_steal_hand.z_index = 2
	_steal_hand.visible = false
	add_child(_steal_hand)


## The hand rises up to hook over the top of the floor, grips and drags the floor downward,
## then sinks out of view.
func _update_steal_hand() -> void:
	var frame: int = -1
	var y_offset: float = 0.0
	var elapsed: float = _duration - _remaining
	var progress: float = clampf(elapsed / maxf(_duration, 0.001), 0.0, 1.0)
	if _phase == Phase.STEAL_WINDUP:
		frame = mini(floori(progress * STEAL_RISE), STEAL_RISE - 1)
		y_offset = lerpf(85.0, 0.0, ease(progress, 0.45))
	elif _phase == Phase.STEAL:
		frame = STEAL_RISE + mini(floori(progress * (STEAL_GRIP_END - STEAL_RISE)), STEAL_GRIP_END - STEAL_RISE - 1)
		y_offset = lerpf(0.0, STEAL_DRAG_DISTANCE, ease(progress, 2.0))
	elif _phase == Phase.RECOVER and _attack == Attack.STEAL:
		frame = STEAL_GRIP_END + floori(elapsed / STEAL_SINK_FRAME_TIME)
		y_offset = STEAL_DRAG_DISTANCE + elapsed * 180.0
	_steal_hand.visible = frame >= 0 and frame < STEAL_FRAMES.get_frame_count(&"steal")
	if _steal_hand.visible:
		_steal_hand.position = Vector2(_steal_x, y_offset)
		_steal_hand.frame = frame


## Plays the floor arm in step with Fault: early telegraph once locked, rise while the column
## hits, then retraction during recovery.
func _update_floor_arm() -> void:
	var frame: int = -1
	if _phase == Phase.FAULT_WINDUP and _remaining <= FAULT_LOCK_TIME:
		var warn_progress: float = 1.0 - _remaining / maxf(FAULT_LOCK_TIME, 0.001)
		frame = mini(floori(warn_progress * 2.0), 1)
	elif _phase == Phase.FAULT:
		frame = mini(2 + floori((1.0 - _remaining / maxf(_duration, 0.001)) * 4.0), 5)
	elif _phase == Phase.RECOVER and _attack == Attack.FAULT:
		frame = 6 + floori((_duration - _remaining) / FLOOR_ARM_FRAME_TIME)
	_floor_arm.visible = frame >= 0 and frame < _floor_arm.sprite_frames.get_frame_count(&"erupt")
	if _floor_arm.visible:
		_floor_arm.position = Vector2(_fault_x, 0.0)
		_floor_arm.frame = frame


## Returns the jab limb's root, joint and tip, then the magic limb's root, joint and tip.
func _tentacle_pose() -> PackedVector2Array:
	# Both limbs grow from the painted shoulder stubs; the whip hangs out to the left at rest
	# and the right arm rests in the idle painting's raised pose.
	var left_root: Vector2 = ARMLESS_LEFT_SHOULDER if _armless else LEFT_SHOULDER
	var jab_joint: Vector2 = LEFT_REST_JOINT + Vector2(0, sin(_clock * 3.0) * 4.0)
	var jab_tip: Vector2 = LEFT_REST_TIP + Vector2(0, sin(_clock * 3.0) * 8.0)
	var magic_joint: Vector2 = RIGHT_REST_JOINT + Vector2(cos(_clock * 3.0) * 4.0, 0)
	var magic_tip: Vector2 = RIGHT_REST_TIP + Vector2(0, cos(_clock * 3.0) * 9.0)
	if _phase == Phase.JAB_WINDUP:
		# The whip is cocked up beside the head, leaning away from the aim, then snaps forward.
		jab_tip = JAB_ROOT + Vector2(-60, -195) - _direction * 40.0
		jab_joint = JAB_ROOT + Vector2(-112, -62)
	elif _phase == Phase.JAB:
		jab_tip = JAB_ROOT + _direction * _jab_extension()
		jab_joint = JAB_ROOT
	elif _phase in [Phase.FAULT_WINDUP, Phase.FAULT]:
		var locked: bool = _phase == Phase.FAULT or _remaining <= FAULT_LOCK_TIME
		var entry: float = clampf(_fault_x, -156.0, 156.0)
		jab_tip = Vector2(entry, -5) if locked else Vector2(-150, -262)
		jab_joint = Vector2(-150, -120)
	elif _phase in [Phase.STEAL_WINDUP, Phase.STEAL]:
		# The whip plunges into the floor while the hand rises where the player stands.
		jab_tip = Vector2(clampf(_steal_x, -156.0, 156.0), -5)
		jab_joint = Vector2(-150, -120)
	elif _phase in [Phase.SWEEP_WINDUP, Phase.SWEEP]:
		# Both arms cocked overhead, ready to whip out through the middle band.
		jab_joint = Vector2(-150, -250)
		jab_tip = Vector2(-118, -300)
		magic_joint = Vector2(150, -255)
		magic_tip = Vector2(122, -305)
	elif _phase == Phase.RECOVER and _attack == Attack.JAB:
		var recoil: float = maxf(1.0 - (_duration - _remaining) / 0.22, 0.0)
		jab_tip = jab_tip.lerp(JAB_ROOT + _direction * REACH, recoil)
		jab_joint = jab_joint.lerp(JAB_ROOT, recoil)

	return PackedVector2Array([left_root, jab_joint, jab_tip, RIGHT_SHOULDER, magic_joint, magic_tip])


func _pattern_paths(strike: Rect2, elapsed: float) -> Array[PackedVector2Array]:
	var paths: Array[PackedVector2Array] = []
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
