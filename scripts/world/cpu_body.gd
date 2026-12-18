class_name CpuBody
extends Node3D
## A CPU player's cylinder. Wanders around the beach during prep; later milestones place it for throws.

const WALK_SPEED := 1.2
const TURN_SPEED := 5.0

var info: PlayerInfo
var boundary_transform := Transform3D.IDENTITY

var _body: MeshInstance3D
var _target := Vector3.ZERO
var _wait := 0.0
var _rng := RandomNumberGenerator.new()


func _init(p_info: PlayerInfo = null) -> void:
	info = p_info


func _ready() -> void:
	_rng.randomize()
	var mesh := CylinderMesh.new()
	mesh.height = 1.8
	mesh.top_radius = 0.35
	mesh.bottom_radius = 0.35
	var material := StandardMaterial3D.new()
	material.albedo_color = info.color
	var body := MeshInstance3D.new()
	body.mesh = mesh
	body.material_override = material
	body.position.y = 0.9
	add_child(body)
	_body = body

	var tag := Label3D.new()
	tag.text = info.display_name
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.pixel_size = 0.005
	tag.font_size = 48
	tag.outline_size = 12
	tag.modulate = info.color.lightened(0.3)
	tag.position.y = 2.25
	add_child(tag)

	position = _random_spot()
	_pick_target()
	EventBus.phase_changed.connect(_on_phase_changed)


func _on_phase_changed(new_phase: int, _old_phase: int) -> void:
	if new_phase == GameTypes.Phase.STICKS or new_phase == GameTypes.Phase.PREP:
		_wait = 0.0
		_pick_target()


func _process(delta: float) -> void:
	if GameManager.phase != GameTypes.Phase.PREP and GameManager.phase != GameTypes.Phase.STICKS:
		return
	if _wait > 0.0:
		_wait -= delta
		return
	var offset := Vector3(_target.x - position.x, 0.0, _target.z - position.z)
	if offset.length() < 0.1:
		_wait = _rng.randf_range(1.0, 4.0)
		_pick_target()
		return
	var direction := offset.normalized()
	position += direction * WALK_SPEED * delta
	position.y = WorldShape.height_at(position.x, position.z)
	var wanted_yaw := atan2(-direction.x, -direction.z)
	rotation.y = lerp_angle(rotation.y, wanted_yaw, minf(delta * TURN_SPEED, 1.0))


func _pick_target() -> void:
	_target = _random_spot()


## Stands at a throwing spot, facing the lake.
func place_at(spot: Vector2) -> void:
	position = Vector3(spot.x, WorldShape.height_at(spot.x, spot.y), spot.y)
	rotation.y = 0.0


func get_hand_origin() -> Vector3:
	return global_position + Vector3(0.0, 1.3, -0.4)


func celebrate() -> void:
	var tween := create_tween()
	for i in range(3):
		tween.tween_property(_body, "position:y", 1.6, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(_body, "position:y", 0.9, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func play_throw() -> void:
	var tween := create_tween()
	tween.tween_property(_body, "rotation:x", -0.35, 0.25)
	tween.tween_property(_body, "rotation:x", 0.3, 0.12)
	tween.tween_property(_body, "rotation:x", 0.0, 0.35)


func _random_spot() -> Vector3:
	if GameManager.phase == GameTypes.Phase.STICKS:
		var x := _rng.randf_range(-WorldShape.STICK_HALF_WIDTH + 2.0, WorldShape.STICK_HALF_WIDTH - 2.0)
		var z := _rng.randf_range(WorldShape.STICK_FRONT_Z, WorldShape.STICK_BACK_Z - 2.0)
		return _boundary_spot(x, z)
	for attempt in range(20):
		var x := _rng.randf_range(-12.0, 14.0)
		var z := _rng.randf_range(5.5, 12.0)
		var point := _boundary_spot(x, z)
		if Vector2(point.x, point.z).distance_to(WorldShape.OFFICIAL_POSITION) < 2.0:
			continue
		return point
	return _boundary_spot(0.0, 8.0)


func _boundary_spot(x: float, z: float) -> Vector3:
	var point := boundary_transform * Vector3(x, 0.0, z)
	point.y = WorldShape.height_at(point.x, point.z)
	return point
