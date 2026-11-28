class_name LevelDeath
extends RefCounted
## What happens when the hero falls in a level, by spikes, wall arms or the void:
## the white flash spreads from him, then Vesper's rescue scene plays and sends him
## back to Level 1.

## Each level passes its rescue scene: void_rescue.tscn for a fall into the void,
## hit_rescue.tscn for running out of hearts (in the level's folder).


## Call from the level when its player died or fell into the void.
static func flash_to_rescue(level: Node, player: Node2D, rescue_scene: String) -> void:
	if player.has_method(&"is_dead") and bool(player.call(&"is_dead")):
		var sprite: AnimatedSprite2D = _find_sprite(player)
		if sprite != null and sprite.animation == &"die" and sprite.is_playing():
			await sprite.animation_finished
		if not is_instance_valid(level) or not level.is_inside_tree():
			return
		await level.get_tree().create_timer(0.5).timeout
		if not is_instance_valid(level) or not level.is_inside_tree():
			return
	var flash: WhiteFlash = WhiteFlash.new()
	level.add_child(flash)
	var origin: Vector2 = level.get_viewport().get_canvas_transform() * player.global_position
	await flash.flash_in(origin, 1.1)
	if is_instance_valid(level) and level.is_inside_tree():
		level.get_tree().change_scene_to_file(rescue_scene)


static func _find_sprite(node: Node) -> AnimatedSprite2D:
	if node is AnimatedSprite2D:
		return node as AnimatedSprite2D
	for child: Node in node.get_children():
		var found: AnimatedSprite2D = _find_sprite(child)
		if found != null:
			return found
	return null
