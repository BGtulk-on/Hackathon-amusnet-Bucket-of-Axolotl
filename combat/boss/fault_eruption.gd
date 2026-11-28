class_name FaultEruption
extends Node2D
## Painted floor-claw eruption for Eclipse's Fault attack.
## Eclipse owns timing and damage. This node owns the look and reports each
## claw's visible shaft, so the hit capsules always match what is on screen.

enum Stage { IDLE, WARN, ERUPT, RETRACT }

const FRAMES: Array[Texture2D] = [
	preload("res://assets/characters/boss/floor_arm/floor_arm_claw_1.png"),
	preload("res://assets/characters/boss/floor_arm/floor_arm_claw_2.png"),
	preload("res://assets/characters/boss/floor_arm/floor_arm_claw_3.png"),
	preload("res://assets/characters/boss/floor_arm/floor_arm_claw_4.png"),
	preload("res://assets/characters/boss/floor_arm/floor_arm_claw_5.png"),
	preload("res://assets/characters/boss/floor_arm/floor_arm_claw_6.png"),
	preload("res://assets/characters/boss/floor_arm/floor_arm_claw_7.png"),
	preload("res://assets/characters/boss/floor_arm/floor_arm_claw_8.png"),
	preload("res://assets/characters/boss/floor_arm/floor_arm_claw_9.png"),
	preload("res://assets/characters/boss/floor_arm/floor_arm_claw_10.png"),
]
## Topmost opaque row of each 128x256 frame; the shaft base sits on row 255.
const FRAME_TOPS: Array[float] = [237.0, 217.0, 119.0, 18.0, 2.0, 2.0, 8.0, 9.0, 78.0, 137.0]
const ART_BASE: float = 255.0
const ART_SIZE: Vector2 = Vector2(128, 256)
const FULL_FRAME: int = 4
const HOLD_FRAMES: Array[int] = [4, 5, 6, 7, 6, 5]
const CLAW_OFFSETS: Array[float] = [-62.0, -31.0, 0.0, 31.0, 62.0]
## The centre claw reaches the original 72 px fault height, so a full jump still clears it.
const CLAW_HEIGHTS: Array[float] = [50.0, 62.0, 72.0, 64.0, 52.0]
const CLAW_SCALES: Array[float] = [0.40, 0.43, 0.46, 0.43, 0.40]
## Outer claws fan away from the centre; hit paths follow the same lean.
const CLAW_LEANS: Array[float] = [-0.17, -0.07, 0.0, 0.08, 0.18]
const HIT_WIDTH: float = 12.0
## Tallest claw; the locked warning draws its top line here.
const DANGER_HEIGHT: float = 72.0
const RISE_STEP: float = 0.028
const HOLD_STEP: float = 0.055
const RETRACT_STEP: float = 0.07
const RIPPLE: float = 0.014
const FADE_TIME: float = 0.45
const INK: Color = Color("#120d18")
const STONE: Color = Color("#2b2333")
const EMBER: Color = Color("#ff4b3e")
const HOT: Color = Color("#ffb08a")
const BLOOD: Color = Color("#7d0a17")

var half_width: float = 77.0

var _state: Stage = Stage.IDLE
var _x: float = 0.0
var _elapsed: float = 0.0
var _clock: float = 0.0
var _charge: float = 0.0
var _locked: bool = false
var _crack: PackedVector2Array = PackedVector2Array()
var _branches: Array[PackedVector2Array] = []
var _teeth: PackedVector2Array = PackedVector2Array()
var _random: RandomNumberGenerator = RandomNumberGenerator.new()
var _glow: GradientTexture2D
var _column: GradientTexture2D
var _origin: Node2D
var _claws: Array[Sprite2D] = []
var _glow_back: Node2D
var _surface: Node2D
var _glow_front: Node2D
var _embers: CPUParticles2D
var _debris: CPUParticles2D
var _dust: CPUParticles2D
var _blood: CPUParticles2D


func _ready() -> void:
	_random.randomize()
	_glow = _make_glow()
	_column = GradientTexture2D.new()
	_column.width = 4
	_column.height = 64
	_column.fill_from = Vector2(0.5, 1.0)
	_column.fill_to = Vector2(0.5, 0.0)
	_column.gradient = _ramp(Color.WHITE, Color(1, 1, 1, 0.15))
	_glow_back = _add_layer(0, true, _draw_glow_back)
	_build_claws()
	_surface = _add_layer(5, false, _draw_surface)
	_glow_front = _add_layer(5, true, _draw_glow_front)
	_embers = _add_particles(28, false, 0.9, true)
	_embers.emission_rect_extents = Vector2(half_width, 2.0)
	_embers.direction = Vector2.UP
	_embers.spread = 18.0
	_embers.gravity = Vector2(0, -70)
	_embers.initial_velocity_min = 18.0
	_embers.initial_velocity_max = 55.0
	_embers.scale_amount_min = 1.5
	_embers.scale_amount_max = 3.0
	_embers.color_ramp = _ramp(HOT, Color(EMBER, 0.0))
	_debris = _add_particles(42, true, 0.95, false)
	_debris.emission_rect_extents = Vector2(half_width * 0.9, 2.0)
	_debris.direction = Vector2.UP
	_debris.spread = 38.0
	_debris.gravity = Vector2(0, 1500)
	_debris.initial_velocity_min = 170.0
	_debris.initial_velocity_max = 390.0
	_debris.angular_velocity_min = -540.0
	_debris.angular_velocity_max = 540.0
	_debris.scale_amount_min = 1.5
	_debris.scale_amount_max = 5.5
	_debris.color_initial_ramp = _ramp(STONE, Color("#5b4a5e"))
	_dust = _add_particles(16, true, 0.9, false)
	_dust.lifetime = 1.0
	_dust.emission_rect_extents = Vector2(half_width, 2.0)
	_dust.direction = Vector2.UP
	_dust.spread = 85.0
	_dust.gravity = Vector2(0, -12)
	_dust.initial_velocity_min = 25.0
	_dust.initial_velocity_max = 95.0
	_dust.damping_min = 60.0
	_dust.damping_max = 90.0
	_dust.scale_amount_min = 7.0
	_dust.scale_amount_max = 15.0
	_dust.color_ramp = _ramp(Color("#4d4256", 0.42), Color("#4d4256", 0.0))
	_blood = _add_particles(30, true, 0.85, false)
	_blood.emission_rect_extents = Vector2(half_width * 0.75, 14.0)
	_blood.direction = Vector2.UP
	_blood.spread = 55.0
	_blood.gravity = Vector2(0, 950)
	_blood.initial_velocity_min = 60.0
	_blood.initial_velocity_max = 210.0
	_blood.scale_amount_min = 1.5
	_blood.scale_amount_max = 3.5
	_blood.color_initial_ramp = _ramp(BLOOD, Color("#b3121f"))


## Called every frame of the windup while the fault tracks and then locks.
func warn(x: float, locked: bool, charge: float) -> void:
	if _state != Stage.WARN:
		_state = Stage.WARN
		_elapsed = 0.0
		_build_crack()
		_hide_claws()
		_embers.emitting = true
	_x = x
	_locked = locked
	_charge = clampf(charge, 0.0, 1.0)
	_embers.position = Vector2(_x, -2.0)
	_embers.speed_scale = 2.4 if locked else lerpf(0.7, 1.6, _charge)


func erupt(x: float) -> void:
	_x = x
	if _crack.is_empty():
		_build_crack()
	_state = Stage.ERUPT
	_elapsed = 0.0
	_embers.emitting = false
	_build_teeth()
	for burst: CPUParticles2D in [_debris, _dust]:
		burst.position = Vector2(_x, -3.0)
		burst.restart()
	_blood.position = Vector2(_x, -52.0)
	_blood.restart()


## Ends the attack: claws sink back, or a cancelled warning fades out.
func retract() -> void:
	_embers.emitting = false
	if _state == Stage.ERUPT:
		_state = Stage.RETRACT
		_elapsed = 0.0
	elif _state == Stage.WARN:
		_state = Stage.IDLE
		_crack.clear()


## Hit paths in Eclipse's local space, one per visible claw shaft.
func claw_paths() -> Array[PackedVector2Array]:
	var paths: Array[PackedVector2Array] = []
	if _state != Stage.ERUPT:
		return paths
	for index: int in range(CLAW_OFFSETS.size()):
		var height: float = _visible_height(index, _claw_frame(index))
		if height <= 3.0:
			continue
		var root: Vector2 = Vector2(_x + CLAW_OFFSETS[index], -2.0)
		var lean: Vector2 = Vector2.UP.rotated(CLAW_LEANS[index])
		paths.append(PackedVector2Array([
			root, root + lean * (height - 2.0) * 0.5, root + lean * (height - 2.0),
		]))
	return paths


func _physics_process(delta: float) -> void:
	_clock += delta
	if _state == Stage.IDLE:
		return
	_elapsed += delta
	if _state == Stage.RETRACT and _elapsed > RETRACT_STEP * 2.0 + RIPPLE + FADE_TIME:
		_state = Stage.IDLE
		_crack.clear()
		_hide_claws()
	_update_claws()
	for layer: Node2D in [_glow_back, _surface, _glow_front]:
		layer.queue_redraw()


func _update_claws() -> void:
	for index: int in range(_claws.size()):
		var claw: Sprite2D = _claws[index]
		var frame: int = _claw_frame(index)
		claw.visible = frame >= 0
		if frame < 0:
			continue
		claw.texture = FRAMES[frame]
		# Pivot on the floor line so the lean never shifts where the shaft breaks through.
		claw.position = Vector2(_x + CLAW_OFFSETS[index], 0.0)
		claw.offset = Vector2(-ART_SIZE.x * 0.5, -ART_SIZE.y + _sink(index) / CLAW_SCALES[index])
		claw.rotation = CLAW_LEANS[index]
		var lag: float = RIPPLE * absf(float(index) - 2.0)
		if _state == Stage.ERUPT:
			claw.rotation += sin(_clock * 7.0 + index * 1.7) * 0.02
			var flash: float = clampf(1.0 - (_elapsed - lag) / 0.12, 0.0, 1.0)
			claw.modulate = Color.WHITE.lerp(Color(1.9, 1.25, 1.2), flash)
		else:
			var fade: float = clampf((_elapsed - lag * 0.5) / (RETRACT_STEP * 2.0), 0.0, 1.0)
			claw.modulate = Color.WHITE.lerp(Color(0.5, 0.42, 0.55, 0.55), fade)


func _claw_frame(index: int) -> int:
	var lag: float = RIPPLE * absf(float(index) - 2.0)
	if _state == Stage.ERUPT:
		var time: float = _elapsed - lag
		if time < 0.0:
			return -1
		if time < RISE_STEP * 2.0:
			return 2 + int(time / RISE_STEP)
		var beat: int = int((time - RISE_STEP * 2.0) / HOLD_STEP)
		return HOLD_FRAMES[beat % HOLD_FRAMES.size()]
	if _state == Stage.RETRACT:
		var time: float = _elapsed - lag * 0.5
		if time < 0.0:
			return FULL_FRAME
		var step: int = int(time / RETRACT_STEP)
		return 8 + step if step < 2 else -1
	return -1


func _sink(index: int) -> float:
	return (ART_BASE - FRAME_TOPS[FULL_FRAME]) * CLAW_SCALES[index] - CLAW_HEIGHTS[index]


func _visible_height(index: int, frame: int) -> float:
	if frame < 0:
		return 0.0
	return maxf(0.0, (ART_BASE - FRAME_TOPS[frame]) * CLAW_SCALES[index] - _sink(index))


func _fade() -> float:
	if _state == Stage.RETRACT:
		return clampf(1.0 - _elapsed / (RETRACT_STEP * 2.0 + FADE_TIME), 0.0, 1.0)
	return 1.0


func _draw_glow_back() -> void:
	if _state == Stage.IDLE:
		return
	if _state == Stage.WARN:
		var pulse: float = _pulse()
		var strength: float = 0.18 + 0.32 * _charge + 0.22 * pulse
		_glow_at(_glow_back, Vector2(_x, 0.0), Vector2(half_width * 2.8, 50.0), Color(EMBER, strength))
		# The column rises with the charge and spans the exact danger zone and claw height.
		var rise: float = 1.0 if _locked else clampf(_charge * 1.4, 0.25, 1.0)
		var height: float = (DANGER_HEIGHT + 6.0) * rise
		var alpha: float = 0.24 + 0.12 * pulse if _locked else 0.08 + 0.10 * _charge
		_glow_back.draw_texture_rect(_column, Rect2(_x - half_width, -height, half_width * 2.0, height),
			false, Color(EMBER, alpha))
		return
	var fade: float = _fade()
	var burst: float = clampf(1.0 - _elapsed / 0.35, 0.0, 1.0) if _state == Stage.ERUPT else 0.0
	_glow_at(_glow_back, Vector2(_x, -4.0), Vector2(half_width * 3.2, 70.0),
		Color(EMBER, (0.35 + 0.45 * burst) * fade))
	for index: int in range(CLAW_OFFSETS.size()):
		var height: float = _visible_height(index, _claw_frame(index))
		if height > 0.0:
			_glow_at(_glow_back, Vector2(_x + CLAW_OFFSETS[index], -height * 0.5),
				Vector2(44.0, height * 1.5), Color(Color("#c41a2a"), 0.28 * fade))


func _draw_surface() -> void:
	if _state == Stage.IDLE or _crack.is_empty():
		return
	var reveal: float = 1.0 if _state != Stage.WARN else _reveal()
	var fade: float = _fade()
	var crack: PackedVector2Array = _revealed(_crack, reveal)
	if _state == Stage.WARN:
		_surface.draw_rect(Rect2(_x - half_width, -16.0, half_width * 2.0, 14.0),
			Color(EMBER, 0.26 + 0.10 * _pulse() if _locked else 0.10 + 0.08 * _charge))
	if crack.size() >= 2:
		_surface.draw_polyline(crack, Color(INK, 0.95 * fade), 7.0, true)
		_surface.draw_set_transform(Vector2(_x, 0.0))
		for branch: PackedVector2Array in _branches:
			if absf(branch[0].x) <= half_width * 1.1 * reveal:
				_surface.draw_polyline(branch, Color(INK, 0.9 * fade), 3.0, true)
		_surface.draw_set_transform(Vector2.ZERO)
	if _state == Stage.WARN:
		# Rumble builds through the windup and turns frantic once the aim locks.
		var count: int = 11 if _locked else 3 + int(_charge * 6.0)
		var speed: float = 40.0 if _locked else lerpf(12.0, 28.0, _charge)
		var hop: float = 6.0 if _locked else lerpf(1.0, 3.5, _charge)
		for index: int in range(count):
			var pebble: Vector2 = Vector2(_x - half_width + half_width * 2.0 * (index + 0.5) / count,
				-3.0 - absf(sin(_clock * speed + index * 2.3)) * hop)
			_surface.draw_circle(pebble, 1.3 + float(index % 3) * 0.5, Color("#4a3d4f"), true, -1.0, true)
	if _state != Stage.WARN and not _teeth.is_empty():
		var rise: float = clampf(_elapsed / 0.06, 0.0, 1.0) if _state == Stage.ERUPT else 1.0
		for index: int in range(0, _teeth.size(), 3):
			var base: Vector2 = _teeth[index]
			var tip: Vector2 = base.lerp(_teeth[index + 1], rise)
			var rock: PackedVector2Array = PackedVector2Array([base, tip, _teeth[index + 2]])
			_surface.draw_colored_polygon(rock, Color(STONE, fade))
			_surface.draw_line(base, tip, Color("#6d5c72", 0.8 * fade), 1.2, true)


func _draw_glow_front() -> void:
	if _state == Stage.IDLE or _crack.is_empty():
		return
	var fade: float = _fade()
	var crack: PackedVector2Array = _revealed(_crack, 1.0)
	var heat: float = 0.55
	if _state == Stage.WARN:
		crack = _revealed(_crack, _reveal())
		heat = 0.45 + 0.45 * _charge
		if _locked:
			heat = 0.8 + 0.2 * _pulse()
	elif _state == Stage.ERUPT:
		heat = 1.0
	if crack.size() >= 2:
		var core: float = lerpf(1.8, 3.0, _charge) if _state == Stage.WARN else 2.0
		_glow_front.draw_polyline(crack, Color(HOT, heat * fade), core, true)
		_glow_front.draw_polyline(crack, Color(EMBER, 0.5 * heat * fade), core * 3.5, true)
	if _state == Stage.WARN:
		_draw_danger_marks()
		return
	if _state != Stage.ERUPT:
		return
	var wave: float = clampf(_elapsed / 0.30, 0.0, 1.0)
	if wave < 1.0:
		_glow_front.draw_set_transform(Vector2(_x, -2.0), 0.0, Vector2(1.0, 0.2))
		_glow_front.draw_arc(Vector2.ZERO, lerpf(24.0, half_width * 2.4, wave), 0.0, TAU, 48,
			Color(HOT, 0.85 * (1.0 - wave)), lerpf(10.0, 2.0, wave), true)
		_glow_front.draw_set_transform(Vector2.ZERO)
	var flash: float = clampf(1.0 - _elapsed / 0.14, 0.0, 1.0)
	if flash > 0.0:
		_glow_at(_glow_front, Vector2(_x, -24.0), Vector2(half_width * 2.4, 110.0), Color(HOT, 0.6 * flash))


func _draw_danger_marks() -> void:
	# Edge brackets mark the exact width; once locked, a top line marks the claw height.
	var alpha: float = 0.95 if _locked else 0.35 + 0.35 * _charge
	var color: Color = Color(HOT, alpha)
	var tall: float = 22.0 if _locked else 12.0
	for side: float in [-1.0, 1.0]:
		var edge: float = _x + half_width * side
		_glow_front.draw_line(Vector2(edge, 1.0), Vector2(edge, -tall), color, 2.5, true)
		_glow_front.draw_line(Vector2(edge, -tall), Vector2(edge - side * 7.0, -tall), color, 2.5, true)
	if _locked:
		var top: float = -DANGER_HEIGHT - 4.0
		_glow_front.draw_dashed_line(Vector2(_x - half_width, top), Vector2(_x + half_width, top),
			Color(HOT, 0.45 + 0.25 * _pulse()), 2.0, 9.0, true, true)


func _reveal() -> float:
	return clampf(0.4 + _charge * 1.2, 0.4, 1.0)


func _pulse() -> float:
	return 0.5 + 0.5 * sin(_clock * 24.0) if _locked else 0.0


func _revealed(points: PackedVector2Array, reveal: float) -> PackedVector2Array:
	var result: PackedVector2Array = PackedVector2Array()
	var reach: float = half_width * 1.1 * reveal
	for point: Vector2 in points:
		var local: Vector2 = point + Vector2(_x, 0.0)
		if absf(point.x) <= reach:
			result.append(local)
	return result


func _build_crack() -> void:
	_crack.clear()
	_branches.clear()
	var steps: int = 18
	for index: int in range(steps + 1):
		var x: float = lerpf(-half_width * 1.1, half_width * 1.1, float(index) / steps)
		_crack.append(Vector2(x + _random.randf_range(-3.0, 3.0), _random.randf_range(-1.0, 3.5)))
	for index: int in range(6):
		var start: Vector2 = Vector2(_random.randf_range(-half_width, half_width), 1.5)
		var branch: PackedVector2Array = PackedVector2Array([start])
		var point: Vector2 = start
		for segment: int in range(3):
			point += Vector2(_random.randf_range(-6.0, 6.0), _random.randf_range(2.0, 5.0))
			branch.append(point)
		_branches.append(branch)


func _build_teeth() -> void:
	# Floor slabs pried up around each claw base: base, raised tip, far base.
	_teeth.clear()
	for offset: float in CLAW_OFFSETS:
		for side: float in [-1.0, 1.0]:
			var base: float = _x + offset + side * _random.randf_range(6.0, 11.0)
			var width: float = _random.randf_range(4.0, 8.0)
			_teeth.append(Vector2(base, 1.0))
			_teeth.append(Vector2(base + side * width * 0.4, -_random.randf_range(4.0, 10.0)))
			_teeth.append(Vector2(base + side * width, 1.0))


func _build_claws() -> void:
	var clip: Control = Control.new()
	# Claws rise through the floor line; anything below it stays hidden.
	clip.position = Vector2(-4000, -800)
	clip.size = Vector2(8000, 800)
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(clip)
	_origin = Node2D.new()
	_origin.position = Vector2(4000, 800)
	clip.add_child(_origin)
	for index: int in range(CLAW_OFFSETS.size()):
		var claw: Sprite2D = Sprite2D.new()
		claw.centered = false
		claw.offset = Vector2(-ART_SIZE.x * 0.5, -ART_SIZE.y)
		claw.scale = Vector2.ONE * CLAW_SCALES[index]
		claw.flip_h = index % 2 == 1
		claw.visible = false
		_origin.add_child(claw)
		_claws.append(claw)


func _hide_claws() -> void:
	for claw: Sprite2D in _claws:
		claw.visible = false


func _add_layer(layer_z: int, additive: bool, painter: Callable) -> Node2D:
	var layer: Node2D = Node2D.new()
	layer.z_index = layer_z
	if additive:
		var material: CanvasItemMaterial = CanvasItemMaterial.new()
		material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		layer.material = material
	layer.draw.connect(painter)
	add_child(layer)
	return layer


func _add_particles(amount: int, one_shot: bool, explosiveness: float,
		additive: bool) -> CPUParticles2D:
	var particles: CPUParticles2D = CPUParticles2D.new()
	particles.amount = amount
	particles.one_shot = one_shot
	particles.emitting = false
	particles.explosiveness = explosiveness
	particles.lifetime = 0.9
	particles.z_index = 5
	particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	if additive:
		var material: CanvasItemMaterial = CanvasItemMaterial.new()
		material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		particles.material = material
	add_child(particles)
	return particles


func _glow_at(layer: Node2D, center: Vector2, size: Vector2, color: Color) -> void:
	layer.draw_texture_rect(_glow, Rect2(center - size * 0.5, size), false, color)


func _ramp(from: Color, to: Color) -> Gradient:
	var gradient: Gradient = Gradient.new()
	gradient.set_color(0, from)
	gradient.set_color(1, to)
	return gradient


func _make_glow() -> GradientTexture2D:
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.width = 64
	texture.height = 64
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.gradient = _ramp(Color.WHITE, Color(1, 1, 1, 0))
	return texture
