class_name Player
extends CharacterBody2D
## The playable hero, with Hollow Knight-style controls: run, variable-height jump
## with coyote time and jump buffering, wall slide and wall jump, dash, and a
## nail-style slash (side, up, and down with a pogo bounce).
## Public API: see docs/integration_contract.md. The origin is at the feet.

signal died
signal health_changed(current: int, maximum: int)

## Per animation: x = sprite scale, y/z = offset in texture pixels that puts the feet
## on the origin and the body on x = 0 (the source images have different sizes).
const _FRAMING: Dictionary[StringName, Vector3] = {
	&"idle": Vector3(0.64, 3.0, -98.0),
	&"run": Vector3(0.165, 32.0, -378.0),
	&"air": Vector3(0.165, 32.0, -378.0),
}
const _COOL_LIGHT: Color = Color(0.72, 0.84, 1.0)
const _WARM_LIGHT: Color = Color(1.0, 0.72, 0.42)

@export_group("Run")
@export var run_speed: float = 520.0
@export var ground_acceleration: float = 6000.0
@export var air_acceleration: float = 4500.0

@export_group("Jump")
@export var jump_velocity: float = 1250.0
@export var gravity: float = 2600.0
@export var max_fall_speed: float = 1400.0
## Upward speed is multiplied by this when jump is released early.
@export var jump_cut_multiplier: float = 0.35
@export var coyote_time: float = 0.1
@export var jump_buffer_time: float = 0.12

@export_group("Wall")
@export var wall_slide_speed: float = 240.0
@export var wall_jump_velocity: Vector2 = Vector2(560.0, 1100.0)
## Horizontal input is ignored this long after a wall jump.
@export var wall_jump_lock_time: float = 0.14

@export_group("Dash")
@export var dash_speed: float = 1250.0
@export var dash_duration: float = 0.18
@export var dash_cooldown: float = 0.45

@export_group("Combat")
@export var attack_damage: int = 1
@export var attack_cooldown: float = 0.38
@export var attack_active_time: float = 0.1
@export var pogo_velocity: float = 1000.0
@export var slash_recoil: float = 260.0
@export var hurt_knockback: Vector2 = Vector2(450.0, 520.0)
@export var hurt_stun_time: float = 0.25
@export var invulnerable_time: float = 1.2

var facing: int = 1
var controls_enabled: bool = true
var can_air_dash: bool = true
var coyote_timer: float = 0.0
var jump_buffer_timer: float = 0.0
var dash_buffer_timer: float = 0.0
var dash_cooldown_timer: float = 0.0
## Direction (-1 or 1) the last hit pushed the player.
var hurt_direction: float = -1.0

var _input_lock_timer: float = 0.0
var _attack_cooldown_timer: float = 0.0
var _attack_active_timer: float = 0.0
var _invulnerable_timer: float = 0.0
var _active_hitbox: Hitbox

@onready var health: Health = $Health
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var state_machine: StateMachine = $StateMachine
@onready var _sprite: AnimatedSprite2D = $Sprite
@onready var _light: PointLight2D = $Light
@onready var _side_slash: Hitbox = $SideSlash
@onready var _side_slash_art: Node2D = $SideSlash/Slash
@onready var _up_slash: Hitbox = $UpSlash
@onready var _down_slash: Hitbox = $DownSlash


func _ready() -> void:
	add_to_group(&"player")
	health.health_changed.connect(_on_health_changed)
	health.died.connect(_on_health_died)
	hurtbox.hurt.connect(_on_hurtbox_hurt)
	_side_slash.hit.connect(_on_side_slash_hit)
	_down_slash.hit.connect(_on_down_slash_hit)
	for hitbox: Hitbox in [_side_slash, _up_slash, _down_slash]:
		hitbox.set_active(false)
	set_attack_damage(attack_damage)
	health_changed.emit.call_deferred(health.current, health.max_health)


func _physics_process(delta: float) -> void:
	_tick_timers(delta)
	_buffer_input()
	state_machine.physics_update(delta)
	move_and_slide()
	if is_on_floor():
		coyote_timer = coyote_time
		can_air_dash = true
	_try_attack()
	_update_visuals()


# --- Public API (docs/integration_contract.md) ---

func take_damage(amount: int) -> void:
	if is_invulnerable() or health.is_dead():
		return
	health.take_damage(amount)
	_after_damage(float(-facing))


func set_attack_damage(amount: int) -> void:
	attack_damage = amount
	for hitbox: Hitbox in [_side_slash, _up_slash, _down_slash]:
		hitbox.damage = amount


func set_controls_enabled(enabled: bool) -> void:
	controls_enabled = enabled
	if not enabled:
		jump_buffer_timer = 0.0
		dash_buffer_timer = 0.0
		_cancel_attack()


func respawn_at(spawn_position: Vector2) -> void:
	global_position = spawn_position
	velocity = Vector2.ZERO
	_invulnerable_timer = 0.0
	_cancel_attack()
	health.reset()
	controls_enabled = true
	state_machine.transition_to(&"Idle")
	Events.player_respawned.emit()


func force_death() -> void:
	health.kill()


func set_light_warm(on: bool) -> void:
	_light.color = _WARM_LIGHT if on else _COOL_LIGHT


# --- Helpers used by the states ---

func get_move_axis() -> float:
	if not controls_enabled:
		return 0.0
	return Input.get_axis(&"move_left", &"move_right")


func is_jump_held() -> bool:
	return controls_enabled and Input.is_action_pressed(&"jump")


func wants_jump() -> bool:
	return jump_buffer_timer > 0.0


func is_invulnerable() -> bool:
	return _invulnerable_timer > 0.0


func apply_gravity(delta: float) -> void:
	velocity.y = minf(velocity.y + gravity * delta, max_fall_speed)


func apply_run(delta: float) -> void:
	if _input_lock_timer > 0.0:
		return
	var axis: float = get_move_axis()
	var acceleration: float = ground_acceleration if is_on_floor() else air_acceleration
	velocity.x = move_toward(velocity.x, axis * run_speed, acceleration * delta)
	if not is_zero_approx(axis):
		facing = 1 if axis > 0.0 else -1


func jump() -> void:
	velocity.y = -jump_velocity
	jump_buffer_timer = 0.0
	coyote_timer = 0.0
	state_machine.transition_to(&"Jump")


## -1 when touching a wall on the left, 1 on the right, 0 when not on a wall.
func get_wall_direction() -> int:
	if not is_on_wall_only():
		return 0
	return -1 if get_wall_normal().x > 0.0 else 1


func wall_jump(wall_direction: int) -> void:
	velocity = Vector2(-wall_direction * wall_jump_velocity.x, -wall_jump_velocity.y)
	facing = -wall_direction
	_input_lock_timer = wall_jump_lock_time
	jump_buffer_timer = 0.0
	coyote_timer = 0.0
	state_machine.transition_to(&"Jump")


## Starts a dash if one was pressed and is allowed. Returns true when it did.
func try_dash() -> bool:
	if dash_buffer_timer <= 0.0 or dash_cooldown_timer > 0.0:
		return false
	if not is_on_floor() and not can_air_dash:
		return false
	dash_buffer_timer = 0.0
	state_machine.transition_to(&"Dash")
	return true


# --- Internals ---

func _tick_timers(delta: float) -> void:
	coyote_timer = maxf(coyote_timer - delta, 0.0)
	jump_buffer_timer = maxf(jump_buffer_timer - delta, 0.0)
	dash_buffer_timer = maxf(dash_buffer_timer - delta, 0.0)
	dash_cooldown_timer = maxf(dash_cooldown_timer - delta, 0.0)
	_input_lock_timer = maxf(_input_lock_timer - delta, 0.0)
	_attack_cooldown_timer = maxf(_attack_cooldown_timer - delta, 0.0)
	_invulnerable_timer = maxf(_invulnerable_timer - delta, 0.0)
	if _attack_active_timer > 0.0:
		_attack_active_timer -= delta
		if _attack_active_timer <= 0.0:
			_cancel_attack()
	hurtbox.invulnerable = is_invulnerable()


func _buffer_input() -> void:
	if not controls_enabled:
		return
	if Input.is_action_just_pressed(&"jump"):
		jump_buffer_timer = jump_buffer_time
	if Input.is_action_just_pressed(&"dash"):
		dash_buffer_timer = jump_buffer_time


func _try_attack() -> void:
	if not controls_enabled or _attack_cooldown_timer > 0.0:
		return
	if not Input.is_action_just_pressed(&"attack"):
		return
	if state_machine.current_name() in [&"Dash", &"Hurt", &"Dead"]:
		return
	var hitbox: Hitbox = _side_slash
	if Input.is_action_pressed(&"up"):
		hitbox = _up_slash
	elif Input.is_action_pressed(&"down") and not is_on_floor():
		hitbox = _down_slash
	else:
		_side_slash.position.x = absf(_side_slash.position.x) * facing
		_side_slash_art.scale.x = facing
	_cancel_attack()
	_active_hitbox = hitbox
	hitbox.set_active(true)
	_attack_active_timer = attack_active_time
	_attack_cooldown_timer = attack_cooldown


func _cancel_attack() -> void:
	_attack_active_timer = 0.0
	if _active_hitbox != null:
		_active_hitbox.set_active(false)
		_active_hitbox = null


func _after_damage(direction: float) -> void:
	if health.is_dead():
		return
	hurt_direction = direction
	_invulnerable_timer = invulnerable_time
	hurtbox.invulnerable = true
	_cancel_attack()
	state_machine.transition_to(&"Hurt")
	Events.camera_shake_requested.emit(8.0, 0.2)
	Events.hit_stop_requested.emit(0.08)


func _update_visuals() -> void:
	var animation: StringName = &"air"
	match state_machine.current_name():
		&"Idle", &"Dead":
			animation = &"idle"
		&"Run":
			animation = &"run"
	if _sprite.animation != animation:
		_sprite.play(animation)
	var framing: Vector3 = _FRAMING[animation]
	_sprite.scale = Vector2(framing.x, framing.x)
	_sprite.offset = Vector2(framing.y * facing, framing.z)
	_sprite.flip_h = facing < 0
	var blink: bool = is_invulnerable() and fmod(Time.get_ticks_msec() / 60.0, 2.0) < 1.0
	_sprite.modulate.a = 0.35 if blink else 1.0


func _on_hurtbox_hurt(hitbox: Hitbox) -> void:
	var direction: float = signf(global_position.x - hitbox.global_position.x)
	_after_damage(direction if direction != 0.0 else float(-facing))


func _on_health_changed(current: int, maximum: int) -> void:
	health_changed.emit(current, maximum)
	Events.player_health_changed.emit(current, maximum)


func _on_health_died() -> void:
	_cancel_attack()
	state_machine.transition_to(&"Dead")
	died.emit()
	Events.player_died.emit()


func _on_side_slash_hit(_target: Hurtbox) -> void:
	velocity.x = -facing * slash_recoil


func _on_down_slash_hit(_target: Hurtbox) -> void:
	velocity.y = -pogo_velocity
	can_air_dash = true
	if state_machine.current_name() in [&"Jump", &"Fall"]:
		state_machine.transition_to(&"Fall")
