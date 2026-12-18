class_name TargetArrow
extends Node3D
## A big arrow floating above a target, bobbing and slowly turning, so the landing point is easy to find.

const BOB_HEIGHT := 0.6
const BOB_SECONDS := 0.9

var _body: Node3D


func _ready() -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(1.0, 0.85, 0.1)
	material.emission_enabled = true
	material.emission = Color(1.0, 0.7, 0.05)
	material.emission_energy_multiplier = 1.2
	material.roughness = 0.4

	_body = Node3D.new()
	add_child(_body)

	var tip := CylinderMesh.new()
	tip.top_radius = 1.5
	tip.bottom_radius = 0.0
	tip.height = 2.6
	tip.radial_segments = 4
	tip.rings = 1
	var tip_instance := MeshInstance3D.new()
	tip_instance.mesh = tip
	tip_instance.material_override = material
	tip_instance.position.y = 1.3
	tip_instance.rotation.y = PI * 0.25
	_body.add_child(tip_instance)

	var shaft := BoxMesh.new()
	shaft.size = Vector3(0.9, 2.6, 0.9)
	var shaft_instance := MeshInstance3D.new()
	shaft_instance.mesh = shaft
	shaft_instance.material_override = material
	shaft_instance.position.y = 3.9
	_body.add_child(shaft_instance)

	var bob := create_tween().set_loops()
	bob.tween_property(_body, "position:y", BOB_HEIGHT, BOB_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	bob.tween_property(_body, "position:y", 0.0, BOB_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _process(delta: float) -> void:
	_body.rotate_y(delta * 1.4)
