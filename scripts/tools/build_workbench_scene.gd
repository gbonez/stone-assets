extends Node
## Bakes the porch workbench into scenes/workbench.tscn so it can be moved and edited in the editor.
## Run with: godot --headless --path <project-directory> res://scripts/tools/build_workbench_scene.tscn
## Running it again replaces scenes/workbench.tscn, including any manual edits.

const SCENE_PATH := "res://scenes/workbench.tscn"


func _ready() -> void:
	call_deferred("_build")


func _build() -> void:
	var bench := Workbench.new()
	bench.name = "Workbench"

	var model := Node3D.new()
	model.name = "Model"
	model.position = Vector3(0.0, WorkbenchModel.HEIGHT, 0.0)
	bench.add_child(model)
	WorkbenchModel.build(model)

	var lantern_light := OmniLight3D.new()
	lantern_light.name = "LanternLight"
	lantern_light.position = Vector3(0.9, WorkbenchModel.HEIGHT + 0.82, -0.3)
	lantern_light.light_color = Color(1.0, 0.8, 0.5)
	lantern_light.light_energy = 0.8
	lantern_light.omni_range = 3.5
	bench.add_child(lantern_light)

	_add_collision(bench, "BenchCollision", Vector3(WorkbenchModel.WIDTH, WorkbenchModel.HEIGHT, WorkbenchModel.DEPTH), Vector3(0.0, WorkbenchModel.HEIGHT * 0.5, 0.0))
	_add_collision(bench, "TopItemsCollision", Vector3(WorkbenchModel.WIDTH - 0.3, 0.3, WorkbenchModel.DEPTH - 0.1), Vector3(0.0, WorkbenchModel.HEIGHT + 0.15, 0.0))
	_add_collision(bench, "ToolBoardCollision", Vector3(WorkbenchModel.WIDTH - 0.2, 1.0, 0.12), Vector3(0.0, WorkbenchModel.HEIGHT + 0.62, -WorkbenchModel.DEPTH * 0.5 + 0.03))

	_set_owners(bench, bench)
	var packed := PackedScene.new()
	var error := packed.pack(bench)
	if error != OK:
		push_error("Could not pack the workbench: %s" % error_string(error))
		bench.free()
		get_tree().quit(1)
		return
	error = ResourceSaver.save(packed, SCENE_PATH)
	bench.free()
	if error != OK:
		push_error("Could not save %s: %s" % [SCENE_PATH, error_string(error)])
		get_tree().quit(1)
		return
	print("Saved ", SCENE_PATH)
	get_tree().quit()


func _add_collision(parent: Node3D, shape_name: String, size: Vector3, at: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.name = shape_name
	collision.shape = shape
	collision.position = at
	parent.add_child(collision)


func _set_owners(node: Node, scene_root: Node) -> void:
	for child in node.get_children():
		child.owner = scene_root
		_set_owners(child, scene_root)
