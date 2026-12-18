class_name CurveGauge
extends Control
## Shows how much the throw will bend: left of center curves left, right of center curves right.

var _value := 0.0


func _init() -> void:
	custom_minimum_size = Vector2(260.0, 22.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_value(value: float) -> void:
	_value = clampf(value, -1.0, 1.0)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.0, 0.0, 0.6))
	var middle := size.x * 0.5
	var fill := middle * _value
	var color := Color(0.4, 0.8, 1.0, 0.85)
	if fill >= 0.0:
		draw_rect(Rect2(middle, 2.0, fill, size.y - 4.0), color)
	else:
		draw_rect(Rect2(middle + fill, 2.0, -fill, size.y - 4.0), color)
	draw_rect(Rect2(middle - 1.0, 0.0, 2.0, size.y), Color.WHITE)
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(6.0, size.y - 5.0), "< left", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 13, Color(1.0, 1.0, 1.0, 0.7))
	draw_string(font, Vector2(size.x - 6.0, size.y - 5.0), "right >", HORIZONTAL_ALIGNMENT_RIGHT, -1.0, 13, Color(1.0, 1.0, 1.0, 0.7))
	draw_rect(Rect2(Vector2.ZERO, size), Color.WHITE, false, 2.0)
