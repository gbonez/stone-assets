class_name LakeWater
extends MeshInstance3D
## Flat water plane with the wave shader. Large enough to cover the whole lake with margin.


func _ready() -> void:
	var plane := PlaneMesh.new()
	plane.size = WorldShape.LAKE_RADII * 2.0 + Vector2(32.0, 32.0)
	plane.subdivide_width = 211
	plane.subdivide_depth = 271
	mesh = plane

	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/water.gdshader")
	material_override = material

	position = Vector3(WorldShape.LAKE_CENTER.x, WorldShape.WATER_LEVEL, WorldShape.LAKE_CENTER.y)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
