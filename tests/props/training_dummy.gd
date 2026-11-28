extends StaticBody2D
## Training dummy for the combat sandbox: flashes white, wobbles and pops a damage
## number when hit. Never dies (health refills). Prints every hit for log checks.

signal hit_received(amount: int, total_hits: int)

@export var flash_time: float = 0.12
@export var number_rise: float = 46.0
@export var number_time: float = 0.6

var total_hits: int = 0

@onready var _hurtbox: Hurtbox = $Hurtbox
@onready var _health: Health = $Health
@onready var _visual: Node2D = $Visual
@onready var _flash: Node2D = $Visual/Flash
@onready var _hits_label: Label = $HitsLabel


func _ready() -> void:
	_hurtbox.hurt.connect(_on_hurt)
	_flash.modulate.a = 0.0
	_hits_label.text = "Hits: 0"


func _on_hurt(amount: int, _source: Hitbox) -> void:
	total_hits += 1
	_hits_label.text = "Hits: %d" % total_hits
	print("[Dummy] hit #%d for %d damage" % [total_hits, amount])
	_flash_white()
	_wobble()
	_pop_number(amount)
	if _health.current * 2 < _health.max_health:
		_health.reset()
	hit_received.emit(amount, total_hits)


func _flash_white() -> void:
	_flash.modulate.a = 1.0
	var tween := create_tween().set_ignore_time_scale(true)
	tween.tween_property(_flash, "modulate:a", 0.0, flash_time)


func _wobble() -> void:
	var tween := create_tween().set_ignore_time_scale(true)
	tween.tween_property(_visual, "rotation", 0.12, 0.05)
	tween.tween_property(_visual, "rotation", -0.06, 0.08)
	tween.tween_property(_visual, "rotation", 0.0, 0.1)


func _pop_number(amount: int) -> void:
	var label := Label.new()
	var settings := LabelSettings.new()
	settings.font_size = 24
	settings.font_color = Color(1, 0.95, 0.8)
	settings.outline_size = 6
	settings.outline_color = Color(0.08, 0.06, 0.12)
	label.label_settings = settings
	label.text = str(amount)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size = Vector2(60, 30)
	label.position = Vector2(-30 + randf_range(-10.0, 10.0), -130)
	add_child(label)
	var tween := create_tween().set_ignore_time_scale(true).set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y - number_rise, number_time) \
			.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(label, "modulate:a", 0.0, number_time).set_delay(number_time * 0.4)
	tween.chain().tween_callback(label.queue_free)
