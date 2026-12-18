class_name ContestOfficial
extends Interactable
## The purple contest official. Opens the dialogue where the player can lock in their rocks.


func _ready() -> void:
	prompt_text = "Talk to the official"
	activated.connect(_on_activated)

	add_cylinder(0.35, 1.8, Vector3(0.0, 0.9, 0.0), Color(0.5, 0.2, 0.7))
	add_cylinder(0.26, 0.12, Vector3(0.0, 1.86, 0.0), Color(0.3, 0.1, 0.45))
	add_box(Vector3(0.35, 0.45, 0.04), Vector3(0.0, 1.2, -0.37), Color(0.93, 0.9, 0.8))

	var shape := CylinderShape3D.new()
	shape.height = 1.8
	shape.radius = 0.35
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 0.9
	add_child(collision)

	var tag := Label3D.new()
	tag.text = "Official"
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.pixel_size = 0.005
	tag.font_size = 48
	tag.outline_size = 12
	tag.position.y = 2.25
	add_child(tag)


func _on_activated() -> void:
	EventBus.ui_requested.emit(&"official")
