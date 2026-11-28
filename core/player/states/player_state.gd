class_name PlayerState
extends State
## Base for the player's states: gives each one a typed reference to the Player.

var player: Player


func _ready() -> void:
	player = owner as Player
