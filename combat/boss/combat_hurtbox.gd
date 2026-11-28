extends Hurtbox


func take_hit(amount: int, source: Hitbox = null) -> bool:
	var enemy: Node = get_parent()
	if amount <= 0 or (enemy is Eclipse and not enemy.is_weak_point_open()):
		return false
	var striker: ArenaOri
	if source != null and source.get_parent() != null:
		striker = source.get_parent().get_parent() as ArenaOri
	if striker != null and striker.echo_swing:
		if enemy is Eclipse:
			enemy.take_echo_damage(amount + 2)
		else:
			enemy.call(&"take_damage", amount + 2)
	else:
		enemy.call(&"take_damage", amount)
	hurt.emit(amount, source)
	return true
