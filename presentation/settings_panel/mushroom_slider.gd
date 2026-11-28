class_name MushroomSlider
extends Control

signal value_changed(new_value: float)
signal drag_started
signal drag_ended

@export var mushroom_texture: Texture2D:
	set(v):
		mushroom_texture = v
		queue_redraw()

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

@export var min_height: float = 76.0
@export var max_height: float = 228.0
@export var sprite_width: float = 104.0
@export var floor_margin: float = -4.0
@export_range(0.2, 0.7, 0.01) var stem_mid_start: float = 0.50
@export_range(0.4, 0.9, 0.01) var stem_mid_end: float = 0.68

var _value: float = 0.75
var _dragging: bool = false
var _hovered: bool = false


func _ready() -> void:
	clip_contents = true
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
				drag_started.emit()
				_update_value_from_y(mb.position.y)
				accept_event()
			else:
				if _dragging:
					_dragging = false
					drag_ended.emit()
					queue_redraw()
	elif event is InputEventMouseMotion and _dragging:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		_update_value_from_y(mm.position.y)
		accept_event()


func _update_value_from_y(local_y: float) -> void:
	var base_y: float = size.y - floor_margin
	var top_y: float = base_y - max_height
	var bottom_y: float = base_y - min_height
	var t: float = inverse_lerp(bottom_y, top_y, local_y)
	value = clampf(t, 0.0, 1.0)


func _draw() -> void:
	var cx: float = size.x * 0.5
	var base_y: float = size.y - floor_margin
	var total_h: float = lerpf(min_height, max_height, _value)
	var top_y: float = base_y - total_h

	var glow_strength: float = lerpf(0.22, 0.95, _value)
	if _hovered or _dragging:
		glow_strength = minf(glow_strength + 0.25, 1.2)

	# Subtle vertical guide line
	draw_line(
		Vector2(cx, base_y),
		Vector2(cx, base_y - max_height),
		Color(1.0, 1.0, 1.0, 0.06),
		2.0,
		true
	)

	if mushroom_texture == null:
		return

	var tex_size: Vector2 = mushroom_texture.get_size()
	var tex_w: float = tex_size.x
	var tex_h: float = tex_size.y
	var scale_x: float = sprite_width / tex_w
	var natural_h: float = tex_h * scale_x
	var left_x: float = cx - sprite_width * 0.5

	var tint: Color = Color(
		lerpf(0.78, 1.05, _value),
		lerpf(0.78, 1.05, _value),
		lerpf(0.80, 1.05, _value),
		1.0
	)
	if _hovered or _dragging:
		tint = Color(1.12, 1.12, 1.12, 1.0)

	if total_h <= natural_h:
		# Below natural height: draw 1:1 unstretched so there is zero seam;
		# clip_contents cleanly hides the lower stem below the stone floor.
		draw_texture_rect(
			mushroom_texture,
			Rect2(left_x, top_y, sprite_width, natural_h),
			false,
			tint
		)
	else:
		# Above natural height: only stretch the uniform cylindrical middle stem
		var mid_src_y: float = tex_h * stem_mid_start
		var bot_src_y: float = tex_h * stem_mid_end
		var mid_src_h: float = bot_src_y - mid_src_y
		var bot_src_h: float = tex_h - bot_src_y

		var top_dst_h: float = mid_src_y * scale_x
		var bot_dst_h: float = bot_src_h * scale_x
		var mid_dst_h: float = total_h - top_dst_h - bot_dst_h

		draw_texture_rect_region(
			mushroom_texture,
			Rect2(left_x, top_y, sprite_width, top_dst_h),
			Rect2(0.0, 0.0, tex_w, mid_src_y),
			tint
		)
		draw_texture_rect_region(
			mushroom_texture,
			Rect2(left_x, top_y + top_dst_h, sprite_width, mid_dst_h),
			Rect2(0.0, mid_src_y, tex_w, mid_src_h),
			tint
		)
		draw_texture_rect_region(
			mushroom_texture,
			Rect2(left_x, top_y + top_dst_h + mid_dst_h, sprite_width, bot_dst_h),
			Rect2(0.0, bot_src_y, tex_w, bot_src_h),
			tint
		)

	# Ground contact shadow + subtle bounce light on the stone floor
	var root_y: float = base_y - 2.0
	var shadow_rx: float = sprite_width * 0.34
	var shadow_ry: float = 7.5
	for i: int in range(4, 0, -1):
		var scale_f: float = float(i) / 4.0
		var alpha: float = 0.24 * (1.0 - float(i - 1) / 4.5)
		_draw_ellipse(Vector2(cx, root_y), shadow_rx * scale_f, shadow_ry * scale_f, Color(0.02, 0.02, 0.03, alpha))

	_draw_ellipse(
		Vector2(cx, root_y + 2.0),
		sprite_width * 0.48,
		11.0,
		Color(0.85, 0.88, 0.95, 0.055 * glow_strength)
	)


func _draw_ellipse(center: Vector2, rx: float, ry: float, col: Color) -> void:
	const SEGMENTS: int = 20
	var pts: PackedVector2Array = PackedVector2Array()
	pts.resize(SEGMENTS)
	for i: int in range(SEGMENTS):
		var angle: float = float(i) * TAU / float(SEGMENTS)
		pts[i] = center + Vector2(cos(angle) * rx, sin(angle) * ry)
	draw_colored_polygon(pts, col)
