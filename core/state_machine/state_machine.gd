class_name StateMachine
extends Node
## Runs one child State at a time. Each child node that extends State is a state,
## addressed by its node name.

signal state_changed(previous: StringName, current: StringName)

## State entered once the owner is ready. Defaults to the first State child.
@export var initial_state: State
## When true, the owner calls physics_update() itself, so it can move the body
## after the state has run. When false, the machine runs it in _physics_process().
@export var driven_by_owner: bool = false

var current: State

var _states: Dictionary[StringName, State] = {}


func _ready() -> void:
	for child: Node in get_children():
		if child is State:
			var state: State = child as State
			state.machine = self
			_states[state.name] = state
	if initial_state == null and not _states.is_empty():
		initial_state = _states.values()[0] as State
	if owner != null and not owner.is_node_ready():
		await owner.ready
	current = initial_state
	if current != null:
		current.enter(&"")


func _process(delta: float) -> void:
	if current != null:
		current.update(delta)


func _physics_process(delta: float) -> void:
	if not driven_by_owner:
		physics_update(delta)


func _unhandled_input(event: InputEvent) -> void:
	if current != null:
		current.handle_input(event)


func physics_update(delta: float) -> void:
	if current != null:
		current.physics_update(delta)


func transition_to(state_name: StringName) -> void:
	var next: State = _states.get(state_name, null) as State
	if next == null:
		push_error("StateMachine: no state named '%s'" % state_name)
		return
	var previous: StringName = current.name if current != null else &""
	if current != null:
		current.exit()
	current = next
	current.enter(previous)
	state_changed.emit(previous, current.name)


func current_name() -> StringName:
	return current.name if current != null else &""
