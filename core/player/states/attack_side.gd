extends PlayerAttackState
## Side slash: a wide crescent in front of Ori, on the ground or in the air.


func attack_kind() -> StringName:
	return Player.KIND_SIDE
