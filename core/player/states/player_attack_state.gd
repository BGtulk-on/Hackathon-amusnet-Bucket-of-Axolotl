class_name PlayerAttackState
extends PlayerState
## Shared swing logic: start-up, active and recovery come from the Player's Combat
## exports; the Player's AttackAnimator turns the hitbox on during the active part.
## Facing is locked for the whole swing.

var _elapsed: float = 0.0


## &"side" or &"down".
func attack_kind() -> StringName:
	return Player.KIND_SIDE


func enter(_previous: StringName) -> void:
	_elapsed = 0.0
	player.begin_attack(attack_kind())


func exit() -> void:
	player.end_attack()


func physics_update(delta: float) -> void:
	_elapsed += delta
	player.apply_gravity(delta)
	player.apply_jump_cut()
	var on_floor := player.is_on_floor()
	player.apply_horizontal(player.ground_attack_speed_multiplier if on_floor else 1.0)
	if on_floor:
		player.try_jump()  # Jumping out of a ground swing keeps the swing going.
	player.move_and_slide()
	if _elapsed >= player.attack_duration():
		if player.wants_attack():
			transition_to(player.pick_attack_state())
		else:
			transition_to(player.free_state())
