extends PlayerState
## Health reached zero. The body settles on the ground until respawn_at() is called.

const _GROUND_FRICTION: float = 3000.0


func physics_update(delta: float) -> void:
	player.apply_gravity(delta)
	player.velocity.x = move_toward(player.velocity.x, 0.0, _GROUND_FRICTION * delta)
