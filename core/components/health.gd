class_name Health
extends Node
## Hit points for anything that can be hurt. Usually fed by a Hurtbox.

signal changed(current: int, maximum: int)
signal damaged(amount: int)
signal died

@export var max_health: int = 5:
	set(value):
		max_health = maxi(1, value)
		current = mini(current, max_health)

var current: int = 0


func _ready() -> void:
	current = max_health


func take_damage(amount: int) -> void:
	if amount <= 0 or is_dead():
		return
	current = maxi(current - amount, 0)
	damaged.emit(amount)
	changed.emit(current, max_health)
	if current == 0:
		died.emit()


func heal(amount: int) -> void:
	if amount <= 0 or is_dead():
		return
	current = mini(current + amount, max_health)
	changed.emit(current, max_health)


## Back to full health (also revives).
func reset() -> void:
	current = max_health
	changed.emit(current, max_health)


func kill() -> void:
	take_damage(current)


func is_dead() -> bool:
	return current <= 0
