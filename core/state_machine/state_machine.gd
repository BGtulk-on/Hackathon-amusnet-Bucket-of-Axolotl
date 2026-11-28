class_name StateMachine
extends Node
## Finite state machine: one child State node per state.
## Forwards input, process and physics process to the current state.

signal state_changed(previous: StringName, current: StringName)

## First state. Defaults to the first State child.
@export var initial_state: State

var current: State

var _states: Dictionary[StringName, State] = {}


func _ready() -> void:
	for child: Node in get_children():
		var state := child as State
		if state != null:
			_states[state.name] = state
	var character: Node = owner if owner != null else get_parent()
	if character != null and not character.is_node_ready():
		await character.ready
	for state: State in _states.values():
		state.setup(self, character)
	if initial_state == null and not _states.is_empty():
		initial_state = _states.values()[0] as State
	if initial_state != null:
		current = initial_state
		current.enter(&"")
		state_changed.emit(&"", current.name)


func _unhandled_input(event: InputEvent) -> void:
	if current != null:
		current.handle_input(event)


func _process(delta: float) -> void:
	if current != null:
		current.update(delta)


func _physics_process(delta: float) -> void:
	if current != null:
		current.physics_update(delta)


func transition_to(state_name: StringName) -> void:
	var next: State = _states.get(state_name)
	if next == null:
		push_error("StateMachine '%s': no state named '%s'" % [get_path(), state_name])
		return
	var previous_name: StringName = &""
	if current != null:
		previous_name = current.name
		current.exit()
	current = next
	current.enter(previous_name)
	state_changed.emit(previous_name, current.name)


func get_state_name() -> StringName:
	return current.name if current != null else &""


func has_state(state_name: StringName) -> bool:
	return _states.has(state_name)
