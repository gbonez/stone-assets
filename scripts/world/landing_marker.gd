class_name LandingMarker
extends Node3D
## A tall flag and a flat ring marking the spot to land on.

const RING_RADIUS := 1.2


func setup(spot: Vector2) -> void:
	position = Vector3(spot.x, WorldShape.height_at(spot.x, spot.y), spot.y)

	var pole := CylinderMesh.new()
	pole.top_radius = 0.04
	pole.bottom_radius = 0.04
	pole.height = 3.0
	_add(pole, Vector3(0.0, 1.5, 0.0), Color(0.9, 0.9, 0.9))

	var flag := BoxMesh.new()
	flag.size = Vector3(0.9, 0.5, 0.02)
	_add(flag, Vector3(0.47, 2.7, 0.0), Color(1.0, 0.85, 0.1))

	var ring := TorusMesh.new()
	ring.inner_radius = RING_RADIUS - 0.08
	ring.outer_radius = RING_RADIUS
	_add(ring, Vector3(0.0, 0.08, 0.0), Color(1.0, 0.85, 0.1))


func _add(mesh: Mesh, at: Vector3, color: Color) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	add_child(instance)
