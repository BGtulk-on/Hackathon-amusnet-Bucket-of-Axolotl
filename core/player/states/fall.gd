extends PlayerState
## Falling. A jump pressed within coyote time after walking off a ledge still works,
## and a jump pressed just before landing is buffered.

var _on_wall: bool = false
var _wall_transform_left: float = 0.0


func enter(_previous: StringName) -> void:
	_on_wall = false
	_wall_transform_left = 0.0
	if player.is_on_wall_only() or not is_zero_approx(player.get_approaching_wall_dir(24.0)):
		_on_wall = true
		_wall_transform_left = 0.16
		player.play_visual(&"wall_transform")
	else:
		player.play_visual(&"fall")


func physics_update(delta: float) -> void:
	move(delta)
	if try_attack() or try_dash():
		return
	if player.try_jump():
		transition_to(&"Jump")
	elif player.is_on_floor():
		transition_to(player.free_state())
	else:
		var near_wall: bool = player.is_on_wall_only() or not is_zero_approx(player.get_approaching_wall_dir(24.0))
		if near_wall and not _on_wall:
			_on_wall = true
			_wall_transform_left = 0.16
			player.play_visual(&"wall_transform")
		elif near_wall:
			if _wall_transform_left > 0.0:
				_wall_transform_left -= delta
				if _wall_transform_left <= 0.0 and player.is_on_wall_only():
					player.play_visual(&"wall_idle")
		elif _on_wall:
			_on_wall = false
			player.play_visual(&"fall")
