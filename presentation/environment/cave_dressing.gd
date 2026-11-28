@tool
class_name CaveDressing
extends Node2D

const BACKDROP: Shader = preload("res://presentation/environment/detailed_cave_backdrop.gdshader")
const CAVERN_PANORAMA: Texture2D = preload("res://assets/environments/backdrops/abyss_cavern.webp")
const CAVERN_TINT: Vector3 = Vector3(0.72, 0.76, 0.84)
const STONE_ATLAS: Texture2D = preload("res://assets/environments/modular/terrain_expansion/terrain_atlas_47_256.png")
const STONE_SELECTOR: Script = preload("res://assets/environments/modular/terrain_expansion/terrain_selector.gd")
const STONE_TILE_SIZE: float = 256.0
const PILLARS: Array[Texture2D] = [
	preload("res://assets/environments/modular/details/architecture/broken_pillar_left.png"),
	preload("res://assets/environments/modular/details/architecture/broken_pillar_right.png"),
]
const VINES: Array[Texture2D] = [
	preload("res://assets/environments/modular/details/foliage/hanging_vine_04.png"),
	preload("res://assets/environments/modular/details/foliage/hanging_vine_06.png"),
]
const RUBBLE: Texture2D = preload("res://assets/environments/modular/details/rocks/rocks_06.png")
const MOSS: Texture2D = preload("res://assets/environments/modular/details/foliage/moss_patch_25.png")
const CAP: Texture2D = preload("res://assets/environments/modular/details/mushrooms/glowing_mushroom_43.png")
const SMALL_CAP: Texture2D = preload("res://assets/environments/modular/details/mushrooms/mushroom_medium.png")

var pillars: Array[Rect2] = []
var roots: Array[Rect2] = []
var rubble: Array[Rect2] = []
var moss: Array[Rect2] = []
# X and Y locate the base of the cluster. Z is the largest cap's height.
var mushrooms: Array[Vector3] = []
var stone_tint: Color = Color("#8a98aa", 0.68)
var plant_tint: Color = Color("#9ba38b", 0.74)
var mushroom_tint: Color = Color("#debf86")


static func set_backdrop(backdrop: ColorRect, panorama: Texture2D = CAVERN_PANORAMA,
		tint: Vector3 = CAVERN_TINT) -> void:
	var shader_material: ShaderMaterial = ShaderMaterial.new()
	shader_material.shader = BACKDROP
	shader_material.set_shader_parameter(&"panorama", panorama)
	shader_material.set_shader_parameter(&"tint", tint)
	backdrop.material = shader_material


static func draw_stone_ledge(canvas: CanvasItem, bounds: Rect2, tile_count: int) -> void:
	var cells: Dictionary[Vector2i, bool] = {}
	for column: int in range(tile_count):
		cells[Vector2i(column, 0)] = true
	var width: float = bounds.size.x / tile_count
	for column: int in range(tile_count):
		var region: Vector2i = STONE_SELECTOR.atlas_coords(Vector2i(column, 0), cells)
		var source: Rect2 = Rect2(Vector2(region) * STONE_TILE_SIZE, Vector2.ONE * STONE_TILE_SIZE)
		var destination: Rect2 = Rect2(bounds.position + Vector2(column * width, 0),
			Vector2(width, bounds.size.y))
		canvas.draw_texture_rect_region(STONE_ATLAS, destination, source)


func _ready() -> void:
	name = &"CaveDressing"
	z_index = -6
	var material_override: CanvasItemMaterial = CanvasItemMaterial.new()
	material_override.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = material_override


func _draw() -> void:
	for index: int in range(pillars.size()):
		draw_texture_rect(PILLARS[index % PILLARS.size()], pillars[index], false, stone_tint)
	for index: int in range(roots.size()):
		draw_texture_rect(VINES[index % VINES.size()], roots[index], false, plant_tint)
	for bounds: Rect2 in rubble:
		draw_texture_rect(RUBBLE, bounds, false, stone_tint)
	for bounds: Rect2 in moss:
		draw_texture_rect(MOSS, bounds, false, plant_tint)
	for placement: Vector3 in mushrooms:
		_draw_mushrooms(Vector2(placement.x, placement.y), placement.z)


func _draw_mushrooms(base: Vector2, height: float) -> void:
	var cap_center: Vector2 = base - Vector2(0, height * 0.65)
	draw_circle(cap_center, height * 1.18, Color(mushroom_tint, 0.065), true, -1.0, true)
	draw_circle(cap_center, height * 0.67, Color(mushroom_tint, 0.095), true, -1.0, true)
	_draw_cap(SMALL_CAP, base + Vector2(-height * 0.47, 0.0), height * 0.60,
		mushroom_tint.darkened(0.29))
	_draw_cap(CAP, base, height, mushroom_tint)
	_draw_cap(CAP, base + Vector2(height * 0.55, -1.0), height * 0.42, mushroom_tint.darkened(0.20))


func _draw_cap(texture: Texture2D, base: Vector2, height: float, tint: Color) -> void:
	var width: float = height * texture.get_width() / texture.get_height()
	draw_texture_rect(texture, Rect2(base - Vector2(width * 0.5, height), Vector2(width, height)),
		false, tint)
