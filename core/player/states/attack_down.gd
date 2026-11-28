extends PlayerAttackState
## Down slash (air only): a U-shaped crescent under Ori. Hitting a pogo target
## bounces Ori up (handled by Player._pogo()).


func attack_kind() -> StringName:
	return Player.KIND_DOWN
