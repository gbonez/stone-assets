class_name Workbench
extends Interactable
## The porch workbench. Its look is baked into scenes/workbench.tscn from WorkbenchModel
## (scripts/tools/build_workbench_scene.gd); this script only handles using it.


func _ready() -> void:
	prompt_text = "Use workbench"
	activated.connect(_on_activated)


func _on_activated() -> void:
	EventBus.ui_requested.emit(&"workbench")
