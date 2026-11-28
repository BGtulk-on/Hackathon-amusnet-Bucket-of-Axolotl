class_name Hitbox
extends Area2D
## An area that deals `damage` to every Hurtbox it overlaps.
## Layer 4 (player_attack) or 5 (enemy_attack); mask the Hurtbox layers it should hit.
## Turn it on and off by enabling/disabling its collision shape.

## Damaged a Hurtbox.
signal hit_landed(hurtbox: Hurtbox)
## Overlapped an area that is not a Hurtbox (another Hitbox, a projectile...).
signal area_touched(area: Area2D)
## Another Hitbox touched this one (for example the player's down slash pogoing off spikes).
signal struck(by: Hitbox)

@export var damage: int = 1
## The player's down slash bounces off this Hitbox (spikes, thorns, pogo orbs).
@export var pogo_able: bool = false
## When true, each target is hit at most once until reset_hits() is called.
## Use it for swings (call reset_hits() at the start of each swing); leave it off for hazards.
@export var once_per_activation: bool = false
## Keep hitting Hurtboxes that stay inside (each hit still respects their invulnerable_time).
## Use it for hazards and contact damage, so standing in spikes keeps hurting.
@export var hit_while_overlapping: bool = false

var _touched: Dictionary[int, bool] = {}


func _ready() -> void:
	area_entered.connect(_on_area_entered)


func _physics_process(_delta: float) -> void:
	if not hit_while_overlapping or not monitoring:
		return
	for area: Area2D in get_overlapping_areas():
		var hurtbox := area as Hurtbox
		if hurtbox != null and not hurtbox.is_invulnerable() and hurtbox.receive_hit(self):
			hit_landed.emit(hurtbox)


## Forget who was hit. Call at the start of every swing.
func reset_hits() -> void:
	_touched.clear()


## Called by another Hitbox that touched this one.
func notify_struck(by: Hitbox) -> void:
	struck.emit(by)


func _on_area_entered(area: Area2D) -> void:
	var key := _target_key(area)
	if once_per_activation and _touched.has(key):
		return
	_touched[key] = true
	var hurtbox := area as Hurtbox
	if hurtbox != null:
		if hurtbox.receive_hit(self):
			hit_landed.emit(hurtbox)
		return
	area_touched.emit(area)
	var other := area as Hitbox
	if other != null:
		other.notify_struck(self)


## Several Hurtboxes on one character count as one target.
func _target_key(area: Area2D) -> int:
	if area is Hurtbox and area.owner != null:
		return area.owner.get_instance_id()
	return area.get_instance_id()
