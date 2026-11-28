class_name Hitbox
extends Area2D
## Deals damage to every Hurtbox it touches while active. Put it on an attack
## physics layer (player_attack or enemy_attack) and mask the layer of its targets.

signal hit(hurtbox: Hurtbox)

@export var damage: int = 1
## Inactive hitboxes do not detect anything and are hidden.
@export var active: bool = true:
	set = set_active


func _ready() -> void:
	monitorable = false
	area_entered.connect(_on_area_entered)
	set_active(active)


func set_active(value: bool) -> void:
	active = value
	visible = value
	if is_inside_tree():
		set_deferred(&"monitoring", value)
	else:
		monitoring = value


func _on_area_entered(area: Area2D) -> void:
	var hurtbox: Hurtbox = area as Hurtbox
	if hurtbox == null:
		return
	hurtbox.receive_hit(self)
	hit.emit(hurtbox)
