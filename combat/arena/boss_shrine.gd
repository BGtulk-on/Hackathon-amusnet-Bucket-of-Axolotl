@tool
extends Node2D
## The stone vault, halo and seal behind Eclipse. Drawn in arena layout coordinates (1280x720), so
## moving this node shifts the whole shrine; delete it for a bare backdrop.

const BACK_STONE: Texture2D = preload("res://assets/environments/modular/terrain_expansion/tiles/stone_fill.png")


func _draw() -> void:
	# A subdued halo keeps Eclipse visible against the chamber's dark interior.
	for ring: int in range(18):
		draw_circle(Vector2(640, 349), 278.0 - ring * 11.0, Color("#a36388", 0.016), true, -1.0, true)
	for index: int in range(44):
		var point: Vector2 = Vector2(55 + fposmod(index * 193.7, 1170.0), 92 + fposmod(index * 83.3, 490.0))
		draw_circle(point, 0.65 + float(index % 3) * 0.32, Color("#a58d99", 0.16), true, -1.0, true)

	var center: Vector2 = Vector2(640.0, 300.0)
	var vault: PackedVector2Array = PackedVector2Array([Vector2(457, 617), Vector2(457, 299)])
	for index: int in range(29):
		var angle: float = lerpf(PI, TAU, float(index) / 28.0)
		vault.append(center + Vector2(cos(angle) * 182.0, sin(angle) * 185.0))
	vault.append(Vector2(823, 617))
	var uvs: PackedVector2Array = PackedVector2Array()
	for point: Vector2 in vault:
		uvs.append(Vector2((point.x - 457.0) / 366.0, (point.y - 115.0) / 502.0))
	draw_polygon(vault, PackedColorArray([Color("#7b6573")]), uvs, BACK_STONE)
	draw_polyline(vault, Color("#574553", 0.77), 2.0, true)

	for side: float in [-1.0, 1.0]:
		var x: float = center.x + side * 183.0
		draw_texture_rect(BACK_STONE, Rect2(x - 14, 303, 28, 302), false, Color("#675864"))
		draw_line(Vector2(x + side * 11, 304), Vector2(x + side * 11, 605), Color("#857068", 0.42), 1.5, true)
		for y: float in [312.0, 579.0, 597.0]:
			draw_line(Vector2(x - 16, y), Vector2(x + 16, y), Color("#6d5352", 0.61), 3.0, true)

	var seal: Vector2 = Vector2(640.0, 210.0)
	draw_circle(seal, 37.0, Color("#140e19", 0.71), true, -1.0, true)
	draw_arc(seal, 43.0, 0.0, TAU, 64, Color("#946f60", 0.59), 2.0, true)
	draw_arc(seal, 34.0, 0.0, TAU, 64, Color("#ab8166", 0.65), 3.0, true)
	draw_circle(seal + Vector2(6, -2), 30.0, Color("#342636"), true, -1.0, true)
	for index: int in range(16):
		var direction: Vector2 = Vector2.from_angle(float(index) * TAU / 16.0)
		draw_line(seal + direction * 47.0, seal + direction * 52.0, Color("#ac846b", 0.45), 1.5, true)
	for radius: float in [199.0, 213.0]:
		draw_arc(center, radius, PI * 1.12, PI * 1.88, 40, Color("#ad7b86", 0.20), 1.5, true)
	for index: int in range(9):
		var direction: Vector2 = Vector2.from_angle(PI * (1.17 + index * 0.0825))
		draw_line(center + direction * 202.0, center + direction * 210.0, Color("#ad7b86", 0.25), 2.0, true)
