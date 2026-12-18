class_name RippleBackdrop
extends Control
## Slowly spreading rings, like skipped stones landing on a dark lake.

const RING_COUNT := 7

var _rings: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rng.randomize()
	for i in range(RING_COUNT):
		_rings.append(_new_ring(_rng.randf()))


func _process(delta: float) -> void:
	for i in range(_rings.size()):
		_rings[i]["age"] = float(_rings[i]["age"]) + delta * float(_rings[i]["speed"])
		if float(_rings[i]["age"]) >= 1.0:
			_rings[i] = _new_ring(0.0)
	queue_redraw()


func _draw() -> void:
	for ring in _rings:
		var age := float(ring["age"])
		var center := Vector2(float(ring["x"]) * size.x, float(ring["y"]) * size.y)
		var radius := lerpf(10.0, float(ring["reach"]) * size.y, age)
		var alpha := (1.0 - age) * 0.35
		var color := Color(0.5, 0.85, 1.0, alpha)
		draw_arc(center, radius, 0.0, TAU, 72, color, 2.0, true)
		draw_arc(center, radius * 0.72, 0.0, TAU, 72, Color(color.r, color.g, color.b, alpha * 0.6), 1.5, true)


func _new_ring(start_age: float) -> Dictionary:
	return {
		"x": _rng.randf_range(0.05, 0.95),
		"y": _rng.randf_range(0.1, 0.95),
		"reach": _rng.randf_range(0.2, 0.5),
		"speed": _rng.randf_range(0.08, 0.16),
		"age": start_age,
	}
