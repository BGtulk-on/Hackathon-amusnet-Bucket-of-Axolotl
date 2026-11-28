extends PlayerState
## Falling. A jump pressed within coyote time after walking off a ledge still works,
## and a jump pressed just before landing is buffered.


func enter(_previous: StringName) -> void:
	player.play_visual(&"fall")


func physics_update(delta: float) -> void:
	move(delta)
	if try_attack() or try_dash():
		return
	if player.try_jump():
		transition_to(&"Jump")
	elif player.is_on_floor():
		transition_to(player.free_state())
