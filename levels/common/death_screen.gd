class_name CaveDeathScreen
extends ColorRect

signal restart_requested

const LEAD_IN: float = 4.0

@onready var _countdown: Label = %Countdown


func show_countdown() -> void:
	if visible:
		return
	_update_countdown(LEAD_IN)
	show()
	create_tween().set_ignore_time_scale(true).tween_property(self, "modulate:a", 1.0, 0.28)
	var timer: Tween = create_tween().set_ignore_time_scale(true)
	timer.tween_method(_update_countdown, LEAD_IN, 0.0, LEAD_IN)
	timer.tween_callback(restart_requested.emit)


func _update_countdown(seconds: float) -> void:
	_countdown.text = "Restarting in %d" % maxi(1, ceili(seconds))
