class_name CaveSpikeDust
extends RefCounted

static var _dust_texture: GradientTexture2D


static func spawn(point: Vector2, stage: Node2D, from_roof: bool = false) -> void:
	if _dust_texture == null:
		var falloff: Gradient = Gradient.new()
		falloff.colors = PackedColorArray([Color.WHITE, Color(1.0, 1.0, 1.0, 0.0)])
		_dust_texture = GradientTexture2D.new()
		_dust_texture.width = 32
		_dust_texture.height = 32
		_dust_texture.gradient = falloff
		_dust_texture.fill = GradientTexture2D.FILL_RADIAL
		_dust_texture.fill_from = Vector2(0.5, 0.5)
		_dust_texture.fill_to = Vector2(1.0, 0.5)
	var fade: Gradient = Gradient.new()
	var density: float = 0.46 if from_roof else 0.40
	fade.colors = PackedColorArray([Color("#b3b3b3", density), Color("#838383", 0.0)])
	var dust: CPUParticles2D = CPUParticles2D.new()
	dust.name = &"RoofDust" if from_roof else &"ImpactDust"
	dust.position = stage.to_local(point) + Vector2(0, 2 if from_roof else -3)
	dust.z_index = 2
	dust.texture = _dust_texture
	dust.color_ramp = fade
	dust.emitting = false
	dust.amount = 44 if from_roof else 18
	dust.one_shot = true
	dust.lifetime = 1.24 if from_roof else 0.68
	dust.explosiveness = 0.84 if from_roof else 0.90
	dust.direction = Vector2.DOWN if from_roof else Vector2.UP
	dust.spread = 56.0 if from_roof else 75.0
	dust.gravity = Vector2(0, 85 if from_roof else -24)
	dust.initial_velocity_min = 26.0 if from_roof else 38.0
	dust.initial_velocity_max = 172.0 if from_roof else 108.0
	dust.scale_amount_min = 0.82 if from_roof else 0.45
	dust.scale_amount_max = 2.4 if from_roof else 1.15
	var expansion: Curve = Curve.new()
	expansion.add_point(Vector2(0, 0.48))
	expansion.add_point(Vector2(1, 1.0))
	dust.scale_amount_curve = expansion
	dust.finished.connect(dust.queue_free)
	CaveRoomEffects.keep_lit(dust)
	stage.add_child(dust)
	dust.emitting = true
