extends PlayerState
## Dash: a short straight burst toward the held side (or forward), with no gravity.
## On the ground or within coyote time a jump cancels it into a jump.
## Speed, time, cooldown and air dashes come from the Player's Dash exports.

var _elapsed: float = 0.0


func enter(_previous: StringName) -> void:
	_elapsed = 0.0
	player.begin_dash()


func exit() -> void:
	player.end_dash()


func physics_update(delta: float) -> void:
	_elapsed += delta
	player.dash_step(delta)
	if player.try_jump():
		transition_to(&"Jump")
	elif _elapsed >= player.dash_time:
		transition_to(player.free_state())
