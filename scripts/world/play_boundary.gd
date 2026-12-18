class_name PlayBoundary
extends StaticBody3D
## Invisible wall around the playable area. A shader reveals it near tracked_node.

const WALL_HEIGHT := 6.0
const WALL_BASE_Y := -0.6
const WALL_THICKNESS := 0.6

var tracked_node: Node3D
var normal_polygon := PackedVector2Array()
var wide_polygon := PackedVector2Array()
var wall_base_y := WALL_BASE_Y
var wall_height := WALL_HEIGHT

var _material: ShaderMaterial
var _pulse_tween: Tween
var _normal_shapes: Array[CollisionShape3D] = []
var _wide_shapes: Array[CollisionShape3D] = []
var _normal_visual: MeshInstance3D
var _wide_visual: MeshInstance3D


func configure(marker: BeachBoundaryMarker) -> bool:
	var transform_3d := marker.global_transform
	var basis := transform_3d.basis
	if absf(basis.x.y) > 0.001 or absf(basis.z.y) > 0.001 or absf(basis.y.x) > 0.001 or absf(basis.y.z) > 0.001 or basis.y.y <= 0.0 or absf(basis.determinant()) < 0.001:
		push_error("BeachBoundary must stay upright with nonzero width and depth and a positive height.")
		return false
	normal_polygon = marker.world_polygon(WorldShape.boundary_polygon())
	wide_polygon = marker.world_polygon(WorldShape.stick_polygon())
	wall_base_y = transform_3d.origin.y + WALL_BASE_Y * basis.y.y
	wall_height = WALL_HEIGHT * basis.y.y
	return true


func _ready() -> void:
	collision_layer = WorldShape.LAYER_BOUNDARY
	collision_mask = 0
	_normal_shapes = _build_collision(normal_polygon)
	_wide_shapes = _build_collision(wide_polygon)
	_normal_visual = _build_visual(normal_polygon)
	_wide_visual = _build_visual(wide_polygon)
	set_extended(false)


## The wider wall is used while players hunt for sticks behind the beach.
func set_extended(extended: bool) -> void:
	for shape in _normal_shapes:
		shape.set_deferred("disabled", extended)
	for shape in _wide_shapes:
		shape.set_deferred("disabled", not extended)
	_normal_visual.visible = not extended
	_wide_visual.visible = extended


func _process(_delta: float) -> void:
	if tracked_node != null:
		_material.set_shader_parameter("player_pos", tracked_node.global_position)


## Called by the player controller when it slides along the wall.
func on_player_hit(point: Vector3) -> void:
	_material.set_shader_parameter("pulse_pos", point)
	if _pulse_tween != null and _pulse_tween.is_valid():
		_pulse_tween.kill()
	_pulse_tween = create_tween()
	_pulse_tween.tween_method(_set_pulse, 1.0, 0.0, 0.7)


func _set_pulse(value: float) -> void:
	_material.set_shader_parameter("pulse", value)


func _build_collision(points: PackedVector2Array) -> Array[CollisionShape3D]:
	var shapes: Array[CollisionShape3D] = []
	for i in range(points.size()):
		var from := points[i]
		var to := points[(i + 1) % points.size()]
		var segment := to - from
		var length := segment.length()
		if length < 0.01:
			continue
		var box := BoxShape3D.new()
		box.size = Vector3(length + WALL_THICKNESS, wall_height, WALL_THICKNESS)
		var shape := CollisionShape3D.new()
		shape.shape = box
		shape.position = Vector3((from.x + to.x) * 0.5, wall_base_y + wall_height * 0.5, (from.y + to.y) * 0.5)
		shape.rotation.y = atan2(-segment.y, segment.x)
		add_child(shape)
		shapes.append(shape)
	return shapes


func _build_visual(points: PackedVector2Array) -> MeshInstance3D:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var distance_along := 0.0
	for i in range(points.size()):
		var from := points[i]
		var to := points[(i + 1) % points.size()]
		var segment := to - from
		var length := segment.length()
		if length < 0.01:
			continue
		var low_from := Vector3(from.x, wall_base_y, from.y)
		var high_from := Vector3(from.x, wall_base_y + wall_height, from.y)
		var low_to := Vector3(to.x, wall_base_y, to.y)
		var high_to := Vector3(to.x, wall_base_y + wall_height, to.y)
		var u0 := distance_along
		var u1 := distance_along + length
		surface.set_normal(Vector3(segment.y, 0.0, -segment.x).normalized())
		_add_vertex(surface, low_from, u0, 0.0)
		_add_vertex(surface, low_to, u1, 0.0)
		_add_vertex(surface, high_to, u1, wall_height)
		_add_vertex(surface, low_from, u0, 0.0)
		_add_vertex(surface, high_to, u1, wall_height)
		_add_vertex(surface, high_from, u0, wall_height)
		distance_along = u1

	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = preload("res://shaders/boundary.gdshader")
		_material.render_priority = 1
		_material.set_shader_parameter("wall_height", wall_height)

	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = surface.commit()
	mesh_instance.material_override = _material
	mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh_instance)
	return mesh_instance


func _add_vertex(surface: SurfaceTool, position_3d: Vector3, u: float, v: float) -> void:
	surface.set_uv(Vector2(u, v))
	surface.add_vertex(position_3d)
