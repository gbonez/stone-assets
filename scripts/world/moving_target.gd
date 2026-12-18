class_name MovingTarget
extends Node3D
## A buoy with a flag drifting along a looped path. Its position is a pure function of its own clock,
## so the throw simulator can predict where it will be during a flight.

const AMPLITUDE := Vector2(11.0, 3.0)
const SPEED := 0.3
const VISUAL_SCALE := 1.7

var center := Vector2(0.0, -24.0)
var phase := 0.0
var clock := 0.0


func position_at(time: float) -> Vector2:
	return Vector2(
		center.x + AMPLITUDE.x * sin(SPEED * time + phase),
		center.y + AMPLITUDE.y * sin(2.0 * SPEED * time + phase),
	)


func _ready() -> void:
	scale = Vector3.ONE * VISUAL_SCALE
	_add_part(_cylinder(0.4, 0.5), Vector3(0.0, 0.1, 0.0), Color(0.95, 0.45, 0.1))
	_add_part(_cylinder(0.42, 0.12), Vector3(0.0, 0.18, 0.0), Color(1.0, 1.0, 1.0))
	_add_part(_cylinder(0.03, 1.4), Vector3(0.0, 1.0, 0.0), Color(0.8, 0.8, 0.8))
	var flag := BoxMesh.new()
	flag.size = Vector3(0.5, 0.3, 0.02)
	_add_part(flag, Vector3(0.27, 1.55, 0.0), Color(0.9, 0.1, 0.1))
	_update_position()


func _process(delta: float) -> void:
	clock += delta
	_update_position()


func _update_position() -> void:
	var flat := position_at(clock)
	position = Vector3(flat.x, 0.1 + sin(clock * 2.0) * 0.04, flat.y)


func _cylinder(radius: float, height: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	return mesh


func _add_part(mesh: Mesh, at: Vector3, color: Color) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.7
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	add_child(instance)
