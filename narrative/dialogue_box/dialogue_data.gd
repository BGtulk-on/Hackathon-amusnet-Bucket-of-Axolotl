class_name DialogueData
extends Resource
## A conversation: lines played in order by DialogueBox.play().

@export var lines: Array[DialogueLine] = []
## Name colour per speaker; speakers not listed use the default colour.
@export var speaker_colors: Dictionary[String, Color] = {}
