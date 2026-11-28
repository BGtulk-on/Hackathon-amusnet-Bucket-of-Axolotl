class_name StairPlayer
extends Player

const WALL_FALL_SPEED: float = 125.0
const WALL_KICK: Vector2 = Vector2(380.0, -675.0)
const KICK_LOCK: float = 0.18
const WALL_GRACE_TIME: float = 0.075

var _last_wall: float = 0.0
var _contact_wall: float = 0.0
var _wall_grace_left: float = 0.0
var _kick_left: float = 0.0
var _wall_direction: float = 0.0


func _ready() -> void:
	# The pillar and platform spacing are tuned around this jump arc.
	speed = 260.0
	jump_velocity = -480.0
	gravity = 1200.0
	jump_cut_multiplier = 0.45
	super._ready()


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	# Keep the kick available briefly when the player steers away from the wall.
	_wall_grace_left = maxf(_wall_grace_left - delta, 0.0)
	if is_on_wall_only():
		_contact_wall = signf(get_wall_normal().x)
		_wall_grace_left = WALL_GRACE_TIME
	_kick_left = maxf(_kick_left - delta, 0.0)
	if is_on_floor():
		_last_wall = 0.0
		_wall_grace_left = 0.0
		_kick_left = 0.0
	if _state_machine.get_state_name() == &"Jump":
		try_jump()
	queue_redraw()


func apply_gravity(delta: float) -> void:
	super.apply_gravity(delta)
	if _controls_enabled and is_on_wall_only() and get_move_axis() * get_wall_normal().x < 0.0:
		velocity.y = minf(velocity.y, WALL_FALL_SPEED)


func apply_horizontal(multiplier: float = 1.0) -> void:
	if _kick_left > 0.0:
		velocity.x = WALL_KICK.x * _wall_direction
		return
	# Give the narrow landings immediate stopping while retaining hit knockback.
	if is_zero_approx(get_move_axis()) and _push_left <= 0.0:
		velocity.x = 0.0
		return
	super.apply_horizontal(multiplier)


func try_jump() -> bool:
	# The base player handles ground jumps. Use this level's kick for wall contact.
	if _coyote_left > 0.0 and super.try_jump():
		return true
	if is_dead() or not _controls_enabled or is_on_floor() or _jump_buffer_left <= 0.0:
		return false
	var wall: float = signf(get_wall_normal().x) if is_on_wall_only() else 0.0
	if wall == 0.0 and _wall_grace_left > 0.0:
		wall = _contact_wall
	if wall == 0.0 or wall == _last_wall:
		return false
	_last_wall = wall
	_wall_direction = wall
	_wall_grace_left = 0.0
	_kick_left = KICK_LOCK
	_jump_buffer_left = 0.0
	velocity = Vector2(WALL_KICK.x * wall, WALL_KICK.y)
	jump_cut_enabled = true
	play_visual(&"jump", true)
	return true


func respawn_at(spawn_position: Vector2) -> void:
	_last_wall = 0.0
	_wall_grace_left = 0.0
	_kick_left = 0.0
	super.respawn_at(spawn_position)


func _draw() -> void:
	if _kick_left <= 0.0:
		return
	var fade: float = _kick_left / KICK_LOCK
	for index: int in range(3):
		var start: Vector2 = Vector2(-_wall_direction * (12.0 + 3.0 * index), -9.0 - 8.0 * index)
		draw_line(start, start + Vector2(-_wall_direction * (19.0 - 8.0 * fade), 6.0),
			Color("#ade7e7", fade * 0.78), 2.0, true)
