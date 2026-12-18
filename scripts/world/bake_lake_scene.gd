extends SceneTree
## Run with Godot's --path <project> --script res://scripts/world/bake_lake_scene.gd.
## This replaces the baked scene and its terrain resources.

const SCENE_PATH := "res://scenes/lake_scenery.tscn"
const MESH_PATH := "res://scenes/lake_terrain_mesh.res"
const SHAPE_PATH := "res://scenes/lake_terrain_shape.res"


func _initialize() -> void:
	call_deferred("_bake")


func _bake() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Baking requires a graphical renderer to read MultiMesh instance data; do not use --headless.")
		quit(1)
		return
	var existing := (load(SCENE_PATH) as PackedScene).instantiate()
	var preserved := ["Woods", "BeachBoundary", "Player", "CabinSlide", "SunsetEnvironment", "SunsetSun", "Dither"]
	for node_name in preserved:
		if not existing.has_node(node_name):
			push_error("The existing lake scene must contain %s to preserve it." % node_name)
			existing.free()
			quit(1)
			return
	if not existing.has_node("Structures/Cabin/Entrance"):
		push_error("The existing lake scene must contain the interactive cabin to preserve it.")
		existing.free()
		quit(1)
		return
	var scenery := Node3D.new()
	scenery.name = "LakeScenery"
	scenery.set_script(existing.get_script())
	root.add_child(scenery)

	var terrain := LakeTerrain.new()
	terrain.name = "Terrain"
	scenery.add_child(terrain)
	var water := LakeWater.new()
	water.name = "Water"
	scenery.add_child(water)
	var structures := ShoreStructures.new()
	structures.name = "Structures"
	scenery.add_child(structures)
	for node_name in preserved:
		scenery.add_child(existing.get_node(node_name).duplicate())
	var props := BeachProps.new()
	props.name = "BeachProps"
	scenery.add_child(props)
	var motes := AmbientMotes.new()
	motes.name = "AmbientMotes"
	scenery.add_child(motes)

	terrain.get_child(0).name = "GroundMesh"
	terrain.get_child(1).name = "GroundCollision"
	structures.get_child(0).name = "Dock"
	structures.get_child(1).free()
	var cabin := existing.get_node("Structures/Cabin").duplicate()
	cabin.name = "Cabin"
	structures.add_child(cabin)
	var boulders := 0
	var logs := 0
	var batches := 0
	for child in props.get_children():
		if child is MultiMeshInstance3D:
			child.name = "Pebbles" if batches == 0 else "Reeds"
			batches += 1
		elif child is StaticBody3D:
			boulders += 1
			child.name = "Boulder%02d" % boulders
		elif child is MeshInstance3D:
			logs += 1
			child.name = "Driftwood%02d" % logs
	for node in [terrain, water, structures, props, motes]:
		node.set_script(null)
	_set_owners(scenery, scenery)

	var terrain_mesh := (terrain.get_child(0) as MeshInstance3D).mesh
	var terrain_shape := (terrain.get_child(1) as CollisionShape3D).shape
	if not _save_resource(terrain_mesh, MESH_PATH) or not _save_resource(terrain_shape, SHAPE_PATH):
		existing.free()
		quit(1)
		return

	var packed := PackedScene.new()
	var error := packed.pack(scenery)
	if error != OK:
		push_error("Could not pack lake scenery: %s" % error_string(error))
		existing.free()
		quit(1)
		return
	if not _save_resource(packed, SCENE_PATH):
		existing.free()
		quit(1)
		return
	existing.free()
	print("Saved editable lake scenery to ", SCENE_PATH)
	quit()


func _save_resource(resource: Resource, path: String) -> bool:
	var error := ResourceSaver.save(resource, path)
	if error != OK:
		push_error("Could not save %s: %s" % [path, error_string(error)])
		return false
	resource.take_over_path(path)
	return true


func _set_owners(node: Node, scene_root: Node) -> void:
	for child in node.get_children():
		child.owner = scene_root
		if child.scene_file_path.is_empty():
			_set_owners(child, scene_root)
