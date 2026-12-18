class_name HandView
extends SubViewportContainer
## The thrower's hand holding the rock, shown in the bottom-right corner. Winds up as the meter charges.

const BASE_POSITION := Vector3(0.1, -0.12, 0.0)
const BASE_ROTATION := Vector3(-0.3, 0.25, 0.1)
const SKIN := Color(0.85, 0.65, 0.52)

var _hand: Node3D
var _rock_view: RockView
var _style: ThrowStyle
var _tween: Tween
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	stretch = true
	custom_minimum_size = Vector2(280.0, 280.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	var environment := Environment.new()
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.6, 0.6, 0.65)
	environment.ambient_light_energy = 0.8
	var world := World3D.new()
	world.environment = environment

	var viewport := SubViewport.new()
	viewport.world_3d = world
	viewport.transparent_bg = true
	viewport.msaa_3d = Viewport.MSAA_4X
	add_child(viewport)

	var camera := Camera3D.new()
	camera.fov = 40.0
	camera.position = Vector3(0.0, 0.0, 0.9)
	viewport.add_child(camera)

	var light := DirectionalLight3D.new()
	light.transform = Transform3D(Basis.looking_at(Vector3(-0.4, -0.8, -0.6), Vector3.UP), Vector3.ZERO)
	viewport.add_child(light)

	_hand = Node3D.new()
	_hand.scale = Vector3.ONE * 1.5
	viewport.add_child(_hand)
	_build_hand()

	_rock_view = RockView.new()
	_rock_view.position = Vector3(0.0, 0.06, -0.03)
	_rock_view.scale = Vector3.ONE * 1.8
	_rock_view.visible = false
	_hand.add_child(_rock_view)
	_apply_pose(0.0)


func show_rock(data: RockData) -> void:
	_kill_tween()
	_rock_view.show_rock(data)
	_rock_view.visible = true
	visible = true
	_apply_pose(0.0)


func set_style(style: ThrowStyle) -> void:
	_style = style


func set_charge(charge: float) -> void:
	_apply_pose(clampf(charge, 0.0, 1.0))


func play_throw() -> void:
	if _style == null:
		return
	_kill_tween()
	var release_offset := Vector3(-_style.windup_offset.x * 0.6, -_style.windup_offset.y * 0.6, _style.windup_offset.z - 0.45)
	var release_rotation := -_style.windup_rotation * 0.8
	_tween = create_tween()
	_tween.tween_property(_hand, "position", BASE_POSITION + release_offset, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(_hand, "rotation", BASE_ROTATION + release_rotation, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_callback(_rock_view.hide)
	_tween.tween_interval(0.3)
	_tween.tween_property(_hand, "position", BASE_POSITION, 0.3)
	_tween.parallel().tween_property(_hand, "rotation", BASE_ROTATION, 0.3)


func _apply_pose(charge: float) -> void:
	var offset := Vector3.ZERO
	var turn := Vector3.ZERO
	if _style != null:
		offset = _style.windup_offset * charge
		turn = _style.windup_rotation * charge
	if charge > 0.95:
		offset += Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0), 0.0) * 0.004
	_hand.position = BASE_POSITION + offset
	_hand.rotation = BASE_ROTATION + turn


func _kill_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()


func _build_hand() -> void:
	var skin := StandardMaterial3D.new()
	skin.albedo_color = SKIN
	skin.roughness = 0.8
	_add_part(Vector3(0.16, 0.04, 0.2), Vector3.ZERO, Vector3.ZERO, skin)
	for i in range(4):
		_add_part(Vector3(0.035, 0.03, 0.11), Vector3(-0.06 + float(i) * 0.04, 0.0, -0.15), Vector3(-0.25, 0.0, 0.0), skin)
	_add_part(Vector3(0.04, 0.03, 0.09), Vector3(0.1, 0.0, -0.03), Vector3(0.0, 0.6, 0.0), skin)


func _add_part(size: Vector3, at: Vector3, turn: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	instance.rotation = turn
	_hand.add_child(instance)
