class_name Hurtbox
extends Area2D
## The area of a character that can be hit. Hitboxes find it and call receive_hit().
## Damage goes to `health` when set; listen to `hurt` for reactions (flash, knockback).
## Layer: 2 for the player, 3 for the boss and enemies. Keep monitorable on.

signal hurt(amount: int, source: Hitbox)

@export var health: Health
## Seconds after a hit during which further hits are ignored.
@export var invulnerable_time: float = 0.0

var _invulnerable_left: float = 0.0


func _physics_process(delta: float) -> void:
	if _invulnerable_left > 0.0:
		_invulnerable_left -= delta


func receive_hit(hitbox: Hitbox) -> bool:
	return take_hit(hitbox.damage, hitbox)


## Applies damage unless invulnerable. Returns true when the hit counted.
func take_hit(amount: int, source: Hitbox = null) -> bool:
	if amount <= 0 or is_invulnerable():
		return false
	if health != null:
		if health.is_dead():
			return false
		health.take_damage(amount)
	_invulnerable_left = invulnerable_time
	hurt.emit(amount, source)
	return true


func is_invulnerable() -> bool:
	return _invulnerable_left > 0.0


## Ignore hits for at least `seconds` (for example during a dash).
func make_invulnerable(seconds: float) -> void:
	_invulnerable_left = maxf(_invulnerable_left, seconds)


func clear_invulnerability() -> void:
	_invulnerable_left = 0.0
