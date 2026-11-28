class_name LevelDeath
extends RefCounted
## What happens when the hero runs out of hearts in a level: the white flash spreads
## from where he fell, then the game goes back to the main menu.

const MAIN_MENU_PATH: String = "res://presentation/menu/main_menu.tscn"


## Call from the level when its player died. Returns after the scene change is queued.
static func flash_to_menu(level: Node, player: Node2D) -> void:
	var flash: WhiteFlash = WhiteFlash.new()
	level.add_child(flash)
	var origin: Vector2 = level.get_viewport().get_canvas_transform() * player.global_position
	# A moment to see him fall before the white takes the screen.
	await level.get_tree().create_timer(0.5).timeout
	await flash.flash_in(origin, 1.1)
	level.get_tree().change_scene_to_file(MAIN_MENU_PATH)
