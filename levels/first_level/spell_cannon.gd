class_name StairSpellCannon
extends Node2D

const BOLT: Script = preload("res://levels/first_level/spell_bolt.gd")
const WINDUP: float = 0.64

var direction: float = 1.0
var interval: float = 2.95
var initial_delay: float = 0.60
var _time_left: float
var _enabled: bool = true


func _ready() -> void:
	_time_left = interval + initial_delay


func _physics_process(delta: float) -> void:
	if not _enabled:
		return
	_time_left -= delta
	if _time_left <= 0.0:
		var bolt: Area2D = BOLT.new()
		bolt.heading = _shot_direction()
		bolt.position = position + Vector2(direction * 24.0, -26.0)
		get_parent().add_child(bolt)
		_time_left = interval
	queue_redraw()


func _shot_direction() -> Vector2:
	return Vector2(direction, 0.24).normalized()


func stop() -> void:
	_enabled = false
	queue_redraw()


func _draw() -> void:
	var charge: float = clampf(1.0 - _time_left / WINDUP, 0.0, 1.0) if _enabled else 0.0
	var muzzle: Vector2 = Vector2(direction * 17.0, -26.0)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-17, -1), Vector2(-13, -13), Vector2(13, -13), Vector2(17, -1),
	]), Color("#4e3943"))
	draw_line(Vector2(-13, -3), Vector2(13, -3), Color("#a29283"), 2.0, true)
	draw_circle(Vector2(0, -19), 11.0, Color("#523842"), true, -1.0, true)
	draw_line(Vector2(-direction * 11.0, -26.0), muzzle, Color("#ad8069"), 12.0, true)
	draw_circle(muzzle, 7.0, Color("#2d1b33"), true, -1.0, true)
	draw_circle(muzzle, 3.0 + charge * 4.0,
		Color("#a36db8").lerp(Color("#fff0b4"), charge), true, -1.0, true)
	if charge > 0.0:
		draw_arc(muzzle, 17.0 - charge * 6.0, 0.0, TAU, 24, Color("#efbbfa", charge), 2.0, true)
		draw_dashed_line(muzzle + _shot_direction() * 7.0, muzzle + _shot_direction() * 94.0,
			Color("#eda4e9", 0.24 + charge * 0.53), 2.0, 9.0, true, true)
