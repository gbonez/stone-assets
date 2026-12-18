class_name Crosshair
extends Control
## Small ring with a dot, drawn with an outline so it reads on any background.


func _init() -> void:
	custom_minimum_size = Vector2(32.0, 32.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var center := size * 0.5
	draw_arc(center, 9.0, 0.0, TAU, 32, Color(0.0, 0.0, 0.0, 0.7), 4.0)
	draw_arc(center, 9.0, 0.0, TAU, 32, Color(1.0, 1.0, 1.0, 0.95), 1.5)
	draw_circle(center, 3.0, Color(0.0, 0.0, 0.0, 0.7))
	draw_circle(center, 1.8, Color(1.0, 1.0, 1.0, 0.95))
