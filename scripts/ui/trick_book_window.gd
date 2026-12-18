class_name TrickBookWindow
extends ModalWindow
## Read-only list of every trick and its inputs. Never shows scores.


func _init() -> void:
	window_title = "Trick book"
	close_action = &"trick_book"


func _build_content(body: VBoxContainer) -> void:
	var hint := Label.new()
	hint.text = "While your stone is in the air, press the keys in order. Longer combos are harder."
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.modulate = Color(1.0, 1.0, 1.0, 0.7)
	body.add_child(hint)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(560.0, 420.0)
	body.add_child(scroll)

	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)

	for length in range(TrickLibrary.MIN_INPUTS, TrickLibrary.MAX_INPUTS + 1):
		var header := Label.new()
		header.text = "%d inputs" % length
		header.add_theme_font_size_override("font_size", 20)
		header.add_theme_color_override("font_color", Color(0.65, 0.85, 1.0))
		list.add_child(header)
		for trick in TrickLibrary.tricks_with_length(length):
			list.add_child(_make_row(trick))

	var close_button := Button.new()
	close_button.text = "Close"
	close_button.custom_minimum_size = Vector2(120.0, 36.0)
	close_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_button.pressed.connect(close)
	body.add_child(close_button)


func _make_row(trick: Dictionary) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)

	var name_label := Label.new()
	name_label.text = trick["name"]
	name_label.custom_minimum_size = Vector2(240.0, 0.0)
	row.add_child(name_label)

	var inputs: String = trick["inputs"]
	for i in range(inputs.length()):
		row.add_child(_make_keycap(inputs[i]))
	return row


func _make_keycap(letter: String) -> PanelContainer:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.82, 0.84, 0.88)
	style.set_corner_radius_all(4)
	style.set_content_margin_all(4.0)
	style.content_margin_left = 9.0
	style.content_margin_right = 9.0

	var cap := PanelContainer.new()
	cap.add_theme_stylebox_override("panel", style)
	var label := Label.new()
	label.text = letter
	label.add_theme_color_override("font_color", Color(0.1, 0.1, 0.12))
	cap.add_child(label)
	return cap
