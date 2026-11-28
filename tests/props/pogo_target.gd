extends Node2D
## Floating thorn orb. Damage 0, pogo_able: Ori's down slash bounces off it.

@export var radius: float = 14.0
@export var bob_height: float = 4.0
@export var bob_speed: float = 2.0
@export var color: Color = Color(0.62, 0.42, 0.95)

var times_struck: int = 0

var _time: float = 0.0
var _flash: float = 0.0
var _base_y: float = 0.0

@onready var _hitbox: Hitbox = $Hitbox


func _ready() -> void:
	_base_y = position.y
	_time = randf() * TAU
	_hitbox.struck.connect(_on_struck)


func _process(delta: float) -> void:
	_time += delta
	position.y = _base_y + sin(_time * bob_speed) * bob_height
	_flash = maxf(_flash - delta * 5.0, 0.0)
	queue_redraw()


func _draw() -> void:
	var body := color.lerp(Color.WHITE, _flash)
	for i in range(8):
		var angle := TAU * i / 8.0 + _time * 0.6
		var dir := Vector2.from_angle(angle)
		var side := dir.orthogonal() * 4.0
		draw_colored_polygon(PackedVector2Array([
			dir * (radius - 2.0) + side, dir * (radius + 7.0), dir * (radius - 2.0) - side]), body.darkened(0.2))
	draw_circle(Vector2.ZERO, radius, body)
	draw_circle(Vector2(-4, -4), radius * 0.35, Color(1, 1, 1, 0.35 + 0.65 * _flash))


func _on_struck(_by: Hitbox) -> void:
	times_struck += 1
	print("[PogoTarget %s] struck #%d" % [name, times_struck])
	_flash = 1.0
