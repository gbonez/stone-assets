class_name RockPainter
extends RefCounted
## Finds which UV point of a rock a ray hits, and stamps brush dabs into the rock's paint image.
## Works in "unit rock" space (rock scaled so its longest side is 1) to keep the triangle math well-conditioned.

var _vertices := PackedVector3Array()
var _uvs := PackedVector2Array()
var _indices := PackedInt32Array()
var _unit_scale := 1.0


func _init(mesh: ArrayMesh, largest_dimension: float) -> void:
	var arrays := mesh.surface_get_arrays(0)
	_vertices = arrays[Mesh.ARRAY_VERTEX]
	_uvs = arrays[Mesh.ARRAY_TEX_UV]
	_indices = arrays[Mesh.ARRAY_INDEX]
	_unit_scale = 1.0 / largest_dimension
	for i in range(_vertices.size()):
		_vertices[i] *= _unit_scale


## The ray is in the rock's local space (meters). Returns Vector2(-1, -1) when it misses.
func pick_uv(local_origin: Vector3, local_direction: Vector3) -> Vector2:
	var origin := local_origin * _unit_scale
	var direction := local_direction.normalized()
	var best_distance := INF
	var best_uv := Vector2(-1.0, -1.0)
	for t in range(0, _indices.size(), 3):
		var ia := _indices[t]
		var ib := _indices[t + 1]
		var ic := _indices[t + 2]
		var hit: Variant = Geometry3D.ray_intersects_triangle(origin, direction, _vertices[ia], _vertices[ib], _vertices[ic])
		if hit == null:
			continue
		var point: Vector3 = hit
		var distance := origin.distance_squared_to(point)
		if distance < best_distance:
			best_distance = distance
			var weights := _barycentric(point, _vertices[ia], _vertices[ib], _vertices[ic])
			best_uv = _uvs[ia] * weights.x + _uvs[ib] * weights.y + _uvs[ic] * weights.z
	return best_uv


static func stamp(image: Image, uv: Vector2, color: Color, radius: float) -> void:
	var width := image.get_width()
	var height := image.get_height()
	var center := Vector2(uv.x * float(width), uv.y * float(height))
	var reach := radius + 2.0
	for y in range(maxi(floori(center.y - reach), 0), mini(ceili(center.y + reach), height - 1) + 1):
		for x in range(floori(center.x - reach), ceili(center.x + reach) + 1):
			var distance := Vector2(float(x) + 0.5 - center.x, float(y) + 0.5 - center.y).length()
			var px := posmod(x, width)
			var existing := image.get_pixel(px, y)
			var strength := clampf(radius - distance, 0.0, 1.0)
			if strength > 0.0:
				var rgb := Vector3(color.r, color.g, color.b)
				if existing.a > 0.0:
					rgb = Vector3(existing.r, existing.g, existing.b).lerp(rgb, strength)
				image.set_pixel(px, y, Color(rgb.x, rgb.y, rgb.z, maxf(existing.a, strength)))
			elif distance <= radius + 1.5 and existing.a == 0.0:
				# Keeps the edge from darkening when the texture is filtered.
				image.set_pixel(px, y, Color(color.r, color.g, color.b, 0.0))


static func _barycentric(p: Vector3, a: Vector3, b: Vector3, c: Vector3) -> Vector3:
	var v0 := b - a
	var v1 := c - a
	var v2 := p - a
	var d00 := v0.dot(v0)
	var d01 := v0.dot(v1)
	var d11 := v1.dot(v1)
	var d20 := v2.dot(v0)
	var d21 := v2.dot(v1)
	var denominator := d00 * d11 - d01 * d01
	if absf(denominator) < 1e-12:
		return Vector3(1.0, 0.0, 0.0)
	var v := (d11 * d20 - d01 * d21) / denominator
	var w := (d00 * d21 - d01 * d20) / denominator
	return Vector3(1.0 - v - w, v, w)
