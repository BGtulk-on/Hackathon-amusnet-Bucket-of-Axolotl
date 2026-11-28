@tool
class_name FloorSection
extends StaticBody2D
## A solid stone floor section in the Eclipse arena. The node's position is its top-left corner in
## the arena layout (1280x720 space); size is its span. Cataclysm may collapse breakable sections.

const FLOOR_TILE: Texture2D = preload("res://assets/environments/modular/terrain_expansion/tiles/floor_top.png")
const FLOOR_LEFT: Texture2D = preload("res://assets/environments/modular/terrain_expansion/tiles/outer_corner_top_left.png")
const FLOOR_RIGHT: Texture2D = preload("res://assets/environments/modular/terrain_expansion/tiles/outer_corner_top_right.png")
const ROCKS: Texture2D = preload("res://assets/environments/modular/details/rocks/rocks_06.png")

@export var size: Vector2 = Vector2(154, 100):
	set(value):
		size = value
		queue_redraw()
## Cataclysm may mark and collapse this section.
@export var breakable: bool = false
## Corner stones on the outer ends. Cataclysm turns them on everywhere, since any gap can open.
@export var left_cap: bool = false:
	set(value):
		left_cap = value
		queue_redraw()
@export var right_cap: bool = false:
	set(value):
		right_cap = value
		queue_redraw()
## A pile of rocks near the outer end (left end when the section touches the left wall).
@export var rocks: bool = false:
	set(value):
		rocks = value
		queue_redraw()


func _ready() -> void:
	collision_mask = 0
	if Engine.is_editor_hint():
		return
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = size
	var collider: CollisionShape2D = CollisionShape2D.new()
	collider.shape = shape
	collider.position = size * 0.5
	add_child(collider)


## The section's rectangle in the arena layout.
func get_rect() -> Rect2:
	return Rect2(position, size)


func _draw() -> void:
	var columns: int = maxi(2, roundi(size.x / 94.0))
	var width: float = size.x / columns
	for index: int in range(columns):
		var texture: Texture2D = FLOOR_TILE
		if index == 0 and left_cap:
			texture = FLOOR_LEFT
		elif index == columns - 1 and right_cap:
			texture = FLOOR_RIGHT
		draw_texture_rect_region(texture, Rect2(width * index, 0.0, width, size.y),
			Rect2(0, 3, 256, 253), Color(1.22, 1.20, 1.32))
	draw_line(Vector2.ZERO, Vector2(size.x, 0.0), Color("#a397a5", 0.65), 1.5)
	if rocks:
		var rock_size: Vector2 = ROCKS.get_size() * (48.0 / ROCKS.get_width())
		var center: Vector2 = Vector2(62.0 if position.x < 1.0 else size.x - 72.0, 21.0)
		draw_texture_rect(ROCKS, Rect2(center - rock_size * 0.5, rock_size), false, Color("#a598a6", 0.85))
