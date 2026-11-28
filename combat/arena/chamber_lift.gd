@tool
class_name ChamberLift
extends AnimatableBody2D
## A stone lift in the Eclipse arena. Place it at its lower stop (in the arena layout); it rises
## TRAVEL units when operated and hangs from chains drawn up to its upper stop.

const LEFT_CAP: Texture2D = preload("res://assets/environments/modular/terrain_expansion/tiles/platform_cap_left.png")
const RIGHT_CAP: Texture2D = preload("res://assets/environments/modular/terrain_expansion/tiles/platform_cap_right.png")
const WIDTH: float = 64.0
const TRAVEL: float = 172.0

## The floor section the lift stands on. Cataclysm takes the lift when that section collapses.
@export var floor_section: NodePath

var _bottom: float
var _destination: float


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	if Engine.is_editor_hint():
		return
	_bottom = position.y
	_destination = _bottom
	var collider: CollisionShape2D = CollisionShape2D.new()
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = Vector2(WIDTH, 13.0)
	collider.shape = shape
	collider.position.y = shape.size.y * 0.5
	collider.one_way_collision = true
	add_child(collider)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var before: float = position.y
	position.y = move_toward(position.y, _destination, 114.0 * delta)
	if not is_equal_approx(before, position.y):
		queue_redraw()


func can_board(player_center: Vector2) -> bool:
	var offset: Vector2 = (player_center - global_position) / global_scale.x
	return absf(offset.x) < WIDTH * 0.5 and offset.y >= -32.0 and offset.y <= -12.0 \
		and is_equal_approx(position.y, _destination)


func depart() -> void:
	_destination = _bottom - TRAVEL if is_equal_approx(_destination, _bottom) else _bottom


func _draw() -> void:
	# The chains stay put between the upper beam and the lower stop while the platform moves.
	var anchor: float = 0.0 if Engine.is_editor_hint() else _bottom - position.y
	var crown: Vector2 = Vector2(0.0, anchor - TRAVEL - 12.0)
	for offset: float in [-26.0, 26.0]:
		draw_line(crown + Vector2(offset, 0), Vector2(offset, anchor + 13.0), Color("#897066", 0.42), 2.0, true)
		for link: int in range(8):
			draw_arc(crown + Vector2(offset, 8 + link * 23), 3.5, 0.0, TAU, 12, Color("#9f8073", 0.36), 1.0, true)
	draw_line(crown + Vector2(-32, 0), crown + Vector2(32, 0), Color("#a98568", 0.65), 4.0, true)

	draw_texture_rect_region(LEFT_CAP, Rect2(-WIDTH * 0.5, 0, WIDTH * 0.5, 23),
		Rect2(0, 3, 256, 249), Color(1.42, 1.31, 1.45))
	draw_texture_rect_region(RIGHT_CAP, Rect2(0, 0, WIDTH * 0.5, 23),
		Rect2(0, 3, 256, 249), Color(1.42, 1.31, 1.45))
	draw_line(Vector2(-WIDTH * 0.5, 0), Vector2(WIDTH * 0.5, 0), Color("#cfad85"), 2.0, true)
	draw_circle(Vector2(0, 11), 6.0, Color("#52404b"), true, -1.0, true)
	draw_arc(Vector2(0, 11), 5.0, 0.0, TAU, 20, Color("#ba926d"), 1.5, true)
