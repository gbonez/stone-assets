extends Node
## Rebuilds scenes/cabin_interior.tscn: a log-walled room with a stone fireplace, furniture, windows and
## usable props (fire, lamps, drawers, curtains, seats, notes). Open the result in the editor to move things.
## Run with: godot --headless --path <project-directory> res://scripts/tools/build_cabin_interior.tscn
## Running it again replaces scenes/cabin_interior.tscn, including any manual edits.

const SCENE_PATH := "res://scenes/cabin_interior.tscn"
const LOGS := preload("res://assets/textures/wood_logs_albedo.png")
const LOGS_NORMAL := preload("res://assets/textures/wood_logs_normal.png")
const PLANKS := preload("res://assets/textures/wood_planks_albedo.png")
const PLANKS_NORMAL := preload("res://assets/textures/wood_planks_normal.png")
const STONE := preload("res://assets/textures/stone_bricks_albedo.png")
const STONE_NORMAL := preload("res://assets/textures/stone_bricks_normal.png")
const RUG := preload("res://assets/textures/rug_albedo.png")
const TROPHY_MESH := preload("res://assets/trophy/base.obj")
const TROPHY_DIFFUSE := preload("res://assets/trophy/texture_diffuse.png")
const TROPHY_NORMAL := preload("res://assets/trophy/texture_normal.png")
const TROPHY_ROUGHNESS := preload("res://assets/trophy/texture_roughness.png")
const TROPHY_METALLIC := preload("res://assets/trophy/texture_metallic.png")

const HALF_W := 4.5
const HALF_D := 3.8
const WALL_H := 3.2
const RIDGE_H := 5.1
const BOOK_COLORS := [
	Color(0.55, 0.15, 0.12), Color(0.15, 0.3, 0.5), Color(0.2, 0.42, 0.25), Color(0.75, 0.6, 0.2),
	Color(0.35, 0.2, 0.4), Color(0.6, 0.35, 0.18), Color(0.8, 0.78, 0.7), Color(0.12, 0.12, 0.14),
]

var _root: Node3D
var _cache := {}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	call_deferred("_build")


func _build() -> void:
	_rng.seed = 11
	_root = Node3D.new()
	_root.name = "CabinInterior"
	_structure()
	_fireplace()
	_windows()
	_front_wall()
	_living_area()
	_bookshelf_and_trophy()
	_bedroom_corner()
	_kitchen()
	_dining_area()
	_decor()
	_collision()
	_lighting()
	_set_owners(_root, _root)

	var packed := PackedScene.new()
	var error := packed.pack(_root)
	if error != OK:
		push_error("Could not pack the cabin interior: %s" % error_string(error))
		get_tree().quit(1)
		return
	error = ResourceSaver.save(packed, SCENE_PATH)
	_root.free()
	if error != OK:
		push_error("Could not save %s: %s" % [SCENE_PATH, error_string(error)])
		get_tree().quit(1)
		return
	print("Saved ", SCENE_PATH)
	get_tree().quit()


# ---------------------------------------------------------------- structure

func _structure() -> void:
	var logs := _logs(Color(1.0, 0.86, 0.68))
	var planks := _planks(Color(0.95, 0.8, 0.6))
	var dark := _planks(Color(0.62, 0.45, 0.32))
	var shell := _node(_root, "Shell", Vector3.ZERO)

	_box(shell, "Floor", Vector3(HALF_W * 2.0 + 0.6, 0.2, HALF_D * 2.0 + 0.6), Vector3(0.0, -0.1, 0.0), planks)
	for side: float in [-1.0, 1.0]:
		_box(shell, "SideWall", Vector3(0.3, WALL_H, HALF_D * 2.0 + 0.6), Vector3(side * (HALF_W + 0.15), WALL_H * 0.5, 0.0), logs)
		_box(shell, "EndWall", Vector3(HALF_W * 2.0, WALL_H, 0.3), Vector3(0.0, WALL_H * 0.5, side * (HALF_D + 0.15)), logs)
		var gable := _node(shell, "Gable", Vector3(0.0, WALL_H, side * (HALF_D + 0.15)))
		var prism := PrismMesh.new()
		prism.size = Vector3(HALF_W * 2.0 + 0.6, RIDGE_H - WALL_H, 0.3)
		var gable_mesh := MeshInstance3D.new()
		gable_mesh.name = "Triangle"
		gable_mesh.mesh = prism
		gable_mesh.material_override = logs
		gable_mesh.position = Vector3(0.0, (RIDGE_H - WALL_H) * 0.5, 0.0)
		gable.add_child(gable_mesh)

	var rise := RIDGE_H - WALL_H
	var run := HALF_W + 0.3
	var slope := rad_to_deg(atan2(rise, run))
	var length := sqrt(run * run + rise * rise)
	var roof := _node(_root, "Roof", Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		var center := Vector3(side * run * 0.5, WALL_H + rise * 0.5 - 0.03, 0.0)
		_box(roof, "Boards", Vector3(length, 0.1, HALF_D * 2.0 + 0.8), center, dark, Vector3(0.0, 0.0, -side * slope))
		var tilt := Basis.from_euler(Vector3(0.0, 0.0, deg_to_rad(-side * slope)))
		for i in range(9):
			var z := -3.6 + float(i) * 0.9
			var rafter_center := center + tilt * Vector3(0.0, -0.13, 0.0)
			rafter_center.z = z
			_box(roof, "Rafter", Vector3(length, 0.14, 0.15), rafter_center, logs, Vector3(0.0, 0.0, -side * slope))
	_box(roof, "RidgeBeam", Vector3(0.3, 0.3, HALF_D * 2.0 + 0.6), Vector3(0.0, RIDGE_H - 0.18, 0.0), logs)

	var beams := _node(_root, "Beams", Vector3.ZERO)
	for z: float in [0.0, 2.2]:
		_box(beams, "TieBeam", Vector3(HALF_W * 2.0, 0.22, 0.22), Vector3(0.0, WALL_H - 0.12, z), logs)

	var trim := _node(_root, "Wainscot", Vector3.ZERO)
	var panel := _planks(Color(0.7, 0.5, 0.36))
	_box(trim, "Back", Vector3(HALF_W * 2.0, 1.1, 0.06), Vector3(0.0, 0.55, -HALF_D + 0.03), panel)
	_box(trim, "Front", Vector3(HALF_W * 2.0, 1.1, 0.06), Vector3(0.0, 0.55, HALF_D - 0.03), panel)
	for side: float in [-1.0, 1.0]:
		_box(trim, "Side", Vector3(0.06, 1.1, HALF_D * 2.0), Vector3(side * (HALF_W - 0.03), 0.55, 0.0), panel)
		_box(trim, "SideRail", Vector3(0.09, 0.08, HALF_D * 2.0), Vector3(side * (HALF_W - 0.045), 1.12, 0.0), dark)
	_box(trim, "BackRail", Vector3(HALF_W * 2.0, 0.08, 0.09), Vector3(0.0, 1.12, -HALF_D + 0.045), dark)
	_box(trim, "FrontRail", Vector3(HALF_W * 2.0, 0.08, 0.09), Vector3(0.0, 1.12, HALF_D - 0.045), dark)


# ---------------------------------------------------------------- fireplace

func _fireplace() -> void:
	var stone := _stone(Color(1.0, 0.97, 0.94))
	var iron := _plain(Color(0.12, 0.12, 0.14), 0.5, 0.7)
	var soot := _plain(Color(0.05, 0.045, 0.04), 1.0)
	var wood := _planks(Color(0.75, 0.55, 0.38))
	var place := _node(_root, "Fireplace", Vector3(0.0, 0.0, -HALF_D))

	_box(place, "LeftPillar", Vector3(0.75, 2.3, 0.9), Vector3(-1.075, 1.15, 0.45), stone)
	_box(place, "RightPillar", Vector3(0.75, 2.3, 0.9), Vector3(1.075, 1.15, 0.45), stone)
	_box(place, "Lintel", Vector3(2.9, 0.6, 0.9), Vector3(0.0, 2.0, 0.45), stone)
	_box(place, "ChimneyBreast", Vector3(1.9, 2.8, 0.6), Vector3(0.0, 3.7, 0.3), stone)
	_box(place, "Hearth", Vector3(3.6, 0.14, 1.4), Vector3(0.0, 0.07, 0.8), stone)
	_box(place, "Mantel", Vector3(3.4, 0.16, 0.55), Vector3(0.0, 2.38, 0.73), wood)
	_box(place, "MantelBracketLeft", Vector3(0.14, 0.25, 0.4), Vector3(-1.5, 2.2, 0.68), wood)
	_box(place, "MantelBracketRight", Vector3(0.14, 0.25, 0.4), Vector3(1.5, 2.2, 0.68), wood)
	_box(place, "FireboxBack", Vector3(1.4, 1.7, 0.08), Vector3(0.0, 0.85, 0.08), soot)
	_box(place, "FireboxFloor", Vector3(1.4, 0.06, 0.85), Vector3(0.0, 0.17, 0.5), soot)

	var fire := _prop(place, "Fire", "res://scripts/world/prop_fireplace.gd", Vector3(0.0, 0.0, 0.45))
	_shape(fire, Vector3(1.4, 1.55, 0.8), Vector3(0.0, 0.92, 0.0))
	fire.set("on_prompt", "Light the fire")
	fire.set("off_prompt", "Put out the fire")
	for i in range(3):
		var log_mesh := _cyl(fire, "Log", 0.085, 0.95, Vector3(0.0, 0.28 + float(i % 2) * 0.12, -0.12 + float(i) * 0.13), _planks(Color(0.55, 0.38, 0.26)), Vector3(0.0, 90.0 - float(i) * 28.0, 90.0))
		log_mesh.name = "Log%d" % (i + 1)
	_box(fire, "Grate", Vector3(1.0, 0.05, 0.5), Vector3(0.0, 0.2, 0.0), iron)
	var embers := _box(fire, "Embers", Vector3(0.85, 0.05, 0.45), Vector3(0.0, 0.25, 0.0), _glow(Color(1.0, 0.28, 0.05), 2.0))
	var flame_names: Array[NodePath] = []
	var flame_data := [
		[Vector3(-0.24, 0.62, 0.0), 0.2, 0.7, Color(1.0, 0.35, 0.06)],
		[Vector3(0.0, 0.7, -0.05), 0.24, 0.9, Color(1.0, 0.55, 0.1)],
		[Vector3(0.26, 0.6, 0.02), 0.19, 0.65, Color(1.0, 0.4, 0.06)],
		[Vector3(0.0, 0.55, 0.1), 0.15, 0.45, Color(1.0, 0.85, 0.3)],
	]
	for i in range(flame_data.size()):
		var entry: Array = flame_data[i]
		var flame := _cyl(fire, "Flame%d" % (i + 1), entry[1], entry[2], entry[0], _glow(entry[3], 3.0), Vector3.ZERO, 0.0)
		flame_names.append(NodePath(flame.name))
	var light := OmniLight3D.new()
	light.name = "FireLight"
	light.position = Vector3(0.0, 0.8, 0.5)
	light.light_color = Color(1.0, 0.5, 0.2)
	light.light_energy = 2.4
	light.omni_range = 9.0
	fire.add_child(light)
	var sparks := CPUParticles3D.new()
	sparks.name = "Sparks"
	sparks.position = Vector3(0.0, 0.5, 0.0)
	sparks.amount = 18
	sparks.lifetime = 1.6
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	sparks.emission_box_extents = Vector3(0.4, 0.02, 0.2)
	sparks.direction = Vector3.UP
	sparks.spread = 18.0
	sparks.initial_velocity_min = 0.5
	sparks.initial_velocity_max = 1.1
	sparks.gravity = Vector3(0.0, 0.2, 0.0)
	var spark_mesh := QuadMesh.new()
	spark_mesh.size = Vector2(0.025, 0.025)
	var spark_material := StandardMaterial3D.new()
	spark_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark_material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	spark_material.albedo_color = Color(1.0, 0.7, 0.25)
	spark_mesh.material = spark_material
	sparks.mesh = spark_mesh
	fire.add_child(sparks)
	var light_paths: Array[NodePath] = [NodePath("FireLight")]
	var glow_paths: Array[NodePath] = [NodePath(embers.name)]
	fire.set("lights", light_paths)
	fire.set("glow_meshes", glow_paths)
	fire.set("flames", flame_names)
	fire.set("sparks", NodePath("Sparks"))
	fire.set("flicker_light", NodePath("FireLight"))

	# Candles on the mantel, a log stack and the poker set beside the hearth.
	var wax := _plain(Color(0.92, 0.88, 0.75), 0.6)
	for x: float in [-1.2, -0.95, 1.1]:
		_cyl(place, "Candle", 0.03, 0.18, Vector3(x, 2.55, 0.72), wax)
		_cyl(place, "CandleFlame", 0.012, 0.05, Vector3(x, 2.68, 0.72), _glow(Color(1.0, 0.8, 0.35), 3.0))
	_box(place, "ClockBase", Vector3(0.34, 0.26, 0.14), Vector3(0.45, 2.54, 0.76), wood)
	_cyl(place, "ClockFace", 0.1, 0.02, Vector3(0.45, 2.55, 0.84), _plain(Color(0.9, 0.86, 0.75)), Vector3(90.0, 0.0, 0.0))
	for row in range(3):
		for column in range(3 - row):
			_cyl(place, "FirewoodLog", 0.11, 0.55, Vector3(-2.35 + float(column) * 0.23 + float(row) * 0.115, 0.12 + float(row) * 0.2, 0.3), _planks(Color(0.6, 0.42, 0.28)), Vector3(90.0, 0.0, 0.0))
	_cyl(place, "PokerStand", 0.015, 0.8, Vector3(2.2, 0.4, 0.35), iron)
	_cyl(place, "PokerBase", 0.12, 0.03, Vector3(2.2, 0.02, 0.35), iron)
	_box(place, "PokerHook", Vector3(0.18, 0.02, 0.02), Vector3(2.12, 0.78, 0.35), iron)


# ---------------------------------------------------------------- windows

func _windows() -> void:
	var group := _node(_root, "Windows", Vector3.ZERO)
	var specs := [
		["WindowLeftBack", Vector3(-HALF_W, 1.85, -2.2), 90.0],
		["WindowLeftBed", Vector3(-HALF_W, 1.9, 1.0), 90.0],
		["WindowRightKitchen", Vector3(HALF_W, 1.8, -2.3), -90.0],
		["WindowRightDining", Vector3(HALF_W, 1.85, 1.9), -90.0],
	]
	for spec: Array in specs:
		_window(group, spec[0], spec[1], spec[2])


func _window(parent: Node3D, window_name: String, at: Vector3, yaw: float) -> void:
	var size := Vector2(1.4, 1.2)
	var half := size * 0.5
	var frame := _planks(Color(0.6, 0.43, 0.3))
	var fabric := _plain(Color(0.6, 0.27, 0.22), 1.0)
	var window := _node(parent, window_name, at, yaw)
	_box(window, "FrameTop", Vector3(size.x + 0.2, 0.1, 0.14), Vector3(0.0, half.y + 0.05, 0.05), frame)
	_box(window, "FrameBottom", Vector3(size.x + 0.2, 0.1, 0.14), Vector3(0.0, -half.y - 0.05, 0.05), frame)
	_box(window, "FrameLeft", Vector3(0.1, size.y, 0.14), Vector3(-half.x - 0.05, 0.0, 0.05), frame)
	_box(window, "FrameRight", Vector3(0.1, size.y, 0.14), Vector3(half.x + 0.05, 0.0, 0.05), frame)
	_box(window, "MullionVertical", Vector3(0.05, size.y, 0.05), Vector3(0.0, 0.0, 0.03), frame)
	_box(window, "MullionHorizontal", Vector3(size.x, 0.05, 0.05), Vector3(0.0, 0.0, 0.03), frame)
	_box(window, "Sill", Vector3(size.x + 0.34, 0.06, 0.28), Vector3(0.0, -half.y - 0.12, 0.12), frame)
	_box(window, "Glass", Vector3(size.x, size.y, 0.02), Vector3(0.0, 0.0, 0.01), _sky())

	_cyl(window, "CurtainRod", 0.02, size.x + 1.5, Vector3(0.0, half.y + 0.22, 0.17), _plain(Color(0.15, 0.12, 0.1), 0.5, 0.6), Vector3(0.0, 0.0, 90.0))
	var curtains := _prop(window, "Curtains", "res://scripts/world/prop_slider.gd", Vector3(0.0, 0.0, 0.17))
	_shape(curtains, Vector3(size.x + 0.2, size.y + 0.3, 0.2), Vector3.ZERO)
	curtains.set("idle_prompt", "Close the curtains")
	curtains.set("moved_prompt", "Open the curtains")
	var paths: Array[NodePath] = [NodePath("CurtainLeft"), NodePath("CurtainRight")]
	var offsets: Array[Vector3] = [Vector3(0.8, 0.0, 0.0), Vector3(-0.8, 0.0, 0.0)]
	_box(curtains, "CurtainLeft", Vector3(0.7, size.y + 0.4, 0.05), Vector3(-1.15, -0.05, 0.0), fabric)
	_box(curtains, "CurtainRight", Vector3(0.7, size.y + 0.4, 0.05), Vector3(1.15, -0.05, 0.0), fabric)
	curtains.set("targets", paths)
	curtains.set("offsets", offsets)


# ---------------------------------------------------------------- front wall and door

func _front_wall() -> void:
	var group := _node(_root, "FrontWall", Vector3.ZERO)
	var iron := _plain(Color(0.12, 0.12, 0.14), 0.5, 0.7)
	var door_wood := _planks(Color(0.62, 0.42, 0.28))
	var frame := _planks(Color(0.7, 0.5, 0.36))

	var door := _prop(_root, "Exit", "res://scripts/world/cabin_door.gd", Vector3(0.0, 1.1, HALF_D - 0.1))
	_shape(door, Vector3(1.5, 2.2, 0.15), Vector3.ZERO)
	door.set("door_prompt", "Leave cabin")
	_box(door, "Boards", Vector3(2.2, 1.4, 0.08), Vector3(0.0, 0.0, 0.05), door_wood, Vector3(0.0, 0.0, 90.0))
	_box(door, "Handle", Vector3(0.18, 0.05, 0.07), Vector3(0.5, -0.05, -0.02), iron)
	_box(door, "HingeUpper", Vector3(0.22, 0.1, 0.03), Vector3(-0.58, 0.7, 0.0), iron)
	_box(door, "HingeLower", Vector3(0.22, 0.1, 0.03), Vector3(-0.58, -0.7, 0.0), iron)
	_box(group, "FrameTop", Vector3(1.8, 0.16, 0.2), Vector3(0.0, 2.26, HALF_D - 0.1), frame)
	_box(group, "FrameLeft", Vector3(0.14, 2.3, 0.2), Vector3(-0.8, 1.15, HALF_D - 0.1), frame)
	_box(group, "FrameRight", Vector3(0.14, 2.3, 0.2), Vector3(0.8, 1.15, HALF_D - 0.1), frame)

	# Coat rack, boots and an umbrella to the left of the door.
	_box(group, "CoatRackBoard", Vector3(1.3, 0.12, 0.05), Vector3(-1.9, 1.75, HALF_D - 0.03), frame)
	for i in range(4):
		_cyl(group, "CoatHook", 0.016, 0.12, Vector3(-2.35 + float(i) * 0.3, 1.7, HALF_D - 0.1), iron, Vector3(90.0, 0.0, 0.0))
	_box(group, "Jacket", Vector3(0.42, 0.78, 0.12), Vector3(-2.05, 1.25, HALF_D - 0.14), _plain(Color(0.6, 0.18, 0.14), 1.0))
	_box(group, "JacketCollar", Vector3(0.3, 0.1, 0.14), Vector3(-2.05, 1.62, HALF_D - 0.14), _plain(Color(0.3, 0.1, 0.08), 1.0))
	_cyl(group, "HatBrim", 0.2, 0.025, Vector3(-1.45, 1.62, HALF_D - 0.18), _plain(Color(0.62, 0.5, 0.3), 1.0))
	_cyl(group, "HatCrown", 0.12, 0.13, Vector3(-1.45, 1.7, HALF_D - 0.18), _plain(Color(0.55, 0.43, 0.26), 1.0))
	_box(group, "BootLeft", Vector3(0.14, 0.26, 0.32), Vector3(-1.7, 0.13, HALF_D - 0.4), _plain(Color(0.25, 0.16, 0.1), 0.8))
	_box(group, "BootRight", Vector3(0.14, 0.26, 0.32), Vector3(-1.45, 0.13, HALF_D - 0.42), _plain(Color(0.25, 0.16, 0.1), 0.8))
	_cyl(group, "Umbrella", 0.025, 0.95, Vector3(-2.7, 0.48, HALF_D - 0.3), _plain(Color(0.15, 0.22, 0.4), 0.7))
	_box(group, "DoorMat", Vector3(1.1, 0.02, 0.7), Vector3(0.0, 0.01, HALF_D - 0.55), _plain(Color(0.3, 0.22, 0.14), 1.0))

	# Fishing rods leaning in the right corner by the door.
	var rods := _prop(_root, "FishingRods", "res://scripts/world/prop_note.gd", Vector3(2.5, 0.0, HALF_D - 0.35))
	_shape(rods, Vector3(0.7, 1.9, 0.4), Vector3(0.0, 0.95, 0.0))
	rods.set("note_prompt", "Look at the fishing rods")
	rods.set("title", "Fishing rods")
	rods.set("messages", PackedStringArray([
		"Three well-used fishing rods. Someone has written 'Not for skipping' on the tape of the longest one.",
		"A tackle box sits below them, full of tiny hooks and one suspiciously perfect skipping stone.",
		"The rods lean in the corner, still smelling faintly of lake water.",
	]))
	for i in range(3):
		_cyl(rods, "Rod", 0.013, 1.85, Vector3(-0.2 + float(i) * 0.2, 0.93, 0.08 - float(i) * 0.04), _plain(Color(0.15, 0.13, 0.1), 0.5), Vector3(-6.0 - float(i) * 2.0, 0.0, float(i) * 3.0 - 3.0))
		_cyl(rods, "RodGrip", 0.02, 0.28, Vector3(-0.2 + float(i) * 0.2 - 0.01, 0.28, 0.08 - float(i) * 0.02), _plain(Color(0.6, 0.35, 0.18), 1.0), Vector3(-6.0 - float(i) * 2.0, 0.0, float(i) * 3.0 - 3.0))
	_box(rods, "TackleBox", Vector3(0.4, 0.2, 0.26), Vector3(0.1, 0.1, -0.12), _plain(Color(0.2, 0.35, 0.28), 0.6))

	# Wall sconces beside the door.
	_sconce(group, "SconceLeft", Vector3(-0.98, 1.9, HALF_D - 0.12))
	_sconce(group, "SconceRight", Vector3(0.98, 1.9, HALF_D - 0.12))


func _sconce(parent: Node3D, sconce_name: String, at: Vector3) -> void:
	var iron := _plain(Color(0.12, 0.12, 0.14), 0.5, 0.7)
	var lamp := _prop(parent, sconce_name, "res://scripts/world/prop_light.gd", at)
	_shape(lamp, Vector3(0.22, 0.4, 0.22), Vector3.ZERO)
	lamp.set("on_prompt", "Light the lantern")
	lamp.set("off_prompt", "Snuff the lantern")
	_box(lamp, "Bracket", Vector3(0.04, 0.3, 0.12), Vector3(0.0, 0.0, 0.07), iron)
	var glass := _box(lamp, "Glass", Vector3(0.13, 0.2, 0.13), Vector3(0.0, 0.05, -0.02), _glow(Color(1.0, 0.78, 0.4), 1.4))
	_box(lamp, "Cap", Vector3(0.17, 0.03, 0.17), Vector3(0.0, 0.17, -0.02), iron)
	var light := OmniLight3D.new()
	light.name = "Light"
	light.light_color = Color(1.0, 0.78, 0.5)
	light.light_energy = 0.7
	light.omni_range = 4.5
	light.position = Vector3(0.0, 0.05, -0.2)
	lamp.add_child(light)
	var lights: Array[NodePath] = [NodePath("Light")]
	var glows: Array[NodePath] = [NodePath(glass.name)]
	lamp.set("lights", lights)
	lamp.set("glow_meshes", glows)


# ---------------------------------------------------------------- living area

func _living_area() -> void:
	var group := _node(_root, "LivingArea", Vector3.ZERO)
	var rug := MeshInstance3D.new()
	rug.name = "Rug"
	var rug_mesh := PlaneMesh.new()
	rug_mesh.size = Vector2(3.6, 2.7)
	rug.mesh = rug_mesh
	var rug_material := StandardMaterial3D.new()
	rug_material.albedo_texture = RUG
	rug_material.roughness = 1.0
	rug.material_override = rug_material
	rug.position = Vector3(0.0, 0.012, -0.7)
	group.add_child(rug)

	_armchair(group, "ArmchairLeft", Vector3(-2.2, 0.0, -0.9), Color(0.5, 0.2, 0.14), Color(0.2, 0.3, 0.45))
	_armchair(group, "ArmchairRight", Vector3(2.2, 0.0, -0.9), Color(0.22, 0.3, 0.2), Color(0.75, 0.55, 0.2))

	var wood := _planks(Color(0.85, 0.65, 0.46))
	var table := _node(group, "CoffeeTable", Vector3(0.0, 0.0, -0.9))
	_box(table, "Top", Vector3(1.1, 0.07, 0.65), Vector3(0.0, 0.43, 0.0), wood)
	_box(table, "LowerShelf", Vector3(0.95, 0.04, 0.5), Vector3(0.0, 0.15, 0.0), wood)
	for x: float in [-0.48, 0.48]:
		for z: float in [-0.26, 0.26]:
			_box(table, "Leg", Vector3(0.07, 0.4, 0.07), Vector3(x, 0.2, z), wood)
	_box(table, "BookBottom", Vector3(0.3, 0.04, 0.22), Vector3(-0.3, 0.485, 0.05), _plain(Color(0.2, 0.32, 0.5), 0.9), Vector3(0.0, 12.0, 0.0))
	_box(table, "BookTop", Vector3(0.26, 0.035, 0.19), Vector3(-0.3, 0.52, 0.05), _plain(Color(0.6, 0.2, 0.15), 0.9), Vector3(0.0, -8.0, 0.0))
	_cyl(table, "Mug", 0.045, 0.09, Vector3(0.32, 0.51, 0.12), _plain(Color(0.85, 0.82, 0.7), 0.5))
	_box(table, "MugHandle", Vector3(0.04, 0.05, 0.015), Vector3(0.375, 0.51, 0.12), _plain(Color(0.85, 0.82, 0.7), 0.5))

	var lamp := _prop(group, "TableLamp", "res://scripts/world/prop_light.gd", Vector3(0.05, 0.465, -0.9))
	_shape(lamp, Vector3(0.28, 0.45, 0.28), Vector3(0.0, 0.22, 0.0))
	lamp.set("on_prompt", "Switch on the lamp")
	lamp.set("off_prompt", "Switch off the lamp")
	_cyl(lamp, "Base", 0.07, 0.04, Vector3(0.0, 0.02, 0.0), _plain(Color(0.3, 0.2, 0.12), 0.6))
	_cyl(lamp, "Stem", 0.015, 0.22, Vector3(0.0, 0.14, 0.0), _plain(Color(0.3, 0.2, 0.12), 0.6))
	var shade := _cyl(lamp, "Shade", 0.1, 0.17, Vector3(0.0, 0.3, 0.0), _glow(Color(1.0, 0.85, 0.55), 1.6), Vector3.ZERO, 0.07)
	var light := OmniLight3D.new()
	light.name = "Light"
	light.position = Vector3(0.0, 0.32, 0.0)
	light.light_color = Color(1.0, 0.8, 0.5)
	light.light_energy = 0.8
	light.omni_range = 5.0
	lamp.add_child(light)
	var lights: Array[NodePath] = [NodePath("Light")]
	var glows: Array[NodePath] = [NodePath(shade.name)]
	lamp.set("lights", lights)
	lamp.set("glow_meshes", glows)


func _armchair(parent: Node3D, chair_name: String, at: Vector3, fabric: Color, cushion: Color) -> void:
	var chair_fabric := _plain(fabric, 1.0)
	var dark := _planks(Color(0.5, 0.36, 0.26))
	var chair := _prop(parent, chair_name, "res://scripts/world/prop_seat.gd", at)
	_shape(chair, Vector3(1.2, 1.1, 1.15), Vector3(0.0, 0.55, 0.0))
	chair.set("seat_offset", Vector3(0.0, 0.0, 0.0))
	_box(chair, "Seat", Vector3(1.0, 0.22, 1.0), Vector3(0.0, 0.43, 0.0), chair_fabric)
	_box(chair, "Base", Vector3(1.2, 0.2, 1.1), Vector3(0.0, 0.3, 0.0), chair_fabric)
	_box(chair, "Back", Vector3(1.2, 1.1, 0.25), Vector3(0.0, 0.85, 0.42), chair_fabric)
	_box(chair, "ArmLeft", Vector3(0.2, 0.55, 1.1), Vector3(-0.5, 0.62, 0.0), chair_fabric)
	_box(chair, "ArmRight", Vector3(0.2, 0.55, 1.1), Vector3(0.5, 0.62, 0.0), chair_fabric)
	_box(chair, "Cushion", Vector3(0.45, 0.4, 0.12), Vector3(0.18, 0.78, 0.22), _plain(cushion, 1.0), Vector3(-15.0, 10.0, 8.0))
	for x: float in [-0.5, 0.5]:
		for z: float in [-0.45, 0.45]:
			_box(chair, "Leg", Vector3(0.1, 0.2, 0.1), Vector3(x, 0.1, z), dark)


# ---------------------------------------------------------------- bookshelf, trophy, portrait

func _bookshelf_and_trophy() -> void:
	var group := _node(_root, "BackWall", Vector3.ZERO)
	var wood := _planks(Color(0.82, 0.62, 0.44))
	var shelf := _prop(group, "Bookshelf", "res://scripts/world/prop_note.gd", Vector3(-3.4, 0.0, -HALF_D + 0.22))
	_shape(shelf, Vector3(1.7, 2.3, 0.4), Vector3(0.0, 1.15, 0.0))
	shelf.set("note_prompt", "Browse the bookshelf")
	shelf.set("title", "Bookshelf")
	shelf.set("messages", PackedStringArray([
		"'A Gentle History of Pebbles'. Chapter one is just a drawing of a flat rock with the words 'This one.'",
		"'Sixty Ways to Skip'. Someone has scribbled 'Only fifty-nine work' in the margin.",
		"'The Lake at Dusk', a field journal. Every page is a different shade of orange.",
		"'Knots, Nets and Notions'. Wedged inside is a bookmark made from a fish scale.",
		"A tiny diary: 'Day 41. Still no better than a four-skip. The official doesn't care.'",
	]))
	for side: float in [-1.0, 1.0]:
		_box(shelf, "Side", Vector3(0.06, 2.3, 0.4), Vector3(side * 0.82, 1.15, 0.0), wood)
	_box(shelf, "Back", Vector3(1.7, 2.3, 0.03), Vector3(0.0, 1.15, -0.185), wood)
	_box(shelf, "Top", Vector3(1.8, 0.06, 0.44), Vector3(0.0, 2.33, 0.0), wood)
	for level in range(5):
		var y := 0.04 + float(level) * 0.57
		_box(shelf, "Board", Vector3(1.7, 0.05, 0.38), Vector3(0.0, y, 0.0), wood)
		if level == 4:
			break
		var x := -0.74
		while x < 0.7:
			var width := _rng.randf_range(0.04, 0.095)
			var height := _rng.randf_range(0.2, 0.36)
			if x + width > 0.76:
				break
			var color: Color = BOOK_COLORS[_rng.randi() % BOOK_COLORS.size()]
			_box(shelf, "Book", Vector3(width, height, 0.26), Vector3(x + width * 0.5, y + 0.025 + height * 0.5, 0.03), _plain(color, 0.85), Vector3(0.0, 0.0, 0.0 if _rng.randf() > 0.1 else _rng.randf_range(-12.0, 12.0)))
			x += width + 0.005
			if _rng.randf() < 0.06:
				x += 0.15

	# The trophy shelf to the right of the fireplace.
	_box(group, "TrophyShelf", Vector3(1.3, 0.07, 0.4), Vector3(2.9, 1.45, -HALF_D + 0.2), wood)
	_box(group, "TrophyBracketLeft", Vector3(0.06, 0.25, 0.3), Vector3(2.4, 1.3, -HALF_D + 0.17), wood)
	_box(group, "TrophyBracketRight", Vector3(0.06, 0.25, 0.3), Vector3(3.4, 1.3, -HALF_D + 0.17), wood)
	var trophy := _prop(group, "TrophyNote", "res://scripts/world/prop_note.gd", Vector3(2.9, 1.95, -HALF_D + 0.22))
	_shape(trophy, Vector3(0.7, 0.9, 0.4), Vector3.ZERO)
	trophy.set("note_prompt", "Admire the fish trophy")
	trophy.set("title", "Fish trophy")
	trophy.set("messages", PackedStringArray([
		"A gleaming fish trophy. The plaque reads: 'Champion of the Lake. Be humble about it.'",
		"It is polished to a mirror shine. Someone clearly takes this very seriously.",
		"You can see your reflection in the fish's eye. It looks proud of you.",
	]))
	var trophy_node := MeshInstance3D.new()
	trophy_node.name = "Trophy"
	trophy_node.mesh = TROPHY_MESH
	var trophy_material := StandardMaterial3D.new()
	trophy_material.albedo_texture = TROPHY_DIFFUSE
	trophy_material.metallic = 1.0
	trophy_material.metallic_texture = TROPHY_METALLIC
	trophy_material.roughness_texture = TROPHY_ROUGHNESS
	trophy_material.normal_enabled = true
	trophy_material.normal_texture = TROPHY_NORMAL
	trophy_node.material_override = trophy_material
	trophy_node.transform = Transform3D(Basis(Vector3.UP, PI * 0.5).scaled(Vector3.ONE * 0.65), Vector3(2.9, 1.88, -HALF_D + 0.2))
	_root.add_child(trophy_node)

	# The portrait hangs over the mantel; the script sizes its frame around the picture.
	var portrait := Node3D.new()
	portrait.name = "Portrait"
	portrait.set_script(load("res://scripts/world/cabin_portrait.gd"))
	portrait.position = Vector3(0.0, 3.35, -HALF_D + 0.65)
	_root.add_child(portrait)
	var frame := MeshInstance3D.new()
	frame.name = "Frame"
	var frame_mesh := BoxMesh.new()
	frame_mesh.size = Vector3(1.5, 1.3, 0.1)
	frame.mesh = frame_mesh
	frame.material_override = _planks(Color(0.45, 0.3, 0.2))
	portrait.add_child(frame)
	var photo := MeshInstance3D.new()
	photo.name = "Photo"
	var photo_mesh := QuadMesh.new()
	photo_mesh.size = Vector2(1.35, 1.15)
	photo.mesh = photo_mesh
	var photo_material := StandardMaterial3D.new()
	photo_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	photo.material_override = photo_material
	photo.position = Vector3(0.0, 0.0, 0.055)
	portrait.add_child(photo)


# ---------------------------------------------------------------- bedroom corner

func _bedroom_corner() -> void:
	var group := _node(_root, "Bed", Vector3(-3.85, 0.0, 0.95))
	var wood := _planks(Color(0.8, 0.6, 0.42))
	var sheet := _plain(Color(0.88, 0.86, 0.8), 1.0)
	var blanket := _plain(Color(0.55, 0.16, 0.14), 1.0)
	_box(group, "Frame", Vector3(1.2, 0.3, 2.3), Vector3(0.0, 0.2, 0.0), wood)
	_box(group, "Mattress", Vector3(1.1, 0.2, 2.1), Vector3(0.0, 0.45, 0.0), sheet)
	_box(group, "Blanket", Vector3(1.14, 0.08, 1.35), Vector3(0.0, 0.58, 0.4), blanket)
	_box(group, "BlanketFold", Vector3(1.14, 0.1, 0.2), Vector3(0.0, 0.62, -0.28), _plain(Color(0.88, 0.8, 0.55), 1.0))
	_box(group, "Pillow", Vector3(0.7, 0.14, 0.4), Vector3(0.0, 0.6, -0.8), _plain(Color(0.9, 0.9, 0.86), 1.0), Vector3(0.0, 0.0, 3.0))
	_box(group, "Headboard", Vector3(1.2, 0.95, 0.08), Vector3(0.0, 0.55, -1.18), wood)
	_box(group, "Footboard", Vector3(1.2, 0.5, 0.08), Vector3(0.0, 0.32, 1.18), wood)
	for x: float in [-0.55, 0.55]:
		_box(group, "HeadPost", Vector3(0.1, 1.1, 0.1), Vector3(x, 0.55, -1.18), wood)
		_box(group, "FootPost", Vector3(0.1, 0.6, 0.1), Vector3(x, 0.3, 1.18), wood)

	var stand := _node(_root, "Nightstand", Vector3(-4.2, 0.0, -0.7))
	_box(stand, "Body", Vector3(0.5, 0.55, 0.45), Vector3(0.0, 0.275, 0.0), wood)
	_box(stand, "Top", Vector3(0.56, 0.04, 0.5), Vector3(0.0, 0.57, 0.0), _planks(Color(0.95, 0.78, 0.58)))
	_box(stand, "Drawer", Vector3(0.02, 0.2, 0.36), Vector3(0.26, 0.38, 0.0), _planks(Color(0.6, 0.43, 0.3)))
	var lamp := _prop(stand, "BedsideLamp", "res://scripts/world/prop_light.gd", Vector3(0.0, 0.59, 0.0))
	_shape(lamp, Vector3(0.24, 0.4, 0.24), Vector3(0.0, 0.2, 0.0))
	lamp.set("on_prompt", "Switch on the lamp")
	lamp.set("off_prompt", "Switch off the lamp")
	_cyl(lamp, "Base", 0.06, 0.04, Vector3(0.0, 0.02, 0.0), _plain(Color(0.25, 0.3, 0.4), 0.5))
	_cyl(lamp, "Stem", 0.012, 0.16, Vector3(0.0, 0.1, 0.0), _plain(Color(0.25, 0.3, 0.4), 0.5))
	var shade := _cyl(lamp, "Shade", 0.085, 0.14, Vector3(0.0, 0.24, 0.0), _glow(Color(1.0, 0.82, 0.55), 1.5), Vector3.ZERO, 0.06)
	var light := OmniLight3D.new()
	light.name = "Light"
	light.position = Vector3(0.0, 0.25, 0.0)
	light.light_color = Color(1.0, 0.78, 0.5)
	light.light_energy = 0.6
	light.omni_range = 4.0
	light.visible = false
	lamp.add_child(light)
	var lights: Array[NodePath] = [NodePath("Light")]
	var glows: Array[NodePath] = [NodePath(shade.name)]
	lamp.set("lights", lights)
	lamp.set("glow_meshes", glows)
	lamp.set("start_on", false)


# ---------------------------------------------------------------- kitchen

func _kitchen() -> void:
	var group := _node(_root, "Kitchen", Vector3(4.0, 0.0, -2.3))
	var cabinet := _planks(Color(0.7, 0.52, 0.37))
	var top := _planks(Color(1.0, 0.85, 0.65))
	var steel := _plain(Color(0.6, 0.62, 0.66), 0.35, 0.8)
	var dark := _plain(Color(0.07, 0.065, 0.06), 0.9)
	_box(group, "Cabinet", Vector3(0.9, 0.84, 2.4), Vector3(0.0, 0.42, 0.0), cabinet)
	_box(group, "Countertop", Vector3(1.0, 0.06, 2.5), Vector3(0.0, 0.87, 0.0), top)
	_box(group, "Sink", Vector3(0.5, 0.02, 0.6), Vector3(0.0, 0.905, 0.1), steel)
	_box(group, "SinkBasin", Vector3(0.44, 0.02, 0.54), Vector3(0.0, 0.915, 0.1), dark)
	_cyl(group, "FaucetStem", 0.018, 0.3, Vector3(0.38, 1.05, 0.1), steel)
	_box(group, "FaucetSpout", Vector3(0.2, 0.03, 0.03), Vector3(0.28, 1.19, 0.1), steel)
	for i in range(2):
		var z := -0.75 + float(i) * 0.85
		var drawer := _prop(group, "Drawer%d" % (i + 1), "res://scripts/world/prop_slider.gd", Vector3(-0.46, 0.62, z))
		_shape(drawer, Vector3(0.06, 0.26, 0.8), Vector3.ZERO)
		drawer.set("idle_prompt", "Open the drawer")
		drawer.set("moved_prompt", "Close the drawer")
		var targets: Array[NodePath] = [NodePath(".")]
		var offsets: Array[Vector3] = [Vector3(-0.42, 0.0, 0.0)]
		drawer.set("targets", targets)
		drawer.set("offsets", offsets)
		_box(drawer, "Front", Vector3(0.04, 0.26, 0.8), Vector3.ZERO, _planks(Color(0.8, 0.6, 0.42)))
		_box(drawer, "Handle", Vector3(0.05, 0.03, 0.22), Vector3(-0.045, 0.0, 0.0), steel)
		_box(drawer, "TrayBottom", Vector3(0.7, 0.02, 0.74), Vector3(0.36, -0.1, 0.0), cabinet)
		_box(drawer, "TraySideA", Vector3(0.7, 0.18, 0.02), Vector3(0.36, -0.02, 0.37), cabinet)
		_box(drawer, "TraySideB", Vector3(0.7, 0.18, 0.02), Vector3(0.36, -0.02, -0.37), cabinet)
		_box(drawer, "TrayBack", Vector3(0.02, 0.18, 0.74), Vector3(0.71, -0.02, 0.0), cabinet)
		if i == 0:
			for k in range(3):
				_box(drawer, "Spoon", Vector3(0.22, 0.012, 0.03), Vector3(0.2 + float(k) * 0.02, -0.085, -0.2 + float(k) * 0.12), steel, Vector3(0.0, 12.0 * float(k), 0.0))
		else:
			_sphere(drawer, "LuckyPebble", 0.05, Vector3(0.25, -0.07, 0.1), _plain(Color(0.55, 0.55, 0.5), 0.6), Vector3(1.2, 0.6, 0.9))
	var recess := _node(group, "DrawerRecesses", Vector3.ZERO)
	_box(recess, "One", Vector3(0.01, 0.24, 0.76), Vector3(-0.452, 0.62, -0.75), dark)
	_box(recess, "Two", Vector3(0.01, 0.24, 0.76), Vector3(-0.452, 0.62, 0.1), dark)
	var door_wood := _planks(Color(0.8, 0.6, 0.42))
	_box(group, "DoorOne", Vector3(0.02, 0.44, 0.8), Vector3(-0.455, 0.25, -0.75), door_wood)
	_box(group, "DoorTwo", Vector3(0.02, 0.44, 0.8), Vector3(-0.455, 0.25, 0.1), door_wood)
	_box(group, "DoorThree", Vector3(0.02, 0.8, 0.55), Vector3(-0.455, 0.42, 0.9), door_wood)

	# Things on the counter: a kettle, mugs, a loaf and a board.
	_sphere(group, "Kettle", 0.14, Vector3(-0.1, 1.04, -0.85), _plain(Color(0.2, 0.3, 0.4), 0.4, 0.5), Vector3(1.0, 0.9, 1.0))
	_cyl(group, "KettleSpout", 0.02, 0.16, Vector3(-0.22, 1.1, -0.85), _plain(Color(0.2, 0.3, 0.4), 0.4, 0.5), Vector3(0.0, 0.0, 50.0))
	_box(group, "BreadBoard", Vector3(0.32, 0.025, 0.5), Vector3(-0.15, 0.915, 0.85), _planks(Color(0.95, 0.78, 0.55)))
	_sphere(group, "Loaf", 0.12, Vector3(-0.15, 0.99, 0.85), _plain(Color(0.7, 0.45, 0.2), 0.9), Vector3(1.0, 0.6, 1.5))
	for i in range(2):
		_cyl(group, "Mug", 0.04, 0.09, Vector3(0.3, 0.96, 0.8 + float(i) * 0.14 - 0.1), _plain(Color(0.2 + float(i) * 0.5, 0.4, 0.5), 0.5))


# ---------------------------------------------------------------- dining area

func _dining_area() -> void:
	var group := _node(_root, "Dining", Vector3(3.0, 0.0, 1.9))
	var wood := _planks(Color(0.9, 0.7, 0.5))
	var dark := _planks(Color(0.6, 0.43, 0.3))
	_cyl(group, "Tabletop", 0.7, 0.06, Vector3(0.0, 0.76, 0.0), wood)
	_cyl(group, "Pedestal", 0.1, 0.72, Vector3(0.0, 0.38, 0.0), dark)
	_cyl(group, "Foot", 0.38, 0.05, Vector3(0.0, 0.03, 0.0), dark)
	_cyl(group, "Cloth", 0.32, 0.01, Vector3(0.0, 0.795, 0.0), _plain(Color(0.7, 0.6, 0.45), 1.0))
	var bowl := _cyl(group, "FruitBowl", 0.15, 0.07, Vector3(-0.2, 0.83, 0.1), _plain(Color(0.55, 0.38, 0.25), 0.7), Vector3.ZERO, 0.1)
	bowl.name = "FruitBowl"
	for i in range(3):
		_sphere(group, "Apple", 0.045, Vector3(-0.2 + (float(i) - 1.0) * 0.06, 0.9, 0.1 + (float(i % 2) - 0.5) * 0.05), _plain(Color(0.75, 0.15, 0.1) if i != 1 else Color(0.5, 0.65, 0.15), 0.4))

	var lamp := _prop(group, "TableLantern", "res://scripts/world/prop_light.gd", Vector3(0.22, 0.79, -0.1))
	_shape(lamp, Vector3(0.24, 0.32, 0.24), Vector3(0.0, 0.14, 0.0))
	lamp.set("on_prompt", "Light the lantern")
	lamp.set("off_prompt", "Snuff the lantern")
	var iron := _plain(Color(0.12, 0.12, 0.14), 0.5, 0.7)
	_box(lamp, "Base", Vector3(0.16, 0.03, 0.16), Vector3(0.0, 0.015, 0.0), iron)
	var glass := _box(lamp, "Glass", Vector3(0.12, 0.18, 0.12), Vector3(0.0, 0.12, 0.0), _glow(Color(1.0, 0.78, 0.4), 1.3))
	_box(lamp, "Cap", Vector3(0.16, 0.03, 0.16), Vector3(0.0, 0.225, 0.0), iron)
	_box(lamp, "Handle", Vector3(0.12, 0.02, 0.02), Vector3(0.0, 0.26, 0.0), iron)
	var light := OmniLight3D.new()
	light.name = "Light"
	light.position = Vector3(0.0, 0.14, 0.0)
	light.light_color = Color(1.0, 0.78, 0.5)
	light.light_energy = 0.6
	light.omni_range = 4.0
	lamp.add_child(light)
	var lights: Array[NodePath] = [NodePath("Light")]
	var glows: Array[NodePath] = [NodePath(glass.name)]
	lamp.set("lights", lights)
	lamp.set("glow_meshes", glows)

	for i in range(3):
		var angle := deg_to_rad(150.0 + float(i) * 120.0)
		var offset := Vector3(cos(angle), 0.0, sin(angle)) * 1.05
		var stool := _prop(group, "Stool%d" % (i + 1), "res://scripts/world/prop_seat.gd", offset)
		_shape(stool, Vector3(0.5, 0.5, 0.5), Vector3(0.0, 0.25, 0.0))
		stool.set("seat_yaw", PI * 0.5 - angle)
		_cyl(stool, "Seat", 0.24, 0.06, Vector3(0.0, 0.47, 0.0), wood)
		for leg in range(3):
			var leg_angle := float(leg) * TAU / 3.0
			_cyl(stool, "Leg", 0.025, 0.45, Vector3(cos(leg_angle) * 0.14, 0.22, sin(leg_angle) * 0.14), dark, Vector3(sin(leg_angle) * 8.0, 0.0, -cos(leg_angle) * 8.0))

	# A shelf of rocks on the right wall.
	var shelf := _prop(_root, "RockCollection", "res://scripts/world/prop_note.gd", Vector3(HALF_W - 0.17, 1.55, 3.1))
	_shape(shelf, Vector3(0.34, 0.45, 1.3), Vector3(0.0, 0.17, 0.0))
	shelf.set("note_prompt", "Look at the rock collection")
	shelf.set("title", "Rock collection")
	shelf.set("messages", PackedStringArray([
		"A neat row of stones, each with a tiny label: 'Seven skips', 'Eleven skips (witnessed)', 'Lost to the lake'.",
		"Every rock here has been skipped at least once. The smoothest one is clearly the favourite.",
		"A handwritten card: 'The best stone is always the next one.'",
	]))
	_box(shelf, "Board", Vector3(0.3, 0.05, 1.3), Vector3.ZERO, wood)
	for i in range(6):
		var stone_color := Color(0.45 + float(i % 3) * 0.1, 0.45 + float(i % 2) * 0.1, 0.42)
		_sphere(shelf, "Stone", 0.07, Vector3(0.0, 0.05, -0.5 + float(i) * 0.2), _plain(stone_color, 0.7), Vector3(1.0, 0.45, 1.3))


# ---------------------------------------------------------------- decor

func _decor() -> void:
	var group := _node(_root, "Decor", Vector3.ZERO)
	var iron := _plain(Color(0.12, 0.12, 0.14), 0.5, 0.7)
	var logs := _logs(Color(1.0, 0.86, 0.68))
	var lantern_spots := {"Left": Vector3(-1.7, 2.45, -1.0), "Right": Vector3(1.7, 2.45, -1.0), "Door": Vector3(0.0, 2.45, 1.8)}
	for spot_name: String in lantern_spots:
		var lantern := _prop(group, "CeilingLantern%s" % spot_name, "res://scripts/world/prop_light.gd", lantern_spots[spot_name])
		_shape(lantern, Vector3(0.4, 0.6, 0.4), Vector3.ZERO)
		lantern.set("on_prompt", "Light the lantern")
		lantern.set("off_prompt", "Snuff the lantern")
		var lantern_position: Vector3 = lantern_spots[spot_name]
		var ceiling_y := RIDGE_H - 0.33 - absf(lantern_position.x) * (RIDGE_H - WALL_H) / (HALF_W + 0.3)
		var chain_length := ceiling_y - (lantern_position.y + 0.27)
		_cyl(lantern, "Chain", 0.01, chain_length, Vector3(0.0, 0.27 + chain_length * 0.5, 0.0), iron)
		_box(lantern, "Cap", Vector3(0.3, 0.05, 0.3), Vector3(0.0, 0.24, 0.0), iron)
		_box(lantern, "Base", Vector3(0.3, 0.05, 0.3), Vector3(0.0, -0.22, 0.0), iron)
		var glass := _box(lantern, "Glass", Vector3(0.22, 0.4, 0.22), Vector3(0.0, 0.0, 0.0), _glow(Color(1.0, 0.8, 0.45), 1.1))
		var light := OmniLight3D.new()
		light.name = "Light"
		light.light_color = Color(1.0, 0.78, 0.5)
		light.light_energy = 0.9
		light.omni_range = 8.0
		lantern.add_child(light)
		var lights: Array[NodePath] = [NodePath("Light")]
		var glows: Array[NodePath] = [NodePath(glass.name)]
		lantern.set("lights", lights)
		lantern.set("glow_meshes", glows)

	# A potted plant by the door and antlers above it.
	_cyl(group, "PlantPot", 0.2, 0.34, Vector3(3.9, 0.17, 3.2), _plain(Color(0.6, 0.3, 0.2), 0.9), Vector3.ZERO, 0.15)
	for i in range(7):
		var angle := float(i) * TAU / 7.0
		var leaf := _sphere(group, "Leaf", 0.17, Vector3(3.9 + cos(angle) * 0.2, 0.62 + float(i % 3) * 0.14, 3.2 + sin(angle) * 0.2), _plain(Color(0.2, 0.5 + float(i % 3) * 0.08, 0.2), 0.9), Vector3(0.7, 1.4, 0.7))
		leaf.rotation_degrees = Vector3(sin(angle) * 20.0, 0.0, -cos(angle) * 20.0)
	var antler_wood := _plain(Color(0.78, 0.7, 0.55), 0.8)
	_box(group, "AntlerMount", Vector3(0.5, 0.3, 0.06), Vector3(0.0, 2.75, HALF_D - 0.05), logs)
	for side: float in [-1.0, 1.0]:
		_cyl(group, "Antler", 0.035, 0.7, Vector3(side * 0.4, 2.95, HALF_D - 0.14), antler_wood, Vector3(-15.0, 0.0, -side * 35.0))
		_cyl(group, "AntlerTine", 0.025, 0.35, Vector3(side * 0.62, 3.15, HALF_D - 0.14), antler_wood, Vector3(-15.0, 0.0, side * 10.0))
	# A braided rug by the bed and a lantern hook on the left wall.
	var side_rug := MeshInstance3D.new()
	side_rug.name = "BedRug"
	var side_mesh := PlaneMesh.new()
	side_mesh.size = Vector2(1.0, 1.6)
	side_rug.mesh = side_mesh
	var side_material := StandardMaterial3D.new()
	side_material.albedo_texture = RUG
	side_material.roughness = 1.0
	side_rug.material_override = side_material
	side_rug.position = Vector3(-2.9, 0.012, 1.0)
	group.add_child(side_rug)


# ---------------------------------------------------------------- collision and light

func _collision() -> void:
	var body := StaticBody3D.new()
	body.name = "Collision"
	body.collision_mask = 0
	_root.add_child(body)
	_shape(body, Vector3(HALF_W * 2.0 + 0.6, 0.2, HALF_D * 2.0 + 0.6), Vector3(0.0, -0.1, 0.0))
	for side: float in [-1.0, 1.0]:
		_shape(body, Vector3(0.3, 4.0, HALF_D * 2.0 + 0.6), Vector3(side * (HALF_W + 0.15), 2.0, 0.0))
		_shape(body, Vector3(HALF_W * 2.0, 4.0, 0.3), Vector3(0.0, 2.0, side * (HALF_D + 0.15)))
	_shape(body, Vector3(HALF_W * 2.0, 0.3, HALF_D * 2.0), Vector3(0.0, 3.6, 0.0))
	_shape(body, Vector3(0.75, 2.3, 0.9), Vector3(-1.075, 1.15, -HALF_D + 0.45))
	_shape(body, Vector3(0.75, 2.3, 0.9), Vector3(1.075, 1.15, -HALF_D + 0.45))
	_shape(body, Vector3(2.9, 0.6, 0.9), Vector3(0.0, 2.0, -HALF_D + 0.45))
	_shape(body, Vector3(1.1, 0.5, 0.65), Vector3(0.0, 0.25, -0.9))
	_shape(body, Vector3(1.2, 0.6, 2.3), Vector3(-3.85, 0.3, 0.95))
	_shape(body, Vector3(0.5, 0.6, 0.45), Vector3(-4.2, 0.3, -0.7))
	_shape(body, Vector3(0.9, 0.92, 2.4), Vector3(4.0, 0.46, -2.3))
	_shape(body, Vector3(1.4, 0.8, 1.4), Vector3(3.0, 0.4, 1.9))
	_shape(body, Vector3(0.45, 0.6, 0.45), Vector3(3.9, 0.3, 3.2))


func _lighting() -> void:
	var fill := OmniLight3D.new()
	fill.name = "FillLight"
	fill.position = Vector3(0.0, 2.8, 0.0)
	fill.light_color = Color(1.0, 0.82, 0.62)
	fill.light_energy = 0.35
	fill.omni_range = 12.0
	_root.add_child(fill)


# ---------------------------------------------------------------- builders

func _node(parent: Node, node_name: String, at: Vector3, yaw_degrees: float = 0.0) -> Node3D:
	var node := Node3D.new()
	node.name = node_name
	node.position = at
	node.rotation_degrees.y = yaw_degrees
	parent.add_child(node)
	return node


func _box(parent: Node, node_name: String, size: Vector3, at: Vector3, material: Material, rotation_degrees: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _mesh(parent, node_name, mesh, at, material, rotation_degrees)


## A cylinder; pass top_radius to make it a cone or frustum (a negative value keeps it straight).
func _cyl(parent: Node, node_name: String, radius: float, height: float, at: Vector3, material: Material, rotation_degrees: Vector3 = Vector3.ZERO, top_radius: float = -1.0) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = radius
	mesh.top_radius = radius if top_radius < 0.0 else top_radius
	mesh.height = height
	mesh.radial_segments = 12
	mesh.rings = 1
	return _mesh(parent, node_name, mesh, at, material, rotation_degrees)


func _sphere(parent: Node, node_name: String, radius: float, at: Vector3, material: Material, squash: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 12
	mesh.rings = 6
	var instance := _mesh(parent, node_name, mesh, at, material, Vector3.ZERO)
	instance.scale = squash
	return instance


func _mesh(parent: Node, node_name: String, mesh: Mesh, at: Vector3, material: Material, rotation_degrees: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	instance.rotation_degrees = rotation_degrees
	parent.add_child(instance)
	return instance


func _prop(parent: Node, node_name: String, script_path: String, at: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.set_script(load(script_path))
	body.collision_layer = WorldShape.LAYER_INTERACTABLE | WorldShape.LAYER_WORLD
	body.collision_mask = 0
	body.position = at
	parent.add_child(body)
	return body


func _shape(body: CollisionObject3D, size: Vector3, at: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = at
	body.add_child(collision)


func _logs(tint: Color) -> StandardMaterial3D:
	return _textured("logs%s" % tint.to_html(), LOGS, LOGS_NORMAL, tint, 1.0 / 1.2)


func _planks(tint: Color) -> StandardMaterial3D:
	return _textured("planks%s" % tint.to_html(), PLANKS, PLANKS_NORMAL, tint, 1.0 / 1.1)


func _stone(tint: Color) -> StandardMaterial3D:
	return _textured("stone%s" % tint.to_html(), STONE, STONE_NORMAL, tint, 1.0)


func _textured(key: String, albedo: Texture2D, normal: Texture2D, tint: Color, scale: float) -> StandardMaterial3D:
	if _cache.has(key):
		return _cache[key]
	var material := StandardMaterial3D.new()
	material.albedo_texture = albedo
	material.albedo_color = tint
	material.normal_enabled = true
	material.normal_texture = normal
	material.uv1_triplanar = true
	material.uv1_scale = Vector3.ONE * scale
	material.roughness = 0.9
	_cache[key] = material
	return material


func _plain(color: Color, roughness: float = 0.85, metallic: float = 0.0) -> StandardMaterial3D:
	var key := "plain%s%s%s" % [color.to_html(), roughness, metallic]
	if _cache.has(key):
		return _cache[key]
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	_cache[key] = material
	return material


## Glowing materials are never shared, because lamps switch their own glow on and off.
func _glow(color: Color, energy: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	material.roughness = 0.5
	return material


func _sky() -> StandardMaterial3D:
	return _textured_glass()


func _textured_glass() -> StandardMaterial3D:
	if _cache.has("sky"):
		return _cache["sky"]
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.72, 0.85, 0.97)
	material.emission_enabled = true
	material.emission = Color(0.72, 0.85, 0.97)
	material.emission_energy_multiplier = 0.9
	_cache["sky"] = material
	return material


func _set_owners(node: Node, scene_root: Node) -> void:
	for child in node.get_children():
		child.owner = scene_root
		_set_owners(child, scene_root)
