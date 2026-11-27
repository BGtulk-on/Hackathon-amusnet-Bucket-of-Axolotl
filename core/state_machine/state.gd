class_name State
extends Node
## One behaviour of a character. Lives as a direct child of a StateMachine;
## the node name is the state id used by StateMachine.transition_to().

## The machine that owns this state. Set before the first enter().
var machine: StateMachine
## The character the machine drives (the scene owner). Set before the first enter().
var character: Node


## Called once by the machine when the character is ready.
func setup(new_machine: StateMachine, new_character: Node) -> void:
	machine = new_machine
	character = new_character


func enter(_previous: StringName) -> void:
	pass


func exit() -> void:
	pass


func handle_input(_event: InputEvent) -> void:
	pass


func update(_delta: float) -> void:
	pass


func physics_update(_delta: float) -> void:
	pass


## Shortcut for machine.transition_to().
func transition_to(state_name: StringName) -> void:
	machine.transition_to(state_name)
