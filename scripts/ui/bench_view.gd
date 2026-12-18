class_name BenchView
extends SubViewportContainer
## The workbench scene seen through a viewport: a rock in a vise, tools on the table.
## Left-drag paints, right-drag turns the rock. Emits UV points; the window decides what to paint.

signal paint_requested(uv: Vector2)
signal paint_batch_done

const ROCK_DISPLAY_SIZE := 0.9
const MODEL_SCALE := 1.45

var painting_enabled := false

var _camera: Camera3D
var _scene_root: Node3D
var _pivot: Node3D
var _holder: Node3D
var _rock_view: RockView
var _data: RockData
var _painter: RockPainter
var _painting := false
var _rotating := false
var _last_paint_position := Vector2.ZERO
var _tool: MeshInstance3D
var _tool_tween: Tween
var _dust: CPUParticles3D


func _init() -> void:
	stretch = true
	custom_minimum_size = Vector2(440.0, 290.0)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.14, 0.11, 0.09)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.75, 0.68, 0.6)
	environment.ambient_light_energy = 0.7
	var world := World3D.new()
	world.environment = environment

	var viewport := SubViewport.new()
	viewport.world_3d = world
	viewport.msaa_3d = Viewport.MSAA_4X
	add_child(viewport)

	_scene_root = Node3D.new()
	viewport.add_child(_scene_root)

	_camera = Camera3D.new()
	_camera.fov = 32.0
	var camera_position := Vector3(0.0, 1.25, 3.3)
	_camera.transform = Transform3D(Basis.looking_at(Vector3(0.0, 0.45, 0.0) - camera_position, Vector3.UP), camera_position)
	_scene_root.add_child(_camera)

	var key_light := DirectionalLight3D.new()
	key_light.transform = Transform3D(Basis.looking_at(Vector3(-0.3, -1.0, -0.5), Vector3.UP), Vector3.ZERO)
	key_light.light_energy = 0.9
	_scene_root.add_child(key_light)

	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0.0, 1.6, 0.6)
	lamp.light_color = Color(1.0, 0.85, 0.6)
	lamp.light_energy = 1.5
	lamp.omni_range = 5.0
	_scene_root.add_child(lamp)

	_build_bench()

	_pivot = Node3D.new()
	_pivot.position = Vector3(0.0, 0.4, 0.0)
	_scene_root.add_child(_pivot)
	_holder = Node3D.new()
	_pivot.add_child(_holder)
	_rock_view = RockView.new()
	_rock_view.visible = false
	_holder.add_child(_rock_view)


func set_rock(data: RockData) -> void:
	_data = data
	_rock_view.show_rock(data)
	_rock_view.visible = true
	_holder.scale = Vector3.ONE * (ROCK_DISPLAY_SIZE / data.largest_dimension())
	_pivot.rotation = Vector3(0.35, 0.0, 0.0)
	_painter = RockPainter.new(_rock_view.mesh as ArrayMesh, data.largest_dimension())


func clear_rock() -> void:
	_data = null
	_painter = null
	_painting = false
	_rock_view.visible = false


func refresh_rock_paint() -> void:
	if _data != null:
		_rock_view.refresh_paint(_data)


func play_tool(tool_color: Color) -> void:
	stop_tool()
	var box := BoxMesh.new()
	box.size = Vector3(0.08, 0.08, 0.5)
	var material := StandardMaterial3D.new()
	material.albedo_color = tool_color
	_tool = MeshInstance3D.new()
	_tool.mesh = box
	_tool.material_override = material
	_tool.position = Vector3(-0.5, 1.0, 0.25)
	_scene_root.add_child(_tool)

	_tool_tween = create_tween().set_loops()
	_tool_tween.tween_property(_tool, "position", Vector3(0.5, 0.8, 0.25), 0.25)
	_tool_tween.tween_property(_tool, "position", Vector3(-0.5, 1.0, 0.25), 0.25)

	_dust = CPUParticles3D.new()
	_dust.position = Vector3(0.0, 0.4, 0.3)
	_dust.amount = 40
	_dust.lifetime = 0.8
	_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_dust.emission_sphere_radius = 0.28
	_dust.direction = Vector3.UP
	_dust.spread = 70.0
	_dust.initial_velocity_min = 0.3
	_dust.initial_velocity_max = 0.9
	_dust.gravity = Vector3(0.0, -1.0, 0.0)
	var speck := QuadMesh.new()
	speck.size = Vector2(0.035, 0.035)
	var speck_material := StandardMaterial3D.new()
	speck_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	speck_material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	speck_material.albedo_color = tool_color.lightened(0.35)
	speck.material = speck_material
	_dust.mesh = speck
	_scene_root.add_child(_dust)


func stop_tool() -> void:
	if _tool_tween != null and _tool_tween.is_valid():
		_tool_tween.kill()
	if _tool != null:
		_tool.queue_free()
		_tool = null
	if _dust != null:
		_dust.queue_free()
		_dust = null


func _gui_input(event: InputEvent) -> void:
	if _data == null:
		return
	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index == MOUSE_BUTTON_LEFT:
			_painting = button.pressed and painting_enabled
			if _painting:
				_last_paint_position = button.position
				_paint_at(button.position)
				paint_batch_done.emit()
		elif button.button_index == MOUSE_BUTTON_RIGHT:
			_rotating = button.pressed
	elif event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		if _rotating:
			_pivot.global_rotate(Vector3.UP, motion.relative.x * 0.01)
			_pivot.global_rotate(Vector3.RIGHT, motion.relative.y * 0.01)
		elif _painting and painting_enabled:
			_paint_stroke(motion.position)


func _paint_stroke(to: Vector2) -> void:
	var steps := clampi(ceili(_last_paint_position.distance_to(to) / 4.0), 1, 8)
	for step in range(1, steps + 1):
		_paint_at(_last_paint_position.lerp(to, float(step) / float(steps)))
	_last_paint_position = to
	paint_batch_done.emit()


func _paint_at(position_in_view: Vector2) -> void:
	var origin := _camera.project_ray_origin(position_in_view)
	var direction := _camera.project_ray_normal(position_in_view)
	var to_local := _rock_view.global_transform.affine_inverse()
	var uv := _painter.pick_uv(to_local * origin, to_local.basis * direction)
	if uv.x >= 0.0:
		paint_requested.emit(uv)


func _build_bench() -> void:
	var wall_material := StandardMaterial3D.new()
	wall_material.albedo_texture = WorkbenchModel.LOGS
	wall_material.albedo_color = Color(0.55, 0.42, 0.32)
	wall_material.normal_enabled = true
	wall_material.normal_texture = WorkbenchModel.LOGS_NORMAL
	wall_material.uv1_triplanar = true
	wall_material.uv1_scale = Vector3.ONE * 0.8
	wall_material.roughness = 0.9
	var wall := MeshInstance3D.new()
	var wall_mesh := BoxMesh.new()
	wall_mesh.size = Vector3(5.0, 3.0, 0.1)
	wall.mesh = wall_mesh
	wall.material_override = wall_material
	wall.position = Vector3(0.0, 1.0, -0.95)
	_scene_root.add_child(wall)

	var model := Node3D.new()
	model.scale = Vector3.ONE * MODEL_SCALE
	_scene_root.add_child(model)
	WorkbenchModel.build(model, 0.54)