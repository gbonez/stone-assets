class_name RockPickerWindow
extends ModalWindow
## Examine one stone at a time. You may keep one rock per round: take this one or look for another.

const PREVIEW_SIZE := 260

var _rock: RockData
var _preview: RockPreview
var _hint_label: Label
var _count_label: Label
var _looked := 0


func _init() -> void:
	window_title = "Examine stone"


func _build_content(body: VBoxContainer) -> void:
	var intro := Label.new()
	intro.text = "You can only keep one rock this round. Keep looking until you find one you like."
	intro.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intro.modulate = Color(1.0, 1.0, 1.0, 0.7)
	body.add_child(intro)

	_preview = RockPreview.new(PREVIEW_SIZE)
	_preview.spinning = true
	_preview.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	body.add_child(_preview)

	_hint_label = Label.new()
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint_label.custom_minimum_size = Vector2(420.0, 48.0)
	_hint_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.6))
	body.add_child(_hint_label)

	_count_label = Label.new()
	_count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_count_label.modulate = Color(1.0, 1.0, 1.0, 0.6)
	body.add_child(_count_label)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 14)
	body.add_child(buttons)

	var take := Button.new()
	take.text = "Take this rock"
	take.custom_minimum_size = Vector2(160.0, 38.0)
	take.pressed.connect(_on_take_pressed)
	buttons.add_child(take)

	var another := Button.new()
	another.text = "Look for another rock"
	another.custom_minimum_size = Vector2(200.0, 38.0)
	another.pressed.connect(_reroll)
	buttons.add_child(another)

	var leave := Button.new()
	leave.text = "Leave"
	leave.custom_minimum_size = Vector2(100.0, 38.0)
	leave.pressed.connect(close)
	buttons.add_child(leave)

	_reroll()


func _reroll() -> void:
	_rock = RockFactory.generate()
	_looked += 1
	_preview.show_rock(_rock)
	_hint_label.text = _rock.hint()
	_count_label.text = "Stones examined: %d" % _looked


func _on_take_pressed() -> void:
	if Inventory.add_rock(_rock):
		GameManager.rock_found_this_round = true
	close()
