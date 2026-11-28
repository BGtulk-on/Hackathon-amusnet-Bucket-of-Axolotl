class_name GlowMushroom
extends Node2D
## A cluster of cave mushrooms that stays dark on its platform until the guide
## butterfly lands on it. Then it lights up and keeps glowing, marking the way.
## Place the node on the platform top; the art grows upward from the origin.

signal lit

const _DARK: Color = Color(0.3, 0.32, 0.36)
const _GLOW_ALPHA: float = 0.55

## Height above the origin where the butterfly lands (the top of the big cap).
@export var cap_height: float = 64.0
@export var glow_color: Color = Color(0.45, 1.0, 0.85)
@export var light_energy: float = 0.9
@export var start_lit: bool = false

var _lit: bool = false
var _amount: float = 0.0
var _time: float = 0.0
var _bright: Color

@onready var _cluster: Node2D = $Cluster
@onready var _glow: Sprite2D = $Glow
@onready var _light: PointLight2D = $Light
@onready var _spores: CPUParticles2D = $Spores


func _ready() -> void:
	_time = randf() * TAU
	var tint: Color = Color.WHITE.lerp(glow_color, 0.4)
	_bright = Color(tint.r * 1.3, tint.g * 1.3, tint.b * 1.3, 1.0)
	_glow.modulate = Color(glow_color, 0.0)
	_light.color = glow_color
	_spores.color = glow_color
	_apply(0.0)
	if start_lit:
		light_up(true)


func _process(delta: float) -> void:
	if not _lit:
		return
	_time += delta
	var pulse: float = 0.85 + 0.15 * sin(_time * 2.2)
	_glow.modulate.a = _GLOW_ALPHA * _amount * pulse
	_light.energy = light_energy * _amount * pulse


func is_lit() -> bool:
	return _lit


## Where the butterfly sits while it lights this mushroom.
func get_landing_point() -> Vector2:
	return global_position + Vector2(0.0, -cap_height * global_scale.y)


func light_up(instant: bool = false) -> void:
	if _lit:
		return
	_lit = true
	_spores.emitting = true
	if instant:
		_apply(1.0)
	else:
		create_tween().tween_method(_apply, 0.0, 1.0, 0.6).set_trans(Tween.TRANS_SINE)
		var pop: Tween = create_tween()
		pop.tween_property(_cluster, ^"scale", Vector2(1.15, 0.88), 0.08)
		pop.tween_property(_cluster, ^"scale", Vector2(0.94, 1.1), 0.1)
		pop.tween_property(_cluster, ^"scale", Vector2.ONE, 0.14)
	lit.emit()


func _apply(amount: float) -> void:
	_amount = amount
	_cluster.modulate = _DARK.lerp(_bright, amount)
	_glow.modulate.a = _GLOW_ALPHA * amount
	_light.energy = light_energy * amount
	_light.enabled = amount > 0.0
