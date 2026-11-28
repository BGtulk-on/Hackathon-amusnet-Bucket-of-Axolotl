extends Node2D
## Combat sandbox: try Ori's side and down slashes on a dummy, spikes and pogo orbs.
## Respawns Ori at PlayerSpawn after death.

@export var respawn_delay: float = 0.8

@onready var _player: Player = $Player
@onready var _spawn: Marker2D = $PlayerSpawn
@onready var _state_machine: StateMachine = $Player/StateMachine
@onready var _dummy: Node = $TrainingDummy
@onready var _debug_label: Label = $Hud/DebugLabel


func _ready() -> void:
	_player.global_position = _spawn.global_position
	Events.player_died.connect(_on_player_died)
	# Log lines for automated checks (MCP logs_read).
	_player.attacked.connect(func(kind: StringName) -> void:
		print("[Sandbox] swing %s at x=%.0f facing=%d on_floor=%s" % [
			kind, _player.global_position.x, int(_player.facing), _player.is_on_floor()]))
	_player.dashed.connect(func() -> void:
		print("[Sandbox] dash from x=%.0f facing=%d" % [_player.global_position.x, int(_player.facing)]))
	_player.attack_connected.connect(func(kind: StringName) -> void:
		print("[Sandbox] %s slash connected" % kind))
	_player.health_changed.connect(func(current: int, maximum: int) -> void:
		print("[Sandbox] health %d/%d" % [current, maximum]))
	_player.pogoed.connect(func() -> void:
		print("[Sandbox] pogo! velocity.y=%.0f" % _player.velocity.y))


func _process(_delta: float) -> void:
	_debug_label.text = "State: %s\nVelocity: %.0f, %.0f\nOn floor: %s\nDummy hits: %d\nTime scale: %.2f" % [
		_state_machine.get_state_name(), _player.velocity.x, _player.velocity.y,
		_player.is_on_floor(), _dummy.get("total_hits"), Engine.time_scale]


func _on_player_died() -> void:
	print("[Sandbox] player died, respawning")
	await get_tree().create_timer(respawn_delay).timeout
	_player.respawn_at(_spawn.global_position)
