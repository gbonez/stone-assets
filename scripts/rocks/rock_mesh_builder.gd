class_name RockMeshBuilder
extends RefCounted
## Builds a lumpy, flattened ellipsoid for a rock. Centered on the origin, sized in meters.

const LATITUDE_STEPS := 14
const LONGITUDE_STEPS := 20


static func build(data: RockData) -> ArrayMesh:
	var noise := FastNoiseLite.new()
	noise.seed = data.noise_seed
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 1.0
	noise.fractal_octaves = 3

	var half := data.dimensions * 0.5
	var rows := LATITUDE_STEPS + 1
	var positions: Array[Vector3] = []
	positions.resize(rows * LONGITUDE_STEPS)
	for i in range(rows):
		var theta := PI * float(i) / float(LATITUDE_STEPS)
		for j in range(LONGITUDE_STEPS):
			var phi := TAU * float(j) / float(LONGITUDE_STEPS)
			var direction := Vector3(sin(theta) * cos(phi), cos(theta), sin(theta) * sin(phi))
			var point := direction * (1.0 + data.lumpiness * noise.get_noise_3dv(direction * 1.7))
			if point.y < 0.0:
				point.y *= 0.8
			positions[i * LONGITUDE_STEPS + j] = Vector3(point.x * half.x, point.y * half.y, point.z * half.z)

	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(rows):
		for j in range(LONGITUDE_STEPS + 1):
			var wrapped := j % LONGITUDE_STEPS
			surface.set_normal(_normal_at(positions, i, wrapped, rows))
			surface.set_uv(Vector2(float(j) / float(LONGITUDE_STEPS), float(i) / float(LATITUDE_STEPS)))
			surface.add_vertex(positions[i * LONGITUDE_STEPS + wrapped])

	# Clockwise seen from outside, which is the front face in Godot.
	var row_stride := LONGITUDE_STEPS + 1
	for i in range(LATITUDE_STEPS):
		for j in range(LONGITUDE_STEPS):
			var a := i * row_stride + j
			var b := a + 1
			var c := a + row_stride
			var d := c + 1
			surface.add_index(a)
			surface.add_index(c)
			surface.add_index(b)
			surface.add_index(b)
			surface.add_index(c)
			surface.add_index(d)
	return surface.commit()


static func _normal_at(positions: Array[Vector3], row: int, column: int, rows: int) -> Vector3:
	if row == 0:
		return Vector3.UP
	if row == rows - 1:
		return Vector3.DOWN
	var west := positions[row * LONGITUDE_STEPS + posmod(column - 1, LONGITUDE_STEPS)]
	var east := positions[row * LONGITUDE_STEPS + (column + 1) % LONGITUDE_STEPS]
	var north := positions[(row - 1) * LONGITUDE_STEPS + column]
	var south := positions[(row + 1) * LONGITUDE_STEPS + column]
	return (east - west).cross(south - north).normalized()
