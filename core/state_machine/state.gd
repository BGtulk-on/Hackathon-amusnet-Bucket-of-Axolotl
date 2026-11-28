class_name State
extends Node
## One state of a StateMachine. Add it as a child node of the StateMachine and
## override the hooks you need. The machine calls them only while this state is active.

## Set by the StateMachine in its _ready().
var machine: StateMachine


func enter(_previous: StringName) -> void:
	pass


func exit() -> void:
	pass


func update(_delta: float) -> void:
	pass


func physics_update(_delta: float) -> void:
	pass


func handle_input(_event: InputEvent) -> void:
	pass
