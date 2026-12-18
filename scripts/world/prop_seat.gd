class_name PropSeat
extends Interactable
## A chair the player can sit in. They look around from the seat and press F to stand up again.

## Where the player's feet go, in this node's space, and which way they face (0 = this node's -Z).
@export var seat_offset := Vector3.ZERO
@export var seat_yaw := 0.0


func _ready() -> void:
	prompt_text = "Sit down"
	activated.connect(_sit)


func _sit() -> void:
	if user != null:
		user.sit_at(to_global(seat_offset), global_rotation.y + seat_yaw)
