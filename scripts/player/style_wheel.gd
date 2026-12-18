class_name StyleWheel
extends Control
## A scroll wheel of throw styles: the chosen style sits in the middle, its neighbours fade above and below.

const ROW_HEIGHT := 34.0
const VISIBLE_SIDE := 2
const WIDTH := 250.0

var _labels: Array[Label] = []
var _boost: Label
var _scroll_hint: Label
var _index := 0
var _roll := 0.0
var _tween: Tween


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(WIDTH, ROW_HEIGHT * 5.0 + 80.0)
	for k in range(-VISIBLE_SIDE, VISIBLE_SIDE + 1):
		var label := Label.new()
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.size = Vector2(WIDTH, ROW_HEIGHT)
		label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.85))
		label.add_theme_constant_override("outline_size", 4)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(label)
		_labels.append(label)

	_boost = Label.new()
	_boost.size = Vector2(WIDTH, 52.0)
	_boost.position = Vector2(0.0, ROW_HEIGHT * 5.0 + 6.0)
	_boost.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boost.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_boost.add_theme_font_size_override("font_size", 15)
	_boost.add_theme_color_override("font_color", Color(1.0, 0.9, 0.5))
	_boost.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.85))
	_boost.add_theme_constant_override("outline_size", 4)
	_boost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_boost)

	_scroll_hint = Label.new()
	_scroll_hint.text = "Scroll wheel to change"
	_scroll_hint.size = Vector2(WIDTH, 22.0)
	_scroll_hint.position = Vector2(0.0, ROW_HEIGHT * 5.0 + 56.0)
	_scroll_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_scroll_hint.add_theme_font_size_override("font_size", 13)
	_scroll_hint.modulate = Color(1.0, 1.0, 1.0, 0.6)
	_scroll_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_scroll_hint)


## direction is +1 when moving to the next style, -1 for the previous one, 0 for no animation.
func set_index(index: int, direction: int = 0) -> void:
	_index = index
	_roll = float(direction)
	_layout()
	if _tween != null and _tween.is_valid():
		_tween.kill()
	if direction != 0:
		_tween = create_tween()
		_tween.tween_method(_set_roll, float(direction), 0.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _set_roll(value: float) -> void:
	_roll = value
	_layout()


func _layout() -> void:
	var styles := ThrowStyle.all()
	var count := styles.size()
	for slot in range(_labels.size()):
		var k := slot - VISIBLE_SIDE
		var style := styles[posmod(_index + k, count)]
		var label := _labels[slot]
		var row := float(k) + _roll
		label.text = style.style_name
		label.position = Vector2(0.0, (row + float(VISIBLE_SIDE)) * ROW_HEIGHT)
		var distance := absf(row)
		label.modulate.a = clampf(1.0 - distance * 0.4, 0.0, 1.0)
		var size_value := roundi(lerpf(26.0, 17.0, clampf(distance, 0.0, 2.0) / 2.0))
		label.add_theme_font_size_override("font_size", size_value)
		label.add_theme_color_override("font_color", Color(1.0, 0.95, 0.6) if distance < 0.5 else Color.WHITE)
	_boost.text = styles[_index].boost_text


func _draw() -> void:
	var middle := ROW_HEIGHT * float(VISIBLE_SIDE)
	draw_rect(Rect2(8.0, middle + 2.0, WIDTH - 16.0, ROW_HEIGHT - 4.0), Color(0.2, 0.45, 0.6, 0.55), true)
	draw_rect(Rect2(8.0, middle + 2.0, WIDTH - 16.0, ROW_HEIGHT - 4.0), Color(1.0, 1.0, 1.0, 0.8), false, 2.0)
