extends PlayerState
## Standing on the ground.


func physics_update(delta: float) -> void:
	player.apply_gravity(delta)
	player.apply_run(delta)
	if not player.is_on_floor():
		machine.transition_to(&"Fall")
	elif player.try_dash():
		pass
	elif player.wants_jump():
		player.jump()
	elif not is_zero_approx(player.get_move_axis()):
		machine.transition_to(&"Run")
