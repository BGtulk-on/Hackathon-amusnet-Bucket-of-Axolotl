class_name WallMushroomRock
extends RefCounted

const ROCK: Texture2D = preload("res://assets/environments/modular/details/rocks/rocks_08.png")


static func attach(mushroom: Node2D, facing: float) -> void:
	var rock: Sprite2D = Sprite2D.new()
	rock.name = &"WallRock"
	rock.texture = ROCK
	rock.scale = Vector2(43.0, 26.0) / ROCK.get_size()
	# Keep the rock upright and below the cap even when the mushroom is sideways.
	rock.rotation = -mushroom.rotation
	rock.position = Vector2(10.0 * facing, 14.0).rotated(rock.rotation)
	rock.flip_h = facing < 0.0
	rock.z_index = -1
	mushroom.add_child(rock)
