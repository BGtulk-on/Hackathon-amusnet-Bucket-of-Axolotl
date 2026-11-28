extends PlayerState
## Rising after a jump or wall jump. Releasing jump early cuts the arc short.


func physics_update(delta: float) -> void:
	player.apply_gravity(delta)
	player.apply_run(delta)
	if player.is_on_ceiling():
		player.velocity.y = maxf(player.velocity.y, 0.0)
	if player.try_dash():
		return
	if not player.is_jump_held() and player.velocity.y < 0.0:
		player.velocity.y *= player.jump_cut_multiplier
		machine.transition_to(&"Fall")
	elif player.velocity.y >= 0.0:
		machine.transition_to(&"Fall")
