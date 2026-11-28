extends Node2D

const StoneFormation = preload("res://levels/level_3/stone_formation.gd")

var _ledges: Array[Rect2] = []
var _trap_mounts: Array[Vector3] = []
var _mesh: ArrayMesh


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
	_build_mesh()
	queue_redraw()


func _add_ledge(left: int, right: int, depth: int, cell: int) -> void:
	_ledges.append(Rect2(left * cell, 0, (right - left) * cell, depth * cell))


## Hundreds of stalactites drawn polygon by polygon cost ~5000 draw calls a frame
## (Level 3 ran at ~30 FPS). They never change, so bake them into one mesh.
func _build_mesh() -> void:
	var batch: SurfaceTool = SurfaceTool.new()
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 628
	for ledge: Rect2 in _ledges:
		_add_formations(batch, ledge, rng, Vector2(0.31, 0.60), Vector2(8, 17))
		_add_formations(batch, ledge, rng, Vector2(0.55, 1.02), Vector2(12, 27))
		_add_formations(batch, ledge, rng, Vector2(0.82, 1.72), Vector2(19, 46))
	_mesh = batch.commit()


func _draw() -> void:
	if _mesh != null:
		draw_mesh(_mesh, StoneFormation.TEXTURE)


func _add_formations(batch: SurfaceTool, ledge: Rect2, rng: RandomNumberGenerator,
		sizes: Vector2, spacing: Vector2) -> void:
	var x: float = ledge.position.x + 12.0
	while x < ledge.end.x - 8.0:
		var size: float = rng.randf_range(sizes.x, sizes.y)
		var clearance: float = minf(x - ledge.position.x, ledge.end.x - x)
		size = minf(size, clearance / 12.0)
		var mount: Vector2 = Vector2(x, ledge.end.y)
		if not _near_trap(mount, 12.0 * size):
			StoneFormation.add_stalactite(batch, mount + Vector2(0, FallingSpike.MOUNT_OFFSET * size), size)
		x += rng.randf_range(spacing.x, spacing.y)


func _near_trap(mount: Vector2, clearance: float) -> bool:
	for trap_mount: Vector3 in _trap_mounts:
		if trap_mount.y == mount.y and absf(trap_mount.x - mount.x) < clearance + trap_mount.z:
			return true
	return false
