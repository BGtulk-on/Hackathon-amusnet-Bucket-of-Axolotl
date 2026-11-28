extends RefCounted

const TEXTURE: Texture2D = preload("res://levels/level_3/stone_strip.png")

# Each cross section gives the left edge, front ridge, and right edge.
const STALACTITE: Array[Vector3] = [
	Vector3(-0.48, -0.03, 0.48), Vector3(-0.50, 0.04, 0.50),
	Vector3(-0.37, 0.01, 0.35), Vector3(-0.24, -0.05, 0.23),
	Vector3(-0.20, -0.06, 0.12), Vector3(-0.12, -0.06, 0.02),
	Vector3(-0.07, -0.06, -0.05),
]
const STALACTITE_HEIGHT: Array[float] = [0.0, 0.12, 0.28, 0.51, 0.71, 0.88, 1.0]
const STALAGMITE: Array[Vector3] = [
	Vector3(0.014, 0.020, 0.026), Vector3(-0.07, 0.01, 0.08),
	Vector3(-0.11, -0.03, 0.14), Vector3(-0.19, -0.06, 0.21),
	Vector3(-0.22, -0.02, 0.29), Vector3(-0.38, 0.02, 0.34),
	Vector3(-0.42, 0.05, 0.43), Vector3(-0.52, 0.06, 0.51),
	Vector3(-0.59, 0.02, 0.60),
]
const STALAGMITE_HEIGHT: Array[float] = [0.0, 0.045, 0.105, 0.205, 0.34, 0.49, 0.65, 0.84, 1.0]


static func draw_stalactite(canvas: CanvasItem, body_origin: Vector2, size: float) -> void:
	var frame: Rect2 = Rect2(body_origin + Vector2(-12, -32) * size, Vector2(24, 58) * size)
	_draw_sections(canvas, frame, STALACTITE, STALACTITE_HEIGHT, Vector2(0.70, 0.18), false)


## Same stalactite as draw_stalactite, but appended to a SurfaceTool (PRIMITIVE_TRIANGLES)
## so hundreds of them can be drawn as one mesh: one draw call instead of 12 each.
static func add_stalactite(batch: SurfaceTool, body_origin: Vector2, size: float) -> void:
	var frame: Rect2 = Rect2(body_origin + Vector2(-12, -32) * size, Vector2(24, 58) * size)
	_draw_sections(null, frame, STALACTITE, STALACTITE_HEIGHT, Vector2(0.70, 0.18), false, batch)


static func draw_stalagmite(canvas: CanvasItem, tip: Vector2, size: Vector2) -> void:
	var frame: Rect2 = Rect2(tip - Vector2(size.x * 0.5, 0), size)
	_draw_sections(canvas, frame, STALAGMITE, STALAGMITE_HEIGHT, Vector2(0.96, -0.60), true)


static func _draw_sections(canvas: CanvasItem, frame: Rect2, profile: Array[Vector3],
		heights: Array[float], texture_y: Vector2, fades_into_void: bool,
		batch: SurfaceTool = null) -> void:
	var texture_x: Vector3 = Vector3(0.045, 0.38, 0.94)
	var facet_offsets: Vector3 = Vector3(-0.08, 0.0, -0.10) if fades_into_void else Vector3.ZERO
	var lighting: Array[Color] = [Color("#b7b6b4"), Color.WHITE, Color("#757473")]
	var center_x: float = frame.get_center().x
	for section: int in range(heights.size() - 1):
		var top: float = heights[section]
		var bottom: float = heights[section + 1]
		var top_y: float = frame.position.y + frame.size.y * top
		var bottom_y: float = frame.position.y + frame.size.y * bottom
		var top_uv: float = texture_y.x + texture_y.y * top
		var bottom_uv: float = texture_y.x + texture_y.y * bottom
		var top_alpha: float = 1.0 - smoothstep(0.32, 0.94, top) if fades_into_void else 1.0
		var bottom_alpha: float = 1.0 - smoothstep(0.32, 0.94, bottom) if fades_into_void else 1.0
		for face: int in range(2):
			var points: PackedVector2Array = [
				Vector2(center_x + profile[section][face] * frame.size.x, top_y),
				Vector2(center_x + profile[section][face + 1] * frame.size.x, top_y),
				Vector2(center_x + profile[section + 1][face + 1] * frame.size.x, bottom_y),
				Vector2(center_x + profile[section + 1][face] * frame.size.x, bottom_y),
			]
			var uvs: PackedVector2Array = [
				Vector2(texture_x[face], top_uv + facet_offsets[face]),
				Vector2(texture_x[face + 1], top_uv + facet_offsets[face + 1]),
				Vector2(texture_x[face + 1], bottom_uv + facet_offsets[face + 1]),
				Vector2(texture_x[face], bottom_uv + facet_offsets[face]),
			]
			var colors: PackedColorArray = [
				Color(lighting[face], top_alpha), Color(lighting[face + 1], top_alpha),
				Color(lighting[face + 1], bottom_alpha), Color(lighting[face], bottom_alpha),
			]
			if batch == null:
				canvas.draw_polygon(points, colors, uvs, TEXTURE)
				continue
			for corner: int in [0, 1, 2, 0, 2, 3]:
				batch.set_color(colors[corner])
				batch.set_uv(uvs[corner])
				batch.add_vertex(Vector3(points[corner].x, points[corner].y, 0.0))
