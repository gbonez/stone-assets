class_name StickResultsWindow
extends ModalWindow
## The official reveals the rule for this round's stick draw and the resulting turn order.


func _init() -> void:
	window_title = "The official decides"
	escape_closes = false


func _build_content(body: VBoxContainer) -> void:
	var rule := Label.new()
	rule.text = "Throwing order goes to %s!" % StickData.criterion_title(GameManager.stick_criterion)
	rule.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rule.add_theme_font_size_override("font_size", 22)
	rule.add_theme_color_override("font_color", Color(1.0, 0.92, 0.6))
	body.add_child(rule)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 6)
	body.add_child(grid)

	for place_index in range(GameManager.turn_order.size()):
		var index: int = GameManager.turn_order[place_index]
		var info := GameManager.players[index]
		var place := Label.new()
		place.text = "Throws %s" % _ordinal(place_index + 1)
		grid.add_child(place)
		var name_label := Label.new()
		name_label.text = info.display_name
		name_label.add_theme_color_override("font_color", info.color.lightened(0.35))
		name_label.add_theme_font_size_override("font_size", 20)
		grid.add_child(name_label)
		var value := Label.new()
		value.text = GameManager.stick_values[index]
		value.modulate = Color(1.0, 1.0, 1.0, 0.75)
		grid.add_child(value)

	if not GameManager.stick_given:
		var note := Label.new()
		note.text = "You did not hand over a stick, so you throw last."
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		note.modulate = Color(1.0, 0.7, 0.5)
		body.add_child(note)

	var go := Button.new()
	go.text = "Continue"
	go.custom_minimum_size = Vector2(160.0, 38.0)
	go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	go.pressed.connect(close)
	body.add_child(go)
	go.grab_focus()


func _ordinal(number: int) -> String:
	match number:
		1:
			return "first"
		2:
			return "second"
		3:
			return "third"
	return "last"
