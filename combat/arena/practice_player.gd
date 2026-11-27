extends CharacterBody2D

signal health_changed(current: int, maximum: int)
signal died

const MAX_HEALTH: int = 6
const MOVE_SPEED: float = 285.0
const JUMP_SPEED: float = 552.0
const GRAVITY: float = 1050.0
const DASH_TIME: float = 0.15
const ATTACK_TIME: float = 0.18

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


func _ready() -> void:
	add_to_group(&"player")
	collision_layer = 2
	collision_mask = 5
	_bind(&"move_left", KEY_LEFT, KEY_A)
	_bind(&"move_right", KEY_RIGHT, KEY_D)
	_bind(&"jump", KEY_SPACE)
	_bind(&"attack", KEY_J)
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
	var blade: RectangleShape2D = RectangleShape2D.new()
	blade.size = Vector2(83, 66)
	_attack_shape.shape = blade
	_attack_shape.disabled = true
	_attack.add_child(_attack_shape)
	add_child(_attack)
	_attack.area_entered.connect(_on_attack_area_entered)
	health_changed.emit(_health, MAX_HEALTH)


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
	var axis: float = Input.get_axis(&"move_left", &"move_right") if _controls_enabled else 0.0
	if _dash <= 0.0 and not is_zero_approx(axis):
		_facing = signf(axis)
	if _controls_enabled and _dash_ready and _dash <= 0.0 and Input.is_action_just_pressed(&"dash"):
		_dash = DASH_TIME
		_dash_ready = false
	if _controls_enabled and _swing_cooldown <= 0.0 and Input.is_action_just_pressed(&"attack"):
		_swing = ATTACK_TIME
		_swing_cooldown = 0.30
		_attack.position.x = 47.0 * _facing
		_hit_ids.clear()
		_attack_shape.disabled = false

	if _dash > 0.0:
		_dash = maxf(0.0, _dash - delta)
		velocity = Vector2(_facing * 610.0, 0.0)
	else:
		velocity.x = axis * MOVE_SPEED
		velocity.y = minf(velocity.y + GRAVITY * delta, 760.0)
		if _controls_enabled and is_on_floor() and Input.is_action_just_pressed(&"jump"):
			velocity.y = -JUMP_SPEED
	_move_scaled()


func _move_scaled() -> void:
	velocity *= movement_scale
	move_and_slide()
	velocity /= movement_scale
	queue_redraw()


func take_damage(amount: int) -> void:
	if amount <= 0 or _invulnerable > 0.0 or _dash > 0.0 or _health <= 0:
		return
	_health = maxi(0, _health - amount)
	_invulnerable = 0.9
	health_changed.emit(_health, MAX_HEALTH)
	if _health == 0:
		_swing = 0.0
		velocity = Vector2.ZERO
		died.emit()


func set_attack_damage(amount: int) -> void:
	_attack_damage = amount


func set_controls_enabled(enabled: bool) -> void:
	_controls_enabled = enabled


func _on_attack_area_entered(area: Area2D) -> void:
	if _swing <= 0.0 or not area.is_in_group(&"combat_hurtbox"):
		return
	var body: Node = area.get_parent()
	var id: int = body.get_instance_id()
	if not _hit_ids.has(id):
		_hit_ids.append(id)
		body.call(&"take_damage", _attack_damage)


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
	draw_circle(Vector2(0, -11), 10.0, Color("#211a2b"), true, -1.0, true)
	draw_line(Vector2(_facing * 2, -11), Vector2(_facing * 9, -11),
		Color("#fce1ae"), 3.0, true)
	if _swing > 0.0:
		var sword_angle: float = 0.0 if _attack.position.x > 0.0 else PI
		draw_arc(Vector2.ZERO, 79.0, sword_angle - 0.50, sword_angle + 0.50,
			24, Color("#ffe0ad"), 6.0 * (_swing / ATTACK_TIME), true)
