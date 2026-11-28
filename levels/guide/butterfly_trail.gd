class_name ButterflyTrail
extends Node2D
## Room 1's guide, reusable: a glowing butterfly flies once along `route` at Room 1's
## speed, lights every glow mushroom it passes, then hovers at the last point.
## play_flash() runs Room 1's white flashback from the butterfly.
## Set route and mushrooms before adding the node to the tree.

## The butterfly reached the end of its route; the level's hazards may start.
signal arrived

const BUTTERFLY_FRAMES: SpriteFrames = preload("res://presentation/menu/butterfly_frames.tres")
const WHITE_FLASHBACK_SHADER: Shader = preload("res://presentation/menu/white_flashback.gdshader")
const GUBA_GLOW_TEX: Texture2D = preload("res://assets/environments/gubi_glow/guba_glow.png")
## Room 1 flies its ~2550 px route in 12 s.
const ROOM_1_SPEED: float = 213.0

## Waypoints in order; the last one is where the butterfly waits.
var route: PackedVector2Array = PackedVector2Array()
## Each: {"pos": Vector2, "rot": float, "scale_mul": float, "flip": bool}.
var mushrooms: Array[Dictionary] = []
var speed: float = ROOM_1_SPEED

var _curve: Curve2D
var _butterfly: Node2D
var _sprite: AnimatedSprite2D
var _waiting: bool = false
var _hover_time: float = 0.0
var _pulse_time: float = 0.0
var _mushrooms: Array[Dictionary] = []


func _ready() -> void:
	if route.size() < 2:
		return
	_build_curve()
	_build_mushrooms()
	_build_butterfly()
	var length: float = _curve.get_baked_length()
	var fly: Tween = create_tween()
	fly.tween_method(_set_flight_t, 0.0, 1.0, length / speed).set_trans(Tween.TRANS_LINEAR)
	fly.tween_callback(func() -> void:
		_waiting = true
		_butterfly.global_position = route[route.size() - 1]
		_sprite.rotation = 0.0
		arrived.emit()
	)


func _physics_process(delta: float) -> void:
	_pulse_time += delta
	for entry: Dictionary in _mushrooms:
		if bool(entry["pulsing"]):
			var light: PointLight2D = entry["light"] as PointLight2D
			light.energy = 1.12 + sin(_pulse_time * 1.9 + float(entry["phase"])) * 0.08
	if _waiting:
		_hover_time += delta
		_butterfly.global_position = route[route.size() - 1] + Vector2(0.0, sin(_hover_time * 2.6) * 5.0)


## True once the butterfly has reached the end of its route.
func has_arrived() -> bool:
	return _waiting


## The node of mushroom `index` (in `mushrooms` order), e.g. to make it ride a
## moving platform.
func get_mushroom(index: int) -> Node2D:
	return (_mushrooms[index]["sprite"] as Node2D).get_parent() as Node2D


## Where the butterfly is now (for a camera that follows its flight).
func butterfly_position() -> Vector2:
	return _butterfly.global_position if _butterfly != null else Vector2.ZERO


## A slow drift of small glowing spores rising from a lit mushroom. Starts off;
## set emitting = true when the mushroom lights up. Shared with Room 1.
static func make_spores() -> CPUParticles2D:
	var dot_gradient: Gradient = Gradient.new()
	dot_gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	dot_gradient.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 1.0), Color(1.0, 1.0, 1.0, 0.45), Color(1.0, 1.0, 1.0, 0.0),
	])
	var fade: Gradient = Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.2, 0.75, 1.0])
	fade.colors = PackedColorArray([
		Color(0.95, 0.8, 1.0, 0.0), Color(0.95, 0.8, 1.0, 0.9),
		Color(0.75, 0.5, 1.0, 0.55), Color(0.6, 0.35, 1.0, 0.0),
	])
	var spores: CPUParticles2D = CPUParticles2D.new()
	spores.name = &"Spores"
	spores.texture = _radial(dot_gradient, 16)
	spores.emitting = false
	spores.amount = 10
	spores.lifetime = 2.6
	spores.position = Vector2(0.0, -14.0)
	spores.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	spores.emission_sphere_radius = 9.0
	spores.direction = Vector2(0.0, -1.0)
	spores.spread = 35.0
	spores.gravity = Vector2(0.0, -6.0)
	spores.initial_velocity_min = 6.0
	spores.initial_velocity_max = 16.0
	spores.scale_amount_min = 0.25
	spores.scale_amount_max = 0.55
	spores.color_ramp = fade
	var glow: CanvasItemMaterial = CanvasItemMaterial.new()
	glow.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	spores.material = glow
	return spores


## White flashback spreading from the butterfly; returns when the screen is white.
func play_flash() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	var overlay: ColorRect = ColorRect.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = WHITE_FLASHBACK_SHADER
	var vp_size: Vector2 = get_viewport_rect().size
	var screen_pos: Vector2 = get_viewport().get_canvas_transform() * _butterfly.global_position
	var uv: Vector2 = screen_pos / vp_size
	mat.set_shader_parameter(&"origin_uv", Vector2(clampf(uv.x, 0.0, 1.0), clampf(uv.y, 0.0, 1.0)))
	mat.set_shader_parameter(&"progress", 0.0)
	overlay.material = mat
	layer.add_child(overlay)
	WhiteFlash.play_sfx(get_tree())
	var flash: Tween = create_tween()
	flash.tween_property(mat, "shader_parameter/progress", 1.0, 0.9) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await flash.finished
	await get_tree().create_timer(0.35).timeout


func _build_curve() -> void:
	_curve = Curve2D.new()
	for index: int in range(route.size()):
		var tangent: Vector2 = Vector2.ZERO
		if index > 0 and index < route.size() - 1:
			tangent = (route[index + 1] - route[index - 1]) * 0.25
		_curve.add_point(route[index], -tangent, tangent)


func _build_mushrooms() -> void:
	var glow_grad: Gradient = Gradient.new()
	glow_grad.offsets = PackedFloat32Array([0.0, 0.40, 0.75, 1.0])
	glow_grad.colors = PackedColorArray([
		Color(1.0, 0.86, 1.0, 1.0),
		Color(0.82, 0.54, 1.0, 0.62),
		Color(0.52, 0.26, 0.88, 0.20),
		Color(0.0, 0.0, 0.0, 0.0),
	])
	var glow_tex: GradientTexture2D = _radial(glow_grad, 192)
	var base_scale: float = 34.0 / maxf(float(GUBA_GLOW_TEX.get_height()), 1.0)
	var tex_offset: Vector2 = Vector2(0.0, -GUBA_GLOW_TEX.get_height() * 0.36)
	var length: float = _curve.get_baked_length()
	var phase: float = 0.0
	for entry: Dictionary in mushrooms:
		var holder: Node2D = Node2D.new()
		holder.position = entry["pos"] as Vector2
		holder.rotation = float(entry.get("rot", 0.0))
		holder.z_index = -1
		if not is_zero_approx(holder.rotation):
			WallMushroomRock.attach(holder, signf(holder.rotation))
			if absf(holder.rotation) < 1.0:
				# A leaning (not sideways) mushroom stands ON its rock. The level places
				# it 12 px out from the wall face: the rock is centred on the face, half of
				# it sunk into the wall, and the mushroom stands at the outer edge of the
				# ledge that sticks out.
				var rock: Node2D = holder.get_node(^"WallRock")
				rock.position = Vector2(-12.0 * signf(holder.rotation), 9.0).rotated(-holder.rotation)
				# Drawn behind the wall (terrain is at z -5 in Level 3, 0 elsewhere).
				rock.z_as_relative = false
				rock.z_index = -6
		var main_scale: float = base_scale * float(entry.get("scale_mul", 1.0))
		var unshaded: CanvasItemMaterial = CanvasItemMaterial.new()
		unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		var sprite: Sprite2D = Sprite2D.new()
		sprite.texture = GUBA_GLOW_TEX
		sprite.offset = tex_offset
		sprite.scale = Vector2(main_scale, main_scale)
		sprite.flip_h = bool(entry.get("flip", false))
		sprite.material = unshaded
		sprite.modulate = Color(1.0, 1.0, 1.0, 0.0)
		holder.add_child(sprite)
		var light: PointLight2D = PointLight2D.new()
		light.position = Vector2(0.0, -12.0)
		light.texture = glow_tex
		light.texture_scale = 1.3
		light.energy = 0.0
		light.color = Color(0.88, 0.68, 1.0, 1.0)
		light.range_z_max = 0
		# An unlit mushroom's light costs a redraw pass too; switch it on when it lights.
		light.enabled = false
		holder.add_child(light)
		var spores: CPUParticles2D = make_spores()
		holder.add_child(spores)
		add_child(holder)
		# Light it when the butterfly passes the closest point of its route.
		var trigger_t: float = _curve.get_closest_offset(holder.position) / length
		_mushrooms.append({
			"sprite": sprite, "scale": main_scale, "light": light, "spores": spores,
			"trigger_t": trigger_t,
			"phase": phase, "lit": false, "pulsing": false,
		})
		phase += 0.8


func _build_butterfly() -> void:
	_butterfly = Node2D.new()
	_butterfly.z_index = 5
	_butterfly.modulate = Color(1.0, 1.0, 1.0, 0.0)
	var aura_grad: Gradient = Gradient.new()
	aura_grad.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	aura_grad.colors = PackedColorArray([
		Color(0.9, 0.96, 1.0, 0.85),
		Color(0.75, 0.88, 1.0, 0.3),
		Color(0.0, 0.0, 0.0, 0.0),
	])
	var aura_tex: GradientTexture2D = _radial(aura_grad, 160)
	var unshaded: CanvasItemMaterial = CanvasItemMaterial.new()
	unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	var aura: Sprite2D = Sprite2D.new()
	aura.texture = aura_tex
	aura.scale = Vector2(0.85, 0.85)
	aura.modulate = Color(0.85, 0.94, 1.0, 0.35)
	aura.material = unshaded
	_butterfly.add_child(aura)
	var light: PointLight2D = PointLight2D.new()
	light.texture = aura_tex
	light.texture_scale = 1.25
	light.energy = 0.95
	light.color = Color(0.92, 0.96, 1.0, 1.0)
	light.range_z_max = 0
	_butterfly.add_child(light)
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = BUTTERFLY_FRAMES
	_sprite.animation = &"fly"
	_sprite.scale = Vector2(0.24, 0.24)
	_sprite.material = unshaded
	_sprite.play(&"fly")
	_butterfly.add_child(_sprite)
	add_child(_butterfly)
	_set_flight_t(0.0)
	create_tween().tween_property(_butterfly, "modulate:a", 1.0, 0.45).set_trans(Tween.TRANS_SINE)


func _set_flight_t(t: float) -> void:
	var length: float = _curve.get_baked_length()
	var pos: Vector2 = _curve.sample_baked(t * length)
	var next_pos: Vector2 = _curve.sample_baked(minf(t + 0.005, 1.0) * length)
	_butterfly.global_position = pos
	var vel: Vector2 = next_pos - pos
	if vel.length_squared() > 0.001:
		_sprite.rotation = lerpf(_sprite.rotation, clampf(vel.x * 0.04, -0.35, 0.35), 0.25)
		if absf(vel.x) > 0.5:
			_sprite.flip_h = vel.x < -0.5
	for entry: Dictionary in _mushrooms:
		if not bool(entry["lit"]) and t >= float(entry["trigger_t"]):
			entry["lit"] = true
			_light_up(entry)


func _light_up(entry: Dictionary) -> void:
	var sprite: Sprite2D = entry["sprite"] as Sprite2D
	var target: float = float(entry["scale"])
	(entry["spores"] as CPUParticles2D).emitting = true
	sprite.scale = Vector2.ONE * target * 0.55
	var tween: Tween = create_tween().set_parallel(true)
	tween.tween_property(sprite, "modulate:a", 0.92, 0.6).set_trans(Tween.TRANS_SINE)
	tween.tween_property(sprite, "scale", Vector2.ONE * target, 0.6) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	(entry["light"] as PointLight2D).enabled = true
	tween.tween_property(entry["light"], "energy", 1.15, 0.6).set_trans(Tween.TRANS_SINE)
	tween.chain().tween_callback(func() -> void: entry["pulsing"] = true)


static func _radial(gradient: Gradient, size: int) -> GradientTexture2D:
	var tex: GradientTexture2D = GradientTexture2D.new()
	tex.gradient = gradient
	tex.width = size
	tex.height = size
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	return tex
