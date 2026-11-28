class_name LevelDeath
extends RefCounted
## What happens when the hero falls in a level, by spikes, wall arms or the void:
## the white flash spreads from him, then Vesper's rescue scene plays and sends him
## back to Level 1.

## Level 3's rescue (also used by Level 2, which has no rescue of its own).
const LEVEL_3_RESCUE: String = "res://levels/level_3/void_rescue.tscn"
## Level 4's rescue: its dialogue carries on from Level 3's.
const LEVEL_4_RESCUE: String = "res://levels/room_4/void_rescue.tscn"


## Call from the level when its player died or fell into the void.
static func flash_to_rescue(level: Node, player: Node2D, rescue_scene: String) -> void:
	var flash: WhiteFlash = WhiteFlash.new()
	level.add_child(flash)
	var origin: Vector2 = level.get_viewport().get_canvas_transform() * player.global_position
	if player.has_method(&"is_dead") and bool(player.call(&"is_dead")):
		# A moment to see him fall before the white takes the screen.
		await level.get_tree().create_timer(0.5).timeout
	await flash.flash_in(origin, 1.1)
	level.get_tree().change_scene_to_file(rescue_scene)
