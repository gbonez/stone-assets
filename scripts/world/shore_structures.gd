class_name ShoreStructures
extends Node3D
## The dock and the cabin, built from primitive boxes.

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 2024
	_build_dock()
	_build_cabin()


func _build_dock() -> void:
	var dock := Node3D.new()
	dock.position = Vector3(WorldShape.DOCK_X, 0.0, 0.0)
	add_child(dock)

	var length := WorldShape.DOCK_LENGTH
	var width := WorldShape.DOCK_WIDTH
	var deck_y := WorldShape.DOCK_DECK_Y
	var plank_count := int(length / 0.28)
	var pitch := length / float(plank_count)

	for i in range(plank_count):
		var shade := _rng.randf_range(0.85, 1.1)
		var plank_material := _material(Color(0.52, 0.38, 0.24) * shade, 0.9)
		var z := WorldShape.DOCK_START_Z - (float(i) + 0.5) * pitch
		_add_box(dock, Vector3(width, 0.08, pitch - 0.03), Vector3(0.0, deck_y - 0.04, z), plank_material)

	var beam_material := _material(Color(0.32, 0.22, 0.14), 0.9)
	for side: float in [-1.0, 1.0]:
		var beam_z := WorldShape.DOCK_START_Z - length * 0.5
		_add_box(dock, Vector3(0.12, 0.15, length), Vector3(side * width * 0.36, deck_y - 0.16, beam_z), beam_material)

	var post_material := _material(Color(0.28, 0.2, 0.13), 0.95)
	var post_top := deck_y + 0.25
	var post_bottom := -2.0
	for k in range(6):
		var post_z := WorldShape.DOCK_START_Z - 0.4 - float(k) * (length - 0.8) / 5.0
		for side: float in [-1.0, 1.0]:
			var post := CylinderMesh.new()
			post.top_radius = 0.09
			post.bottom_radius = 0.09
			post.height = post_top - post_bottom
			post.radial_segments = 8
			var instance := MeshInstance3D.new()
			instance.mesh = post
			instance.material_override = post_material
			instance.position = Vector3(side * (width * 0.5 - 0.08), (post_top + post_bottom) * 0.5, post_z)
			dock.add_child(instance)

	var body := StaticBody3D.new()
	body.collision_layer = WorldShape.LAYER_WORLD
	body.collision_mask = 0
	var deck_shape := BoxShape3D.new()
	deck_shape.size = Vector3(width, 0.2, length)
	var deck_collision := CollisionShape3D.new()
	deck_collision.shape = deck_shape
	deck_collision.position = Vector3(0.0, deck_y - 0.1, WorldShape.DOCK_START_Z - length * 0.5)
	body.add_child(deck_collision)
	dock.add_child(body)


func _build_cabin() -> void:
	var ground := WorldShape.height_at(WorldShape.CABIN_POSITION.x, WorldShape.CABIN_POSITION.y)
	var cabin := Node3D.new()
	cabin.position = Vector3(WorldShape.CABIN_POSITION.x, ground, WorldShape.CABIN_POSITION.y)
	add_child(cabin)

	var stone := _material(Color(0.42, 0.41, 0.4), 0.95)
	var wood := _material(Color(0.45, 0.3, 0.18), 0.9)
	var roof := _material(Color(0.25, 0.14, 0.1), 0.85)
	var dark_wood := _material(Color(0.2, 0.12, 0.08), 0.9)
	var porch := _material(Color(0.5, 0.36, 0.22), 0.9)

	var window_material := StandardMaterial3D.new()
	window_material.albedo_color = Color(1.0, 0.85, 0.5)
	window_material.emission_enabled = true
	window_material.emission = Color(1.0, 0.75, 0.35)
	window_material.emission_energy_multiplier = 1.5

	_add_box(cabin, Vector3(4.4, 1.2, 5.4), Vector3(0.0, 0.0, 0.0), stone)
	_add_box(cabin, Vector3(4.0, 2.4, 5.0), Vector3(0.0, 1.8, 0.0), wood)
	_add_box(cabin, Vector3(1.6, 0.12, 4.2), Vector3(2.8, 0.54, 0.0), porch)
	_add_box(cabin, Vector3(0.06, 1.8, 0.9), Vector3(2.03, 1.5, -0.8), dark_wood)
	_add_box(cabin, Vector3(0.06, 0.7, 0.9), Vector3(2.03, 2.1, 1.4), window_material)
	_add_box(cabin, Vector3(0.6, 1.6, 0.6), Vector3(-1.0, 4.4, -1.4), stone)

	var prism := PrismMesh.new()
	prism.size = Vector3(4.8, 1.4, 5.8)
	var roof_instance := MeshInstance3D.new()
	roof_instance.mesh = prism
	roof_instance.material_override = roof
	roof_instance.position = Vector3(0.0, 3.7, 0.0)
	cabin.add_child(roof_instance)

	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.8, 0.5)
	lamp.light_energy = 1.2
	lamp.omni_range = 6.0
	lamp.position = Vector3(2.6, 2.0, 1.4)
	cabin.add_child(lamp)

	var body := StaticBody3D.new()
	body.collision_layer = WorldShape.LAYER_WORLD
	body.collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = Vector3(4.4, 3.6, 5.4)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3(0.0, 1.2, 0.0)
	body.add_child(collision)
	cabin.add_child(body)


func _material(color: Color, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material


func _add_box(parent: Node3D, size: Vector3, local_position: Vector3, material: Material) -> void:
	var box := BoxMesh.new()
	box.size = size
	var instance := MeshInstance3D.new()
	instance.mesh = box
	instance.material_override = material
	instance.position = local_position
	parent.add_child(instance)
