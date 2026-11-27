class_name WindSlash
extends Node2D
## One crescent of wind. The Player spawns one at its EarsAnchor for every swing
## (side or down) and the slash frees itself when its animation and wisps are done.
##
## Purely visual: hitboxes live on the Player, so this scene can be restyled freely.
## By default the crescent is drawn by wind_slash.gdshader. Set `sheet` (and
## optionally `down_sheet`) to play a painted sprite sheet instead.

signal finished

const ANIMATION: StringName = &"slash"
## Outer radius of the arc in shader quad units (leaves room for the soft edge).
const QUAD_RADIUS: float = 0.94
const PATH_PROGRESS := ^"Crescent:material:shader_parameter/progress"
const PATH_FADE := ^"Crescent:material:shader_parameter/fade"
const PATH_GLOW := ^"Glow:modulate"
const PATH_PAINTED := ^"Painted:modulate"

@export_group("Look")
@export var color: Color = Color("e3f4ff")
@export_range(0.0, 4.0) var intensity: float = 1.15
## Soft edge width in pixels.
@export var softness_px: float = 3.0
## Part of the arc that stays visible behind the sweeping head (0..1).
@export_range(0.05, 1.0) var trail_length: float = 0.85
@export_range(0.0, 1.0) var streak_strength: float = 0.35
@export var streak_count: float = 6.0
@export_range(0.0, 1.0) var glow_alpha: float = 0.4
@export var wisp_count: int = 12

@export_group("Painted art")
## Painted sprite sheet for the side slash: frames left to right, top to bottom,
## crescent drawn pointing right (forward) and centred in each frame.
## When set, it replaces the shader crescent.
@export var sheet: Texture2D
## Optional sheet for the down slash (U shape, opening upwards). When empty the
## side `sheet` is rotated 90 degrees.
@export var down_sheet: Texture2D
@export var sheet_hframes: int = 6
@export var sheet_vframes: int = 1
## Outer radius of the crescent as painted in one frame, in sheet pixels.
## Used to scale the frames to the gameplay size.
@export var sheet_frame_radius_px: float = 128.0

var _sweep_time: float = 0.15
var _frame_count: int = 1
var _done: bool = false

@onready var _crescent: Sprite2D = $Crescent
@onready var _painted: Sprite2D = $Painted
@onready var _wisps: CPUParticles2D = $Wisps
@onready var _animation_player: AnimationPlayer = $AnimationPlayer


func _ready() -> void:
	# Own copy of the animation so retiming one slash never affects another.
	var library := _animation_player.get_animation_library(&"").duplicate(true) as AnimationLibrary
	_animation_player.remove_animation_library(&"")
	_animation_player.add_animation_library(&"", library)
	_painted.visible = false


func _process(_delta: float) -> void:
	if _painted.visible and _animation_player.is_playing():
		var t := _animation_player.current_animation_position / maxf(_sweep_time, 0.001)
		_painted.frame = clampi(int(t * _frame_count), 0, _frame_count - 1)


## Plays the slash. All lengths are in pixels, relative to this node (the ears),
## for a character facing right; set scale.x = -1 before calling to mirror it.
func play(center: Vector2, outer_radius: float, thickness: float, arc_start_deg: float,
		arc_end_deg: float, sweep_time: float, fade_time: float, is_down: bool) -> void:
	_sweep_time = maxf(sweep_time, 0.01)
	_crescent.position = center
	_painted.position = center

	var painted_texture: Texture2D = down_sheet if is_down and down_sheet != null else sheet
	if painted_texture != null:
		_setup_painted(painted_texture, outer_radius, is_down and down_sheet == null)
	else:
		_setup_shader(outer_radius, thickness, arc_start_deg, arc_end_deg)

	_emit_wisps(center, outer_radius, thickness, arc_start_deg, arc_end_deg)
	_retime(_sweep_time, maxf(fade_time, 0.01))
	_animation_player.play(ANIMATION)
	_animation_player.animation_finished.connect(_on_animation_finished, CONNECT_ONE_SHOT)


## Crescent outline matching the shader: outer arc, then the tapered inner arc back.
## Points are relative to the slash origin. mirror = -1 flips it for facing left.
static func build_crescent_polygon(center: Vector2, outer_radius: float, thickness: float,
		arc_start_deg: float, arc_end_deg: float, mirror: float = 1.0,
		segments: int = 16) -> PackedVector2Array:
	var points := PackedVector2Array()
	var start := deg_to_rad(arc_start_deg)
	var end := deg_to_rad(arc_end_deg)
	for i in range(segments + 1):
		var t := float(i) / segments
		var angle := lerpf(start, end, t)
		points.append(center + Vector2.from_angle(angle) * outer_radius)
	for i in range(segments - 1, 0, -1):
		var t := float(i) / segments
		var angle := lerpf(start, end, t)
		var inner := outer_radius - thickness * pow(sin(PI * t), 0.65)
		points.append(center + Vector2.from_angle(angle) * inner)
	if mirror < 0.0:
		for i in range(points.size()):
			points[i].x = -points[i].x
		points.reverse()
	return points


func _setup_shader(outer_radius: float, thickness: float, arc_start_deg: float,
		arc_end_deg: float) -> void:
	_crescent.visible = true
	var half := outer_radius / QUAD_RADIUS
	_crescent.scale = Vector2.ONE * (half * 2.0) / _crescent.texture.get_size().x
	var crescent_material := _crescent.material as ShaderMaterial
	crescent_material.set_shader_parameter(&"progress", 0.0)
	crescent_material.set_shader_parameter(&"fade", 1.0)
	crescent_material.set_shader_parameter(&"arc_start_deg", arc_start_deg)
	crescent_material.set_shader_parameter(&"arc_end_deg", arc_end_deg)
	crescent_material.set_shader_parameter(&"radius", QUAD_RADIUS)
	crescent_material.set_shader_parameter(&"thickness", thickness / half)
	crescent_material.set_shader_parameter(&"softness", softness_px / half)
	crescent_material.set_shader_parameter(&"color", color)
	crescent_material.set_shader_parameter(&"intensity", intensity)
	crescent_material.set_shader_parameter(&"trail_length", trail_length)
	crescent_material.set_shader_parameter(&"streak_count", streak_count)
	crescent_material.set_shader_parameter(&"streak_strength", streak_strength)


func _setup_painted(texture: Texture2D, outer_radius: float, rotate_for_down: bool) -> void:
	_crescent.visible = false
	_painted.visible = true
	_painted.texture = texture
	_painted.hframes = maxi(sheet_hframes, 1)
	_painted.vframes = maxi(sheet_vframes, 1)
	_frame_count = _painted.hframes * _painted.vframes
	_painted.frame = 0
	_painted.rotation = PI * 0.5 if rotate_for_down else 0.0
	_painted.scale = Vector2.ONE * outer_radius / maxf(sheet_frame_radius_px, 1.0)


func _emit_wisps(center: Vector2, outer_radius: float, thickness: float,
		arc_start_deg: float, arc_end_deg: float) -> void:
	var points := PackedVector2Array()
	var normals := PackedVector2Array()
	var start := deg_to_rad(arc_start_deg)
	var end := deg_to_rad(arc_end_deg)
	var sweep_sign := signf(end - start) if end != start else 1.0
	var count := maxi(wisp_count, 1)
	for i in range(count):
		var t := (float(i) + 0.5) / count
		var angle := lerpf(start, end, t)
		var r := outer_radius - thickness * 0.35 * pow(sin(PI * t), 0.65)
		points.append(center + Vector2.from_angle(angle) * r)
		# Tangent in the sweep direction.
		normals.append(Vector2.from_angle(angle + sweep_sign * PI * 0.5))
	_wisps.emission_shape = CPUParticles2D.EMISSION_SHAPE_DIRECTED_POINTS
	_wisps.emission_points = points
	_wisps.emission_normals = normals
	_wisps.amount = count
	_wisps.restart()


func _retime(sweep_time: float, fade_time: float) -> void:
	var animation := _animation_player.get_animation(ANIMATION)
	var total := sweep_time + fade_time
	animation.length = total
	var clear := Color(1, 1, 1, 0)
	var glow_on := Color(1, 1, 1, glow_alpha)
	_set_keys(animation, PATH_PROGRESS, [0.0, sweep_time], [0.0, 1.0])
	_set_keys(animation, PATH_FADE, [0.0, sweep_time, total], [1.0, 1.0, 0.0])
	_set_keys(animation, PATH_GLOW, [0.0, sweep_time * 0.3, total], [clear, glow_on, clear])
	_set_keys(animation, PATH_PAINTED, [0.0, sweep_time, total], [Color.WHITE, Color.WHITE, clear])


func _set_keys(animation: Animation, path: NodePath, times: Array[float], values: Array) -> void:
	var track := animation.find_track(path, Animation.TYPE_VALUE)
	if track == -1:
		push_warning("WindSlash: animation track %s is missing" % path)
		return
	for key in range(animation.track_get_key_count(track) - 1, -1, -1):
		animation.track_remove_key(track, key)
	for i in range(times.size()):
		animation.track_insert_key(track, times[i], values[i])


func _on_animation_finished(_animation_name: StringName) -> void:
	if _done:
		return
	_done = true
	_crescent.visible = false
	_painted.visible = false
	finished.emit()
	if _wisps.emitting:
		await get_tree().create_timer(_wisps.lifetime).timeout
	queue_free()
