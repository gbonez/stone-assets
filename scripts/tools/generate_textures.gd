extends SceneTree
## Writes the tileable wood, stone, rug, bark and ground textures in assets/textures.
## Run once (the PNGs are kept in the project, so you only run it to regenerate them):
##   godot --headless --path <project-directory> --script res://scripts/tools/generate_textures.gd
## then import them with: godot --headless --path <project-directory> --import

const OUT_DIR := "res://assets/textures/"
const SIZE := 512


func _initialize() -> void:
	call_deferred("_generate")


func _generate() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	_logs()
	_planks()
	_shingles()
	_stone()
	_bark()
	_rug()
	_ground()
	print("Textures written to ", OUT_DIR)
	quit()


func _grain_image(noise_seed: int, frequency: float, wide: int, tall: int) -> Image:
	var noise := FastNoiseLite.new()
	noise.seed = noise_seed
	noise.frequency = frequency
	noise.fractal_octaves = 3
	return noise.get_seamless_image(wide, tall, false, false, 0.1, true)


## Samples a narrow seamless image stretched along x, so wood grain runs along a board.
func _sample_x(image: Image, x: float, y: int, stretch_x: float) -> float:
	var width := image.get_width()
	var fx := x / stretch_x
	var x0 := int(floor(fx))
	var t := fx - float(x0)
	var row := posmod(y, image.get_height())
	var a := image.get_pixel(posmod(x0, width), row).r
	var b := image.get_pixel(posmod(x0 + 1, width), row).r
	return lerpf(a, b, t)


## The same for features that run along y (bark furrows).
func _sample_y(image: Image, x: int, y: float, stretch_y: float) -> float:
	var height := image.get_height()
	var fy := y / stretch_y
	var y0 := int(floor(fy))
	var t := fy - float(y0)
	var column := posmod(x, image.get_width())
	var a := image.get_pixel(column, posmod(y0, height)).r
	var b := image.get_pixel(column, posmod(y0 + 1, height)).r
	return lerpf(a, b, t)


func _logs() -> void:
	var rows := 4
	var row_height := SIZE / rows
	var grain := _grain_image(11, 0.06, SIZE / 8, SIZE)
	var fine := _grain_image(12, 0.16, SIZE / 8, SIZE)
	var blotch := _grain_image(13, 0.02, SIZE / 8, SIZE)
	var albedo := Image.create(SIZE, SIZE, false, Image.FORMAT_RGB8)
	var heights := PackedFloat32Array()
	heights.resize(SIZE * SIZE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for row in range(rows):
		var tone := rng.randf_range(0.9, 1.1)
		var shift := rng.randf_range(0.0, 400.0)
		var knot_x := rng.randf_range(60.0, 450.0)
		var knot_y := rng.randf_range(0.35, 0.65)
		for local_y in range(row_height):
			var y := row * row_height + local_y
			var v := (float(local_y) + 0.5) / float(row_height)
			var profile := sqrt(maxf(sin(v * PI), 0.0))
			for x in range(SIZE):
				var g := _sample_x(grain, float(x) + shift, y, 8.0)
				var f := _sample_x(fine, float(x) + shift * 0.5, y, 8.0)
				var b := _sample_x(blotch, float(x) + shift, y, 8.0)
				var streak := (g - 0.5) * 0.7 + (f - 0.5) * 0.3
				var light := 0.28 + 0.72 * profile
				var knot := 0.0
				var dx := (float(x) - knot_x) * 0.5
				var dy := (v - knot_y) * float(row_height)
				var knot_distance := sqrt(dx * dx + dy * dy)
				if knot_distance < 14.0:
					knot = 1.0 - knot_distance / 14.0
					knot = knot * knot
				var shade := tone * light * (1.0 + streak * 0.55) * (0.9 + 0.2 * b) * (1.0 - knot * 0.45)
				var color := Color(0.70, 0.47, 0.26) * shade
				albedo.set_pixel(x, y, Color(color.r, color.g, color.b))
				heights[y * SIZE + x] = profile * 0.85 + streak * 0.06 - knot * 0.15
	_save(albedo, "wood_logs_albedo.png")
	_save(_normals(heights, 5.0), "wood_logs_normal.png")


func _planks() -> void:
	var boards := 8
	var board_height := SIZE / boards
	var grain := _grain_image(21, 0.08, SIZE / 8, SIZE)
	var fine := _grain_image(22, 0.2, SIZE / 8, SIZE)
	var albedo := Image.create(SIZE, SIZE, false, Image.FORMAT_RGB8)
	var heights := PackedFloat32Array()
	heights.resize(SIZE * SIZE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for board in range(boards):
		var tone := rng.randf_range(0.82, 1.12)
		var shift := rng.randf_range(0.0, 400.0)
		var joint_x := rng.randi_range(40, SIZE - 40)
		var nailed := rng.randi_range(0, 1) == 0
		for local_y in range(board_height):
			var y := board * board_height + local_y
			var gap := local_y < 3 or local_y >= board_height - 2
			for x in range(SIZE):
				var g := _sample_x(grain, float(x) + shift, y, 8.0)
				var f := _sample_x(fine, float(x) + shift, y, 8.0)
				var streak := (g - 0.5) * 0.8 + (f - 0.5) * 0.35
				var shade := tone * (1.0 + streak * 0.5)
				var height := 0.7 + streak * 0.08
				if gap or absi(x - joint_x) < 2:
					shade *= 0.22
					height = 0.0
				elif local_y < 7:
					shade *= 0.85
					height = 0.5
				if nailed and (absi(x - 22) < 3 or absi(x - SIZE + 22) < 3) and absi(local_y - board_height / 2) < 3:
					shade *= 0.35
					height = 0.2
				var color := Color(0.68, 0.48, 0.28) * shade
				albedo.set_pixel(x, y, Color(color.r, color.g, color.b))
				heights[y * SIZE + x] = height
	_save(albedo, "wood_planks_albedo.png")
	_save(_normals(heights, 3.0), "wood_planks_normal.png")


func _shingles() -> void:
	var rows := 8
	var row_height := SIZE / rows
	var shingle_width := 64
	var grain := _grain_image(31, 0.08, SIZE / 8, SIZE)
	var albedo := Image.create(SIZE, SIZE, false, Image.FORMAT_RGB8)
	var heights := PackedFloat32Array()
	heights.resize(SIZE * SIZE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for row in range(rows):
		var offset := 0 if row % 2 == 0 else shingle_width / 2
		var tones: Array[float] = []
		for i in range(SIZE / shingle_width + 1):
			tones.append(rng.randf_range(0.75, 1.15))
		for local_y in range(row_height):
			var y := row * row_height + local_y
			var down := float(local_y) / float(row_height)
			for x in range(SIZE):
				var shifted := posmod(x + offset, SIZE)
				var index := shifted / shingle_width
				var local_x := shifted % shingle_width
				var g := _sample_x(grain, float(x), y, 8.0)
				var shade := tones[index] * (0.75 + 0.35 * down) * (1.0 + (g - 0.5) * 0.4)
				var height := 0.25 + 0.75 * down
				if local_x < 2 or local_x >= shingle_width - 1 or local_y < 2:
					shade *= 0.3
					height = 0.0
				var color := Color(0.50, 0.34, 0.20) * shade
				albedo.set_pixel(x, y, Color(color.r, color.g, color.b))
				heights[y * SIZE + x] = height
	_save(albedo, "wood_shingles_albedo.png")
	_save(_normals(heights, 4.0), "wood_shingles_normal.png")


func _stone() -> void:
	var rows := 8
	var row_height := SIZE / rows
	var blotch := _grain_image(41, 0.05, SIZE, SIZE)
	var fine := _grain_image(42, 0.2, SIZE, SIZE)
	var albedo := Image.create(SIZE, SIZE, false, Image.FORMAT_RGB8)
	var heights := PackedFloat32Array()
	heights.resize(SIZE * SIZE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	for row in range(rows):
		var cuts: Array[int] = [0]
		while cuts[cuts.size() - 1] < SIZE:
			cuts.append(mini(cuts[cuts.size() - 1] + rng.randi_range(70, 150), SIZE))
		if cuts.size() > 2 and cuts[cuts.size() - 1] - cuts[cuts.size() - 2] < 50:
			cuts.remove_at(cuts.size() - 2)
		var tones: Array[Color] = []
		for i in range(cuts.size() - 1):
			var warm := rng.randf_range(-0.04, 0.05)
			var value := rng.randf_range(0.75, 1.1)
			tones.append(Color(0.52 + warm, 0.48, 0.45 - warm) * value)
		for local_y in range(row_height):
			var y := row * row_height + local_y
			for x in range(SIZE):
				var stone_index := 0
				while stone_index < cuts.size() - 2 and x >= cuts[stone_index + 1]:
					stone_index += 1
				var left := x - cuts[stone_index]
				var right := cuts[stone_index + 1] - x
				var edge := mini(mini(left, right), mini(local_y, row_height - 1 - local_y))
				var b := blotch.get_pixel(x, y).r
				var f := fine.get_pixel(x, y).r
				var color := tones[stone_index] * (0.8 + 0.4 * b) * (0.92 + 0.16 * f)
				var height := clampf(float(edge) / 7.0, 0.0, 1.0) * (0.85 + 0.15 * f)
				if edge < 3:
					color = Color(0.2, 0.19, 0.18) * (0.8 + 0.4 * f)
					height = 0.0
				albedo.set_pixel(x, y, Color(color.r, color.g, color.b))
				heights[y * SIZE + x] = height
	_save(albedo, "stone_bricks_albedo.png")
	_save(_normals(heights, 4.0), "stone_bricks_normal.png")


func _bark() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 51
	noise.frequency = 0.07
	noise.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	noise.fractal_octaves = 3
	var grooves := noise.get_seamless_image(SIZE, SIZE / 4, false, false, 0.1, true)
	var fine := _grain_image(52, 0.12, SIZE, SIZE / 4)
	var albedo := Image.create(SIZE, SIZE, false, Image.FORMAT_RGB8)
	var heights := PackedFloat32Array()
	heights.resize(SIZE * SIZE)
	for y in range(SIZE):
		for x in range(SIZE):
			var g := _sample_y(grooves, x, float(y), 4.0)
			var f := _sample_y(fine, x, float(y), 4.0)
			var ridge := clampf(g * 1.3, 0.0, 1.0)
			var color := Color(0.40, 0.29, 0.20) * (0.35 + 0.85 * ridge) * (0.9 + 0.2 * f)
			albedo.set_pixel(x, y, Color(color.r, color.g, color.b))
			heights[y * SIZE + x] = ridge
	_save(albedo, "bark_albedo.png")
	_save(_normals(heights, 4.0), "bark_normal.png")


func _rug() -> void:
	var size := 256
	var image := Image.create(size, size, false, Image.FORMAT_RGB8)
	var fine := _grain_image(61, 0.3, size, size)
	var field := Color(0.55, 0.13, 0.11)
	var cream := Color(0.88, 0.78, 0.57)
	var navy := Color(0.13, 0.19, 0.36)
	var gold := Color(0.82, 0.62, 0.22)
	for y in range(size):
		for x in range(size):
			var edge := mini(mini(x, size - 1 - x), mini(y, size - 1 - y))
			var dx := absf(float(x) - 127.5)
			var dy := absf(float(y) - 127.5)
			var color := field
			if edge < 10:
				color = cream if edge % 4 < 3 else navy
			elif edge < 16:
				color = navy
			elif edge < 22:
				color = gold if (x / 8 + y / 8) % 2 == 0 else navy
			elif edge < 26:
				color = cream
			else:
				var diamond := fmod(dx + dy, 48.0)
				if diamond < 4.0:
					color = cream
				elif diamond < 10.0:
					color = navy
				elif dx + dy < 40.0:
					color = gold
			var f := fine.get_pixel(x, y).r
			color = color * (0.88 + 0.24 * f)
			image.set_pixel(x, y, Color(color.r, color.g, color.b))
	_save(image, "rug_albedo.png")


## R: fine grain, G: medium patches, B: pebble cells. Seamless; sampled by the ground shader.
func _ground() -> void:
	var fine := _grain_image(71, 0.18, SIZE, SIZE)
	var medium := _grain_image(72, 0.035, SIZE, SIZE)
	var cells_noise := FastNoiseLite.new()
	cells_noise.seed = 73
	cells_noise.noise_type = FastNoiseLite.TYPE_CELLULAR
	cells_noise.frequency = 0.045
	cells_noise.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
	var cells := cells_noise.get_seamless_image(SIZE, SIZE, false, false, 0.1, true)
	var image := Image.create(SIZE, SIZE, false, Image.FORMAT_RGB8)
	for y in range(SIZE):
		for x in range(SIZE):
			image.set_pixel(x, y, Color(fine.get_pixel(x, y).r, medium.get_pixel(x, y).r, cells.get_pixel(x, y).r))
	_save(image, "ground_detail.png")


func _normals(heights: PackedFloat32Array, strength: float) -> Image:
	var image := Image.create(SIZE, SIZE, false, Image.FORMAT_RGB8)
	for y in range(SIZE):
		for x in range(SIZE):
			var left := heights[y * SIZE + posmod(x - 1, SIZE)]
			var right := heights[y * SIZE + posmod(x + 1, SIZE)]
			var up := heights[posmod(y - 1, SIZE) * SIZE + x]
			var down := heights[posmod(y + 1, SIZE) * SIZE + x]
			var normal := Vector3((left - right) * strength, (down - up) * strength, 1.0).normalized()
			image.set_pixel(x, y, Color(normal.x * 0.5 + 0.5, normal.y * 0.5 + 0.5, normal.z * 0.5 + 0.5))
	return image


func _save(image: Image, file_name: String) -> void:
	var path := ProjectSettings.globalize_path(OUT_DIR + file_name)
	var error := image.save_png(path)
	if error != OK:
		push_error("Could not save %s: %s" % [path, error_string(error)])
	else:
		print("  wrote ", file_name)
