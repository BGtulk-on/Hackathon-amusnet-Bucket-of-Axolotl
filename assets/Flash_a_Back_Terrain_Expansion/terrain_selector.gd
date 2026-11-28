extends RefCounted
## Godot 4.3+ helper. Call paint(layer, solid_cells, source_id) with all solid cells.
const COORDS = {
	0: Vector2i(7, 1),
	1: Vector2i(3, 1),
	4: Vector2i(6, 1),
	5: Vector2i(7, 3),
	7: Vector2i(6, 0),
	16: Vector2i(5, 1),
	17: Vector2i(1, 1),
	20: Vector2i(6, 3),
	21: Vector2i(1, 5),
	23: Vector2i(3, 3),
	28: Vector2i(0, 0),
	29: Vector2i(2, 3),
	31: Vector2i(3, 0),
	64: Vector2i(4, 1),
	65: Vector2i(4, 3),
	68: Vector2i(2, 1),
	69: Vector2i(0, 5),
	71: Vector2i(1, 3),
	80: Vector2i(5, 3),
	81: Vector2i(6, 4),
	84: Vector2i(7, 4),
	85: Vector2i(6, 5),
	87: Vector2i(5, 5),
	92: Vector2i(7, 2),
	93: Vector2i(4, 5),
	95: Vector2i(4, 4),
	112: Vector2i(2, 0),
	113: Vector2i(4, 2),
	116: Vector2i(6, 2),
	117: Vector2i(3, 5),
	119: Vector2i(3, 4),
	124: Vector2i(1, 0),
	125: Vector2i(2, 4),
	127: Vector2i(1, 2),
	193: Vector2i(0, 1),
	197: Vector2i(0, 3),
	199: Vector2i(7, 0),
	209: Vector2i(5, 2),
	213: Vector2i(2, 5),
	215: Vector2i(5, 4),
	221: Vector2i(1, 4),
	223: Vector2i(3, 2),
	241: Vector2i(5, 0),
	245: Vector2i(0, 4),
	247: Vector2i(2, 2),
	253: Vector2i(0, 2),
	255: Vector2i(4, 0)
}
const OFFSETS = [Vector2i(0,-1), Vector2i(1,-1), Vector2i(1,0), Vector2i(1,1), Vector2i(0,1), Vector2i(-1,1), Vector2i(-1,0), Vector2i(-1,-1)]

static func atlas_coords(cell: Vector2i, solid: Dictionary) -> Vector2i:
	var mask := 0
	for i in [0, 2, 4, 6]:
		if solid.has(cell + OFFSETS[i]):
			mask |= 1 << i
	for i in [1, 3, 5, 7]:
		var a: int = (i + 7) % 8
		var b: int = (i + 1) % 8
		if (mask & (1 << a)) != 0 and (mask & (1 << b)) != 0 and solid.has(cell + OFFSETS[i]):
			mask |= 1 << i
	return COORDS[mask]

static func paint(layer: TileMapLayer, solid: Dictionary, source_id: int = 0) -> void:
	# Does not change collision or clear unrelated cells. Use a dedicated terrain layer.
	for cell in solid.keys():
		layer.set_cell(cell, source_id, atlas_coords(cell, solid))
