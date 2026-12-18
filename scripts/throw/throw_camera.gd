class_name ThrowCamera
extends Camera3D
## Chase camera that trails a flying rock from behind and above.

var travel_direction := Vector3.FORWARD

var _target: Node3D
var _previous := Vector3.ZERO
var _has_previous := false


func follow(node: Node3D) -> void:
	_target = node
	_has_previous = false


func release() -> void:
	_target = null


func _process(delta: float) -> void:
	if _target == null:
		return
	var target_position := _target.global_position
	if _has_previous:
		var moved := target_position - _previous
		moved.y = 0.0
		if moved.length() > 0.001:
			travel_direction = travel_direction.lerp(moved.normalized(), minf(delta * 4.0, 1.0)).normalized()
	_previous = target_position
	_has_previous = true

	var wanted := target_position - travel_direction * 4.0 + Vector3.UP * 1.4
	wanted.y = maxf(wanted.y, 0.6)
	global_position = global_position.lerp(wanted, minf(delta * 5.0, 1.0))
	look_at(target_position + travel_direction * 2.0 + Vector3(0.0, 0.3, 0.0), Vector3.UP)
