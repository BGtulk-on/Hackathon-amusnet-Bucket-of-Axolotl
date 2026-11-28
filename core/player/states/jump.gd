extends PlayerState
## Rising. Releasing jump cuts the rise (variable jump height).

var _approaching_wall: bool = false


func enter(_previous: StringName) -> void:
	_approaching_wall = false
	player.play_visual(&"jump")


func physics_update(delta: float) -> void:
	move(delta)
	if try_attack() or try_dash():
		return
	if player.is_on_wall_only() and player.try_jump():
		_approaching_wall = false
		return
	if player.is_on_floor() and player.velocity.y >= 0.0:
		transition_to(player.free_state())
	elif player.velocity.y >= 0.0:
		transition_to(&"Fall")
	elif not _approaching_wall and player.velocity.y > -260.0 and not is_zero_approx(player.get_approaching_wall_dir(24.0)):
		_approaching_wall = true
		player.play_visual(&"wall_transform")
