class_name TerrainTiles
## Picks tiles from the 47-tile terrain atlas by their solid neighbours, so terrain stays seamless
## when cells are removed at runtime. Masks follow asset_manifest.json in
## assets/Flash_a_Back_Terrain_Expansion: N=1, NE=2, E=4, SE=8, S=16, SW=32, W=64, NW=128, and a
## diagonal only counts when both of its sides are solid.

const BY_MASK: Dictionary = {
	28: Vector2i(0, 0), 124: Vector2i(1, 0), 112: Vector2i(2, 0), 31: Vector2i(3, 0),
	255: Vector2i(4, 0), 241: Vector2i(5, 0), 7: Vector2i(6, 0), 199: Vector2i(7, 0),
	193: Vector2i(0, 1), 17: Vector2i(1, 1), 68: Vector2i(2, 1), 1: Vector2i(3, 1),
	64: Vector2i(4, 1), 16: Vector2i(5, 1), 4: Vector2i(6, 1), 0: Vector2i(7, 1),
	253: Vector2i(0, 2), 127: Vector2i(1, 2), 247: Vector2i(2, 2), 223: Vector2i(3, 2),
	113: Vector2i(4, 2), 209: Vector2i(5, 2), 116: Vector2i(6, 2), 92: Vector2i(7, 2),
	197: Vector2i(0, 3), 71: Vector2i(1, 3), 29: Vector2i(2, 3), 23: Vector2i(3, 3),
	65: Vector2i(4, 3), 80: Vector2i(5, 3), 20: Vector2i(6, 3), 5: Vector2i(7, 3),
	245: Vector2i(0, 4), 221: Vector2i(1, 4), 125: Vector2i(2, 4), 119: Vector2i(3, 4),
	95: Vector2i(4, 4), 215: Vector2i(5, 4), 81: Vector2i(6, 4), 84: Vector2i(7, 4),
	69: Vector2i(0, 5), 21: Vector2i(1, 5), 213: Vector2i(2, 5), 117: Vector2i(3, 5),
	93: Vector2i(4, 5), 87: Vector2i(5, 5), 85: Vector2i(6, 5),
}
const NEIGHBOURS: Array[Vector2i] = [
	Vector2i(0, -1), Vector2i(1, -1), Vector2i(1, 0), Vector2i(1, 1),
	Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1),
]


## Re-picks the tile of every solid cell around the removed cells. Cells outside bounds count as
## solid, so the frame's outer faces never show edges.
static func retile_around(layer: TileMapLayer, removed: Array[Vector2i], bounds: Rect2i) -> void:
	var touched: Dictionary = {}
	for cell: Vector2i in removed:
		for offset: Vector2i in NEIGHBOURS:
			touched[cell + offset] = true
	for cell: Vector2i in touched:
		var source: int = layer.get_cell_source_id(cell)
		if source == -1:
			continue
		var mask: int = neighbour_mask(layer, cell, bounds)
		if BY_MASK.has(mask):
			layer.set_cell(cell, source, BY_MASK[mask])


static func neighbour_mask(layer: TileMapLayer, cell: Vector2i, bounds: Rect2i) -> int:
	var mask: int = 0
	for index: int in range(NEIGHBOURS.size()):
		var other: Vector2i = cell + NEIGHBOURS[index]
		if not bounds.has_point(other) or layer.get_cell_source_id(other) != -1:
			mask |= 1 << index
	# Diagonals (NE=1, SE=3, SW=5, NW=7) only count when both neighbouring sides are solid.
	for diagonal: int in [1, 3, 5, 7]:
		var before: int = 1 << (diagonal - 1)
		var after: int = 1 << ((diagonal + 1) % 8)
		if mask & (1 << diagonal) and not (mask & before and mask & after):
			mask &= ~(1 << diagonal)
	return mask
