class_name CaveSeepage
extends RefCounted


static func add_drips(dressing: Node2D, springs: Array[Vector2],
		light_z_min: int, light_z_max: int) -> void:
	var falloff: Gradient = Gradient.new()
	falloff.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	falloff.colors = PackedColorArray([Color.WHITE, Color(1.0, 1.0, 1.0, 0.42), Color.TRANSPARENT])
	var glow: GradientTexture2D = GradientTexture2D.new()
	glow.gradient = falloff
	glow.width = 200
	glow.height = 200
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(1.0, 0.5)

	var drop_gradient: Gradient = Gradient.new()
	drop_gradient.offsets = PackedFloat32Array([0.0, 0.72, 1.0])
	drop_gradient.colors = PackedColorArray([Color.TRANSPARENT, Color.WHITE, Color.TRANSPARENT])
	var drop_texture: GradientTexture2D = GradientTexture2D.new()
	drop_texture.gradient = drop_gradient
	drop_texture.width = 2
	drop_texture.height = 11
	drop_texture.fill_from = Vector2(0.5, 0.0)
	drop_texture.fill_to = Vector2(0.5, 1.0)

	for spring: Vector2 in springs:
		var light: PointLight2D = PointLight2D.new()
		light.position = spring + Vector2(0, 39)
		light.texture = glow
		light.color = Color("#a1c8c1")
		light.energy = 0.56
		light.range_z_min = light_z_min
		light.range_z_max = light_z_max
		dressing.add_child(light)

		var drops: CPUParticles2D = CPUParticles2D.new()
		drops.position = spring
		drops.texture = drop_texture
		drops.amount = 5
		drops.lifetime = 1.0
		drops.preprocess = drops.lifetime
		drops.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		drops.emission_rect_extents = Vector2(13.0, 1.0)
		drops.gravity = Vector2(0.0, 210.0)
		drops.color = Color(0.61, 0.87, 0.84, 0.52)
		dressing.add_child(drops)
