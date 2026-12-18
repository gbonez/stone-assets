class_name AimMeter
extends Control
## Horizontal accuracy bar: stop the sweeping marker inside the green zone for a perfect aim.

var _marker := 0.5
var _zone := 0.06
var _locked := false


func _init() -> void:
	custom_minimum_size = Vector2(320.0, 26.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_state(marker: float, zone: float, locked: bool) -> void:
	_marker = clampf(marker, 0.0, 1.0)
	_zone = zone
	_locked = locked
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.0, 0.0, 0.6))
	var left_bad := Rect2(0.0, 0.0, size.x * (0.5 - _zone), size.y)
	var right_bad := Rect2(size.x * (0.5 + _zone), 0.0, size.x * (0.5 - _zone), size.y)
	draw_rect(left_bad, Color(0.9, 0.25, 0.2, 0.28))
	draw_rect(right_bad, Color(0.9, 0.25, 0.2, 0.28))
	draw_rect(Rect2(size.x * (0.5 - _zone), 0.0, size.x * _zone * 2.0, size.y), Color(0.3, 0.9, 0.4, 0.75))
	var marker_color := Color(1.0, 0.9, 0.3) if _locked else Color.WHITE
	draw_rect(Rect2(size.x * _marker - 3.0, -5.0, 6.0, size.y + 10.0), marker_color)
	draw_rect(Rect2(Vector2.ZERO, size), Color.WHITE, false, 2.0)
