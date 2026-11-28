class_name ArenaOri
extends Player

signal echo_changed(charged: bool)

var echo_swing: bool = false
var _echo_charged: bool = false
var _echo_lift: bool = false
var _health_before: int


func _ready() -> void:
	super._ready()
	# The orb can detect either of Ori's active slash polygons.
	_side_hitbox.monitorable = true
	_down_hitbox.monitorable = true
	_health_before = _health.current
	health_changed.connect(_on_arena_health_changed)


func combat_center() -> Vector2:
	return $CollisionShape2D.global_position


func take_damage(amount: int) -> void:
	if amount > 0 and _state_machine.get_state_name() == &"Dash" and not _echo_lift:
		_set_echo(true)
	super.take_damage(amount)


func take_contact_damage(amount: int) -> void:
	super.take_damage(amount)


func reward_timed_reflection() -> void:
	if not echo_swing and _attack_animator.is_playing() \
			and _attack_animator.current_animation_position <= attack_startup + 0.075:
		_set_echo(true)


func begin_attack(kind: StringName) -> void:
	echo_swing = _echo_charged and Input.is_action_pressed(&"down")
	if echo_swing:
		_set_echo(false)
	super.begin_attack(kind)


func end_attack() -> void:
	super.end_attack()
	echo_swing = false


func wants_dash() -> bool:
	return super.wants_dash() or (_controls_enabled and _dash_buffer_left > 0.0
		and _echo_charged and Input.is_action_pressed(&"up"))


func begin_dash() -> void:
	_echo_lift = _echo_charged and Input.is_action_pressed(&"up")
	if _echo_lift:
		_set_echo(false)
	super.begin_dash()
	_air_dashes_left = maxi(0, _air_dashes_left)


func dash_step(delta: float) -> void:
	if not _echo_lift:
		super.dash_step(delta)
		return
	velocity = Vector2(facing * dash_speed * 0.28, -dash_speed)
	move_and_slide()


func end_dash() -> void:
	super.end_dash()
	_echo_lift = false


func _on_arena_health_changed(current: int, _maximum: int) -> void:
	if current < _health_before:
		_set_echo(false)
	_health_before = current


func _set_echo(charged: bool) -> void:
	if _echo_charged != charged:
		_echo_charged = charged
		echo_changed.emit(charged)
