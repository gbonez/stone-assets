class_name Cinematics
extends Node
## Plays scripted camera shots (cutscenes) and then hands the view back to the player's camera.
##
## A shot is a Dictionary with "seconds" and one of:
##   "to" + "look_to"   glide the camera (and what it looks at) to these points
##   "follow" + "offset" trail a Node3D at that offset while looking at it
##   "orbit"            circle a point: {"center", "radius", "height", "from", "to", optional "look_height"}
## and optionally "on_start", a Callable run when the shot begins.
## Each shot starts from wherever the previous one ended.

signal started
signal finished

const RETURN_SECONDS := 0.9

var _camera: Camera3D
var _player: Player
var _tween: Tween
var _look := Vector3.ZERO
var _from_pos := Vector3.ZERO
var _from_look := Vector3.ZERO
var _on_done := Callable()
var _playing := false


static func orbit_point(center: Vector3, radius: float, height: float, angle: float) -> Vector3:
	return center + Vector3(sin(angle) * radius, height, cos(angle) * radius)


static func total_seconds(shots: Array) -> float:
	var total := 0.0
	for shot: Dictionary in shots:
		total += float(shot["seconds"])
	return total


func setup(player: Player) -> void:
	_player = player
	_camera = Camera3D.new()
	_camera.fov = 70.0
	_camera.far = 1600.0
	add_child(_camera)


func is_playing() -> bool:
	return _playing


## Runs the shots, then glides back to the player's view and calls on_done.
func play(shots: Array, on_done: Callable = Callable(), return_seconds: float = RETURN_SECONDS, follow_player_on_return: bool = false) -> void:
	_kill_tween()
	var player_view := _player.get_camera().global_transform
	_camera.global_transform = player_view
	_look = player_view.origin - player_view.basis.z * 20.0
	_camera.make_current()
	_on_done = on_done
	_playing = true
	started.emit()

	var all_shots := shots.duplicate()
	all_shots.append({
		"to": player_view.origin,
		"look_to": player_view.origin - player_view.basis.z * 20.0,
		"seconds": return_seconds,
		"return_to_player": follow_player_on_return,
	})
	_tween = create_tween()
	for shot: Dictionary in all_shots:
		_tween.tween_callback(_begin_shot.bind(shot))
		_tween.tween_method(_update_shot.bind(shot), 0.0, 1.0, float(shot["seconds"]))
	_tween.tween_callback(_finish)


## Jumps to the end of the cutscene, running everything that was still to come.
func skip() -> void:
	if _playing and _tween != null and _tween.is_valid():
		_tween.custom_step(1000.0)


## Abandons the cutscene without running its on_done callback.
func stop() -> void:
	if not _playing:
		return
	_kill_tween()
	_playing = false
	_on_done = Callable()
	_player.make_camera_current()
	finished.emit()


func _unhandled_input(event: InputEvent) -> void:
	if _playing and event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		skip()


func _begin_shot(shot: Dictionary) -> void:
	_from_pos = _camera.global_position
	_from_look = _look
	if shot.has("on_start"):
		(shot["on_start"] as Callable).call()


func _update_shot(progress: float, shot: Dictionary) -> void:
	var eased := smoothstep(0.0, 1.0, progress)
	if shot.has("on_progress"):
		(shot["on_progress"] as Callable).call(eased)
	if shot.get("first_person", false):
		_camera.global_transform = _player.get_camera().global_transform
		_look = _camera.global_position - _camera.global_basis.z * 20.0
		return
	var position := _camera.global_position
	var look := _look

	if shot.get("return_to_player", false):
		var view := _player.get_camera().global_transform
		position = _from_pos.lerp(view.origin, eased)
		look = _from_look.lerp(view.origin - view.basis.z * 20.0, eased)
	elif shot.has("follow"):
		var node := shot["follow"] as Node3D
		if is_instance_valid(node):
			var base := node.global_position
			var offset: Vector3 = shot["offset"]
			position = _from_pos.lerp(base + offset, eased)
			look = _from_look.lerp(base + Vector3(0.0, 0.5, 0.0), eased)
	elif shot.has("orbit"):
		var orbit: Dictionary = shot["orbit"]
		var center: Vector3 = orbit["center"]
		var angle := lerpf(float(orbit["from"]), float(orbit["to"]), progress)
		var wanted := orbit_point(center, float(orbit["radius"]), float(orbit["height"]), angle)
		var blend := smoothstep(0.0, 0.3, progress)
		position = _from_pos.lerp(wanted, blend)
		look = _from_look.lerp(center + Vector3(0.0, float(orbit.get("look_height", 1.0)), 0.0), blend)
	else:
		position = _from_pos.lerp(shot["to"], eased)
		look = _from_look.lerp(shot["look_to"], eased)

	_camera.global_position = position
	_look = look
	if position.distance_to(look) > 0.01:
		_camera.look_at(look, Vector3.UP)


func _finish() -> void:
	_playing = false
	_player.make_camera_current()
	finished.emit()
	var callback := _on_done
	_on_done = Callable()
	if callback.is_valid():
		callback.call()


func _kill_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
