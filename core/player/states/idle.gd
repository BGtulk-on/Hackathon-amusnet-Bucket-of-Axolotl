extends PlayerState
## Standing still on the ground.


func enter(_previous: StringName) -> void:
	player.play_visual(&"idle")


func physics_update(delta: float) -> void:
	move(delta)
	if try_attack() or try_dash():
		return
	if player.try_jump():
		transition_to(&"Jump")
	elif not player.is_on_floor():
		transition_to(&"Fall")
	elif absf(player.get_move_axis()) > 0.1:
		transition_to(&"Run")
