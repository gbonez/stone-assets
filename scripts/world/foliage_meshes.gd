class_name FoliageMeshes
extends RefCounted
## Low-poly, flat-shaded meshes for the clearing's plants and stones. Each is built once and shared by
## MultiMesh batches. Vertex colours carry the shading; instances can tint them further.

static var _cache := {}


static func grass_tuft() -> ArrayMesh:
	return _cached("grass", _build_grass)


static func bush() -> ArrayMesh:
	return _cached("bush", _build_bush)


static func fern() -> ArrayMesh:
	return _cached("fern", _build_fern)


static func flower(petals: Color) -> ArrayMesh:
	return _cached("flower%s" % petals.to_html(), _build_flower.bind(petals))


static func mushroom(cap: Color) -> ArrayMesh:
	return _cached("mushroom%s" % cap.to_html(), _build_mushroom.bind(cap))


static func rock() -> ArrayMesh:
	return _cached("rock", _build_rock)


static func _cached(key: String, builder: Callable) -> ArrayMesh:
	if not _cache.has(key):
		_cache[key] = builder.call()
	return _cache[key]


## Seven blades fanned out from one point, dark at the root and light at the tip.
static func _build_grass() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var surface := _begin()
	for i in range(7):
		var angle := TAU * float(i) / 7.0 + rng.randf_range(-0.3, 0.3)
		var direction := Vector3(cos(angle), 0.0, sin(angle))
		var side := Vector3(-direction.z, 0.0, direction.x)
		var height := rng.randf_range(0.3, 0.52)
		var lean := rng.randf_range(0.1, 0.4) * height
		var base := direction * rng.randf_range(0.0, 0.05)
		var half_width := 0.03
		var left := base - side * half_width
		var right := base + side * half_width
		var mid := base + direction * lean * 0.3 + Vector3.UP * height * 0.55
		var tip := base + direction * lean + Vector3.UP * height
		_vertex(surface, left, 0.4)
		_vertex(surface, right, 0.4)
		_vertex(surface, mid - side * half_width * 0.6, 0.75)
		_vertex(surface, right, 0.4)
		_vertex(surface, mid + side * half_width * 0.6, 0.75)
		_vertex(surface, mid - side * half_width * 0.6, 0.75)
		_vertex(surface, mid - side * half_width * 0.6, 0.75)
		_vertex(surface, mid + side * half_width * 0.6, 0.75)
		_vertex(surface, tip, 1.0)
	return _commit(surface)


## A lumpy cluster of faceted blobs, each a slightly different green.
static func _build_bush() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 33
	var surface := _begin()
	var sphere := SphereMesh.new()
	sphere.radial_segments = 7
	sphere.rings = 4
	sphere.radius = 1.0
	sphere.height = 2.0
	var faces := sphere.get_faces()
	for blob in range(6):
		var radius := rng.randf_range(0.28, 0.46)
		var center := Vector3(rng.randf_range(-0.32, 0.32), radius * 0.75 + rng.randf_range(0.0, 0.18), rng.randf_range(-0.32, 0.32))
		if blob == 0:
			center = Vector3(0.0, 0.42, 0.0)
			radius = 0.5
		var tint := rng.randf_range(0.75, 1.15)
		var color := Color(0.32 * tint, 0.55 * tint, 0.2 * tint)
		for i in range(0, faces.size(), 3):
			var a := center + faces[i] * radius * Vector3(1.0, 0.8, 1.0)
			var b := center + faces[i + 1] * radius * Vector3(1.0, 0.8, 1.0)
			var c := center + faces[i + 2] * radius * Vector3(1.0, 0.8, 1.0)
			var shade := 0.7 + 0.5 * clampf(((a.y + b.y + c.y) / 3.0) / 0.9, 0.0, 1.0)
			surface.set_smooth_group(-1)
			surface.set_color(color * shade)
			surface.add_vertex(a)
			surface.set_color(color * shade)
			surface.add_vertex(b)
			surface.set_color(color * shade)
			surface.add_vertex(c)
	surface.generate_normals()
	return surface.commit()


## Eight curved fronds, widest near the middle.
static func _build_fern() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 44
	var surface := _begin()
	var steps := 5
	for frond in range(8):
		var angle := TAU * float(frond) / 8.0 + rng.randf_range(-0.2, 0.2)
		var direction := Vector3(cos(angle), 0.0, sin(angle))
		var side := Vector3(-direction.z, 0.0, direction.x)
		var reach := rng.randf_range(0.4, 0.6)
		var rise := rng.randf_range(0.22, 0.38)
		var previous_left := Vector3.ZERO
		var previous_right := Vector3.ZERO
		for step in range(steps + 1):
			var t := float(step) / float(steps)
			var center := direction * reach * t + Vector3.UP * (rise * sin(t * PI * 0.75))
			var width := 0.07 * sin(t * PI * 0.9 + 0.2) + 0.008
			var left := center - side * width
			var right := center + side * width
			if step > 0:
				var shade := 0.55 + 0.45 * t
				_vertex(surface, previous_left, shade - 0.1)
				_vertex(surface, previous_right, shade - 0.1)
				_vertex(surface, left, shade)
				_vertex(surface, previous_right, shade - 0.1)
				_vertex(surface, right, shade)
				_vertex(surface, left, shade)
			previous_left = left
			previous_right = right
	return _commit(surface)


## A thin green stem topped with a six-petalled head and a yellow centre.
static func _build_flower(petals: Color) -> ArrayMesh:
	var surface := _begin()
	var stem_color := Color(0.25, 0.5, 0.15)
	var height := 0.32
	for angle in [0.0, PI * 0.5]:
		var side := Vector3(cos(angle), 0.0, sin(angle)) * 0.008
		surface.set_color(stem_color * 0.7)
		surface.add_vertex(-side)
		surface.set_color(stem_color * 0.7)
		surface.add_vertex(side)
		surface.set_color(stem_color)
		surface.add_vertex(Vector3(0.0, height, 0.0) + side * 0.5)
		surface.set_color(stem_color * 0.7)
		surface.add_vertex(-side)
		surface.set_color(stem_color)
		surface.add_vertex(Vector3(0.0, height, 0.0) + side * 0.5)
		surface.set_color(stem_color)
		surface.add_vertex(Vector3(0.0, height, 0.0) - side * 0.5)
	var head := Vector3(0.0, height, 0.0)
	for i in range(6):
		var a0 := TAU * float(i) / 6.0
		var a1 := TAU * float(i + 1) / 6.0
		var p0 := head + Vector3(cos(a0), 0.25, sin(a0)) * 0.06
		var p1 := head + Vector3(cos(a1), 0.25, sin(a1)) * 0.06
		for point in [head + Vector3(0.0, 0.015, 0.0), p0, p1]:
			surface.set_color(Color(1.0, 0.85, 0.2) if point == head + Vector3(0.0, 0.015, 0.0) else petals)
			surface.add_vertex(point)
	return _commit(surface)


static func _build_mushroom(cap: Color) -> ArrayMesh:
	var surface := _begin()
	var stem_color := Color(0.9, 0.86, 0.75)
	var segments := 6
	for i in range(segments):
		var a0 := TAU * float(i) / float(segments)
		var a1 := TAU * float(i + 1) / float(segments)
		var b0 := Vector3(cos(a0), 0.0, sin(a0)) * 0.03
		var b1 := Vector3(cos(a1), 0.0, sin(a1)) * 0.03
		var t0 := b0 + Vector3.UP * 0.09
		var t1 := b1 + Vector3.UP * 0.09
		for point in [b0, b1, t1, b0, t1, t0]:
			surface.set_color(stem_color * (0.8 if point.y < 0.01 else 1.0))
			surface.add_vertex(point)
	var rings := 3
	for ring in range(rings):
		var phi0 := PI * 0.5 * float(ring) / float(rings)
		var phi1 := PI * 0.5 * float(ring + 1) / float(rings)
		for i in range(segments):
			var a0 := TAU * float(i) / float(segments)
			var a1 := TAU * float(i + 1) / float(segments)
			var p00 := _cap_point(a0, phi0)
			var p10 := _cap_point(a1, phi0)
			var p01 := _cap_point(a0, phi1)
			var p11 := _cap_point(a1, phi1)
			for point in [p00, p10, p11, p00, p11, p01]:
				surface.set_color(cap * (0.75 + 0.35 * point.y / 0.07))
				surface.add_vertex(point)
	surface.generate_normals()
	return surface.commit()


static func _cap_point(angle: float, phi: float) -> Vector3:
	return Vector3(cos(angle) * cos(phi) * 0.085, 0.085 + sin(phi) * 0.065, sin(angle) * cos(phi) * 0.085)


static func _build_rock() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 55
	var sphere := SphereMesh.new()
	sphere.radial_segments = 7
	sphere.rings = 4
	sphere.radius = 1.0
	sphere.height = 2.0
	var faces := sphere.get_faces()
	var displaced := {}
	var surface := _begin()
	for i in range(0, faces.size(), 3):
		var triangle: Array[Vector3] = []
		for k in range(3):
			var vertex := faces[i + k]
			var key := Vector3i((vertex * 100.0).round())
			if not displaced.has(key):
				displaced[key] = rng.randf_range(0.82, 1.12)
			triangle.append(vertex * float(displaced[key]) * Vector3(1.0, 0.7, 0.9))
		var shade := 0.75 + 0.3 * clampf((triangle[0].y + triangle[1].y + triangle[2].y) / 2.0 + 0.4, 0.0, 1.0)
		surface.set_smooth_group(-1)
		for point in triangle:
			surface.set_color(Color(0.6, 0.56, 0.5) * shade)
			surface.add_vertex(point)
	surface.generate_normals()
	return surface.commit()


static func _begin() -> SurfaceTool:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	return surface


static func _vertex(surface: SurfaceTool, at: Vector3, brightness: float) -> void:
	surface.set_color(Color(brightness, brightness, brightness))
	surface.add_vertex(at)


static func _commit(surface: SurfaceTool) -> ArrayMesh:
	surface.generate_normals()
	return surface.commit()
