extends Node
## Autoload "Events" (first autoload): cross-scene signals, so scenes never reference
## each other. The list is part of docs/integration_contract.md; do not rename.

@warning_ignore_start("unused_signal")
signal player_died
signal player_respawned
signal player_health_changed(current: int, maximum: int)
signal choice_made(choice: Resource)
signal boss_health_changed(current: int, maximum: int)
signal boss_phase_changed(phase: int)
signal boss_defeated
signal camera_shake_requested(strength: float, duration: float)
signal hit_stop_requested(seconds: float)
@warning_ignore_restore("unused_signal")
