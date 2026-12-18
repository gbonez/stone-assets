class_name ThrowPlayback
extends Node3D
## Plays back a recorded throw: moves a rock along the samples, spawns splashes, then frees itself.

signal finished
## Emitted for tricks already recorded in the result (CPU throws) as playback reaches them.
signal scheduled_trick(trick_name: String, points: int)
## Emitted when the stone passes through a Ring Toss hoop.
signal ring_passed(ring_id: int, points: int)

const ROCK_VISUAL_SCALE := 4.0
const LINGER_SECONDS := 1.6
const SINK_SPEED := 0.8

var scheduled_tricks := false

var _result: ThrowResult
var _camera: ThrowCamera
var _rock_view: RockView
var _trick_pivot: Node3D
var _time := 0.0
var _event_index := 0
var _trick_index := 0
var _trick_tween: Tween
var _spin_rate := 0.0


func start(result: ThrowResult, rock: RockData, follow_camera: ThrowCamera) -> void:
	_result = result
	_camera = follow_camera
	_rock_view = RockView.new()
	_rock_view.show_rock(rock)
	_rock_view.scale = Vector3.ONE * ROCK_VISUAL_SCALE
	_trick_pivot = Node3D.new()
	add_child(_trick_pivot)
	_trick_pivot.add_child(_rock_view)
	_spin_rate = 8.0 + result.spin * 25.0
	position = result.samples[0]
	_camera.follow(self)


func _process(delta: float) -> void:
	if _result == null:
		return
	_time += delta
	_update_position()
	_play_events()
	if scheduled_tricks:
		_play_scheduled_tricks()
	if _time < _result.total_time:
		_rock_view.rotate_y(_spin_rate * delta)
	if _time >= _result.total_time + LINGER_SECONDS:
		set_process(false)
		_camera.release()
		finished.emit()
		queue_free()


func get_time() -> float:
	return _time


## Flips or spins the rock; which one depends on the trick.
func play_trick_visual(trick_index: int) -> void:
	if _trick_tween != null and _trick_tween.is_valid():
		_trick_tween.kill()
	_reset_trick_rotation()
	_trick_tween = create_tween()
	match trick_index % 3:
		0:
			_trick_tween.tween_property(_trick_pivot, "rotation:x", TAU * 2.0, 0.45)
		1:
			_trick_tween.tween_property(_trick_pivot, "rotation:z", TAU * 2.0, 0.45)
		_:
			_trick_tween.tween_property(_trick_pivot, "rotation:x", TAU, 0.45)
			_trick_tween.parallel().tween_property(_trick_pivot, "rotation:z", -TAU, 0.45)
	_trick_tween.tween_callback(_reset_trick_rotation)


func _reset_trick_rotation() -> void:
	_trick_pivot.rotation = Vector3.ZERO


func _play_scheduled_tricks() -> void:
	while _trick_index < _result.tricks.size() and float(_result.tricks[_trick_index]["time"]) <= _time:
		var trick := _result.tricks[_trick_index]
		_trick_index += 1
		play_trick_visual(TrickLibrary.index_of(trick))
		scheduled_trick.emit(trick["name"], roundi(float(trick["points"])))


func _update_position() -> void:
	var last := _result.samples.size() - 1
	var exact := _time / _result.step
	var index := mini(int(exact), last)
	var next_index := mini(index + 1, last)
	position = _result.samples[index].lerp(_result.samples[next_index], clampf(exact - float(index), 0.0, 1.0))
	if _time > _result.total_time and _result.sunk:
		position.y = -(_time - _result.total_time) * SINK_SPEED
		_rock_view.visible = position.y > -1.0


func _play_events() -> void:
	while _event_index < _result.events.size() and float(_result.events[_event_index]["time"]) <= _time:
		var event := _result.events[_event_index]
		_event_index += 1
		var at: Vector3 = event["position"]
		match event["type"]:
			ThrowResult.EventType.BOUNCE:
				WaterEffects.ripple(get_parent(), at)
			ThrowResult.EventType.SINK, ThrowResult.EventType.HIT_TARGET:
				WaterEffects.splash(get_parent(), at)
				WaterEffects.ripple(get_parent(), at, 2.4)
			ThrowResult.EventType.RING:
				ring_passed.emit(int(event["ring"]), int(event["points"]))
