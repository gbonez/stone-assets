class_name RingField
extends Node3D
## Draws the Ring Toss hoops standing in the water and moves the small moving ones.

var clock := 0.0

var _rings: Array[RingData] = []
var _nodes := {}


func setup(rings: Array[RingData]) -> void:
	_rings = rings
	for ring in rings:
		var holder := Node3D.new()
		holder.position = Vector3(ring.x_at(0.0), ring.center_y(), ring.z)
		add_child(holder)
		_nodes[ring.id] = holder

		var mesh := TorusMesh.new()
		mesh.inner_radius = ring.radius
		mesh.outer_radius = ring.radius + 0.3
		mesh.rings = 40
		mesh.ring_segments = 8
		var material := StandardMaterial3D.new()
		material.albedo_color = ring.color()
		material.emission_enabled = true
		material.emission = ring.color()
		material.emission_energy_multiplier = 0.9
		var hoop := MeshInstance3D.new()
		hoop.mesh = mesh
		hoop.material_override = material
		hoop.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		hoop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(hoop)

		var label := Label3D.new()
		label.text = str(ring.points)
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.font_size = 96
		label.pixel_size = 0.012 * maxf(ring.radius, 1.2)
		label.outline_size = 24
		label.modulate = ring.color().lightened(0.4)
		label.position = Vector3(0.0, ring.radius + 1.3, 0.0)
		label.no_depth_test = true
		holder.add_child(label)


func _process(delta: float) -> void:
	clock += delta
	for ring in _rings:
		if ring.moves and _nodes.has(ring.id):
			var holder: Node3D = _nodes[ring.id]
			holder.position.x = ring.x_at(clock)


## Pops a ring the moment a stone passes through it.
func collect(ring_id: int) -> void:
	if not _nodes.has(ring_id):
		return
	var holder: Node3D = _nodes[ring_id]
	_nodes.erase(ring_id)
	var tween := create_tween()
	tween.tween_property(holder, "scale", Vector3.ONE * 1.5, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(holder, "scale", Vector3.ONE * 0.01, 0.2)
	tween.tween_callback(holder.queue_free)
