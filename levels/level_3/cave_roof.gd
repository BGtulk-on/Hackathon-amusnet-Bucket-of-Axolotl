extends Node2D

const StoneFormation = preload("res://levels/level_3/stone_formation.gd")
const ROOF_SHADOW: Color = Color("#0c0c0c", 0.90)
const EDGE_SHADOW: Color = Color("#1a1a1a", 0.54)

var _ledges: Array[Rect2] = []
var _trap_mounts: Array[Vector3] = []


func set_terrain(stone: Dictionary[Vector2i, bool], cell: int, width: int,
		traps: Array[Vector3]) -> void:
	for trap: Vector3 in traps:
		_trap_mounts.append(Vector3(trap.x * cell, trap.y * cell, trap.z * 12.0))
	var left: int = 1
	var depth: int = 0
	for column: int in range(1, width - 1):
		var first_open_row: int = 0
		while stone.has(Vector2i(column, first_open_row)):
			first_open_row += 1
		if first_open_row != depth:
			if column > left:
				_add_ledge(left, column, depth, cell)
			left = column
			depth = first_open_row
	_add_ledge(left, width - 1, depth, cell)
	queue_redraw()


func _add_ledge(left: int, right: int, depth: int, cell: int) -> void:
	_ledges.append(Rect2(left * cell, 0, (right - left) * cell, depth * cell))


func _draw() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 628
	for ledge: Rect2 in _ledges:
		_draw_roof_face(ledge, rng)
		_draw_formations(ledge, rng, true)
		_draw_formations(ledge, rng, false)


func _draw_formations(ledge: Rect2, rng: RandomNumberGenerator, recessed: bool) -> void:
	var x: float = ledge.position.x + 12.0
	while x < ledge.end.x - 8.0:
		var size: float = rng.randf_range(0.48, 0.88) if recessed else rng.randf_range(0.74, 1.68)
		var clearance: float = minf(x - ledge.position.x, ledge.end.x - x)
		size = minf(size, clearance / 12.0)
		var mount: Vector2 = Vector2(x, ledge.end.y)
		if not _near_trap(mount, 12.0 * size):
			StoneFormation.draw_stalactite(self, mount + Vector2(0, FallingSpike.MOUNT_OFFSET * size), size)
		x += rng.randf_range(20.0, 46.0) if recessed else rng.randf_range(22.0, 65.0)


func _near_trap(mount: Vector2, clearance: float) -> bool:
	for trap_mount: Vector3 in _trap_mounts:
		if trap_mount.y == mount.y and absf(trap_mount.x - mount.x) < clearance + trap_mount.z:
			return true
	return false


func _draw_roof_face(ledge: Rect2, rng: RandomNumberGenerator) -> void:
	var left: Vector2 = Vector2(ledge.position.x, ledge.end.y)
	var left_tint: Color = EDGE_SHADOW
	while left.x < ledge.end.x:
		var right_x: float = minf(left.x + rng.randf_range(14.0, 34.0), ledge.end.x)
		var edge: float = ledge.end.y
		if right_x < ledge.end.x:
			edge += rng.randf_range(0.0, 8.0)
		var right: Vector2 = Vector2(right_x, edge)
		var right_tint: Color = EDGE_SHADOW.darkened(rng.randf_range(0.0, 0.26))
		var face: PackedVector2Array = [Vector2(left.x, 0), Vector2(right.x, 0), right, left]
		draw_polygon(face, PackedColorArray([ROOF_SHADOW, ROOF_SHADOW, right_tint, left_tint]))
		left = right
		left_tint = right_tint
