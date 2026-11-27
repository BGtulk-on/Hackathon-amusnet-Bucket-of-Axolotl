@tool
extends Node2D
## A row of pogo-able spikes. Hurts the player (enemy_attack Hitbox on layer 5)
## and Ori's down slash bounces off it (pogo_able = true).

@export_range(1, 64) var count: int = 8:
	set(value):
		count = value
		queue_redraw()
@export var spike_width: float = 24.0:
	set(value):
		spike_width = value
		queue_redraw()
@export var spike_height: float = 22.0:
	set(value):
		spike_height = value
		queue_redraw()
@export var color: Color = Color(0.55, 0.6, 0.72)
@export var tip_color: Color = Color(0.85, 0.9, 1.0)

var _flash: float = 0.0


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	var hitbox := $Hitbox as Hitbox
	var shape := $Hitbox/CollisionShape2D as CollisionShape2D
	var rect := RectangleShape2D.new()
	rect.size = Vector2(count * spike_width, spike_height * 0.8)
	shape.shape = rect
	shape.position = Vector2(count * spike_width * 0.5, -spike_height * 0.4)
	hitbox.struck.connect(_on_struck)


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or _flash <= 0.0:
		return
	_flash = maxf(_flash - delta * 6.0, 0.0)
	queue_redraw()


func _draw() -> void:
	var body := color.lerp(Color.WHITE, _flash)
	for i in range(count):
		var x := i * spike_width
		draw_colored_polygon(PackedVector2Array([
			Vector2(x, 0), Vector2(x + spike_width * 0.5, -spike_height),
			Vector2(x + spike_width, 0)]), body)
		draw_line(Vector2(x + spike_width * 0.5, -spike_height),
				Vector2(x + spike_width * 0.5, -spike_height * 0.55), tip_color, 2.0)


func _on_struck(_by: Hitbox) -> void:
	print("[Spikes] struck")
	_flash = 1.0
