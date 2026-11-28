extends Node
## Global signal bus (autoload "Events"). Signals only: no state, no logic.
## Scenes never reference each other; they talk through these signals.
## See docs/integration_contract.md before adding or changing a signal.

@warning_ignore("unused_signal")
signal player_died
@warning_ignore("unused_signal")
signal player_respawned
@warning_ignore("unused_signal")
signal player_health_changed(current: int, maximum: int)
@warning_ignore("unused_signal")
signal choice_made(choice: Resource)
@warning_ignore("unused_signal")
signal boss_health_changed(current: int, maximum: int)
@warning_ignore("unused_signal")
signal boss_phase_changed(phase: int)
@warning_ignore("unused_signal")
signal boss_defeated
## strength: 0..1 (1 = heavy). duration in real seconds.
@warning_ignore("unused_signal")
signal camera_shake_requested(strength: float, duration: float)
## Freeze-frame on impact. seconds are real (unscaled) seconds.
@warning_ignore("unused_signal")
signal hit_stop_requested(seconds: float)
