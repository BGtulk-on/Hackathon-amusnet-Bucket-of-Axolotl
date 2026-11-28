class_name Health
extends Node
## Hit points for any character. Emits health_changed on every change and died once
## when it reaches zero.

signal health_changed(current: int, maximum: int)
signal died

@export var max_health: int = 5

var current: int = 0


func _ready() -> void:
	current = max_health


func take_damage(amount: int) -> void:
	if amount <= 0 or is_dead():
		return
	current = maxi(current - amount, 0)
	health_changed.emit(current, max_health)
	if current == 0:
		died.emit()


func heal(amount: int) -> void:
	if amount <= 0 or is_dead():
		return
	current = mini(current + amount, max_health)
	health_changed.emit(current, max_health)


func reset() -> void:
	current = max_health
	health_changed.emit(current, max_health)


func kill() -> void:
	if is_dead():
		return
	current = 0
	health_changed.emit(current, max_health)
	died.emit()


func is_dead() -> bool:
	return current <= 0
