class_name BeachProps
extends Node3D
## Pebbles, boulders, driftwood and reeds. Decoration only; boulders have collision.

const PEBBLE_COUNT := 1800
const BOULDER_COUNT := 14
const REED_CLUSTERS := 14
const REEDS_PER_CLUSTER := 18
const PEBBLE_COLORS := [
	Color(0.38, 0.36, 0.33),
	Color(0.55, 0.52, 0.47),
	Color(0.30, 0.31, 0.33),
	Color(0.62, 0.55, 0.45),
	Color(0.45, 0.40, 0.36),
]

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 777
	_add_pebbles()
	_add_boulders()
	_add_driftwood()
	_add_reeds()


func _add_pebbles() -> void:
	var area := WorldShape.expanded_boundary(4.0)
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 6
	mesh.rings = 3

	var transforms: Array[Transform3D] = []
	var colors: Array[Color] = []
	var attempts := 0
	while transforms.size() < PEBBLE_COUNT and attempts < PEBBLE_COUNT * 10:
		attempts += 1
		var x := _rng.randf_range(-22.0, 22.0)
		var z := _rng.randf_range(-8.0, 18.0)
		if not Geometry2D.is_point_in_polygon(Vector2(x, z), area):
			continue
		var ground := WorldShape.height_at(x, z)
		if ground < -0.3 or ground > 1.2:
			continue
		var pebble_size := _rng.randf_range(0.03, 0.11)
		var euler := Vector3(_rng.randf_range(0.0, TAU), _rng.randf_range(0.0, TAU), _rng.randf_range(0.0, TAU))
		var pebble_basis := Basis.from_euler(euler) * Basis.from_scale(Vector3(pebble_size, pebble_size * 0.55, pebble_size * 0.8))
		transforms.append(Transform3D(pebble_basis, Vector3(x, ground + pebble_size * 0.2, z)))
		var base: Color = PEBBLE_COLORS[_rng.randi() % PEBBLE_COLORS.size()]
		var shade := _rng.randf_range(0.8, 1.1)
		colors.append(Color(base.r * shade, base.g * shade, base.b * shade))

	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.9
	_add_multimesh(mesh, material, transforms, colors)


func _add_boulders() -> void:
	var keep_in := WorldShape.expanded_boundary(3.0)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.42, 0.41, 0.4)
	material.roughness = 0.95

	var placed := 0
	var attempts := 0
	while placed < BOULDER_COUNT and attempts < 600:
		attempts += 1
		var x := _rng.randf_range(-26.0, 26.0)
		var z := _rng.randf_range(-6.0, 16.0)
		var point := Vector2(x, z)
		if not Geometry2D.is_point_in_polygon(point, keep_in):
			continue
		var in_central_area := absf(x) < 10.0 and z > 2.0 and z < 12.0
		var near_dock := absf(x - WorldShape.DOCK_X) < 3.0 and z > -12.0 and z < 8.0
		var near_cabin := point.distance_to(WorldShape.CABIN_POSITION) < 5.0
		var near_station := point.distance_to(WorldShape.OFFICIAL_POSITION) < 3.5
		var near_judges := x > 5.0 and x < 16.0 and z > 2.0 and z < 12.0
		if in_central_area or near_dock or near_cabin or near_station or near_judges:
			continue
		var ground := WorldShape.height_at(x, z)
		if ground < -0.3:
			continue
		var radius := _rng.randf_range(0.35, 0.9)
		_add_boulder(Vector3(x, ground + radius * 0.3, z), radius, material)
		placed += 1


func _add_boulder(at: Vector3, radius: float, material: Material) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = WorldShape.LAYER_WORLD
	body.collision_mask = 0
	body.position = at
	body.rotation.y = _rng.randf_range(0.0, TAU)

	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 10
	sphere.rings = 6
	var instance := MeshInstance3D.new()
	instance.mesh = sphere
	instance.material_override = material
	instance.scale = Vector3(radius * 1.2, radius * 0.8, radius)
	body.add_child(instance)

	var shape := SphereShape3D.new()
	shape.radius = radius * 0.85
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	add_child(body)


func _add_driftwood() -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.5, 0.44, 0.36)
	material.roughness = 0.95
	var spots := [Vector2(10.5, 11.0), Vector2(-7.0, 7.2), Vector2(14.0, 5.0)]
	for spot: Vector2 in spots:
		var log_mesh := CylinderMesh.new()
		log_mesh.top_radius = 0.11
		log_mesh.bottom_radius = 0.14
		log_mesh.height = _rng.randf_range(2.0, 3.2)
		log_mesh.radial_segments = 8
		var ground := WorldShape.height_at(spot.x, spot.y)
		var instance := MeshInstance3D.new()
		instance.mesh = log_mesh
		instance.material_override = material
		instance.basis = Basis.from_euler(Vector3(0.0, _rng.randf_range(0.0, PI), PI * 0.5))
		instance.position = Vector3(spot.x, ground + 0.12, spot.y)
		add_child(instance)
		var body := StaticBody3D.new()
		body.name = "Collision"
		body.collision_layer = WorldShape.LAYER_WORLD
		body.collision_mask = 0
		var shape := CylinderShape3D.new()
		shape.radius = log_mesh.bottom_radius
		shape.height = log_mesh.height
		var collision := CollisionShape3D.new()
		collision.name = "CollisionShape3D"
		collision.shape = shape
		body.add_child(collision)
		instance.add_child(body)


func _add_reeds() -> void:
	var avoid := WorldShape.expanded_boundary(1.5)
	var centers: Array[Vector2] = []
	var attempts := 0
	while centers.size() < REED_CLUSTERS and attempts < 3000:
		attempts += 1
		var x := _rng.randf_range(-45.0, 45.0)
		var z := _rng.randf_range(-80.0, 12.0)
		var t := WorldShape.lake_t(x, z)
		if t < 0.0 or t * WorldShape.LAKE_SCALE > 0.04:
			continue
		if Geometry2D.is_point_in_polygon(Vector2(x, z), avoid):
			continue
		centers.append(Vector2(x, z))

	var transforms: Array[Transform3D] = []
	var colors: Array[Color] = []
	for center in centers:
		for i in range(REEDS_PER_CLUSTER):
			var x := center.x + _rng.randfn(0.0, 1.2)
			var z := center.y + _rng.randfn(0.0, 1.2)
			var ground := WorldShape.height_at(x, z)
			if ground < -0.3 or ground > 0.2:
				continue
			var height_scale := _rng.randf_range(0.7, 1.4)
			var tilt := Vector3(_rng.randf_range(-0.15, 0.15), _rng.randf_range(0.0, TAU), _rng.randf_range(-0.15, 0.15))
			var reed_basis := Basis.from_euler(tilt) * Basis.from_scale(Vector3(1.0, height_scale, 1.0))
			transforms.append(Transform3D(reed_basis, Vector3(x, ground + 0.7 * height_scale, z)))
			var tint := _rng.randf_range(0.8, 1.2)
			colors.append(Color(tint, tint, tint))

	var blade := CylinderMesh.new()
	blade.top_radius = 0.0
	blade.bottom_radius = 0.03
	blade.height = 1.4
	blade.radial_segments = 4
	blade.rings = 1
	blade.cap_top = false

	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/foliage.gdshader")
	material.set_shader_parameter("base_color", Color(0.36, 0.46, 0.18))
	material.set_shader_parameter("sway_amount", 0.6)
	material.set_shader_parameter("sway_speed", 1.8)
	material.set_shader_parameter("sway_base_y", -0.7)
	_add_multimesh(blade, material, transforms, colors)


func _add_multimesh(mesh: Mesh, material: Material, transforms: Array[Transform3D], colors: Array[Color]) -> void:
	if transforms.is_empty():
		return
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = mesh
	multimesh.instance_count = transforms.size()
	for i in range(transforms.size()):
		multimesh.set_instance_transform(i, transforms[i])
		multimesh.set_instance_color(i, colors[i])
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multimesh
	instance.material_override = material
	add_child(instance)
