extends PlayerState
## Clinging to a wall and sliding down slowly. Jump to wall jump, push away to let go.

## Pushes the body into the wall so it keeps touching it.
const _STICK_SPEED: float = 60.0

var _wall_direction: int = 0


func enter(_previous: StringName) -> void:
	_wall_direction = player.get_wall_direction()
	player.facing = -_wall_direction
	player.can_air_dash = true


func physics_update(delta: float) -> void:
	player.velocity.y = minf(player.velocity.y + player.gravity * delta, player.wall_slide_speed)
	player.velocity.x = _wall_direction * _STICK_SPEED
	var axis: float = player.get_move_axis()
	if player.wants_jump():
		player.wall_jump(_wall_direction)
	elif player.is_on_floor():
		machine.transition_to(&"Idle")
	elif player.try_dash():
		pass
	elif not player.is_on_wall() or int(signf(axis)) == -_wall_direction:
		machine.transition_to(&"Fall")
