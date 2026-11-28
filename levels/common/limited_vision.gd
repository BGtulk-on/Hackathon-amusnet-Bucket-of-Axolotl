class_name LimitedVision
extends CanvasLayer
## Covers the screen in darkness except a soft circle around the player (or another
## node, see focus_group), plus small
## glows around every node in the "vision_glow" group (up to MAX_GLOWS), so hazards
## that shine can still be seen coming. Add it to a level; it finds the player itself.

const MAX_GLOWS: int = 24
const _SHADER: String = """
shader_type canvas_item;

uniform vec2 rect_size = vec2(1280.0, 720.0);
uniform vec2 center = vec2(640.0, 360.0);
uniform float radius = 150.0;
uniform float softness = 80.0;
uniform vec2 glows[24];
uniform int glow_count = 0;
uniform float glow_radius = 34.0;
uniform vec4 shade : source_color = vec4(0.0, 0.0, 0.01, 1.0);

void fragment() {
	vec2 p = UV * rect_size;
	float seen = 1.0 - smoothstep(radius, radius + softness, distance(p, center));
	for (int i = 0; i < glow_count; i++) {
		float d = distance(p, glows[i]);
		seen = max(seen, 0.85 * (1.0 - smoothstep(glow_radius * 0.4, glow_radius, d)));
	}
	COLOR = vec4(shade.rgb, shade.a * (1.0 - seen));
}
"""

## Radius of the clear area around the player, in screen pixels.
@export var radius: float = 150.0
## Width of the fade from clear to dark.
@export var softness: float = 80.0
@export var glow_radius: float = 34.0
## Group of the node the clear circle follows (the player by default).
@export var focus_group: StringName = &"player"
## Where the circle sits relative to that node's origin (its feet).
@export var focus_offset: Vector2 = Vector2(0.0, -20.0)
## Start fully transparent; call fade_to(1.0, seconds) to bring the darkness in.
@export var start_hidden: bool = false

var _cover: ColorRect
var _material: ShaderMaterial
var _player: Node2D


func _ready() -> void:
	var shader: Shader = Shader.new()
	shader.code = _SHADER
	_material = ShaderMaterial.new()
	_material.shader = shader
	_cover = ColorRect.new()
	_cover.name = &"Darkness"
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cover.material = _material
	if start_hidden:
		_cover.modulate.a = 0.0
	add_child(_cover)
	_fit()
	get_viewport().size_changed.connect(_fit)


func _process(_delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(focus_group) as Node2D
	if _player != null:
		var body: Vector2 = _player.global_position + focus_offset
		_material.set_shader_parameter(&"center", _to_screen(body))
	var glows: PackedVector2Array = PackedVector2Array()
	for node: Node in get_tree().get_nodes_in_group(&"vision_glow"):
		var item: Node2D = node as Node2D
		if item == null or not item.is_visible_in_tree():
			continue
		glows.append(_to_screen(item.global_position + Vector2(0.0, -16.0)))
		if glows.size() >= MAX_GLOWS:
			break
	var padded: PackedVector2Array = glows.duplicate()
	padded.resize(MAX_GLOWS)
	_material.set_shader_parameter(&"glows", padded)
	_material.set_shader_parameter(&"glow_count", glows.size())
	_material.set_shader_parameter(&"radius", radius)
	_material.set_shader_parameter(&"softness", softness)
	_material.set_shader_parameter(&"glow_radius", glow_radius)


## Fades the darkness to alpha (0 = gone, 1 = full) over seconds.
func fade_to(alpha: float, seconds: float) -> void:
	create_tween().tween_property(_cover, ^"modulate:a", alpha, seconds).set_trans(Tween.TRANS_SINE)


func _fit() -> void:
	var size: Vector2 = get_viewport().get_visible_rect().size
	_cover.position = Vector2.ZERO
	_cover.size = size
	_material.set_shader_parameter(&"rect_size", size)


func _to_screen(world: Vector2) -> Vector2:
	return get_viewport().get_canvas_transform() * world
