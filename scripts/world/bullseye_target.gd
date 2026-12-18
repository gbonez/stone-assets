class_name BullseyeTarget
extends MeshInstance3D
## Transparent bullseye on the water. The center is what players aim for.

const RADIUS := 2.5


func setup(center: Vector2) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(RADIUS * 2.0, RADIUS * 2.0)
	mesh = plane
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/bullseye.gdshader")
	material.render_priority = 1
	material_override = material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	position = Vector3(center.x, WorldShape.WATER_LEVEL + 0.1, center.y)
