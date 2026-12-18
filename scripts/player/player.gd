class_name Player
extends CharacterBody3D
## First-person player: WASD, mouse look, crouch, and the "look down to examine stones" prompt.
## Esc frees the mouse and a click recaptures it (development convenience).

const WALK_SPEED := 4.0
const CROUCH_SPEED := 2.0
const WADING_FACTOR := 0.75
const GRAVITY := 18.0
const MOUSE_SENSITIVITY := 0.0025
const MAX_PITCH := 1.48
const LOOK_DOWN_PITCH := -0.96
const STAND_EYE_HEIGHT := 1.6
const CROUCH_EYE_HEIGHT := 1.0
const SELF_VISUAL_LAYER := 2
const REACH := 3.0
const GROUND_TOLERANCE := 1.0
const SEATED_EYE_HEIGHT := 1.25

signal dither_settings_requested
signal mouse_recaptured

var _pitch := 0.0
var _head: Node3D
var _camera: Camera3D
var _ray: RayCast3D
var _body: MeshInstance3D
var beach_polygon := PackedVector2Array()
var _prompt := ""
var _action := Callable()
var _held_stick: MeshInstance3D
@export var scene_managed := false
var _preview_mode := false
var _controls_locked := false
var _inside_cabin := false
var _dither_controls_open := false
var _seated := false
var _stand_position := Vector3.ZERO


func _ready() -> void:
	if scene_managed:
		$EditorVisual.hide()
		visible = false
		set_physics_process(false)
		return
	_initialize_player()


func activate_scene_player(polygon: PackedVector2Array, preview: bool = false) -> void:
	beach_polygon = polygon
	_preview_mode = preview
	_initialize_player()
	visible = true
	set_physics_process(true)


func _initialize_player() -> void:
	add_to_group(&"player")
	collision_layer = 0
	collision_mask = WorldShape.LAYER_WORLD | WorldShape.LAYER_BOUNDARY

	var shape := CylinderShape3D.new()
	shape.height = 1.8
	shape.radius = 0.35
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 0.9
	add_child(collision)

	var body_mesh := CylinderMesh.new()
	body_mesh.height = 1.8
	body_mesh.top_radius = 0.35
	body_mesh.bottom_radius = 0.35
	var body_material := StandardMaterial3D.new()
	body_material.albedo_color = GameManager.player_color
	var body := MeshInstance3D.new()
	body.mesh = body_mesh
	body.material_override = body_material
	body.position.y = 0.9
	body.layers = 1 << (SELF_VISUAL_LAYER - 1)
	add_child(body)
	_body = body

	var tag := Label3D.new()
	tag.text = GameManager.player_name
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.pixel_size = 0.005
	tag.font_size = 48
	tag.outline_size = 12
	tag.modulate = GameManager.player_color.lightened(0.3)
	tag.position.y = 2.25
	tag.layers = 1 << (SELF_VISUAL_LAYER - 1)
	add_child(tag)

	_head = Node3D.new()
	_head.position.y = STAND_EYE_HEIGHT
	add_child(_head)

	_camera = Camera3D.new()
	_camera.fov = 75.0
	_camera.far = 1600.0
	_camera.set_cull_mask_value(SELF_VISUAL_LAYER, false)
	_head.add_child(_camera)
	_camera.make_current()

	_ray = RayCast3D.new()
	_ray.target_position = Vector3(0.0, 0.0, -REACH)
	# Solid world geometry is included so walls and floors block anything behind them.
	_ray.collision_mask = WorldShape.LAYER_INTERACTABLE | WorldShape.LAYER_WORLD
	_camera.add_child(_ray)


func can_act() -> bool:
	var phase := GameManager.phase
	return not _controls_locked and not _dither_controls_open and (_preview_mode or phase == GameTypes.Phase.PREP or phase == GameTypes.Phase.STICKS) and not GameManager.is_ui_open()


func set_dither_controls_open(open: bool) -> void:
	_dither_controls_open = open
	if open:
		velocity = Vector3.ZERO
		_prompt = ""
		_action = Callable()
		EventBus.prompt_changed.emit("")


func is_dither_controls_open() -> bool:
	return _dither_controls_open


func recapture_mouse() -> void:
	if _preview_mode:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		GameManager.apply_mouse_mode()
	mouse_recaptured.emit()


func set_slide_locked(locked: bool) -> void:
	_controls_locked = locked
	set_physics_process(not locked)
	velocity = Vector3.ZERO
	_body.rotation.x = deg_to_rad(-55.0) if locked else 0.0
	_body.position.y = 0.45 if locked else 0.9
	if locked:
		_prompt = ""
		_action = Callable()
		EventBus.prompt_changed.emit("")


func set_cabin_mode(inside: bool) -> void:
	_inside_cabin = inside
	_seated = false
	_prompt = ""
	_action = Callable()
	EventBus.prompt_changed.emit("")


## Sits the player at a seat; they stay put and can look around until they stand up.
func sit_at(seat_position: Vector3, yaw: float) -> void:
	if _seated:
		return
	_stand_position = global_position
	global_position = seat_position
	rotation.y = yaw
	velocity = Vector3.ZERO
	_seated = true


func stand_up() -> void:
	if not _seated:
		return
	_seated = false
	global_position = _stand_position
	velocity = Vector3.ZERO


func is_seated() -> bool:
	return _seated


func set_ride_view(yaw: float, pitch: float, eye_height: float) -> void:
	rotation.y = yaw
	_pitch = pitch
	_head.rotation.x = pitch
	_head.position.y = eye_height


func get_camera() -> Camera3D:
	return _camera


## Shows (or removes) the stick in the player's hand.
func show_held_stick(shown: bool) -> void:
	if _held_stick != null:
		_held_stick.queue_free()
		_held_stick = null
	if not shown:
		return
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.016
	mesh.bottom_radius = 0.024
	mesh.height = 0.8
	mesh.radial_segments = 6
	mesh.rings = 1
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.42, 0.28, 0.16)
	_held_stick = MeshInstance3D.new()
	_held_stick.mesh = mesh
	_held_stick.material_override = material
	_held_stick.position = Vector3(0.3, -0.3, -0.6)
	_held_stick.rotation_degrees = Vector3(60.0, 20.0, -25.0)
	var held_data := GameManager.held_stick
	var leaf_rng := RandomNumberGenerator.new()
	leaf_rng.seed = 7
	StickLeaves.attach(_held_stick, held_data.leaves if held_data != null else 0, Vector3.UP, 0.8, leaf_rng)
	_camera.add_child(_held_stick)


func celebrate() -> void:
	var tween := create_tween()
	for i in range(3):
		tween.tween_property(_body, "position:y", 1.6, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(_body, "position:y", 0.9, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func make_camera_current() -> void:
	_camera.make_current()


func get_aim_yaw() -> float:
	return rotation.y


func get_aim_pitch() -> float:
	return _pitch


## Where a thrown rock leaves the hand.
func get_hand_origin() -> Vector3:
	var camera_transform := _camera.global_transform
	return camera_transform.origin - camera_transform.basis.z * 0.4 + Vector3.DOWN * 0.3


## Moves the player to a throwing spot facing the lake.
func enter_throw_stance(spot: Vector2) -> void:
	show_held_stick(false)
	global_position = Vector3(spot.x, WorldShape.height_at(spot.x, spot.y) + 0.05, spot.y)
	velocity = Vector3.ZERO
	rotation.y = 0.0
	_pitch = 0.0
	_head.rotation.x = 0.0
	_head.position.y = STAND_EYE_HEIGHT


## Puts the player back at the start of the beach for the next preparation.
func return_to_beach() -> void:
	enter_throw_stance(WorldShape.SPAWN_POINT)


func aim_look(relative: Vector2, yaw_limit: float) -> void:
	rotation.y = clampf(rotation.y - relative.x * MOUSE_SENSITIVITY, -yaw_limit, yaw_limit)
	_pitch = clampf(_pitch - relative.y * MOUSE_SENSITIVITY, -0.6, 1.2)
	_head.rotation.x = _pitch


func _unhandled_input(event: InputEvent) -> void:
	if GameManager.is_ui_open():
		return
	if event.is_action_pressed("ui_cancel"):
		if dither_settings_requested.get_connections().is_empty():
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			dither_settings_requested.emit()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.is_pressed() and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		recapture_mouse()
		return
	if not can_act():
		return

	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var motion := event as InputEventMouseMotion
		rotate_y(-motion.relative.x * MOUSE_SENSITIVITY)
		_pitch = clampf(_pitch - motion.relative.y * MOUSE_SENSITIVITY, -MAX_PITCH, MAX_PITCH)
		_head.rotation.x = _pitch
	elif event.is_action_pressed("inventory"):
		if not _preview_mode:
			EventBus.ui_requested.emit(&"inventory")
	elif event.is_action_pressed("trick_book"):
		if not _preview_mode:
			EventBus.ui_requested.emit(&"trick_book")
	elif event.is_action_pressed("use"):
		if _seated:
			stand_up()
		elif _action.is_valid():
			_action.call()


func _physics_process(delta: float) -> void:
	var active := can_act()
	if _seated:
		velocity = Vector3.ZERO
		_head.position.y = lerpf(_head.position.y, SEATED_EYE_HEIGHT, minf(delta * 10.0, 1.0))
		_update_prompt(active)
		return
	var crouching := active and Input.is_action_pressed("crouch")
	var speed := CROUCH_SPEED if crouching else WALK_SPEED
	if not _inside_cabin and WorldShape.height_at(global_position.x, global_position.z) < WorldShape.WATER_LEVEL:
		speed *= WADING_FACTOR

	var input_direction := Vector2.ZERO
	if active:
		input_direction = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var wish := (global_transform.basis * Vector3(input_direction.x, 0.0, input_direction.y)).normalized()
	velocity.x = wish.x * speed
	velocity.z = wish.z * speed
	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= GRAVITY * delta
	move_and_slide()

	for i in range(get_slide_collision_count()):
		var collision := get_slide_collision(i)
		var collider := collision.get_collider()
		if collider is PlayBoundary:
			(collider as PlayBoundary).on_player_hit(collision.get_position())

	var eye_target := CROUCH_EYE_HEIGHT if crouching else STAND_EYE_HEIGHT
	_head.position.y = lerpf(_head.position.y, eye_target, minf(delta * 10.0, 1.0))
	_update_prompt(active)


func _update_prompt(active: bool) -> void:
	var prompt := ""
	var action := Callable()
	var interactable := _looked_at_interactable()
	if active and _seated:
		prompt = "[F] Stand up"
	elif active and interactable != null:
		prompt = "[F] %s" % interactable.prompt_text
		action = interactable.activate.bind(self)
	elif active and _can_examine_stones():
		prompt = "[F] Examine stones"
		action = _request_stone_search
	if prompt != _prompt:
		_prompt = prompt
		EventBus.prompt_changed.emit(prompt)
	_action = action


## The nearest solid thing in reach decides: an object behind a wall or floor is never targeted.
func _looked_at_interactable() -> Interactable:
	if not _ray.is_colliding():
		return null
	return _ray.get_collider() as Interactable


func _can_examine_stones() -> bool:
	if _inside_cabin or GameManager.phase != GameTypes.Phase.PREP or _pitch >= LOOK_DOWN_PITCH:
		return false
	if global_position.y - WorldShape.height_at(global_position.x, global_position.z) > GROUND_TOLERANCE:
		return false
	return Geometry2D.is_point_in_polygon(Vector2(global_position.x, global_position.z), beach_polygon)


func _request_stone_search() -> void:
	EventBus.ui_requested.emit(&"rock_search")
