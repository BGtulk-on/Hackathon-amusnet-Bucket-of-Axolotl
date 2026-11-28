class_name PlayerState
extends State
## Base for Ori's states. Gives typed access to the Player and the shared checks.

var player: Player


func setup(new_machine: StateMachine, new_character: Node) -> void:
	super.setup(new_machine, new_character)
	player = new_character as Player


## Starts a swing if one is buffered, off cooldown and possible for the current aim.
## Returns true if it did.
func try_attack() -> bool:
	if not player.wants_attack():
		return false
	var attack_state := player.pick_attack_state()
	if attack_state.is_empty():
		return false
	transition_to(attack_state)
	return true


## Starts a buffered dash if allowed. Returns true if it did.
func try_dash() -> bool:
	if not player.wants_dash():
		return false
	transition_to(&"Dash")
	return true


## Ground and air movement shared by every non-attack state.
func move(delta: float) -> void:
	player.apply_gravity(delta)
	player.apply_jump_cut()
	player.apply_horizontal()
	player.update_facing()
	player.move_and_slide()
