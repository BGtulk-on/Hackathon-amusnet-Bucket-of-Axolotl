extends PlayerState
## Rising. Releasing jump cuts the rise (variable jump height).


func enter(_previous: StringName) -> void:
	player.play_visual(&"jump")


func physics_update(delta: float) -> void:
	move(delta)
	if try_attack() or try_dash():
		return
	if player.is_on_floor() and player.velocity.y >= 0.0:
		transition_to(player.free_state())
	elif player.velocity.y >= 0.0:
		transition_to(&"Fall")
