class_name PowerMeter
extends Control
## Vertical throw-power bar with the sweet spot marked in green.

var _value := 0.0
var _sweet_center := 0.85
var _sweet_width := 0.2


func _init() -> void:
	custom_minimum_size = Vector2(22.0, 180.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_state(value: float, sweet_center: float, sweet_width: float) -> void:
	_value = clampf(value, 0.0, 1.0)
	_sweet_center = sweet_center
	_sweet_width = sweet_width
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.0, 0.0, 0.55))

	var sweet_top := clampf(_sweet_center + _sweet_width * 0.5, 0.0, 1.0)
	var sweet_bottom := clampf(_sweet_center - _sweet_width * 0.5, 0.0, 1.0)
	var sweet_rect := Rect2(0.0, size.y * (1.0 - sweet_top), size.x, size.y * (sweet_top - sweet_bottom))
	draw_rect(sweet_rect, Color(0.3, 0.9, 0.4, 0.6))

	var fill_height := size.y * _value
	draw_rect(Rect2(0.0, size.y - fill_height, size.x, fill_height), Color(1.0, 0.85, 0.3, 0.85))
	draw_rect(Rect2(Vector2.ZERO, size), Color.WHITE, false, 2.0)
