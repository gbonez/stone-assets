class_name CabinTravel
extends Node

const INTERIOR := preload("res://scenes/cabin_interior.tscn")
const INTERIOR_OFFSET := Vector3(0.0, 5000.0, 0.0)

var _player: Player
var _exterior_parent: Node
var _exterior_transform: Transform3D
var _exterior_pitch := 0.0
var _entry_phase := 0
var _interior: Node3D
var _transition_pending := false


func setup(player: Player, entrance: Interactable) -> void:
	_player = player
	entrance.activated.connect(_request_enter)
	EventBus.phase_changed.connect(_on_phase_changed)


func _request_enter() -> void:
	if _transition_pending or _interior != null or not _player.can_act():
		return
	_transition_pending = true
	_entry_phase = GameManager.phase
	call_deferred("_enter")


func _enter() -> void:
	_transition_pending = false
	if not is_instance_valid(_player) or not _player.can_act() or GameManager.phase != _entry_phase:
		return
	_exterior_parent = _player.get_parent()
	_exterior_transform = _player.global_transform
	_exterior_pitch = _player.get_aim_pitch()
	_interior = INTERIOR.instantiate() as Node3D
	add_child(_interior)
	_interior.global_position = INTERIOR_OFFSET
	(_interior.get_node("Exit") as Interactable).activated.connect(_request_exit)
	_player.reparent(_interior)
	_player.set_cabin_mode(true)
	_player.position = Vector3(0.0, 0.05, 2.1)
	_player.set_ride_view(0.0, 0.0, 1.6)
	_player.velocity = Vector3.ZERO
	_player.make_camera_current()


func _request_exit() -> void:
	if _transition_pending or _interior == null or not _player.can_act():
		return
	_transition_pending = true
	call_deferred("_exit_cabin")


func _exit_cabin() -> void:
	_transition_pending = false
	if _interior == null:
		return
	_player.reparent(_exterior_parent)
	_player.global_transform = _exterior_transform
	_player.set_ride_view(_player.rotation.y, _exterior_pitch, 1.6)
	_player.velocity = Vector3.ZERO
	_player.set_cabin_mode(false)
	_player.make_camera_current()
	_interior.queue_free()
	_interior = null


func _on_phase_changed(_new_phase: int, _old_phase: int) -> void:
	if _interior != null:
		_exit_cabin()
