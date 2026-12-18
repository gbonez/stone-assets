extends Interactable

@export var door_prompt := "Enter cabin"


func _ready() -> void:
	collision_layer = WorldShape.LAYER_INTERACTABLE
	prompt_text = door_prompt
