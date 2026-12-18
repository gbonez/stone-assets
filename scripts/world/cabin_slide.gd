class_name CabinSlide
extends Interactable

signal ride_started
signal ride_finished

var _player: Player
var _cinematics: Cinematics
var _riding := false
var _exit_position := Vector3.ZERO
var _start_position := Vector3.ZERO
var _original_yaw := 0.0
var _original_pitch := 0.0


func _ready() -> void:
	collision_layer = WorldShape.LAYER_INTERACTABLE
	prompt_text = "Use slide"
	activated.connect(_start_ride)


func setup(player: Player, cinematics: Cinematics) -> void:
	_player = player
	_cinematics = cinematics
	EventBus.phase_changed.connect(_on_phase_changed)


func _start_ride() -> void:
	if _riding or _player == null or _cinematics == null or not _player.can_act() or _cinematics.is_playing():
		return
	_riding = true
	_player.set_slide_locked(true)
	ride_started.emit()
	_start_position = _player.global_position
	_original_yaw = _player.rotation.y
	_original_pitch = _player.get_aim_pitch()
	_exit_position = to_global(Vector3(0.0, 0.0, -3.7))
	_exit_position.y = WorldShape.height_at(_exit_position.x, _exit_position.z) + 0.05
	_cinematics.play([
		{"first_person": true, "seconds": 0.7, "on_progress": _approach_stairs},
		{"first_person": true, "seconds": 2.0, "on_progress": _climb_stairs},
		{"first_person": true, "seconds": 2.0, "on_progress": _slide_down},
		{"first_person": true, "seconds": 0.35, "on_progress": _step_off},
	], _finish_ride, 0.2, true)


func _approach_stairs(progress: float) -> void:
	_player.global_position = _start_position.lerp(to_global(Vector3(-3.0, 0.1, 1.9)), progress)
	_player.set_ride_view(global_rotation.y - PI * 0.5, 0.15, 1.6)


func _climb_stairs(progress: float) -> void:
	_player.global_position = to_global(Vector3(-3.0, 0.1, 1.9).lerp(Vector3(-0.15, 2.5, 1.9), progress))
	_player.set_ride_view(global_rotation.y - PI * 0.5, 0.15, 1.6)


func _slide_down(progress: float) -> void:
	_player.global_position = to_global(Vector3(0.0, 2.5, 1.9).lerp(Vector3(0.0, 0.2, -3.0), progress))
	_player.set_ride_view(global_rotation.y, -0.15, 0.65)


func _step_off(progress: float) -> void:
	_player.global_position = to_global(Vector3(0.0, 0.2, -3.0)).lerp(_exit_position, progress)
	_player.set_ride_view(global_rotation.y, 0.0, lerpf(0.65, 1.6, progress))


func _finish_ride() -> void:
	if not _riding:
		return
	_riding = false
	if is_instance_valid(_player):
		_player.global_position = _exit_position
		_player.set_slide_locked(false)
		_player.set_ride_view(_original_yaw, _original_pitch, 1.6)
	ride_finished.emit()


func _on_phase_changed(_new_phase: int, _old_phase: int) -> void:
	if _riding:
		_cinematics.stop()
		_finish_ride()


func _exit_tree() -> void:
	if _riding:
		if is_instance_valid(_cinematics):
			_cinematics.stop()
		_finish_ride()
