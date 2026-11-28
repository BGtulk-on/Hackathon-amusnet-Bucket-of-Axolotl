class_name DialogueLine
extends Resource
## One line of dialogue: who speaks and what they say.

@export var speaker: String = ""
@export_multiline var text: String = ""
## Optional cue the scene can react to when this line starts (e.g. &"startle").
@export var cue: StringName = &""
