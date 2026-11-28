class_name ChamberLift
extends AnimatableBody2D

const LEFT_CAP: Texture2D = preload("res://assets/environments/modular/terrain_expansion/tiles/platform_cap_left.png")
const RIGHT_CAP: Texture2D = preload("res://assets/environments/modular/terrain_expansion/tiles/platform_cap_right.png")
const WIDTH: float = 64.0
const TRAVEL: float = 172.0

var layout_scale: float = 1.0
var _bottom: float
var _destination: float


func _ready() -> void:
	_bottom = position.y
	_destination = _bottom
	collision_layer = 1
	collision_mask = 0
	var collider: CollisionShape2D = CollisionShape2D.new()
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = Vector2(WIDTH, 13.0) * layout_scale
	collider.shape = shape
	collider.position.y = shape.size.y * 0.5
	collider.one_way_collision = true
	add_child(collider)


func _physics_process(delta: float) -> void:
	position.y = move_toward(position.y, _destination, 114.0 * layout_scale * delta)


func can_board(player_center: Vector2) -> bool:
	var offset: Vector2 = (player_center - global_position) / layout_scale
	return absf(offset.x) < WIDTH * 0.5 and offset.y >= -32.0 and offset.y <= -12.0 \
		and is_equal_approx(position.y, _destination)


func depart() -> void:
	_destination = _bottom - TRAVEL * layout_scale if is_equal_approx(_destination, _bottom) else _bottom


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * layout_scale)
	draw_texture_rect_region(LEFT_CAP, Rect2(-WIDTH * 0.5, 0, WIDTH * 0.5, 23),
		Rect2(0, 3, 256, 249), Color(1.42, 1.31, 1.45))
	draw_texture_rect_region(RIGHT_CAP, Rect2(0, 0, WIDTH * 0.5, 23),
		Rect2(0, 3, 256, 249), Color(1.42, 1.31, 1.45))
	draw_line(Vector2(-WIDTH * 0.5, 0), Vector2(WIDTH * 0.5, 0), Color("#cfad85"), 2.0, true)
	draw_circle(Vector2(0, 11), 6.0, Color("#52404b"), true, -1.0, true)
	draw_arc(Vector2(0, 11), 5.0, 0.0, TAU, 20, Color("#ba926d"), 1.5, true)
