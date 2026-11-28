class_name SpikeGlow
extends RefCounted
## A faint purple glow (the glow mushrooms' colour) with a few drifting spores on a
## spike tip. The floor spikes themselves are only faintly visible (dim()); this glow is how
## the player sees where they are.


## Shows a floor spike's art only very faintly in the dark (a dim purple-grey
## silhouette), so it reads as spikes without standing out.
static func dim(art: CanvasItem) -> void:
	art.visible = true
	CaveRoomEffects.keep_lit(art)
	art.modulate = Color(0.62, 0.55, 0.72, 0.3)


## Adds the glow at `tip` (in parent's local units). `size` scales it.
static func add(parent: Node2D, tip: Vector2, size: float = 1.0) -> void:
	var gradient: Gradient = Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	gradient.colors = PackedColorArray([
		Color(1.0, 0.86, 1.0, 1.0), Color(0.82, 0.54, 1.0, 0.5), Color(0.52, 0.26, 0.88, 0.0),
	])
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 64
	texture.height = 64
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)

	var glow: Sprite2D = Sprite2D.new()
	glow.name = &"SpikeGlow"
	glow.texture = texture
	glow.position = tip
	glow.scale = Vector2.ONE * size
	glow.modulate = Color(1.0, 1.0, 1.0, 0.55)
	var additive: CanvasItemMaterial = CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	additive.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	glow.material = additive
	parent.add_child(glow)
	# No PointLight2D here: Level 4 alone has 19 floor spikes, and in the Compatibility
	# renderer every light redraws everything it touches (the whole backdrop included),
	# which made the frame rate stutter. The additive glow reads the same.

	var spores: CPUParticles2D = ButterflyTrail.make_spores()
	spores.name = &"SpikeSpores"
	spores.position = tip
	spores.amount = 5
	spores.emission_sphere_radius = 6.0 * size
	spores.emitting = true
	parent.add_child(spores)

	# A slow breath, like the lit mushrooms.
	var pulse: Tween = glow.create_tween().set_loops()
	pulse.tween_property(glow, "modulate:a", 0.35, 1.3).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(glow, "modulate:a", 0.6, 1.3).set_trans(Tween.TRANS_SINE)
