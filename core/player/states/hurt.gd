extends PlayerState
## Knocked back after taking damage. No control until the stun ends.

var _time_left: float = 0.0


func enter(_previous: StringName) -> void:
	_time_left = player.hurt_stun_time
	player.velocity = Vector2(player.hurt_direction * player.hurt_knockback.x, -player.hurt_knockback.y)


func physics_update(delta: float) -> void:
	_time_left -= delta
	player.apply_gravity(delta)
	if _time_left <= 0.0:
		machine.transition_to(&"Idle" if player.is_on_floor() else &"Fall")
