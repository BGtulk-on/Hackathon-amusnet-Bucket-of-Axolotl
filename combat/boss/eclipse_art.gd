class_name EclipseArt
extends RefCounted
## Painted body and tentacle rendering for Eclipse.
## Geometry, hitboxes and timing stay in eclipse.gd; this only paints over them.

const BODY: Texture2D = preload("res://assets/characters/boss/stretched arms/boss_body.png")
const SHAFT: Texture2D = preload("res://assets/characters/boss/stretched arms/arm_shaft_var/arm_shaft.png")
const SPEAR: Texture2D = preload("res://assets/characters/boss/stretched arms/arm_tip_spear.png")
const SPEAR_NO_BLADE: Texture2D = preload("res://assets/characters/boss/stretched arms/arm_tip_spear_no_blade.png")
const OUTLINE: Color = Color("#0b0910")
const RIM: Color = Color("#8a7c99")
const SHAFT_LIFT: float = 1.9
## Horizontal position of the painted eye in the 256x256 body art.
const ART_EYE_X: float = 134.0
const ART_SCALE_X: float = 2.1
## Rows 110-256 (the eye and everything below) stretch to 307 px. Rows 60-110 (the broken
## top and loose stones) squeeze into 43 px, keeping the pillar under the crown bridge and
## its top at the 331 px collision outline.
const LOWER_SOURCE: Rect2 = Rect2(0, 110, 256, 146)
const UPPER_SOURCE: Rect2 = Rect2(0, 60, 256, 50)
const SPLIT_HEIGHT: float = 307.0
const TOP_HEIGHT: float = 350.0
## The art eye (row 123) after mapping; it sits inside the crown hurtbox at (0, -287).
const EYE: Vector2 = Vector2(0, -280)
const SPEAR_SIZE: Vector2 = Vector2(63, 20)


static func draw_body(canvas: CanvasItem, tint: Color, breath: float) -> void:
	var left: float = -ART_EYE_X * ART_SCALE_X
	var width: float = 256.0 * ART_SCALE_X
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 1.0 + breath))
	canvas.draw_texture_rect_region(BODY, Rect2(left, -SPLIT_HEIGHT, width, SPLIT_HEIGHT),
		LOWER_SOURCE, tint)
	# Half a pixel of overlap hides the seam between the two bands.
	canvas.draw_texture_rect_region(BODY, Rect2(left, -TOP_HEIGHT, width, TOP_HEIGHT - SPLIT_HEIGHT + 0.5),
		UPPER_SOURCE, tint)
	canvas.draw_set_transform(Vector2.ZERO)


static func eye(breath: float) -> Vector2:
	return EYE * (1.0 + breath)


## Paints a tentacle along its sampled path: an obsidian shaft, a glowing vein in the
## attack colour, and optionally a spear tip whose point ends exactly at the path's end.
static func draw_limb(canvas: CanvasItem, points: PackedVector2Array, vein: Color, width: float,
		shade: Color, spear: bool, no_blade: bool = false) -> void:
	if points.size() < 2:
		return
	canvas.draw_polyline(points, OUTLINE, width + 4.0, true)
	var last: int = points.size() - 1
	var normals: PackedVector2Array = PackedVector2Array()
	for index: int in range(points.size()):
		var ahead: Vector2 = points[mini(index + 1, last)] - points[maxi(index - 1, 0)]
		normals.append(ahead.normalized().orthogonal() * width * 0.5)
	# The painted shaft is near-black; lift it so limbs separate from the dark body and chamber.
	var lift: Color = Color(shade.r * SHAFT_LIFT, shade.g * SHAFT_LIFT, shade.b * SHAFT_LIFT * 1.08, shade.a)
	var colors: PackedColorArray = PackedColorArray([lift, lift, lift])
	var first_uvs: PackedVector2Array = PackedVector2Array([Vector2(0.3, 0.0), Vector2(0.7, 0.0), Vector2(0.7, 1.0)])
	var second_uvs: PackedVector2Array = PackedVector2Array([Vector2(0.3, 0.0), Vector2(0.7, 1.0), Vector2(0.3, 1.0)])
	var rim: PackedVector2Array = PackedVector2Array()
	for index: int in range(last):
		# Two raw triangles per segment: no triangulation, so tight bends cannot fail.
		var a: Vector2 = points[index] - normals[index]
		var b: Vector2 = points[index + 1] - normals[index + 1]
		var c: Vector2 = points[index + 1] + normals[index + 1]
		var d: Vector2 = points[index] + normals[index]
		canvas.draw_primitive(PackedVector2Array([a, b, c]), colors, first_uvs, SHAFT)
		canvas.draw_primitive(PackedVector2Array([a, c, d]), colors, second_uvs, SHAFT)
	for index: int in range(points.size()):
		# Light from above: the rim follows whichever edge faces up.
		var side: Vector2 = normals[index] if normals[index].y < 0.0 else -normals[index]
		rim.append(points[index] + side * 0.62)
	canvas.draw_polyline(rim, Color(RIM, 0.75 * shade.a), maxf(width * 0.10, 1.5), true)
	canvas.draw_polyline(points, Color(vein, 0.35 * shade.a), maxf(width * 0.40, 3.0), true)
	canvas.draw_polyline(points, vein, maxf(width * 0.14, 1.5), true)
	if not spear:
		return
	var direction: Vector2 = points[last] - points[last - 1]
	# Short enough to stay on the last straight stretch of the curve, as wide as the limb.
	var size: Vector2 = Vector2(clampf(width / 30.0, 0.5, 1.4), clampf(width / 16.0, 0.8, 2.4))
	canvas.draw_set_transform(points[last], direction.angle(), size)
	var spear_tex: Texture2D = SPEAR_NO_BLADE if no_blade else SPEAR
	canvas.draw_texture_rect(spear_tex, Rect2(Vector2(-SPEAR_SIZE.x, -SPEAR_SIZE.y * 0.5), SPEAR_SIZE),
		false, shade)
	canvas.draw_set_transform(Vector2.ZERO)
