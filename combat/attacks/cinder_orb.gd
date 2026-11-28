class_name CinderOrb
extends Area2D

const ORB_SPEED: float = 305.0
const RETURN_SPEED: float = 810.0
const DELAY: float = 0.75
const DELAYED_SPEED: float = 385.0
const VIOLET: Color = Color("#d9a0ff")

var _boss: Node2D
var _target: Node2D
var _heading: Vector2
var _last_position: Vector2
var _age: float = 0.0
var _return_age: float = 0.0
var _delay: float = 0.0
var _speed_scale: float = 1.0
var _delayed: bool = false
var _reflected: bool = false
var _spent: bool = false


func launch(origin: Vector2, boss: Node2D, target: Node2D, delayed: bool = false,
		speed_scale: float = 1.0) -> void:
	global_position = origin
	_last_position = origin
	_boss = boss
	_target = target
	_delayed = delayed
	_speed_scale = speed_scale
	_delay = DELAY if delayed else 0.0
	_aim()


func is_charging() -> bool:
	return _delay > 0.0 and not _reflected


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
		set_deferred(&"collision_layer", 0)
		set_deferred(&"monitoring", false)


func _physics_process(delta: float) -> void:
	_age += delta
	if _spent or not is_instance_valid(_boss) or (not _reflected and _age > 3.5):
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
	elif _delay > 0.0:
		_delay = maxf(0.0, _delay - delta)
		if _delay <= 0.0:
			_aim()
			# A player already touching the orb never triggers a second body_entered.
			for body: Node2D in get_overlapping_bodies():
				_on_body_entered(body)
	else:
		if not _delayed and _age < 0.78 and is_instance_valid(_target):
			var desired_angle: float = global_position.angle_to_point(_target_center())
			_heading = Vector2.from_angle(rotate_toward(_heading.angle(), desired_angle, delta * 2.15))
		var speed: float = DELAYED_SPEED if _delayed else ORB_SPEED
		global_position += _heading * speed * _speed_scale * delta
	queue_redraw()


func _on_body_entered(body: Node2D) -> void:
	if _spent or _reflected:
		return
	if body.is_in_group(&"player"):
		for area: Area2D in get_overlapping_areas():
			if (area.collision_layer & 8) != 0:
				_reflect_from(area)
				return
		if is_charging():
			return
		body.call(&"take_damage", 2 if _speed_scale > 1.0 else 1)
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
	var color: Color = VIOLET if _delayed else Color("#82e4ff")
	if _reflected:
		color = Color("#ffcf70")
	if is_charging():
		var progress: float = _delay / DELAY
		draw_arc(Vector2.ZERO, lerpf(20.0, 50.0, progress), 0.0, TAU, 42, color, 3.0, true)
	var motion: Vector2 = to_local(_last_position).normalized()
	draw_line(motion * 37.0, Vector2.ZERO, Color(color, 0.35), 10.0, true)
	draw_circle(Vector2.ZERO, 19.0, Color(color, 0.20), true, -1.0, true)
	draw_circle(Vector2.ZERO, 12.0, color, true, -1.0, true)
	draw_circle(Vector2.ZERO, 6.0, Color("#f5ffff"), true, -1.0, true)
	draw_arc(Vector2.ZERO, 16.0, _age * 8.0, _age * 8.0 + 4.5, 24, color, 2.0, true)
