class_name LakeTerrain
extends StaticBody3D
## Builds the ground mesh and its heightmap collision from WorldShape.height_at().


func _ready() -> void:
	collision_layer = WorldShape.LAYER_WORLD
	collision_mask = 0
	position = Vector3(0.0, 0.0, WorldShape.TERRAIN_CENTER_Z)

	var size := WorldShape.TERRAIN_SIZE
	var half := WorldShape.TERRAIN_HALF
	var heights := PackedFloat32Array()
	heights.resize(size * size)
	for zi in range(size):
		for xi in range(size):
			var world_x := float(xi - half)
			var world_z := float(zi - half) + WorldShape.TERRAIN_CENTER_Z
			heights[zi * size + xi] = WorldShape.height_at(world_x, world_z)

	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = _build_mesh(heights, size, half)
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/terrain.gdshader")
	material.set_shader_parameter("ground_detail", preload("res://assets/textures/ground_detail.png"))
	mesh_instance.material_override = material
	add_child(mesh_instance)

	var shape := HeightMapShape3D.new()
	shape.map_width = size
	shape.map_depth = size
	shape.map_data = heights
	var collision := CollisionShape3D.new()
	collision.shape = shape
	add_child(collision)


func _build_mesh(heights: PackedFloat32Array, size: int, half: int) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for zi in range(size):
		for xi in range(size):
			var h_left := heights[zi * size + maxi(xi - 1, 0)]
			var h_right := heights[zi * size + mini(xi + 1, size - 1)]
			var h_down := heights[maxi(zi - 1, 0) * size + xi]
			var h_up := heights[mini(zi + 1, size - 1) * size + xi]
			surface.set_normal(Vector3(h_left - h_right, 2.0, h_down - h_up).normalized())
			surface.add_vertex(Vector3(float(xi - half), heights[zi * size + xi], float(zi - half)))

	# Clockwise when seen from above (+Y), which is the front face in Godot.
	for zi in range(size - 1):
		for xi in range(size - 1):
			var a := zi * size + xi
			var b := a + 1
			var c := a + size
			var d := c + 1
			surface.add_index(a)
			surface.add_index(b)
			surface.add_index(c)
			surface.add_index(b)
			surface.add_index(d)
			surface.add_index(c)
	return surface.commit()
