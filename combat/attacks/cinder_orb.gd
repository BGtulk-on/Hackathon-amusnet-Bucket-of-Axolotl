class_name CinderOrb
extends Area2D

const ORB_SPEED: float = 305.0
const RETURN_SPEED: float = 810.0
# The blue orb homes for its first 0.78 s and expires after 3.5 s. The purple orb homes until it
# is struck back, hits the player or breaks on terrain, and turns harder the longer it chases so
# it cannot circle the player forever.
const HOMING_TIME: float = 0.78
const BLUE_LIFETIME: float = 3.5
const TURN_RATE: float = 2.15
const PURPLE_TURN_GAIN: float = 0.9
const VIOLET: Color = Color("#d9a0ff")
# Fits for the painted balls in cinder_orb_frames.tres; the blue fit lives on the Sprite node.
const BLUE_ART_SCALE: float = 0.8
const BLUE_ART_OFFSET: Vector2 = Vector2(-4, 11)
const PURPLE_ART_SCALE: float = 0.55
const PURPLE_ART_OFFSET: Vector2 = Vector2(-14, 8)

var _boss: Node2D
var _target: Node2D
var _heading: Vector2
var _last_position: Vector2
var _age: float = 0.0
var _return_age: float = 0.0
var _speed_scale: float = 1.0
var _relentless: bool = false
var _reflected: bool = false
var _spent: bool = false

@onready var _sprite: AnimatedSprite2D = $Sprite


## purple launches the relentless orb, which never stops homing.
func launch(origin: Vector2, boss: Node2D, target: Node2D, purple: bool = false,
		speed_scale: float = 1.0) -> void:
	global_position = origin
	_last_position = origin
	_boss = boss
	_target = target
	_relentless = purple
	_speed_scale = speed_scale
	_aim()
	if purple:
		# The purple painting is larger and sits off-centre.
		_sprite.scale = Vector2.ONE * PURPLE_ART_SCALE
		_sprite.offset = PURPLE_ART_OFFSET
	_sprite.play(&"purple_loop" if purple else &"blue_loop")


func is_relentless() -> bool:
	return _relentless


func _target_center() -> Vector2:
	return (_target as ArenaOri).combat_center() if _target is ArenaOri else _target.global_position


func _aim() -> void:
	if is_instance_valid(_target):
		_heading = global_position.direction_to(_target_center())
	if _heading.is_zero_approx():
		_heading = Vector2.RIGHT


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)


func try_reflect() -> void:
	if not _spent and not _reflected:
		_reflected = true
		var parent: Node2D = get_parent() as Node2D
		CombatBurst.spawn(parent, global_position, Color("#ffd189"), 36.0 * _speed_scale, 0.38)
		_sprite.modulate = Color(2.0, 1.55, 0.7)
		set_deferred(&"collision_layer", 0)
		set_deferred(&"monitoring", false)


func _physics_process(delta: float) -> void:
	_age += delta
	var expired: bool = not _relentless and not _reflected and _age > BLUE_LIFETIME
	if _spent or not is_instance_valid(_boss) or expired:
		queue_free()
		return
	_last_position = global_position

	if _reflected:
		_return_age += delta
		if _return_age > 2.0:
			queue_free()
			return
		var crown: Vector2 = _boss.call(&"crown_position")
		global_position = global_position.move_toward(crown, RETURN_SPEED * _speed_scale * delta)
		if global_position.distance_squared_to(crown) <= 10.0 * 10.0:
			_spent = true
			_boss.call(&"receive_return", self)
			queue_free()
	else:
		var homing: bool = _relentless or _age < HOMING_TIME
		if homing and is_instance_valid(_target):
			var turn: float = TURN_RATE + (_age * PURPLE_TURN_GAIN if _relentless else 0.0)
			var desired_angle: float = global_position.angle_to_point(_target_center())
			_heading = Vector2.from_angle(rotate_toward(_heading.angle(), desired_angle, delta * turn))
		global_position += _heading * ORB_SPEED * _speed_scale * delta
	queue_redraw()


func _on_body_entered(body: Node2D) -> void:
	if _spent or _reflected:
		return
	if body.is_in_group(&"player"):
		for area: Area2D in get_overlapping_areas():
			if (area.collision_layer & 8) != 0:
				_reflect_from(area)
				return
		body.call(&"take_damage", 2 if _speed_scale > 1.0 else 1)
	elif body.is_in_group(&"one_way_terrain"):
		# Orbs fly through jump-through platforms; solid stone breaks them.
		return
	_spent = true
	queue_free()


func _on_area_entered(area: Area2D) -> void:
	if (area.collision_layer & 8) != 0:
		_reflect_from(area)


func _reflect_from(area: Area2D) -> void:
	if _spent or _reflected:
		return
	try_reflect()
	var striker: Node = area.get_parent()
	if area is Hitbox and striker != null:
		striker = striker.get_parent()
	if striker != null and striker.has_method(&"reward_timed_reflection"):
		striker.call(&"reward_timed_reflection")


func _draw() -> void:
	var color: Color = VIOLET if _relentless else Color("#82e4ff")
	if _reflected:
		color = Color("#ffcf70")
	var motion: Vector2 = to_local(_last_position).normalized()
	draw_line(motion * 37.0, Vector2.ZERO, Color(color, 0.35), 10.0, true)
