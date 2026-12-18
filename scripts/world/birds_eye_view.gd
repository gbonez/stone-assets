class_name BirdsEyeView
extends Node3D
## A straight-down view of the lake, with markers for where you throw from, your last throw, and the target.

const CAMERA_HEIGHT := 150.0
const MARKER_HEIGHT := 45.0
const VIEW_SIZE := 105.0
const YOU_COLOR := Color(1.0, 0.9, 0.2)
const THROW_COLOR := Color(1.0, 0.55, 0.15)
const TARGET_COLOR := Color(1.0, 0.25, 0.25)

var active := false

var _camera: Camera3D
var _markers: Node3D
var _return_camera: Camera3D
var _moving_target: MovingTarget
var _moving_marker: Node3D
var _pulse_tween: Tween
var _ring_markers: Array[Dictionary] = []
var _ring_field: RingField


func _ready() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.08, 0.12, 0.16)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.9, 0.9, 0.9)
	environment.ambient_light_energy = 0.7

	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = VIEW_SIZE
	_camera.far = 400.0
	_camera.environment = environment
	_camera.transform = Transform3D(Basis.looking_at(Vector3.DOWN, Vector3(0.0, 0.0, -1.0)), Vector3(0.0, CAMERA_HEIGHT, -40.0))
	add_child(_camera)

	_markers = Node3D.new()
	_markers.visible = false
	add_child(_markers)


func _process(_delta: float) -> void:
	if not active:
		return
	if _moving_target != null and is_instance_valid(_moving_target) and _moving_marker != null:
		var flat := _moving_target.position_at(_moving_target.clock)
		_moving_marker.position = Vector3(flat.x, 0.0, flat.y)
	if _ring_field != null and is_instance_valid(_ring_field):
		for entry in _ring_markers:
			var ring: RingData = entry["ring"]
			var node: Node3D = entry["node"]
			node.visible = not ring.collected
			node.position.x = ring.x_at(_ring_field.clock)


func show_view(context: ThrowContext, contest_type: int, slot: Vector2, color: Color, last_result: ThrowResult, return_camera: Camera3D) -> void:
	_return_camera = return_camera
	_clear_markers()

	match contest_type:
		GameTypes.ContestType.TARGET_PRACTICE:
			_add_target(context.bullseye_center, "TARGET", 3.0)
		GameTypes.ContestType.MOVING_TARGET:
			_moving_target = context.moving_target
			if _moving_target != null:
				_moving_marker = _add_target(Vector2.ZERO, "MOVING TARGET", 3.4)
		GameTypes.ContestType.RING_TOSS:
			_add_rings(context)
		_:
			for distance in [20.0, 40.0, 60.0, 80.0]:
				_add_distance_ring(slot, distance)

	if last_result != null:
		_add_last_throw(last_result)
	_add_slot_marker(slot, color)

	_markers.visible = true
	_camera.make_current()
	active = true


func hide_view() -> void:
	active = false
	_markers.visible = false
	if is_instance_valid(_return_camera):
		_return_camera.make_current()


func _clear_markers() -> void:
	if _pulse_tween != null and _pulse_tween.is_valid():
		_pulse_tween.kill()
	for child in _markers.get_children():
		_markers.remove_child(child)
		child.queue_free()
	_moving_target = null
	_moving_marker = null
	_ring_markers.clear()
	_ring_field = null


## Every ring still in play, coloured by size and labelled with its points. Moving rings follow their hoop.
func _add_rings(context: ThrowContext) -> void:
	_ring_field = context.ring_field
	for ring in context.rings:
		var group := Node3D.new()
		group.position = Vector3(ring.x_at(_ring_field.clock if _ring_field != null else 0.0), 0.0, ring.z)
		_markers.add_child(group)
		var display_radius := maxf(ring.radius * 1.3, 2.2)
		_attach_ring(group, display_radius, 0.7, ring.color())
		var label := _make_label(str(ring.points), ring.color())
		label.font_size = 90
		label.position = Vector3(0.0, MARKER_HEIGHT, 0.0)
		group.add_child(label)
		_ring_markers.append({"ring": ring, "node": group})
		group.visible = not ring.collected


func _add_slot_marker(slot: Vector2, color: Color) -> void:
	_add_disc(slot, 2.6, color.lightened(0.2), 0.9)
	_add_ring(slot, 5.0, 0.5, YOU_COLOR)
	_add_label("YOU", Vector3(slot.x + 9.0, MARKER_HEIGHT, slot.y), YOU_COLOR)


## Returns the group holding the marker so a moving target can move it.
func _add_target(center: Vector2, text: String, radius: float) -> Node3D:
	var group := Node3D.new()
	group.position = Vector3(center.x, 0.0, center.y)
	_markers.add_child(group)
	_attach_ring(group, radius, 0.6, TARGET_COLOR)
	var halo := _attach_ring(group, radius * 1.9, 0.5, Color(TARGET_COLOR.r, TARGET_COLOR.g, TARGET_COLOR.b, 0.7))
	_attach_label(group, text, Vector3(0.0, MARKER_HEIGHT, -radius * 2.8), TARGET_COLOR)

	if _pulse_tween == null or not _pulse_tween.is_valid():
		_pulse_tween = create_tween().set_loops()
		_pulse_tween.tween_property(halo, "scale", Vector3(1.35, 1.0, 1.35), 0.8)
		_pulse_tween.tween_property(halo, "scale", Vector3.ONE, 0.8)
	return group


func _add_distance_ring(slot: Vector2, distance: float) -> void:
	_add_ring(slot, distance, 0.25, Color(1.0, 1.0, 1.0, 0.5))
	_add_label("%d m" % int(distance), Vector3(slot.x + 4.0, MARKER_HEIGHT, slot.y - distance - 1.5), Color(1.0, 1.0, 1.0, 0.8))


func _add_last_throw(result: ThrowResult) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var previous := Vector2(result.samples[0].x, result.samples[0].z)
	for i in range(6, result.samples.size(), 6):
		var current := Vector2(result.samples[i].x, result.samples[i].z)
		var along := current - previous
		if along.length() < 0.2:
			continue
		var side := Vector2(-along.y, along.x).normalized() * 0.45
		var a := Vector3(previous.x - side.x, MARKER_HEIGHT, previous.y - side.y)
		var b := Vector3(previous.x + side.x, MARKER_HEIGHT, previous.y + side.y)
		var c := Vector3(current.x + side.x, MARKER_HEIGHT, current.y + side.y)
		var d := Vector3(current.x - side.x, MARKER_HEIGHT, current.y - side.y)
		for corner in [a, b, c, a, c, d]:
			surface.add_vertex(corner)
		previous = current
	var path := MeshInstance3D.new()
	path.mesh = surface.commit()
	path.material_override = _marker_material(THROW_COLOR)
	_markers.add_child(path)

	for event: Dictionary in result.events:
		if int(event["type"]) == ThrowResult.EventType.RING:
			continue
		var at: Vector3 = event["position"]
		var is_end := int(event["type"]) != ThrowResult.EventType.BOUNCE
		_add_disc(Vector2(at.x, at.z), 1.7 if is_end else 0.9, TARGET_COLOR if is_end else Color.WHITE, 1.0)
	var end := result.end_position
	_add_label("LAST THROW  %.1f m" % result.distance, Vector3(end.x, MARKER_HEIGHT, end.z - 4.0), THROW_COLOR)


func _add_disc(center: Vector2, radius: float, color: Color, alpha: float) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = 0.2
	mesh.radial_segments = 24
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = _marker_material(Color(color.r, color.g, color.b, alpha))
	instance.position = Vector3(center.x, MARKER_HEIGHT, center.y)
	_markers.add_child(instance)


func _add_ring(center: Vector2, radius: float, thickness: float, color: Color) -> void:
	var holder := Node3D.new()
	holder.position = Vector3(center.x, 0.0, center.y)
	_markers.add_child(holder)
	_attach_ring(holder, radius, thickness, color)


func _attach_ring(parent: Node3D, radius: float, thickness: float, color: Color) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.outer_radius = radius
	mesh.inner_radius = maxf(radius - thickness, 0.05)
	mesh.rings = 48
	mesh.ring_segments = 6
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = _marker_material(color)
	instance.position.y = MARKER_HEIGHT
	parent.add_child(instance)
	return instance


func _add_label(text: String, at: Vector3, color: Color) -> void:
	var label := _make_label(text, color)
	label.position = at
	_markers.add_child(label)


func _attach_label(parent: Node3D, text: String, at: Vector3, color: Color) -> void:
	var label := _make_label(text, color)
	label.position = at
	parent.add_child(label)


func _make_label(text: String, color: Color) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font_size = 64
	label.pixel_size = 0.05
	label.modulate = color
	label.outline_size = 16
	label.no_depth_test = true
	label.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	return label


func _marker_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = color
	material.no_depth_test = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material
