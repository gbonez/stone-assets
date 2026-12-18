class_name ClearingDecor
extends Node3D
## Dresses the walkable clearing behind the beach (where players hunt for sticks): a dirt path to a campsite,
## grass, shrubs, ferns, flowers, mushrooms, boulders, stumps and fallen logs. Everything is placed from a fixed
## seed at startup. Solid pieces register themselves as blockers so sticks never spawn inside them.

const MIN_GROUND := 0.45
const PATH_HALF_WIDTH := 0.85
const GRASS_COUNT := 5200
const BUSH_COUNT := 320
const FERN_COUNT := 330
const FLOWER_CLUMPS := 120
const MUSHROOM_COUNT := 130
const ROCK_COUNT := 240
const BRANCH_COUNT := 110
const MAX_SHADER_PATH_POINTS := 40
const FLOWER_COLORS := [
	Color(0.98, 0.98, 0.95),
	Color(1.0, 0.82, 0.2),
	Color(0.95, 0.45, 0.62),
	Color(0.6, 0.45, 0.9),
]

const BARK := preload("res://assets/textures/bark_albedo.png")
const BARK_NORMAL := preload("res://assets/textures/bark_normal.png")
const PLANKS := preload("res://assets/textures/wood_planks_albedo.png")
const PLANKS_NORMAL := preload("res://assets/textures/wood_planks_normal.png")
const GRASS_SHADER := preload("res://shaders/grass.gdshader")
const GROUND_DETAIL := preload("res://assets/textures/ground_detail.png")

## Solid things in the clearing, as Vector3(x, z, radius).
static var _blockers: Array[Vector3] = []

var beach_polygon := PackedVector2Array()
var clearing_polygon := PackedVector2Array()

var _rng := RandomNumberGenerator.new()
var _noise := FastNoiseLite.new()
var _keep_out := PackedVector2Array()
var _path := PackedVector2Array()
var _bounds := Rect2()
var _bark_material: StandardMaterial3D
var _plank_material: StandardMaterial3D
var _occupied := {}


## True when a point is inside (or within `margin` of) something solid or bushy, so nothing should spawn there.
static func is_blocked(point: Vector2, margin: float = 0.0) -> bool:
	for blocker in _blockers:
		if point.distance_to(Vector2(blocker.x, blocker.y)) < blocker.z + margin:
			return true
	return false


func _ready() -> void:
	if clearing_polygon.is_empty():
		return
	_blockers.clear()
	_rng.seed = 90210
	_noise.seed = 31
	_noise.frequency = 1.0
	_noise.fractal_octaves = 2
	var expanded := Geometry2D.offset_polygon(beach_polygon, 0.6)
	_keep_out = expanded[0] if not expanded.is_empty() else beach_polygon
	_bounds = Rect2(clearing_polygon[0], Vector2.ZERO)
	for point in clearing_polygon:
		_bounds = _bounds.expand(point)
	_path = _build_path()
	_bark_material = _wood_material(BARK, BARK_NORMAL, Color(0.85, 0.75, 0.65), 0.7)
	_plank_material = _wood_material(PLANKS, PLANKS_NORMAL, Color(0.95, 0.8, 0.6), 0.9)

	_configure_ground()
	_build_campsite()
	_build_landmarks()
	_scatter_grass()
	_scatter_bushes()
	_scatter_ferns()
	_scatter_flowers()
	_scatter_mushrooms()
	_scatter_rocks()
	_scatter_branches()
	_add_pollen()


# ---------------------------------------------------------------- ground and path

func _configure_ground() -> void:
	var ground := get_tree().root.find_child("GroundMesh", true, false) as MeshInstance3D
	if ground == null or not ground.material_override is ShaderMaterial:
		return
	var material := ground.material_override as ShaderMaterial
	if material.get_shader_parameter("ground_detail") == null:
		material.set_shader_parameter("ground_detail", GROUND_DETAIL)
	var samples := PackedVector2Array()
	var step := maxi(ceili(float(_path.size()) / float(MAX_SHADER_PATH_POINTS)), 1)
	for i in range(0, _path.size(), step):
		samples.append(_path[i])
	if samples[samples.size() - 1] != _path[_path.size() - 1] and samples.size() < MAX_SHADER_PATH_POINTS:
		samples.append(_path[_path.size() - 1])
	while samples.size() < MAX_SHADER_PATH_POINTS:
		samples.append(samples[samples.size() - 1])
	material.set_shader_parameter("path_points", samples)
	material.set_shader_parameter("path_count", mini(samples.size(), MAX_SHADER_PATH_POINTS))
	material.set_shader_parameter("path_half_width", PATH_HALF_WIDTH)
	material.set_shader_parameter("meadow_rect", Vector4(_bounds.position.x, _bounds.position.y, _bounds.end.x, _bounds.end.y))
	material.set_shader_parameter("camp_center", WorldShape.CAMP_CENTER)


func _build_path() -> PackedVector2Array:
	var points: Array = WorldShape.PATH_POINTS
	var result := PackedVector2Array()
	for i in range(points.size() - 1):
		var before: Vector2 = points[maxi(i - 1, 0)]
		var start: Vector2 = points[i]
		var end: Vector2 = points[i + 1]
		var after: Vector2 = points[mini(i + 2, points.size() - 1)]
		var steps := maxi(int(start.distance_to(end) / 1.5), 1)
		for step in range(steps):
			result.append(start.cubic_interpolate(end, before, after, float(step) / float(steps)))
	result.append(points[points.size() - 1])
	return result


func _distance_to_path(point: Vector2) -> float:
	var best := INF
	for i in range(_path.size() - 1):
		var closest := Geometry2D.get_closest_point_to_segment(point, _path[i], _path[i + 1])
		best = minf(best, point.distance_to(closest))
	return best


# ---------------------------------------------------------------- placement helpers

func _usable(point: Vector2) -> bool:
	if not Geometry2D.is_point_in_polygon(point, clearing_polygon):
		return false
	if Geometry2D.is_point_in_polygon(point, _keep_out):
		return false
	return WorldShape.height_at(point.x, point.y) > MIN_GROUND


func _random_point() -> Vector2:
	return Vector2(_rng.randf_range(_bounds.position.x, _bounds.end.x), _rng.randf_range(_bounds.position.y, _bounds.end.y))


func _edge_distance(point: Vector2) -> float:
	var best := INF
	for i in range(clearing_polygon.size()):
		var closest := Geometry2D.get_closest_point_to_segment(point, clearing_polygon[i], clearing_polygon[(i + 1) % clearing_polygon.size()])
		best = minf(best, point.distance_to(closest))
	return best


func _clump(point: Vector2, scale: float, offset: float = 0.0) -> float:
	return _noise.get_noise_2d(point.x * scale + offset, point.y * scale + offset) * 0.5 + 0.5


func _ground_transform(point: Vector2, yaw: float, size: Vector3, lift: float = 0.0) -> Transform3D:
	var ground := WorldShape.height_at(point.x, point.y)
	return Transform3D(Basis(Vector3.UP, yaw).scaled(size), Vector3(point.x, ground + lift, point.y))


func _claim(point: Vector2, cell: float) -> bool:
	var key := Vector2i(floori(point.x / cell), floori(point.y / cell))
	if _occupied.has(key):
		return false
	_occupied[key] = true
	return true


func _add_blocker(point: Vector2, radius: float) -> void:
	_blockers.append(Vector3(point.x, point.y, radius))


func _batch(batch_name: String, mesh: Mesh, material: Material, transforms: Array[Transform3D], colors: Array[Color], shadows: bool = false) -> void:
	if transforms.is_empty():
		return
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = not colors.is_empty()
	multimesh.mesh = mesh
	multimesh.instance_count = transforms.size()
	for i in range(transforms.size()):
		multimesh.set_instance_transform(i, transforms[i])
		if not colors.is_empty():
			multimesh.set_instance_color(i, colors[i])
	var instance := MultiMeshInstance3D.new()
	instance.name = batch_name
	instance.multimesh = multimesh
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)


func _plant_material(tint: Color, sway: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = GRASS_SHADER
	material.set_shader_parameter("base_color", tint)
	material.set_shader_parameter("sway_amount", sway)
	return material


func _vertex_color_material(roughness: float = 0.9) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = roughness
	return material


func _wood_material(albedo: Texture2D, normal: Texture2D, tint: Color, scale: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_texture = albedo
	material.albedo_color = tint
	material.normal_enabled = true
	material.normal_texture = normal
	material.uv1_triplanar = true
	material.uv1_scale = Vector3.ONE * scale
	material.roughness = 0.9
	return material


func _plain_material(color: Color, roughness: float = 0.9) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material


# ---------------------------------------------------------------- scattered plants

func _scatter_grass() -> void:
	var transforms: Array[Transform3D] = []
	var colors: Array[Color] = []
	var attempts := 0
	while transforms.size() < GRASS_COUNT and attempts < GRASS_COUNT * 6:
		attempts += 1
		var point := _random_point()
		if not _usable(point):
			continue
		var density := lerpf(0.3, 1.0, _clump(point, 0.045))
		if _rng.randf() > density:
			continue
		if _distance_to_path(point) < PATH_HALF_WIDTH + 0.1 or point.distance_to(WorldShape.CAMP_CENTER) < 3.6:
			continue
		var size := _rng.randf_range(0.75, 1.5) * lerpf(0.8, 1.25, _clump(point, 0.11, 7.0))
		transforms.append(_ground_transform(point, _rng.randf() * TAU, Vector3(size, size * _rng.randf_range(0.85, 1.3), size)))
		var shade := _rng.randf_range(0.85, 1.1)
		colors.append(Color(shade * _rng.randf_range(0.95, 1.1), shade, shade * _rng.randf_range(0.8, 1.0)))
	_batch("Grass", FoliageMeshes.grass_tuft(), _plant_material(Color(0.5, 0.78, 0.28), 0.55), transforms, colors)


func _scatter_bushes() -> void:
	var transforms: Array[Transform3D] = []
	var colors: Array[Color] = []
	var attempts := 0
	while transforms.size() < BUSH_COUNT and attempts < BUSH_COUNT * 30:
		attempts += 1
		var point := _random_point()
		if not _usable(point):
			continue
		var edge := _edge_distance(point)
		var chance := 0.9 if edge < 5.0 else (0.45 if edge < 12.0 else 0.14)
		if _clump(point, 0.06, 3.0) > 0.7:
			chance *= 0.4
		if _rng.randf() > chance:
			continue
		if _distance_to_path(point) < PATH_HALF_WIDTH + 0.9 or point.distance_to(WorldShape.CAMP_CENTER) < 4.5:
			continue
		if not _claim(point, 1.6):
			continue
		var size := _rng.randf_range(0.8, 1.7)
		transforms.append(_ground_transform(point, _rng.randf() * TAU, Vector3(size, size * _rng.randf_range(0.8, 1.1), size), -0.05))
		var tint := _rng.randf_range(0.85, 1.15)
		colors.append(Color(tint * _rng.randf_range(0.9, 1.15), tint, tint * _rng.randf_range(0.8, 1.0)))
		_add_blocker(point, 0.55 * size)
	_batch("Shrubs", FoliageMeshes.bush(), _vertex_color_material(), transforms, colors, true)


func _scatter_ferns() -> void:
	var transforms: Array[Transform3D] = []
	var colors: Array[Color] = []
	var attempts := 0
	while transforms.size() < FERN_COUNT and attempts < FERN_COUNT * 25:
		attempts += 1
		var point := _random_point()
		if not _usable(point):
			continue
		if _clump(point, 0.07, 11.0) < 0.52 or _rng.randf() > 0.7:
			continue
		if _distance_to_path(point) < PATH_HALF_WIDTH + 0.2 or point.distance_to(WorldShape.CAMP_CENTER) < 3.8:
			continue
		var size := _rng.randf_range(0.7, 1.4)
		transforms.append(_ground_transform(point, _rng.randf() * TAU, Vector3(size, size, size)))
		var tint := _rng.randf_range(0.85, 1.1)
		colors.append(Color(tint * 0.9, tint, tint * 0.85))
	_batch("Ferns", FoliageMeshes.fern(), _plant_material(Color(0.3, 0.62, 0.22), 0.35), transforms, colors)


func _scatter_flowers() -> void:
	var transforms: Array[Array] = []
	for i in range(FLOWER_COLORS.size()):
		transforms.append([])
	var clumps := 0
	var attempts := 0
	while clumps < FLOWER_CLUMPS and attempts < FLOWER_CLUMPS * 40:
		attempts += 1
		var center := _random_point()
		if not _usable(center) or _clump(center, 0.05, 19.0) < 0.5:
			continue
		if _distance_to_path(center) < PATH_HALF_WIDTH or center.distance_to(WorldShape.CAMP_CENTER) < 4.0:
			continue
		clumps += 1
		var color_index := _rng.randi() % FLOWER_COLORS.size()
		for i in range(_rng.randi_range(6, 14)):
			var point := center + Vector2(_rng.randfn(0.0, 0.9), _rng.randfn(0.0, 0.9))
			if not _usable(point) or _distance_to_path(point) < PATH_HALF_WIDTH - 0.2:
				continue
			var size := _rng.randf_range(0.8, 1.35)
			transforms[color_index].append(_ground_transform(point, _rng.randf() * TAU, Vector3(size, size, size)))
	for i in range(FLOWER_COLORS.size()):
		var typed: Array[Transform3D] = []
		typed.assign(transforms[i])
		_batch("Flowers%d" % (i + 1), FoliageMeshes.flower(FLOWER_COLORS[i]), _vertex_color_material(0.7), typed, [] as Array[Color])


func _scatter_mushrooms() -> void:
	var red: Array[Transform3D] = []
	var brown: Array[Transform3D] = []
	var attempts := 0
	while red.size() + brown.size() < MUSHROOM_COUNT and attempts < MUSHROOM_COUNT * 40:
		attempts += 1
		var center := _random_point()
		if not _usable(center) or _clump(center, 0.06, 5.0) < 0.55 or _distance_to_path(center) < PATH_HALF_WIDTH:
			continue
		for i in range(_rng.randi_range(2, 5)):
			var point := center + Vector2(_rng.randfn(0.0, 0.35), _rng.randfn(0.0, 0.35))
			if not _usable(point) or _distance_to_path(point) < PATH_HALF_WIDTH:
				continue
			var size := _rng.randf_range(0.8, 1.6)
			var placement := _ground_transform(point, _rng.randf() * TAU, Vector3(size, size, size))
			(red if _rng.randf() < 0.55 else brown).append(placement)
	_batch("MushroomsRed", FoliageMeshes.mushroom(Color(0.78, 0.15, 0.12)), _vertex_color_material(0.6), red, [] as Array[Color])
	_batch("MushroomsBrown", FoliageMeshes.mushroom(Color(0.55, 0.38, 0.22)), _vertex_color_material(0.6), brown, [] as Array[Color])


func _scatter_rocks() -> void:
	var transforms: Array[Transform3D] = []
	var colors: Array[Color] = []
	var attempts := 0
	while transforms.size() < ROCK_COUNT and attempts < ROCK_COUNT * 20:
		attempts += 1
		var point := _random_point()
		if not _usable(point) or _distance_to_path(point) < PATH_HALF_WIDTH - 0.1:
			continue
		var size := _rng.randf_range(0.08, 0.3)
		var basis := Basis.from_euler(Vector3(_rng.randf_range(-0.2, 0.2), _rng.randf() * TAU, _rng.randf_range(-0.2, 0.2)))
		var ground := WorldShape.height_at(point.x, point.y)
		transforms.append(Transform3D(basis.scaled(Vector3(size, size * 0.8, size)), Vector3(point.x, ground + size * 0.15, point.y)))
		var shade := _rng.randf_range(0.8, 1.15)
		colors.append(Color(shade, shade, shade * _rng.randf_range(0.95, 1.05)))
	_batch("Pebbles", FoliageMeshes.rock(), _vertex_color_material(0.95), transforms, colors, true)


func _scatter_branches() -> void:
	var transforms: Array[Transform3D] = []
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.012
	mesh.bottom_radius = 0.02
	mesh.height = 1.0
	mesh.radial_segments = 5
	mesh.rings = 1
	var attempts := 0
	while transforms.size() < BRANCH_COUNT and attempts < BRANCH_COUNT * 20:
		attempts += 1
		var point := _random_point()
		if not _usable(point) or _distance_to_path(point) < PATH_HALF_WIDTH - 0.1:
			continue
		var length := _rng.randf_range(0.5, 1.4)
		var basis := Basis(Vector3.UP, _rng.randf() * TAU) * Basis(Vector3.FORWARD, PI * 0.5 + _rng.randf_range(-0.1, 0.1))
		var ground := WorldShape.height_at(point.x, point.y)
		transforms.append(Transform3D(basis * Basis.from_scale(Vector3(1.0, length, 1.0)), Vector3(point.x, ground + 0.03, point.y)))
	_batch("FallenBranches", mesh, _plain_material(Color(0.36, 0.26, 0.17), 0.95), transforms, [] as Array[Color])


func _add_pollen() -> void:
	var motes := CPUParticles3D.new()
	motes.name = "Pollen"
	motes.position = Vector3(_bounds.get_center().x, WorldShape.height_at(0.0, 32.0) + 1.6, 32.0)
	motes.amount = 70
	motes.lifetime = 9.0
	motes.preprocess = 9.0
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	motes.emission_box_extents = Vector3(_bounds.size.x * 0.4, 1.4, 12.0)
	motes.direction = Vector3(0.3, 0.2, 0.1)
	motes.spread = 180.0
	motes.initial_velocity_min = 0.05
	motes.initial_velocity_max = 0.3
	motes.gravity = Vector3.ZERO
	var quad := QuadMesh.new()
	quad.size = Vector2(0.05, 0.05)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.albedo_color = Color(1.0, 0.95, 0.7)
	material.emission_enabled = true
	material.emission = Color(1.0, 0.9, 0.55)
	quad.material = material
	motes.mesh = quad
	add_child(motes)


# ---------------------------------------------------------------- campsite

func _build_campsite() -> void:
	var camp := Node3D.new()
	camp.name = "Campsite"
	add_child(camp)
	var center := WorldShape.CAMP_CENTER
	var ground := WorldShape.height_at(center.x, center.y)
	var stone_mesh := FoliageMeshes.rock()
	var stone_material := _vertex_color_material(0.95)

	var pit := Node3D.new()
	pit.name = "FirePit"
	pit.position = Vector3(center.x, ground, center.y)
	camp.add_child(pit)
	for i in range(11):
		var angle := TAU * float(i) / 11.0
		var stone := MeshInstance3D.new()
		stone.mesh = stone_mesh
		stone.material_override = stone_material
		stone.position = Vector3(cos(angle), 0.0, sin(angle)) * 0.62 + Vector3(0.0, 0.07, 0.0)
		stone.scale = Vector3(0.2, 0.15, 0.2) * _rng.randf_range(0.9, 1.25)
		stone.rotation.y = _rng.randf() * TAU
		pit.add_child(stone)
	var ash := MeshInstance3D.new()
	var ash_mesh := CylinderMesh.new()
	ash_mesh.top_radius = 0.55
	ash_mesh.bottom_radius = 0.55
	ash_mesh.height = 0.04
	ash.mesh = ash_mesh
	ash.material_override = _plain_material(Color(0.07, 0.065, 0.06), 1.0)
	ash.position.y = 0.03
	pit.add_child(ash)
	for i in range(4):
		var log_mesh := MeshInstance3D.new()
		var cylinder := CylinderMesh.new()
		cylinder.top_radius = 0.06
		cylinder.bottom_radius = 0.07
		cylinder.height = 0.7
		cylinder.radial_segments = 7
		log_mesh.mesh = cylinder
		log_mesh.material_override = _plain_material(Color(0.12, 0.09, 0.07), 1.0)
		log_mesh.position = Vector3(0.0, 0.1 + float(i % 2) * 0.09, 0.0)
		log_mesh.rotation = Vector3(0.0, TAU * float(i) / 4.0, PI * 0.5 - 0.15)
		pit.add_child(log_mesh)
	var embers := MeshInstance3D.new()
	var ember_mesh := CylinderMesh.new()
	ember_mesh.top_radius = 0.3
	ember_mesh.bottom_radius = 0.3
	ember_mesh.height = 0.03
	embers.mesh = ember_mesh
	var ember_material := StandardMaterial3D.new()
	ember_material.albedo_color = Color(0.5, 0.1, 0.03)
	ember_material.emission_enabled = true
	ember_material.emission = Color(1.0, 0.25, 0.05)
	ember_material.emission_energy_multiplier = 1.4
	embers.material_override = ember_material
	embers.position.y = 0.06
	pit.add_child(embers)
	var glow := OmniLight3D.new()
	glow.position.y = 0.6
	glow.light_color = Color(1.0, 0.55, 0.25)
	glow.light_energy = 0.7
	glow.omni_range = 6.0
	pit.add_child(glow)
	_add_blocker(center, 0.9)
	_add_solid(camp, "FirePitCollision", Vector3(center.x, ground + 0.2, center.y), CylinderShape3D.new(), Vector3(0.0, 0.0, 0.0), 0.75, 0.4)

	# A tripod and pot over the fire.
	for i in range(3):
		var leg := MeshInstance3D.new()
		var leg_mesh := CylinderMesh.new()
		leg_mesh.top_radius = 0.02
		leg_mesh.bottom_radius = 0.025
		leg_mesh.height = 1.5
		leg_mesh.radial_segments = 6
		leg.mesh = leg_mesh
		leg.material_override = _bark_material
		var angle := TAU * float(i) / 3.0 + 0.4
		leg.position = Vector3(cos(angle) * 0.32, 0.72, sin(angle) * 0.32)
		leg.rotation = Vector3(sin(angle) * 0.38, 0.0, -cos(angle) * 0.38)
		pit.add_child(leg)
	var pot := MeshInstance3D.new()
	var pot_mesh := SphereMesh.new()
	pot_mesh.radius = 0.2
	pot_mesh.height = 0.34
	pot_mesh.radial_segments = 10
	pot_mesh.rings = 5
	pot.mesh = pot_mesh
	pot.material_override = _plain_material(Color(0.08, 0.08, 0.09), 0.5)
	pot.position.y = 0.78
	pit.add_child(pot)

	# Log benches around the fire.
	for angle_degrees in [205.0, 275.0, 335.0]:
		var angle := deg_to_rad(angle_degrees)
		var spot := center + Vector2(cos(angle), sin(angle)) * 2.6
		_add_log(camp, "Bench", spot, -angle, 1.7, 0.22, 0.24)

	# A ridge tent facing the fire.
	var tent_spot := center + Vector2(5.6, 3.4)
	var tent_yaw := atan2(center.x - tent_spot.x, center.y - tent_spot.y)
	var tent := Node3D.new()
	tent.name = "Tent"
	var tent_ground := WorldShape.height_at(tent_spot.x, tent_spot.y)
	tent.position = Vector3(tent_spot.x, tent_ground - 0.05, tent_spot.y)
	tent.rotation.y = tent_yaw
	camp.add_child(tent)
	var canvas := _plain_material(Color(0.82, 0.66, 0.38), 0.95)
	var prism := MeshInstance3D.new()
	var prism_mesh := PrismMesh.new()
	prism_mesh.size = Vector3(2.5, 1.55, 3.3)
	prism.mesh = prism_mesh
	prism.material_override = canvas
	prism.position.y = 0.78
	tent.add_child(prism)
	var doorway := MeshInstance3D.new()
	var doorway_mesh := PrismMesh.new()
	doorway_mesh.size = Vector3(1.0, 1.1, 0.04)
	doorway.mesh = doorway_mesh
	doorway.material_override = _plain_material(Color(0.1, 0.08, 0.06), 1.0)
	doorway.position = Vector3(0.0, 0.58, 1.67)
	tent.add_child(doorway)
	for side in [-1.0, 1.0]:
		var peg := MeshInstance3D.new()
		var peg_mesh := CylinderMesh.new()
		peg_mesh.top_radius = 0.02
		peg_mesh.bottom_radius = 0.02
		peg_mesh.height = 0.3
		peg.mesh = peg_mesh
		peg.material_override = _bark_material
		peg.position = Vector3(side * 1.9, 0.1, 1.2)
		peg.rotation.z = side * 0.5
		tent.add_child(peg)
	_add_blocker(tent_spot, 2.2)
	_add_solid(camp, "TentCollision", Vector3(tent_spot.x, tent_ground + 0.75, tent_spot.y), BoxShape3D.new(), Vector3(2.3, 1.5, 3.2), 0.0, 0.0, tent_yaw)

	# Firewood stack, a lantern post and a bucket.
	var stack_spot := center + Vector2(-4.8, 3.6)
	for row in range(3):
		for column in range(4 - row):
			var offset := Vector2(-0.45 * float(column) - 0.22 * float(row), 0.0)
			var log_ground := WorldShape.height_at(stack_spot.x, stack_spot.y)
			var firewood := MeshInstance3D.new()
			var firewood_mesh := CylinderMesh.new()
			firewood_mesh.top_radius = 0.11
			firewood_mesh.bottom_radius = 0.11
			firewood_mesh.height = 0.9
			firewood_mesh.radial_segments = 8
			firewood.mesh = firewood_mesh
			firewood.material_override = _bark_material
			firewood.position = Vector3(stack_spot.x + offset.x + 0.5, log_ground + 0.13 + float(row) * 0.2, stack_spot.y)
			firewood.rotation.x = PI * 0.5
			camp.add_child(firewood)
	_add_blocker(stack_spot, 1.5)
	_add_solid(camp, "FirewoodCollision", Vector3(stack_spot.x - 0.17, WorldShape.height_at(stack_spot.x, stack_spot.y) + 0.35, stack_spot.y), BoxShape3D.new(), Vector3(1.6, 0.7, 0.95))

	var post_spot := center + Vector2(-3.6, -3.4)
	var post_ground := WorldShape.height_at(post_spot.x, post_spot.y)
	var post := MeshInstance3D.new()
	var post_mesh := CylinderMesh.new()
	post_mesh.top_radius = 0.07
	post_mesh.bottom_radius = 0.09
	post_mesh.height = 2.3
	post_mesh.radial_segments = 7
	post.mesh = post_mesh
	post.material_override = _bark_material
	post.position = Vector3(post_spot.x, post_ground + 1.15, post_spot.y)
	camp.add_child(post)
	var arm := MeshInstance3D.new()
	var arm_mesh := BoxMesh.new()
	arm_mesh.size = Vector3(0.6, 0.06, 0.06)
	arm.mesh = arm_mesh
	arm.material_override = _bark_material
	arm.position = Vector3(post_spot.x + 0.3, post_ground + 2.15, post_spot.y)
	camp.add_child(arm)
	var lantern := MeshInstance3D.new()
	var lantern_mesh := BoxMesh.new()
	lantern_mesh.size = Vector3(0.16, 0.22, 0.16)
	lantern.mesh = lantern_mesh
	var lantern_material := StandardMaterial3D.new()
	lantern_material.albedo_color = Color(1.0, 0.82, 0.5)
	lantern_material.emission_enabled = true
	lantern_material.emission = Color(1.0, 0.7, 0.3)
	lantern_material.emission_energy_multiplier = 1.6
	lantern.material_override = lantern_material
	lantern.position = Vector3(post_spot.x + 0.55, post_ground + 1.95, post_spot.y)
	camp.add_child(lantern)
	var lantern_light := OmniLight3D.new()
	lantern_light.position = lantern.position
	lantern_light.light_color = Color(1.0, 0.75, 0.45)
	lantern_light.light_energy = 0.8
	lantern_light.omni_range = 7.0
	camp.add_child(lantern_light)
	_add_blocker(post_spot, 0.4)
	_add_solid(camp, "LanternPostCollision", Vector3(post_spot.x, post_ground + 1.15, post_spot.y), CylinderShape3D.new(), Vector3.ZERO, 0.12, 2.3)


# ---------------------------------------------------------------- landmarks

func _build_landmarks() -> void:
	var group := Node3D.new()
	group.name = "Landmarks"
	add_child(group)
	_signpost(group, Vector2(4.8, 21.0))
	_cairn(group, Vector2(-1.9, 19.8))
	_old_oak(group, Vector2(-9.5, 41.0))
	_fallen_log(group, Vector2(-25.0, 27.5), 0.5, 6.5)
	_fallen_log(group, Vector2(31.0, 25.0), 2.2, 4.5)
	_fairy_ring(group, Vector2(-16.0, 34.0))
	for spot in [Vector2(24.0, 29.0), Vector2(26.5, 31.5), Vector2(22.5, 32.0)]:
		_boulder(group, spot, _rng.randf_range(1.1, 1.8))
	for spot in [Vector2(-31.0, 33.0), Vector2(-4.0, 42.0), Vector2(30.0, 40.0), Vector2(-20.0, 24.0), Vector2(17.0, 27.0), Vector2(-7.0, 27.0)]:
		_stump(group, spot)


func _signpost(parent: Node3D, spot: Vector2) -> void:
	var ground := WorldShape.height_at(spot.x, spot.y)
	var sign_root := Node3D.new()
	sign_root.name = "Signpost"
	sign_root.position = Vector3(spot.x, ground, spot.y)
	sign_root.rotation.y = PI + 0.15
	parent.add_child(sign_root)
	var post := MeshInstance3D.new()
	var post_mesh := BoxMesh.new()
	post_mesh.size = Vector3(0.14, 1.9, 0.14)
	post.mesh = post_mesh
	post.material_override = _bark_material
	post.position.y = 0.95
	sign_root.add_child(post)
	var texts := [["Campsite", Vector3(0.0, 1.62, 0.0), 0.12], ["Beach", Vector3(0.0, 1.22, 0.0), -0.1]]
	for entry in texts:
		var board := MeshInstance3D.new()
		var board_mesh := BoxMesh.new()
		board_mesh.size = Vector3(0.95, 0.28, 0.05)
		board.mesh = board_mesh
		board.material_override = _plank_material
		board.position = entry[1] + Vector3(0.0, 0.0, 0.1)
		board.rotation.z = entry[2]
		sign_root.add_child(board)
		var label := Label3D.new()
		label.text = entry[0]
		label.font_size = 72
		label.pixel_size = 0.0042
		label.modulate = Color(0.98, 0.93, 0.78)
		label.outline_size = 14
		label.outline_modulate = Color(0.16, 0.09, 0.04)
		label.double_sided = false
		label.position = Vector3(0.0, 0.0, 0.03)
		board.add_child(label)
	_add_blocker(spot, 0.5)
	_add_solid(parent, "SignpostCollision", Vector3(spot.x, ground + 0.95, spot.y), CylinderShape3D.new(), Vector3.ZERO, 0.12, 1.9)


func _cairn(parent: Node3D, spot: Vector2) -> void:
	var ground := WorldShape.height_at(spot.x, spot.y)
	var stack := Node3D.new()
	stack.name = "Cairn"
	stack.position = Vector3(spot.x, ground, spot.y)
	parent.add_child(stack)
	var height := 0.0
	for i in range(5):
		var size := 0.34 - float(i) * 0.05
		var stone := MeshInstance3D.new()
		stone.mesh = FoliageMeshes.rock()
		stone.material_override = _vertex_color_material(0.95)
		stone.scale = Vector3(size, size * 0.55, size * 0.9)
		stone.position = Vector3(_rng.randf_range(-0.03, 0.03), height + size * 0.35, _rng.randf_range(-0.03, 0.03))
		stone.rotation.y = _rng.randf() * TAU
		stack.add_child(stone)
		height += size * 0.65
	_add_blocker(spot, 0.45)
	_add_solid(parent, "CairnCollision", Vector3(spot.x, ground + 0.5, spot.y), CylinderShape3D.new(), Vector3.ZERO, 0.28, 1.0)


func _old_oak(parent: Node3D, spot: Vector2) -> void:
	var ground := WorldShape.height_at(spot.x, spot.y)
	var tree := Woods.TREES[8].instantiate() as Node3D
	tree.name = "OldOak"
	tree.position = Vector3(spot.x, ground - 0.1, spot.y)
	tree.scale = Vector3.ONE * 2.4
	tree.rotation.y = 1.1
	parent.add_child(tree)
	for i in range(5):
		var angle := TAU * float(i) / 5.0 + 0.3
		var root_stone := MeshInstance3D.new()
		root_stone.mesh = FoliageMeshes.rock()
		root_stone.material_override = _vertex_color_material(0.95)
		root_stone.scale = Vector3(0.45, 0.3, 0.4) * _rng.randf_range(0.8, 1.3)
		root_stone.position = Vector3(spot.x + cos(angle) * 1.1, ground + 0.08, spot.y + sin(angle) * 1.1)
		root_stone.rotation.y = _rng.randf() * TAU
		parent.add_child(root_stone)
	_add_blocker(spot, 1.9)
	_add_solid(parent, "OldOakCollision", Vector3(spot.x, ground + 1.5, spot.y), CylinderShape3D.new(), Vector3.ZERO, 0.55, 3.0)


func _boulder(parent: Node3D, spot: Vector2, size: float) -> void:
	var ground := WorldShape.height_at(spot.x, spot.y)
	var rock := MeshInstance3D.new()
	rock.name = "Boulder"
	rock.mesh = FoliageMeshes.rock()
	var material := _vertex_color_material(0.95)
	material.albedo_color = Color(0.82, 0.9, 0.78)
	rock.material_override = material
	rock.scale = Vector3(size, size * 0.85, size * 0.9)
	rock.position = Vector3(spot.x, ground + size * 0.3, spot.y)
	rock.rotation.y = _rng.randf() * TAU
	parent.add_child(rock)
	_add_blocker(spot, size * 0.95)
	_add_solid(parent, "BoulderCollision", Vector3(spot.x, ground + size * 0.3, spot.y), SphereShape3D.new(), Vector3.ZERO, size * 0.85, 0.0)


func _stump(parent: Node3D, spot: Vector2) -> void:
	if not _usable(spot) or _distance_to_path(spot) < PATH_HALF_WIDTH + 0.6:
		return
	var ground := WorldShape.height_at(spot.x, spot.y)
	var radius := _rng.randf_range(0.32, 0.5)
	var height := _rng.randf_range(0.4, 0.65)
	var stump := MeshInstance3D.new()
	stump.name = "Stump"
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius * 0.92
	mesh.bottom_radius = radius * 1.15
	mesh.height = height
	mesh.radial_segments = 9
	stump.mesh = mesh
	stump.material_override = _bark_material
	stump.position = Vector3(spot.x, ground + height * 0.5 - 0.04, spot.y)
	parent.add_child(stump)
	var top := MeshInstance3D.new()
	var top_mesh := CylinderMesh.new()
	top_mesh.top_radius = radius * 0.86
	top_mesh.bottom_radius = radius * 0.86
	top_mesh.height = 0.02
	top_mesh.radial_segments = 9
	top.mesh = top_mesh
	top.material_override = _plank_material
	top.position = Vector3(0.0, height * 0.5, 0.0)
	stump.add_child(top)
	_add_blocker(spot, radius + 0.2)
	_add_solid(parent, "StumpCollision", Vector3(spot.x, ground + height * 0.5, spot.y), CylinderShape3D.new(), Vector3.ZERO, radius, height)


func _fallen_log(parent: Node3D, spot: Vector2, yaw: float, length: float) -> void:
	_add_log(parent, "FallenLog", spot, yaw, length, 0.38, 0.4)


func _fairy_ring(parent: Node3D, spot: Vector2) -> void:
	var ground := WorldShape.height_at(spot.x, spot.y)
	var caps: Array[Transform3D] = []
	for i in range(14):
		var angle := TAU * float(i) / 14.0 + _rng.randf_range(-0.1, 0.1)
		var point := spot + Vector2(cos(angle), sin(angle)) * _rng.randf_range(1.5, 1.8)
		caps.append(_ground_transform(point, _rng.randf() * TAU, Vector3.ONE * _rng.randf_range(1.6, 2.4)))
	_batch("FairyRing", FoliageMeshes.mushroom(Color(0.8, 0.16, 0.14)), _vertex_color_material(0.6), caps, [] as Array[Color])
	var glow := OmniLight3D.new()
	glow.name = "FairyGlow"
	glow.position = Vector3(spot.x, ground + 0.5, spot.y)
	glow.light_color = Color(0.7, 0.55, 1.0)
	glow.light_energy = 0.4
	glow.omni_range = 5.0
	parent.add_child(glow)
	_add_blocker(spot, 2.1)


## A log lying on the ground, with a collision box along its length.
func _add_log(parent: Node3D, log_name: String, spot: Vector2, yaw: float, length: float, radius: float, collision_height: float) -> void:
	var ground := WorldShape.height_at(spot.x, spot.y)
	var log_node := MeshInstance3D.new()
	log_node.name = log_name
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius * 1.06
	mesh.height = length
	mesh.radial_segments = 9
	log_node.mesh = mesh
	log_node.material_override = _bark_material
	log_node.position = Vector3(spot.x, ground + radius * 0.8, spot.y)
	log_node.basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, PI * 0.5)
	parent.add_child(log_node)
	var half := length * 0.5
	for i in range(0, 3):
		var along := (float(i) - 1.0) * half * 0.8
		_add_blocker(spot + Vector2(sin(yaw), cos(yaw)) * along * -1.0, radius + 0.35)
	var box := Vector3(radius * 1.8, collision_height, length)
	_add_solid(parent, "%sCollision" % log_name, Vector3(spot.x, ground + collision_height * 0.5, spot.y), BoxShape3D.new(), box, 0.0, 0.0, yaw)


func _add_solid(parent: Node3D, solid_name: String, at: Vector3, shape: Shape3D, box_size: Vector3 = Vector3.ZERO, radius: float = 0.0, height: float = 0.0, yaw: float = 0.0) -> void:
	if shape is BoxShape3D:
		(shape as BoxShape3D).size = box_size
	elif shape is CylinderShape3D:
		(shape as CylinderShape3D).radius = radius
		(shape as CylinderShape3D).height = height
	elif shape is SphereShape3D:
		(shape as SphereShape3D).radius = radius
	var body := StaticBody3D.new()
	body.name = solid_name
	body.collision_layer = WorldShape.LAYER_WORLD
	body.collision_mask = 0
	body.position = at
	body.rotation.y = yaw
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	parent.add_child(body)
