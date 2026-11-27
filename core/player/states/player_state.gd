class_name PlayerState
extends State
## Base for Ori's states. Gives typed access to the Player and the shared checks.

var player: Player


func setup(new_machine: StateMachine, new_character: Node) -> void:
	super.setup(new_machine, new_character)
	player = new_character as Player


## Starts a swing if one is buffered and off cooldown. Returns true if it did.
func try_attack() -> bool:
	if player.wants_attack():
		transition_to(player.pick_attack_state())
		return true
	return false


## Ground and air movement shared by every non-attack state.
func move(delta: float) -> void:
	player.apply_gravity(delta)
	player.apply_jump_cut()
	player.apply_horizontal()
	player.update_facing()
	player.move_and_slide()
