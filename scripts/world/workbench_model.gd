class_name WorkbenchModel
extends RefCounted
## The detailed workbench: a plank top, a vise, a tool board, jars of paint and the six improvement
## tools. Built in meters with the top surface at y = 0. The porch workbench scene is baked from it
## (scripts/tools/build_workbench_scene.gd) and the workbench window's 3D view builds the same bench.

const PLANKS := preload("res://assets/textures/wood_planks_albedo.png")
const PLANKS_NORMAL := preload("res://assets/textures/wood_planks_normal.png")
const LOGS := preload("res://assets/textures/wood_logs_albedo.png")
const LOGS_NORMAL := preload("res://assets/textures/wood_logs_normal.png")
const PAINT_COLORS := [
	Color(0.86, 0.16, 0.16),
	Color(0.95, 0.5, 0.1),
	Color(0.96, 0.85, 0.2),
	Color(0.2, 0.65, 0.25),
	Color(0.15, 0.35, 0.85),
	Color(0.55, 0.25, 0.75),
]

const WIDTH := 2.2
const DEPTH := 0.9
const HEIGHT := 0.95


## Fills `parent` with the bench. `jaw_center` is how far each vise jaw sits from the middle of the bench.
static func build(parent: Node3D, jaw_center: float = 0.14) -> void:
	var top := _group(parent, "Top")
	var half_w := WIDTH * 0.5
	var half_d := DEPTH * 0.5
	_box(top, "Planks", Vector3(WIDTH, 0.1, DEPTH), Vector3(0.0, -0.05, 0.0), _wood(Color(1.0, 0.92, 0.78)))
	_box(top, "FrontEdge", Vector3(WIDTH + 0.04, 0.05, 0.05), Vector3(0.0, -0.075, half_d), _wood(Color(0.72, 0.55, 0.38)))
	_box(top, "BackEdge", Vector3(WIDTH + 0.04, 0.05, 0.05), Vector3(0.0, -0.075, -half_d), _wood(Color(0.72, 0.55, 0.38)))

	var frame := _group(parent, "Frame")
	var dark := _wood(Color(0.68, 0.5, 0.34))
	var leg_height := HEIGHT - 0.1
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_box(frame, "Leg", Vector3(0.11, leg_height, 0.11), Vector3(x * (half_w - 0.12), -0.1 - leg_height * 0.5, z * (half_d - 0.1)), dark)
		_box(frame, "SideStretcher", Vector3(0.07, 0.09, DEPTH - 0.2), Vector3(x * (half_w - 0.12), -0.62, 0.0), dark)
	_box(frame, "FrontApron", Vector3(WIDTH - 0.3, 0.12, 0.05), Vector3(0.0, -0.17, half_d - 0.1), dark)
	_box(frame, "BackApron", Vector3(WIDTH - 0.3, 0.12, 0.05), Vector3(0.0, -0.17, -half_d + 0.1), dark)
	_box(frame, "LowerShelf", Vector3(WIDTH - 0.3, 0.04, DEPTH - 0.2), Vector3(0.0, -0.66, 0.0), _wood(Color(0.85, 0.7, 0.5)))
	_lower_shelf(parent)
	_vise(parent, jaw_center)
	_tool_board(parent)
	_top_items(parent)


static func _lower_shelf(parent: Node3D) -> void:
	var shelf := _group(parent, "ShelfItems")
	var crate_wood := _wood(Color(0.9, 0.75, 0.55))
	_box(shelf, "Crate", Vector3(0.5, 0.26, 0.4), Vector3(-0.62, -0.51, 0.0), crate_wood)
	_box(shelf, "CrateRim", Vector3(0.52, 0.03, 0.42), Vector3(-0.62, -0.38, 0.0), _wood(Color(0.65, 0.5, 0.35)))
	_cylinder(shelf, "Bucket", 0.13, 0.28, Vector3(0.55, -0.5, 0.05), _metal(Color(0.45, 0.5, 0.55)))
	_cylinder(shelf, "BucketWater", 0.115, 0.02, Vector3(0.55, -0.37, 0.05), _glow(Color(0.35, 0.55, 0.7)))
	_cylinder(shelf, "RopeCoil", 0.14, 0.12, Vector3(0.05, -0.58, -0.05), _plain(Color(0.72, 0.62, 0.42)))
	for i in range(3):
		_box(shelf, "Board", Vector3(0.5, 0.025, 0.12), Vector3(0.2, -0.635 + float(i) * 0.026, 0.15), _wood(Color(1.0, 0.88, 0.7)))


static func _vise(parent: Node3D, jaw_center: float) -> void:
	var vise := _group(parent, "Vise")
	var steel := _metal(Color(0.42, 0.44, 0.48))
	var iron := _metal(Color(0.22, 0.22, 0.25))
	var reach := jaw_center + 0.1
	_box(vise, "Base", Vector3(reach * 2.0 + 0.3, 0.04, 0.34), Vector3(0.0, 0.02, 0.0), iron)
	for side: float in [-1.0, 1.0]:
		_box(vise, "Jaw", Vector3(0.1, 0.2, 0.3), Vector3(side * jaw_center, 0.14, 0.0), steel)
		_box(vise, "JawFace", Vector3(0.02, 0.17, 0.26), Vector3(side * (jaw_center - 0.06), 0.15, 0.0), _plain(Color(0.28, 0.2, 0.14)))
		_box(vise, "JawBolt", Vector3(0.12, 0.05, 0.05), Vector3(side * jaw_center, 0.27, 0.0), iron)
	var rod := _cylinder(vise, "Screw", 0.018, reach * 2.0 + 0.5, Vector3(0.0, 0.09, 0.1), iron)
	rod.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	var handle := _cylinder(vise, "Handle", 0.012, 0.26, Vector3(reach + 0.28, 0.09, 0.1), steel)
	handle.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	_cylinder(vise, "HandleKnobA", 0.025, 0.03, Vector3(reach + 0.28, 0.09, 0.23), iron).rotation_degrees = Vector3(90.0, 0.0, 0.0)
	_cylinder(vise, "HandleKnobB", 0.025, 0.03, Vector3(reach + 0.28, 0.09, -0.03), iron).rotation_degrees = Vector3(90.0, 0.0, 0.0)


static func _tool_board(parent: Node3D) -> void:
	var board := _group(parent, "ToolBoard")
	board.position = Vector3(0.0, 0.0, -DEPTH * 0.5 + 0.03)
	var wood := _wood(Color(0.78, 0.6, 0.42))
	var steel := _metal(Color(0.6, 0.62, 0.66))
	var iron := _metal(Color(0.22, 0.22, 0.25))
	var handle_wood := _wood(Color(1.0, 0.85, 0.65))
	_box(board, "Panel", Vector3(WIDTH - 0.2, 0.9, 0.04), Vector3(0.0, 0.62, 0.0), wood)
	for x: float in [-0.95, 0.95]:
		_box(board, "Batten", Vector3(0.08, 0.96, 0.05), Vector3(x, 0.62, 0.0), _wood(Color(0.62, 0.46, 0.32)))
	_box(board, "ToolShelf", Vector3(WIDTH - 0.3, 0.04, 0.12), Vector3(0.0, 0.3, 0.07), _wood(Color(0.62, 0.46, 0.32)))
	for i in range(PAINT_COLORS.size()):
		var jar_x := 0.12 + float(i) * 0.14
		_cylinder(board, "PaintJar", 0.045, 0.07, Vector3(jar_x, 0.355, 0.07), _glow(PAINT_COLORS[i], 0.15))
		_cylinder(board, "PaintLid", 0.047, 0.018, Vector3(jar_x, 0.399, 0.07), _plain(Color(0.9, 0.9, 0.88)))

	# Hammer.
	_box(board, "HammerHandle", Vector3(0.03, 0.3, 0.025), Vector3(-0.8, 0.7, 0.05), handle_wood)
	_box(board, "HammerHead", Vector3(0.14, 0.05, 0.05), Vector3(-0.8, 0.87, 0.05), steel)
	# Saw.
	_box(board, "SawBlade", Vector3(0.38, 0.1, 0.008), Vector3(-0.45, 0.78, 0.04), steel)
	_box(board, "SawHandle", Vector3(0.09, 0.12, 0.03), Vector3(-0.22, 0.78, 0.05), handle_wood)
	# Chisels, one for each shade of metal.
	for i in range(4):
		var x := -0.06 + float(i) * 0.1
		_box(board, "ChiselBlade", Vector3(0.025, 0.2, 0.012), Vector3(x, 0.77, 0.04), steel)
		_box(board, "ChiselHandle", Vector3(0.03, 0.12, 0.03), Vector3(x, 0.61, 0.05), _wood(Color(0.85 - float(i) * 0.06, 0.55, 0.3)))
	# Pliers and calipers.
	_box(board, "PliersA", Vector3(0.02, 0.22, 0.012), Vector3(0.5, 0.78, 0.045), iron).rotation_degrees = Vector3(0.0, 0.0, 8.0)
	_box(board, "PliersB", Vector3(0.02, 0.22, 0.012), Vector3(0.54, 0.78, 0.045), iron).rotation_degrees = Vector3(0.0, 0.0, -8.0)
	_box(board, "PliersGrip", Vector3(0.08, 0.1, 0.03), Vector3(0.52, 0.62, 0.05), _plain(Color(0.8, 0.15, 0.12)))
	# Brush and rope.
	_box(board, "BrushHandle", Vector3(0.025, 0.24, 0.02), Vector3(0.75, 0.74, 0.05), handle_wood)
	_box(board, "BrushBristles", Vector3(0.04, 0.07, 0.03), Vector3(0.75, 0.59, 0.05), _plain(Color(0.9, 0.82, 0.55)))
	var rope := _cylinder(board, "HangingRope", 0.1, 0.05, Vector3(-0.3, 0.48, 0.06), _plain(Color(0.72, 0.62, 0.42)))
	rope.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	# Hooks.
	for x: float in [-0.8, -0.45, -0.06, 0.04, 0.14, 0.24, 0.5, 0.75]:
		_cylinder(board, "Hook", 0.01, 0.05, Vector3(x, 0.93, 0.045), iron).rotation_degrees = Vector3(90.0, 0.0, 0.0)
	# Lantern hanging at the right end of the board.
	var lantern := _group(board, "Lantern")
	lantern.position = Vector3(0.9, 0.82, 0.12)
	_box(lantern, "Glass", Vector3(0.11, 0.15, 0.11), Vector3.ZERO, _glow(Color(1.0, 0.78, 0.4)))
	_box(lantern, "Cap", Vector3(0.14, 0.03, 0.14), Vector3(0.0, 0.09, 0.0), iron)
	_box(lantern, "Base", Vector3(0.14, 0.03, 0.14), Vector3(0.0, -0.09, 0.0), iron)
	_cylinder(lantern, "Ring", 0.025, 0.02, Vector3(0.0, 0.13, 0.0), iron)


static func _top_items(parent: Node3D) -> void:
	var items := _group(parent, "TopItems")
	var steel := _metal(Color(0.6, 0.62, 0.66))
	var iron := _metal(Color(0.22, 0.22, 0.25))
	# Mallet and anvil on the left.
	_box(items, "MalletHead", Vector3(0.14, 0.07, 0.07), Vector3(-0.8, 0.04, 0.2), _wood(Color(0.85, 0.65, 0.45)))
	var mallet_handle := _cylinder(items, "MalletHandle", 0.014, 0.28, Vector3(-0.8, 0.03, 0.04), _wood(Color(1.0, 0.85, 0.65)))
	mallet_handle.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	_box(items, "AnvilBase", Vector3(0.18, 0.04, 0.12), Vector3(-0.55, 0.02, 0.22), iron)
	_box(items, "AnvilWaist", Vector3(0.08, 0.05, 0.08), Vector3(-0.55, 0.065, 0.22), iron)
	_box(items, "AnvilFace", Vector3(0.26, 0.04, 0.1), Vector3(-0.55, 0.11, 0.22), iron)
	# The six improvement supplies, coloured like their buttons.
	var supplies := [
		["Chisel", Color(0.7, 0.72, 0.75)],
		["PolishTin", Color(0.9, 0.9, 0.6)],
		["ClayJar", Color(0.6, 0.4, 0.28)],
		["GrooveTool", Color(0.5, 0.7, 0.9)],
		["PuttyTub", Color(0.7, 0.6, 0.3)],
		["WaxTin", Color(0.55, 0.85, 0.75)],
	]
	for i in range(supplies.size()):
		var x := 0.62 + float(i % 3) * 0.16
		var z := 0.22 - float(floori(i / 3.0)) * 0.22
		var color: Color = supplies[i][1]
		_cylinder(items, supplies[i][0], 0.06, 0.07, Vector3(x, 0.035, z), _plain(color))
		_cylinder(items, "Lid", 0.064, 0.015, Vector3(x, 0.078, z), _plain(color.darkened(0.3)))
	# Brush cup and sandpaper.
	_cylinder(items, "BrushCup", 0.05, 0.1, Vector3(-0.1, 0.05, 0.3), _plain(Color(0.7, 0.3, 0.25)))
	for i in range(3):
		var brush := _cylinder(items, "CupBrush", 0.008, 0.18, Vector3(-0.12 + float(i) * 0.03, 0.15, 0.3), _wood(Color(1.0, 0.85, 0.65)))
		brush.rotation_degrees = Vector3(0.0, 0.0, 10.0 - float(i) * 10.0)
	_box(items, "Sandpaper", Vector3(0.18, 0.006, 0.12), Vector3(0.08, 0.004, 0.3), _plain(Color(0.78, 0.7, 0.52)))
	_box(items, "Rag", Vector3(0.14, 0.02, 0.1), Vector3(-0.28, 0.012, -0.28), _plain(Color(0.65, 0.2, 0.2)))
	_box(items, "WhetStone", Vector3(0.2, 0.03, 0.06), Vector3(-0.3, 0.017, -0.12), _plain(Color(0.55, 0.55, 0.52)))
	_box(items, "Calipers", Vector3(0.12, 0.012, 0.012), Vector3(0.1, 0.01, -0.3), steel)


static func _group(parent: Node3D, group_name: String) -> Node3D:
	var node := Node3D.new()
	node.name = group_name
	parent.add_child(node)
	return node


static func _box(parent: Node3D, part_name: String, size: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _mesh(parent, part_name, mesh, at, material)


static func _cylinder(parent: Node3D, part_name: String, radius: float, height: float, at: Vector3, material: Material) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 12
	mesh.rings = 1
	return _mesh(parent, part_name, mesh, at, material)


static func _mesh(parent: Node3D, part_name: String, mesh: Mesh, at: Vector3, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = part_name
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	parent.add_child(instance)
	return instance


static var _materials := {}


static func _wood(tint: Color) -> StandardMaterial3D:
	var key := "wood%s" % tint.to_html()
	if _materials.has(key):
		return _materials[key]
	var material := StandardMaterial3D.new()
	material.albedo_texture = PLANKS
	material.albedo_color = tint
	material.normal_enabled = true
	material.normal_texture = PLANKS_NORMAL
	material.uv1_triplanar = true
	material.uv1_scale = Vector3.ONE * 1.4
	material.roughness = 0.85
	_materials[key] = material
	return material


static func _metal(color: Color) -> StandardMaterial3D:
	var key := "metal%s" % color.to_html()
	if _materials.has(key):
		return _materials[key]
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = 0.85
	material.roughness = 0.38
	_materials[key] = material
	return material


static func _plain(color: Color) -> StandardMaterial3D:
	var key := "plain%s" % color.to_html()
	if _materials.has(key):
		return _materials[key]
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.8
	_materials[key] = material
	return material


static func _glow(color: Color, strength: float = 1.2) -> StandardMaterial3D:
	var key := "glow%s%s" % [color.to_html(), strength]
	if _materials.has(key):
		return _materials[key]
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = strength
	material.roughness = 0.4
	_materials[key] = material
	return material