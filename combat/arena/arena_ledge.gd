@tool
class_name ArenaLedge
extends StaticBody2D
## A one-way stone ledge in the Eclipse arena. The node's position is the ledge's top-left corner
## in the arena layout (1280x720 space, scaled up by the arena in challenge modes); size is the
## walkable span. Move it or change size in the editor.

enum Mode { STANDARD = 1, ECLIPSE = 2, CATACLYSM = 4 }

const LEDGE_BLOCK: Texture2D = preload("res://assets/environments/modular/terrain_expansion/tiles/isolated_stone_block.png")
const LEDGE_TILE: Texture2D = preload("res://assets/environments/modular/terrain_expansion/tiles/platform_top_bottom.png")
const LEDGE_LEFT: Texture2D = preload("res://assets/environments/modular/terrain_expansion/tiles/platform_cap_left.png")
const LEDGE_RIGHT: Texture2D = preload("res://assets/environments/modular/terrain_expansion/tiles/platform_cap_right.png")
const MOSS: Texture2D = preload("res://assets/environments/modular/details/foliage/moss_patch_24.png")
const MUSHROOM: Texture2D = preload("res://assets/environments/modular/details/mushrooms/glowing_mushroom_43.png")

@export var size: Vector2 = Vector2(120, 16):
	set(value):
		size = value
		queue_redraw()
## The arena modes that include this ledge. The others remove it when the fight starts.
@export_flags("Standard", "Eclipse", "Cataclysm") var modes: int = 7
## Cataclysm may mark and collapse this ledge.
@export var breakable: bool = false
@export var mushroom: bool = false:
	set(value):
		mushroom = value
		queue_redraw()
## A narrow survivor tucked under another ledge: drawn only once that ledge has collapsed.
## Its collision is always live.
@export var revealed_by: NodePath:
	set(value):
		revealed_by = value
		queue_redraw()


func _ready() -> void:
	collision_mask = 0
	if Engine.is_editor_hint():
		return
	add_to_group(&"one_way_terrain")
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = size
	var collider: CollisionShape2D = CollisionShape2D.new()
	collider.shape = shape
	collider.position = size * 0.5
	collider.one_way_collision = true
	add_child(collider)


func includes(mode: int) -> bool:
	return (modes & mode) != 0


## The ledge's rectangle in the arena layout.
func get_rect() -> Rect2:
	return Rect2(position, size)


func _covered() -> bool:
	if revealed_by.is_empty():
		return false
	var cover: Node = get_node_or_null(revealed_by)
	return cover != null and not cover.is_queued_for_deletion()


func _draw() -> void:
	var tint: Color = Color(1.40, 1.33, 1.47)
	if _covered():
		if not Engine.is_editor_hint():
			return
		tint.a = 0.35
	var blocks: int = maxi(1, roundi(size.x / 37.0))
	var width: float = size.x / blocks
	var height: float = size.y + 6.0
	for block: int in range(blocks):
		var texture: Texture2D = LEDGE_TILE
		if blocks == 1:
			texture = LEDGE_BLOCK
		elif block == 0:
			texture = LEDGE_LEFT
		elif block == blocks - 1:
			texture = LEDGE_RIGHT
		draw_texture_rect_region(texture, Rect2(Vector2(block * width, 0.0), Vector2(width, height)),
			Rect2(0, 3, 256, 249), tint)
	draw_line(Vector2.ZERO, Vector2(size.x, 0.0), Color("#cbb9aa", 0.82 * tint.a), 1.5, true)
	if size.x > 65.0:
		draw_texture_rect(MOSS, Rect2(size.x - 29.0, 3.0, 24.0, 13.0), false,
			Color("#a0a29b", 0.65 * tint.a))
	if mushroom:
		var x: float = size.x * 0.24
		draw_circle(Vector2(x + 8.0, -14.0), 15.0, Color("#e8c382", 0.13 * tint.a), true, -1.0, true)
		draw_texture_rect(MUSHROOM, Rect2(x, -18.0, 17.0, 18.0), false, Color(1, 1, 1, tint.a))
