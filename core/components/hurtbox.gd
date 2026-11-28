class_name Hurtbox
extends Area2D
## Receives hits from Hitboxes and forwards the damage to a Health. Put it on the
## owner's own layer (player or boss); hitboxes find it, it detects nothing itself.

signal hurt(hitbox: Hitbox)

@export var health: Health

## While true, hits are ignored (no damage, no hurt signal).
var invulnerable: bool = false


func _ready() -> void:
	monitoring = false


func receive_hit(hitbox: Hitbox) -> void:
	if invulnerable or health == null or health.is_dead():
		return
	health.take_damage(hitbox.damage)
	hurt.emit(hitbox)
