extends PlayerState
## In the air and not in a held jump. Handles coyote jumps, buffered wall jumps and
## grabbing a wall.


func physics_update(delta: float) -> void:
	player.apply_gravity(delta)
	player.apply_run(delta)
	var axis: float = player.get_move_axis()
	var wall: int = player.get_wall_direction()
	if player.is_on_floor():
		machine.transition_to(&"Idle" if is_zero_approx(axis) else &"Run")
	elif player.try_dash():
		pass
	elif player.wants_jump() and player.coyote_timer > 0.0:
		player.jump()
	elif player.wants_jump() and wall != 0:
		player.wall_jump(wall)
	elif wall != 0 and player.velocity.y > 0.0 and int(signf(axis)) == wall:
		machine.transition_to(&"WallSlide")
