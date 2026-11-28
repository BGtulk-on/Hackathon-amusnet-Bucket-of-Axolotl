class_name StairPlayer
extends Player

const AIR_JUMP_SPEED: float = -575.0
const JUMP_PULSE_TIME: float = 0.28

var _air_jump_available: bool = true
var _jump_pulse: float = 0.0


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if is_on_floor():
		_air_jump_available = true
	if _state_machine.get_state_name() == &"Jump":
		try_jump()
	if _jump_pulse > 0.0:
		_jump_pulse = maxf(0.0, _jump_pulse - delta)
		queue_redraw()


func try_jump() -> bool:
	if super.try_jump():
		return true
	if is_dead() or not _controls_enabled or not _air_jump_available or is_on_floor() \
			or _jump_buffer_left <= 0.0:
		return false
	_air_jump_available = false
	_jump_buffer_left = 0.0
	velocity.y = AIR_JUMP_SPEED
	jump_cut_enabled = true
	play_visual(&"jump", true)
	_jump_pulse = JUMP_PULSE_TIME
	queue_redraw()
	return true


func respawn_at(spawn_position: Vector2) -> void:
	_air_jump_available = true
	super.respawn_at(spawn_position)


func _draw() -> void:
	if _jump_pulse <= 0.0:
		return
	var fade: float = _jump_pulse / JUMP_PULSE_TIME
	draw_arc(Vector2(0, 6), lerpf(31.0, 6.0, fade), PI * 0.10, PI * 0.90, 24,
		Color("#ade7e7", fade * 0.8), 2.0, true)
