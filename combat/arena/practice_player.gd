extends CharacterBody2D

signal health_changed(current: int, maximum: int)
signal died
signal echo_changed(charged: bool)

const MAX_HEALTH: int = 6
const MOVE_SPEED: float = 285.0
const JUMP_SPEED: float = 552.0
const GRAVITY: float = 1050.0
const DASH_TIME: float = 0.15
const ATTACK_TIME: float = 0.18
const SWORD_REACH: float = 88.0
const SWORD_HALF_ANGLE: float = 0.50

var movement_scale: float = 1.0

var _health: int = MAX_HEALTH
var _facing: float = 1.0
var _invulnerable: float = 0.0
var _dash: float = 0.0
var _dash_ready: bool = true
var _swing: float = 0.0
var _swing_cooldown: float = 0.0
var _attack: Area2D
var _attack_shape: CollisionShape2D
var _hit_ids: Array[int] = []
var _attack_damage: int = 1
var _controls_enabled: bool = true
var _jump_buffer: float = 0.0
var _coyote: float = 0.0
var _attack_buffer: float = 0.0
var _combo_step: int = 0
var _combo_remaining: float = 0.0
var _echo_charged: bool = false
var _echo_swing: bool = false
var _echo_attack_pending: bool = false
var _echo_lift: bool = false
var _dash_rewarded: bool = false
var _dash_cooldown: float = 0.0
var _swing_damage: int = 1
var _clock: float = 0.0
var _mouse_attack_pending: bool = false
var _pending_attack_facing: float = 1.0
var _pending_attack_angle: float = 0.0
var _swing_facing: float = 1.0
var _swing_angle: float = 0.0
var _dash_facing: float = 1.0
var _slash_polygon: PackedVector2Array = PackedVector2Array()


func _ready() -> void:
	add_to_group(&"player")
	collision_layer = 2
	collision_mask = 5
	_bind(&"move_left", KEY_LEFT, KEY_A)
	_bind(&"move_right", KEY_RIGHT, KEY_D)
	_bind(&"jump", KEY_SPACE)
	_bind(&"up", KEY_W, KEY_UP)
	_bind(&"down", KEY_S, KEY_DOWN)
	_bind_attack()
	_bind(&"dash", KEY_SHIFT)
	_bind(&"interact", KEY_R)

	var body_shape: CollisionShape2D = CollisionShape2D.new()
	var capsule: CapsuleShape2D = CapsuleShape2D.new()
	capsule.radius = 13.0
	capsule.height = 38.0
	body_shape.shape = capsule
	add_child(body_shape)

	_attack = Area2D.new()
	_attack.collision_layer = 8
	_attack.collision_mask = 4
	_attack_shape = CollisionShape2D.new()
	var blade: ConvexPolygonShape2D = ConvexPolygonShape2D.new()
	_slash_polygon.append(Vector2(8, 0))
	for index: int in range(13):
		var angle: float = lerpf(-SWORD_HALF_ANGLE, SWORD_HALF_ANGLE, float(index) / 12.0)
		_slash_polygon.append(Vector2.from_angle(angle) * SWORD_REACH)
	blade.points = _slash_polygon
	_attack_shape.shape = blade
	_attack_shape.disabled = true
	_attack.add_child(_attack_shape)
	add_child(_attack)
	_attack.area_entered.connect(_on_attack_area_entered)
	health_changed.emit(_health, MAX_HEALTH)


func _bind_attack() -> void:
	if not InputMap.has_action(&"attack"):
		InputMap.add_action(&"attack")
	for event: InputEvent in InputMap.action_get_events(&"attack"):
		if event is InputEventKey and (event.physical_keycode == KEY_J or event.keycode == KEY_J):
			InputMap.action_erase_event(&"attack", event)
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	if not InputMap.action_has_event(&"attack", click):
		InputMap.action_add_event(&"attack", click)


func _unhandled_input(event: InputEvent) -> void:
	if _controls_enabled and event is InputEventMouseButton:
		if event.is_action_pressed(&"attack"):
			var local_click: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
			_pending_attack_facing = _facing if absf(local_click.x) < 8.0 else signf(local_click.x)
			_pending_attack_angle = _facing_angle(_pending_attack_facing) \
				if local_click.length() < 8.0 else local_click.angle()
			_mouse_attack_pending = true
			_echo_attack_pending = Input.is_action_pressed(&"down")
			_attack_buffer = 0.13


func _bind(action: StringName, key: Key, alternate: Key = KEY_NONE) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	if not InputMap.action_get_events(action).is_empty():
		return
	for physical: Key in [key, alternate]:
		if physical == KEY_NONE:
			continue
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = physical
		InputMap.action_add_event(action, event)


func _physics_process(delta: float) -> void:
	_clock += delta
	_jump_buffer = maxf(0.0, _jump_buffer - delta)
	_attack_buffer = maxf(0.0, _attack_buffer - delta)
	if _attack_buffer <= 0.0:
		_mouse_attack_pending = false
	_coyote = maxf(0.0, _coyote - delta)
	_combo_remaining = maxf(0.0, _combo_remaining - delta)
	_dash_cooldown = maxf(0.0, _dash_cooldown - delta)
	_invulnerable = maxf(0.0, _invulnerable - delta)
	_swing = maxf(0.0, _swing - delta)
	_swing_cooldown = maxf(0.0, _swing_cooldown - delta)
	_attack_shape.disabled = _swing <= 0.0
	if _health <= 0:
		velocity.x = 0.0
		velocity.y = minf(velocity.y + GRAVITY * delta, 760.0)
		_move_scaled()
		return
	if is_on_floor():
		_dash_ready = true
		_coyote = 0.10
	if _controls_enabled and Input.is_action_just_pressed(&"jump"):
		_jump_buffer = 0.12
	if _controls_enabled and Input.is_action_just_pressed(&"attack") \
			and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_attack_buffer = 0.13
		_echo_attack_pending = Input.is_action_pressed(&"down")
	var axis: float = Input.get_axis(&"move_left", &"move_right") if _controls_enabled else 0.0
	if _dash <= 0.0 and not is_zero_approx(axis):
		_facing = signf(axis)
	if _controls_enabled and _dash <= 0.0 and Input.is_action_just_pressed(&"dash"):
		var wants_lift: bool = _echo_charged and Input.is_action_pressed(&"up")
		if wants_lift or (_dash_ready and _dash_cooldown <= 0.0):
			_start_dash(wants_lift)
	if _controls_enabled and _swing_cooldown <= 0.0 and _attack_buffer > 0.0:
		_start_swing()

	if _dash > 0.0:
		_dash = maxf(0.0, _dash - delta)
		velocity = Vector2(_dash_facing * 195.0, -690.0) if _echo_lift \
			else Vector2(_dash_facing * 610.0, 0.0)
	else:
		velocity.x = axis * MOVE_SPEED
		velocity.y = minf(velocity.y + GRAVITY * delta, 760.0)
		if _controls_enabled and _coyote > 0.0 and _jump_buffer > 0.0:
			velocity.y = -JUMP_SPEED
			_coyote = 0.0
			_jump_buffer = 0.0
	_move_scaled()


func _start_dash(lift: bool) -> void:
	_dash = DASH_TIME
	_dash_facing = _facing
	_dash_ready = false
	_echo_lift = lift
	_dash_rewarded = lift
	_dash_cooldown = 0.44
	if lift:
		_spend_echo()


func _spend_echo() -> void:
	_echo_charged = false
	echo_changed.emit(false)


func _start_swing() -> void:
	_swing_facing = _pending_attack_facing if _mouse_attack_pending else _facing
	_swing_angle = _pending_attack_angle if _mouse_attack_pending else _facing_angle(_facing)
	_facing = _swing_facing
	_mouse_attack_pending = false
	_combo_step = (_combo_step + 1) % 3 if _combo_remaining > 0.0 else 0
	_combo_remaining = 0.70
	_attack_buffer = 0.0
	_swing = ATTACK_TIME
	_swing_cooldown = 0.38 if _combo_step == 2 else 0.30
	_echo_swing = _echo_charged and _echo_attack_pending
	_swing_damage = _attack_damage + (1 if _combo_step == 2 else 0) + (2 if _echo_swing else 0)
	if _echo_swing:
		_spend_echo()
	_attack.position = Vector2.ZERO
	_attack.rotation = _swing_angle
	_hit_ids.clear()
	_attack_shape.disabled = false


func _facing_angle(facing: float) -> float:
	return 0.0 if facing > 0.0 else PI


func _move_scaled() -> void:
	velocity *= movement_scale
	move_and_slide()
	velocity /= movement_scale
	queue_redraw()


func take_damage(amount: int) -> void:
	_receive_damage(amount, true)


func take_contact_damage(amount: int) -> void:
	_receive_damage(amount, false)


func _receive_damage(amount: int, grants_echo: bool) -> void:
	if amount <= 0 or _health <= 0:
		return
	if _dash > 0.0:
		if grants_echo and not _dash_rewarded:
			_dash_rewarded = true
			_charge_echo()
		return
	if _invulnerable > 0.0:
		return
	_lose_health(amount)


func reward_timed_reflection() -> void:
	if _health > 0 and not _echo_swing and _swing >= ATTACK_TIME - 0.075:
		_charge_echo()


func _charge_echo() -> void:
	if not _echo_charged:
		_echo_charged = true
		echo_changed.emit(true)


func force_death() -> void:
	if _health > 0:
		_lose_health(_health)


func _lose_health(amount: int) -> void:
	_health = maxi(0, _health - amount)
	_invulnerable = 0.9
	if _echo_charged:
		_echo_charged = false
		echo_changed.emit(false)
	health_changed.emit(_health, MAX_HEALTH)
	if _health == 0:
		_swing = 0.0
		velocity = Vector2.ZERO
		died.emit()


func set_attack_damage(amount: int) -> void:
	_attack_damage = amount


func set_controls_enabled(enabled: bool) -> void:
	_controls_enabled = enabled
	if not enabled:
		_attack_buffer = 0.0
		_jump_buffer = 0.0
		_mouse_attack_pending = false


func _on_attack_area_entered(area: Area2D) -> void:
	if _swing <= 0.0 or not area.is_in_group(&"combat_hurtbox"):
		return
	var body: Node = area.get_parent()
	var id: int = body.get_instance_id()
	if not _hit_ids.has(id):
		_hit_ids.append(id)
		if _echo_swing and body.has_method(&"take_echo_damage"):
			body.call(&"take_echo_damage", _swing_damage)
		else:
			body.call(&"take_damage", _swing_damage)


func _draw() -> void:
	var cloak: Color = Color("#7eb5a6")
	if _health <= 0:
		cloak = Color("#57525f")
	elif _invulnerable > 0.0 and fmod(_invulnerable, 0.16) < 0.08:
		cloak = Color("#eeb293")
	elif _dash > 0.0:
		draw_line(Vector2(-_facing * 51.0, 1.0), Vector2.ZERO, Color(cloak, 0.4), 10.0, true)

	draw_colored_polygon(PackedVector2Array([
		Vector2(-17, 18), Vector2(-11, -10), Vector2(10, -10), Vector2(16, 18),
	]), cloak)
	var scarf_tip: Vector2 = Vector2(-_facing * 31.0, -3.0 + sin(_clock * 8.0) * 4.0)
	draw_polyline(PackedVector2Array([Vector2(0, -4), Vector2(-_facing * 18, -7), scarf_tip]),
		Color("#c789a2"), 5.0, true)
	draw_line(Vector2(-7, 15), Vector2(-8, 21), Color("#d5c3b1"), 4.0)
	draw_line(Vector2(7, 15), Vector2(8, 21), Color("#d5c3b1"), 4.0)
	draw_circle(Vector2(0, -11), 10.0, Color("#211a2b"), true, -1.0, true)
	draw_line(Vector2(_facing * 2, -11), Vector2(_facing * 9, -11),
		Color("#fce1ae"), 3.0, true)
	if _dash > 0.0 and _echo_lift:
		draw_line(Vector2.ZERO, Vector2(-_dash_facing * 20, 60), Color("#9ceeff", 0.62), 7.0, true)
	if _echo_charged:
		draw_arc(Vector2(0, -7), 25.0, _clock * 2.0, _clock * 2.0 + PI * 1.6,
			28, Color("#9ceeff"), 2.0, true)
	if _swing <= 0.0:
		var blade_start: Vector2 = Vector2(_facing * 14, 3)
		draw_line(blade_start, blade_start + Vector2(_facing * 11, -23),
			Color("#dbe6e0"), 3.0, true)
	else:
		var sword_angle: float = _swing_angle
		var progress: float = 1.0 - _swing / ATTACK_TIME
		var blade_dir: Vector2 = Vector2.from_angle(sword_angle
			+ lerpf(-SWORD_HALF_ANGLE, SWORD_HALF_ANGLE, progress) * _swing_facing)
		draw_line(blade_dir * 12.0, blade_dir * 44.0, Color("#dbe6e0"), 3.0, true)
		var slash: PackedVector2Array = PackedVector2Array()
		for point: Vector2 in _slash_polygon:
			slash.append(point.rotated(sword_angle))
		var slash_color: Color = Color("#9ceeff") if _echo_swing else Color("#ffe0ad")
		draw_colored_polygon(slash, Color(slash_color, 0.18 * (_swing / ATTACK_TIME)))
		draw_arc(Vector2.ZERO, SWORD_REACH, sword_angle - SWORD_HALF_ANGLE, sword_angle + SWORD_HALF_ANGLE,
			24, Color("#9ceeff") if _echo_swing else Color("#ffe0ad"),
			(9.0 if _combo_step == 2 else 6.0) * (_swing / ATTACK_TIME), true)
