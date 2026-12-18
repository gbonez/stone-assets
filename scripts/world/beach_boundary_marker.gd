@tool
class_name BeachBoundaryMarker
extends Node3D
## Editor-only representation of the beach wall. Its transform controls the runtime wall.


func _enter_tree() -> void:
	if Engine.is_editor_hint() and get_node_or_null("EditorBoundaryFill") == null:
		_build_editor_visual()


func world_polygon(points: PackedVector2Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	for point in points:
		var transformed := global_transform * Vector3(point.x, 0.0, point.y)
		result.append(Vector2(transformed.x, transformed.z))
	return result


func _build_editor_visual() -> void:
	var fill := StandardMaterial3D.new()
	fill.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fill.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fill.albedo_color = Color(0.1, 0.55, 1.0, 0.13)
	fill.cull_mode = BaseMaterial3D.CULL_DISABLED
	var lines := StandardMaterial3D.new()
	lines.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lines.albedo_color = Color(0.1, 0.65, 1.0, 1.0)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var outline := ImmediateMesh.new()
	outline.surface_begin(Mesh.PRIMITIVE_LINES, lines)
	var polygon := WorldShape.boundary_polygon()
	for i in range(polygon.size()):
		var a := polygon[i]
		var b := polygon[(i + 1) % polygon.size()]
		var low_a := Vector3(a.x, PlayBoundary.WALL_BASE_Y, a.y)
		var low_b := Vector3(b.x, PlayBoundary.WALL_BASE_Y, b.y)
		var high_a := low_a + Vector3.UP * PlayBoundary.WALL_HEIGHT
		var high_b := low_b + Vector3.UP * PlayBoundary.WALL_HEIGHT
		for vertex in [low_a, low_b, high_b, low_a, high_b, high_a]:
			surface.add_vertex(vertex)
		for vertex in [low_a, low_b, high_a, high_b, low_a, high_a]:
			outline.surface_add_vertex(vertex)
	outline.surface_end()
	var faces := MeshInstance3D.new()
	faces.name = "EditorBoundaryFill"
	faces.mesh = surface.commit()
	faces.material_override = fill
	faces.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(faces)
	var edges := MeshInstance3D.new()
	edges.name = "EditorBoundaryOutline"
	edges.mesh = outline
	edges.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(edges)
