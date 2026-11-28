extends Hurtbox
## Hurtbox for combat enemies. Eclipse only takes a hit while it is open after an attack; every
## hit then deals the same damage (Eclipse.hit_damage), whatever part of it is struck.


func take_hit(amount: int, source: Hitbox = null) -> bool:
	var enemy: Node = get_parent()
	if amount <= 0 or (enemy is Eclipse and not enemy.is_vulnerable()):
		return false
	enemy.call(&"take_damage", amount)
	hurt.emit(amount, source)
	return true
