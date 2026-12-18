class_name StickLeaves
extends RefCounted
## Gives a stick its leaves. One to five low-poly leaves are scattered along the stick and its twigs.

const COLORS := [
	Color(0.24, 0.5, 0.16),
	Color(0.33, 0.58, 0.18),
	Color(0.18, 0.4, 0.2),
	Color(0.62, 0.55, 0.16),
	Color(0.7, 0.36, 0.12),
]
const LEAF_LENGTH := 0.25

static var _leaf_mesh: ArrayMesh
static var _materials: Array[StandardMaterial3D] = []


## Adds `count` leaves to `parent`. The stick runs along `axis` (a unit vector in the parent's space), is `length`
## long and is centred on the parent's origin.
static func attach(parent: Node3D, count: int, axis: Vector3, length: float, rng: RandomNumberGenerator) -> void:
	for child in parent.get_children():
		if child.is_in_group(&"stick_leaf"):
			parent.remove_child(child)
			child.queue_free()
	var side_start := rng.randf() * TAU
	for i in range(count):
		var along := rng.randf_range(-0.42, 0.42) * length
		var side := Vector3.UP.cross(axis)
		if side.length() < 0.1:
			side = Vector3.RIGHT.cross(axis)
		side = side.normalized()
		var angle := side_start + float(i) * 2.3 + rng.randf_range(-0.4, 0.4)
		var outward := (side * cos(angle) + side.cross(axis).normalized() * sin(angle)).normalized()
		var direction := (outward * 0.8 + axis * rng.randf_range(0.2, 0.6) * signf(rng.randf() - 0.2)).normalized()
		var up := Vector3.UP if absf(direction.dot(Vector3.UP)) < 0.95 else Vector3.RIGHT
		var leaf := MeshInstance3D.new()
		leaf.add_to_group(&"stick_leaf")
		leaf.mesh = _mesh()
		leaf.material_override = _material(rng.randi() % COLORS.size())
		leaf.position = axis * along + outward * 0.02
		leaf.basis = Basis.looking_at(direction, up).scaled(Vector3.ONE * rng.randf_range(0.85, 1.25))
		leaf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(leaf)


## A pointed leaf folded slightly along its midrib, with its tip towards -Z.
static func _mesh() -> ArrayMesh:
	if _leaf_mesh != null:
		return _leaf_mesh
	var outline := [
		Vector2(0.0, 0.0), Vector2(0.18, -0.15), Vector2(0.23, -0.35), Vector2(0.11, -0.6),
		Vector2(0.0, -0.78), Vector2(-0.11, -0.6), Vector2(-0.23, -0.35), Vector2(-0.18, -0.15),
	]
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var midrib := Vector3(0.0, 0.0, -0.42) * LEAF_LENGTH
	var points: Array[Vector3] = []
	for point: Vector2 in outline:
		var lift := absf(point.x) * 0.12
		points.append(Vector3(point.x, lift, point.y) * LEAF_LENGTH)
	for i in range(points.size()):
		var next := (i + 1) % points.size()
		surface.add_vertex(midrib + Vector3(0.0, 0.012, 0.0))
		surface.add_vertex(points[next])
		surface.add_vertex(points[i])
	surface.generate_normals()
	_leaf_mesh = surface.commit()
	return _leaf_mesh


static func _material(index: int) -> StandardMaterial3D:
	if _materials.is_empty():
		for color: Color in COLORS:
			var material := StandardMaterial3D.new()
			material.albedo_color = color
			material.roughness = 0.8
			material.cull_mode = BaseMaterial3D.CULL_DISABLED
			_materials.append(material)
	return _materials[index]
