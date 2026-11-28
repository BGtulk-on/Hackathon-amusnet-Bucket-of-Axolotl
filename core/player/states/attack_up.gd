extends PlayerAttackState
## Up slash (air only, attack with no left/right held): the side crescent turned
## to arc over Ori's head. Uses the side hitbox.


func attack_kind() -> StringName:
	return Player.KIND_UP
