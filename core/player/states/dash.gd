extends PlayerState
## A short, fast horizontal burst that ignores gravity. One air dash per landing.

var _time_left: float = 0.0


func enter(_previous: StringName) -> void:
	_time_left = player.dash_duration
	player.dash_cooldown_timer = player.dash_cooldown
	if not player.is_on_floor():
		player.can_air_dash = false
	player.velocity = Vector2(player.facing * player.dash_speed, 0.0)


func physics_update(delta: float) -> void:
	_time_left -= delta
	player.velocity = Vector2(player.facing * player.dash_speed, 0.0)
	if player.is_on_wall():
		_time_left = 0.0
	if _time_left <= 0.0:
		player.velocity.x = player.facing * player.run_speed
		machine.transition_to(&"Idle" if player.is_on_floor() else &"Fall")
