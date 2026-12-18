class_name StickGrove
extends Node3D
## Scatters sticks across the clearing behind the beach while players hunt for them.

const STICK_COUNT := 28

var _player: Player
var boundary_transform := Transform3D.IDENTITY


func setup(player: Player) -> void:
	_player = player
	EventBus.phase_changed.connect(_on_phase_changed)


func _on_phase_changed(new_phase: int, _old_phase: int) -> void:
	if new_phase == GameTypes.Phase.STICKS:
		_scatter()
	else:
		_clear()


func _scatter() -> void:
	_clear()
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var placed := 0
	var attempts := 0
	while placed < STICK_COUNT and attempts < 400:
		attempts += 1
		var x := rng.randf_range(-WorldShape.STICK_HALF_WIDTH + 1.5, WorldShape.STICK_HALF_WIDTH - 1.5)
		var z := rng.randf_range(WorldShape.STICK_FRONT_Z, WorldShape.STICK_BACK_Z - 1.5)
		var point := boundary_transform * Vector3(x, 0.0, z)
		if ClearingDecor.is_blocked(Vector2(point.x, point.z), 0.7):
			continue
		var stick := StickPickup.new(StickData.generate(rng))
		stick.position = Vector3(point.x, WorldShape.height_at(point.x, point.z), point.z)
		stick.activated.connect(_on_picked.bind(stick))
		add_child(stick)
		placed += 1


func _clear() -> void:
	for child in get_children():
		child.queue_free()


## Picking up while already holding one swaps them.
func _on_picked(stick: StickPickup) -> void:
	var previous := GameManager.held_stick
	GameManager.held_stick = stick.data
	_player.show_held_stick(true)
	if previous == null:
		stick.queue_free()
	else:
		stick.data = previous
