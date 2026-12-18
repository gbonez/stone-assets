class_name PlayerInfo
extends RefCounted

var display_name: String
var color: Color
var is_human: bool
var skill: float


func _init(p_display_name: String, p_color: Color, p_is_human: bool, p_skill: float = 0.5) -> void:
	display_name = p_display_name
	color = p_color
	is_human = p_is_human
	skill = p_skill
