class_name RockPreview
extends SubViewportContainer
## A small self-contained 3D view of one rock, for use inside buttons and panels.

var spinning := false

var _pivot: Node3D
var _rock_view: RockView


func _init(preview_size: int = 120) -> void:
	stretch = true
	custom_minimum_size = Vector2(preview_size, preview_size)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	var environment := Environment.new()
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.55, 0.58, 0.65)
	environment.ambient_light_energy = 0.8
	var world := World3D.new()
	world.environment = environment

	var viewport := SubViewport.new()
	viewport.world_3d = world
	viewport.transparent_bg = true
	viewport.msaa_3d = Viewport.MSAA_4X
	add_child(viewport)

	var camera := Camera3D.new()
	camera.fov = 30.0
	var camera_position := Vector3(0.0, 0.6, 2.6)
	camera.transform = Transform3D(Basis.looking_at(-camera_position, Vector3.UP), camera_position)
	viewport.add_child(camera)

	var light := DirectionalLight3D.new()
	light.transform = Transform3D(Basis.looking_at(Vector3(-0.5, -1.0, -0.6), Vector3.UP), Vector3.ZERO)
	light.light_energy = 1.3
	viewport.add_child(light)

	_pivot = Node3D.new()
	viewport.add_child(_pivot)
	_rock_view = RockView.new()
	_rock_view.rotation.x = 0.45
	_pivot.add_child(_rock_view)


func _process(delta: float) -> void:
	if spinning:
		_pivot.rotate_y(delta * 1.2)


func show_rock(data: RockData) -> void:
	_rock_view.show_rock(data)
	_pivot.scale = Vector3.ONE / data.largest_dimension()


func set_spinning(value: bool) -> void:
	spinning = value
