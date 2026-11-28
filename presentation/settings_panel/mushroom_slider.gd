class_name MushroomSlider
extends Control

signal value_changed(new_value: float)

@export_range(0.0, 1.0, 0.01) var value: float = 0.75:
	set(v):
		var clamped: float = clampf(v, 0.0, 1.0)
		if is_equal_approx(_value, clamped):
			return
		_value = clamped
		queue_redraw()
		value_changed.emit(_value)
	get:
		return _value

@export var min_stem_height: float = 26.0
@export var max_stem_height: float = 210.0
@export var cap_width: float = 58.0
@export var cap_height: float = 30.0
@export var floor_margin: float = 10.0

var _value: float = 0.75
var _dragging: bool = false
var _hovered: bool = false


func _ready() -> void:
	mouse_default_cursor_shape = Control.CURSOR_VSIZE
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)


func _on_mouse_entered() -> void:
	_hovered = true
	queue_redraw()


func _on_mouse_exited() -> void:
	_hovered = false
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_dragging = true
				_update_value_from_y(mb.position.y)
				accept_event()
			else:
				_dragging = false
				queue_redraw()
	elif event is InputEventMouseMotion and _dragging:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		_update_value_from_y(mm.position.y)
		accept_event()


func _update_value_from_y(local_y: float) -> void:
	var base_y: float = size.y - floor_margin
	var top_y: float = base_y - max_stem_height
	var bottom_y: float = base_y - min_stem_height
	var t: float = inverse_lerp(bottom_y, top_y, local_y)
	value = clampf(t, 0.0, 1.0)


func _draw() -> void:
	var cx: float = size.x * 0.5
	var base_y: float = size.y - floor_margin
	var stem_h: float = lerpf(min_stem_height, max_stem_height, _value)
	var cap_y: float = base_y - stem_h

	var glow_strength: float = lerpf(0.25, 1.0, _value)
	if _hovered or _dragging:
		glow_strength = minf(glow_strength + 0.25, 1.25)

	# Soft vertical guide track (very subtle)
	var track_top: float = base_y - max_stem_height
	draw_line(
		Vector2(cx, base_y),
		Vector2(cx, track_top),
		Color(1.0, 1.0, 1.0, 0.07),
		2.0,
		true
	)

	# Outer luminous halo around the mushroom cap
	var halo_radius: float = cap_width * (0.72 + 0.28 * _value)
	for i: int in range(5, 0, -1):
		var r: float = halo_radius * (float(i) / 5.0)
		var a: float = (0.075 * glow_strength) * (1.0 - float(i - 1) / 5.5)
		draw_circle(Vector2(cx, cap_y - cap_height * 0.15), r, Color(0.95, 0.96, 1.0, a))

	# Stem: tapered slightly wider at the base, glowing pale grey-white
	var base_half_w: float = 5.5
	var top_half_w: float = 3.5
	var stem_pts: PackedVector2Array = PackedVector2Array([
		Vector2(cx - base_half_w, base_y),
		Vector2(cx - top_half_w, cap_y + 2.0),
		Vector2(cx + top_half_w, cap_y + 2.0),
		Vector2(cx + base_half_w, base_y),
	])
	var stem_color: Color = Color(
		lerpf(0.55, 0.92, _value),
		lerpf(0.55, 0.92, _value),
		lerpf(0.58, 0.95, _value),
		0.95
	)
	draw_colored_polygon(stem_pts, stem_color)

	# Subtle bright core line along the stem
	draw_line(
		Vector2(cx, base_y - 2.0),
		Vector2(cx, cap_y + 2.0),
		Color(1.0, 1.0, 1.0, 0.45 * glow_strength),
		2.0,
		true
	)

	# Mushroom cap: organic dome shape matching the painted terrain mushrooms
	var hw: float = cap_width * 0.5
	var cap_pts: PackedVector2Array = PackedVector2Array([
		Vector2(cx - hw, cap_y + 3.0),
		Vector2(cx - hw * 0.88, cap_y - cap_height * 0.35),
		Vector2(cx - hw * 0.52, cap_y - cap_height * 0.82),
		Vector2(cx, cap_y - cap_height),
		Vector2(cx + hw * 0.52, cap_y - cap_height * 0.82),
		Vector2(cx + hw * 0.88, cap_y - cap_height * 0.35),
		Vector2(cx + hw, cap_y + 3.0),
		Vector2(cx + hw * 0.55, cap_y + 7.0),
		Vector2(cx, cap_y + 5.0),
		Vector2(cx - hw * 0.55, cap_y + 7.0),
	])

	var cap_fill: Color = Color(
		lerpf(0.65, 1.0, _value),
		lerpf(0.65, 1.0, _value),
		lerpf(0.68, 0.98, _value),
		1.0
	)
	draw_colored_polygon(cap_pts, cap_fill)

	# Soft dark-fantasy rim outline on the cap
	var rim_pts: PackedVector2Array = cap_pts.duplicate()
	rim_pts.append(cap_pts[0])
	draw_polyline(rim_pts, Color(0.28, 0.28, 0.30, 0.85), 1.8, true)

	# Bright underside gill glow
	draw_circle(
		Vector2(cx, cap_y + 2.0),
		hw * 0.38,
		Color(1.0, 1.0, 1.0, 0.35 * glow_strength)
	)
