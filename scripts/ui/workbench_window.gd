class_name WorkbenchWindow
extends ModalWindow
## Workbench: put one rock in the vise, draw on it, and improve up to two hidden stats (permanent).
## Drawings live on the RockData immediately, so closing for any reason keeps them.

const PALETTE := [
	Color(0.86, 0.16, 0.16),
	Color(0.95, 0.50, 0.10),
	Color(0.96, 0.85, 0.20),
	Color(0.20, 0.65, 0.25),
	Color(0.10, 0.60, 0.60),
	Color(0.15, 0.35, 0.85),
	Color(0.55, 0.25, 0.75),
	Color(0.95, 0.50, 0.70),
	Color(0.45, 0.28, 0.15),
	Color(0.97, 0.97, 0.97),
	Color(0.50, 0.50, 0.50),
	Color(0.05, 0.05, 0.05),
]
const BRUSH_NAMES := ["Small", "Medium", "Large"]
const BRUSH_SIZES := [5.0, 10.0, 18.0]
const REFINEMENTS := [
	{"stat": "smoothness", "name": "Chisel", "text": "smoother skips", "color": Color(0.7, 0.72, 0.75)},
	{"stat": "lightness", "name": "Rock Polish", "text": "throws farther", "color": Color(0.9, 0.9, 0.6)},
	{"stat": "handiness", "name": "Clay Coat", "text": "steadier aim", "color": Color(0.6, 0.4, 0.28)},
	{"stat": "coolness", "name": "Spin Grooves", "text": "better tricks", "color": Color(0.5, 0.7, 0.9)},
	{"stat": "balance", "name": "Balance Putty", "text": "steadier spin", "color": Color(0.7, 0.6, 0.3)},
	{"stat": "curl", "name": "Curl Wax", "text": "bends farther", "color": Color(0.55, 0.85, 0.75)},
]
const LIST_COLUMNS := 4
const LIST_SLOT := 58.0
const REFINE_SECONDS := 2.0
const REFINE_MIN_GAIN := 20
const REFINE_MAX_GAIN := 30
const ACCENT := Color(0.36, 0.8, 0.92)

var _bench: BenchView
var _rock_grid: GridContainer
var _pocket_count: Label
var _rock_title: Label
var _pips: HBoxContainer
var _status_label: Label
var _refine_header: Label
var _progress: ProgressBar
var _take_out_button: Button
var _refine_buttons: Array[Button] = []
var _swatches: Array[Button] = []
var _brush_buttons: Array[Button] = []
var _rock: RockData
var _rock_index := -1
var _busy := false
var _color_index := 0
var _brush_index := 1
var _refine_tween: Tween


func _init() -> void:
	window_title = "Workbench"


func close() -> void:
	_return_rock()
	super.close()


func _build_content(body: VBoxContainer) -> void:
	body.add_theme_constant_override("separation", 8)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 16)
	body.add_child(columns)

	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 8)
	columns.add_child(left)

	var bench_frame := PanelContainer.new()
	bench_frame.add_theme_stylebox_override("panel", _card_style(Color(0.04, 0.03, 0.02, 0.95), 4.0))
	left.add_child(bench_frame)
	_bench = BenchView.new()
	_bench.paint_requested.connect(_on_paint_requested)
	_bench.paint_batch_done.connect(_on_paint_batch_done)
	bench_frame.add_child(_bench)

	_build_rock_card(left)
	_build_paint_card(left)

	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 8)
	right.custom_minimum_size = Vector2(348.0, 0.0)
	columns.add_child(right)
	_build_pockets_card(right)
	_build_improve_card(right)

	var leave := Button.new()
	leave.text = "Leave workbench"
	leave.custom_minimum_size = Vector2(0.0, 36.0)
	leave.pressed.connect(close)
	right.add_child(leave)

	Inventory.changed.connect(_refresh_rock_list)
	_refresh_rock_list()
	_update_swatches()
	_update_controls()
	_set_status("Pick a rock from your pockets to put it in the vise.")


func _build_rock_card(parent: Control) -> void:
	var box := _card(parent, "In the vise")
	var title_row := HBoxContainer.new()
	box.add_child(title_row)
	_rock_title = Label.new()
	_rock_title.add_theme_font_size_override("font_size", 20)
	_rock_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(_rock_title)
	_pips = HBoxContainer.new()
	_pips.add_theme_constant_override("separation", 6)
	_pips.alignment = BoxContainer.ALIGNMENT_END
	title_row.add_child(_pips)

	_status_label = Label.new()
	_status_label.custom_minimum_size = Vector2(0.0, 44.0)
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.modulate = Color(1.0, 1.0, 1.0, 0.85)
	box.add_child(_status_label)

	_progress = ProgressBar.new()
	_progress.show_percentage = false
	_progress.custom_minimum_size = Vector2(0.0, 10.0)
	box.add_child(_progress)


func _build_paint_card(parent: Control) -> void:
	var box := _card(parent, "Paint")
	box.add_child(_make_palette())
	box.add_child(_make_brush_row())


func _build_pockets_card(parent: Control) -> void:
	var box := _card(parent, "Pockets")
	var header_row := box.get_child(0) as Label
	_pocket_count = Label.new()
	_pocket_count.modulate = Color(1.0, 1.0, 1.0, 0.6)
	box.add_child(_pocket_count)
	box.move_child(_pocket_count, 1)
	header_row.text = "Pockets  (click a rock to put it in the vise)"

	_rock_grid = GridContainer.new()
	_rock_grid.columns = LIST_COLUMNS
	_rock_grid.add_theme_constant_override("h_separation", 6)
	_rock_grid.add_theme_constant_override("v_separation", 6)
	box.add_child(_rock_grid)

	_take_out_button = Button.new()
	_take_out_button.text = "Take rock out of the vise"
	_take_out_button.pressed.connect(_on_take_out_pressed)
	box.add_child(_take_out_button)


func _build_improve_card(parent: Control) -> void:
	var box := _card(parent, "Improve (permanent, two per rock)")
	_refine_header = box.get_child(0) as Label
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	box.add_child(grid)
	for i in range(REFINEMENTS.size()):
		var button := _make_refine_card(REFINEMENTS[i])
		button.pressed.connect(_on_refine_pressed.bind(i))
		grid.add_child(button)
		_refine_buttons.append(button)


## A button holding a colour chip, the tool's name and what it does.
func _make_refine_card(option: Dictionary) -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(168.0, 52.0)
	button.tooltip_text = "%s: %s.\nPermanent. The boost is random in size." % [option["name"], option["text"]]
	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_right", 6)
	margin.add_theme_constant_override("margin_top", 4)
	margin.add_theme_constant_override("margin_bottom", 4)
	button.add_child(margin)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)
	margin.add_child(row)
	var chip := Panel.new()
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.custom_minimum_size = Vector2(10.0, 0.0)
	var chip_style := StyleBoxFlat.new()
	chip_style.bg_color = option["color"]
	chip_style.set_corner_radius_all(5)
	chip.add_theme_stylebox_override("panel", chip_style)
	row.add_child(chip)
	var texts := VBoxContainer.new()
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.add_theme_constant_override("separation", 0)
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(texts)
	var name_label := Label.new()
	name_label.text = option["name"]
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_label.add_theme_font_size_override("font_size", 17)
	texts.add_child(name_label)
	var text_label := Label.new()
	text_label.text = option["text"]
	text_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_label.add_theme_font_size_override("font_size", 13)
	text_label.modulate = Color(1.0, 1.0, 1.0, 0.65)
	texts.add_child(text_label)
	return button


func _card(parent: Control, title: String) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _card_style(Color(0.06, 0.09, 0.13, 0.9), 10.0))
	parent.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	var header := Label.new()
	header.text = title
	header.add_theme_font_size_override("font_size", 14)
	header.add_theme_color_override("font_color", ACCENT)
	box.add_child(header)
	return box


func _card_style(color: Color, margin: float) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.3)
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(margin)
	return style


func _make_palette() -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 12
	grid.add_theme_constant_override("h_separation", 4)
	for i in range(PALETTE.size()):
		var color: Color = PALETTE[i]
		var swatch := Button.new()
		swatch.toggle_mode = true
		swatch.custom_minimum_size = Vector2(32.0, 26.0)
		swatch.add_theme_stylebox_override("normal", _swatch_style(color, false))
		swatch.add_theme_stylebox_override("hover", _swatch_style(color, false))
		swatch.add_theme_stylebox_override("pressed", _swatch_style(color, true))
		swatch.add_theme_stylebox_override("hover_pressed", _swatch_style(color, true))
		swatch.pressed.connect(_on_swatch_pressed.bind(i))
		grid.add_child(swatch)
		_swatches.append(swatch)
	return grid


func _make_brush_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var label := Label.new()
	label.text = "Brush:"
	row.add_child(label)
	for i in range(BRUSH_NAMES.size()):
		var button := Button.new()
		button.toggle_mode = true
		button.text = BRUSH_NAMES[i]
		button.button_pressed = i == _brush_index
		button.pressed.connect(_on_brush_pressed.bind(i))
		row.add_child(button)
		_brush_buttons.append(button)
	var hint := Label.new()
	hint.text = "  Left drag: draw   Right drag: turn"
	hint.add_theme_font_size_override("font_size", 14)
	hint.modulate = Color(1.0, 1.0, 1.0, 0.6)
	row.add_child(hint)
	return row


func _swatch_style(color: Color, selected: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(4)
	style.set_border_width_all(3 if selected else 1)
	style.border_color = Color.WHITE if selected else Color(0.0, 0.0, 0.0, 0.6)
	return style


func _refresh_rock_list() -> void:
	for child in _rock_grid.get_children():
		_rock_grid.remove_child(child)
		child.queue_free()
	_pocket_count.text = "%d of %d slots used" % [Inventory.count(), Inventory.SLOT_COUNT]

	if Inventory.count() == 0:
		var empty := Label.new()
		empty.text = "No rocks in your pockets."
		_rock_grid.add_child(empty)
		return

	for i in range(Inventory.SLOT_COUNT):
		var rock := Inventory.slots[i]
		if rock == null:
			continue
		var button := Button.new()
		button.custom_minimum_size = Vector2(LIST_SLOT, LIST_SLOT)
		_rock_grid.add_child(button)
		var preview := RockPreview.new(int(LIST_SLOT) - 8)
		preview.show_rock(rock)
		button.add_child(preview)
		preview.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		button.tooltip_text = "%s\n%s" % [rock.display_name(), _improvement_text(rock)]
		if _busy:
			button.disabled = true
		else:
			button.mouse_entered.connect(preview.set_spinning.bind(true))
			button.mouse_exited.connect(preview.set_spinning.bind(false))
			button.pressed.connect(_insert_rock.bind(i))


func _improvement_text(rock: RockData) -> String:
	if rock.can_refine():
		return "%d improvement%s left" % [rock.refinements_left(), "" if rock.refinements_left() == 1 else "s"]
	return "Fully improved (you can still draw on it)"


func _update_swatches() -> void:
	for i in range(_swatches.size()):
		_swatches[i].set_pressed_no_signal(i == _color_index)
	for i in range(_brush_buttons.size()):
		_brush_buttons[i].set_pressed_no_signal(i == _brush_index)


func _update_controls() -> void:
	var has_rock := _rock != null
	var can_refine := has_rock and _rock.can_refine()
	for button in _refine_buttons:
		button.disabled = _busy or not can_refine
	_take_out_button.disabled = _busy or not has_rock
	_bench.painting_enabled = has_rock and not _busy
	if has_rock:
		_refine_header.text = "Improve (permanent). Improvements left on this rock: %d" % _rock.refinements_left()
		_rock_title.text = _rock.display_name().capitalize() + (" (painted)" if _rock.paint_image != null else "")
	else:
		_refine_header.text = "Improve (permanent, two per rock)"
		_rock_title.text = "The vise is empty"
	_update_pips()


## One lit pip for every improvement the rock in the vise still has.
func _update_pips() -> void:
	for child in _pips.get_children():
		_pips.remove_child(child)
		child.queue_free()
	if _rock == null:
		return
	var left := _rock.refinements_left()
	for i in range(RockData.MAX_REFINEMENTS):
		var pip := Panel.new()
		pip.custom_minimum_size = Vector2(16.0, 16.0)
		pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(8)
		style.set_border_width_all(2)
		style.border_color = ACCENT
		style.bg_color = ACCENT if i < left else Color(0.0, 0.0, 0.0, 0.3)
		pip.add_theme_stylebox_override("panel", style)
		_pips.add_child(pip)


func _set_status(text: String) -> void:
	_status_label.text = text


func _insert_rock(index: int) -> void:
	if _busy:
		return
	var rock := Inventory.slots[index]
	if rock == null:
		return
	Inventory.remove_at(index)
	_return_rock()
	_rock = rock
	_rock_index = index
	_bench.set_rock(rock)
	_update_controls()
	_set_status("%s\nDraw on the rock, or improve it. Improving is permanent." % rock.hint())


func _return_rock() -> void:
	if _refine_tween != null and _refine_tween.is_valid():
		_refine_tween.kill()
	_busy = false
	if _bench != null:
		_bench.stop_tool()
		_bench.clear_rock()
	if _progress != null:
		_progress.value = 0.0
	if _rock == null:
		return
	var rock := _rock
	var index := _rock_index
	_rock = null
	_rock_index = -1
	Inventory.put_back(rock, index)


func _on_take_out_pressed() -> void:
	if _busy:
		return
	_return_rock()
	_update_controls()
	_set_status("Pick a rock from your pockets to put it in the vise.")


func _on_swatch_pressed(index: int) -> void:
	_color_index = index
	_update_swatches()


func _on_brush_pressed(index: int) -> void:
	_brush_index = index
	_update_swatches()


func _on_paint_requested(uv: Vector2) -> void:
	if _rock == null or _busy:
		return
	var first_stroke := _rock.paint_image == null
	_rock.ensure_paint()
	if first_stroke:
		_bench.refresh_rock_paint()
		_rock_title.text = _rock.display_name().capitalize() + " (painted)"
	RockPainter.stamp(_rock.paint_image, uv, PALETTE[_color_index], BRUSH_SIZES[_brush_index])


func _on_paint_batch_done() -> void:
	if _rock != null and _rock.paint_texture != null:
		_rock.paint_texture.update(_rock.paint_image)


func _on_refine_pressed(option_index: int) -> void:
	if _busy:
		return
	if _rock == null:
		_set_status("Put a rock in the vise first.")
		return
	var dialog := ConfirmDialog.new(
		"Improve this rock?",
	"This is permanent. Each rock can be improved twice, and the improvement is random in size. Finish any drawing first.",
		"Improve it",
		"Not yet",
	)
	dialog.confirmed.connect(_start_refinement.bind(option_index))
	get_parent().add_child(dialog)


func _start_refinement(option_index: int) -> void:
	if _rock == null or _busy:
		return
	var option: Dictionary = REFINEMENTS[option_index]
	_busy = true
	_update_controls()
	_refresh_rock_list()
	_set_status("%s..." % option["name"])
	_progress.value = 0.0
	_bench.play_tool(option["color"])

	_refine_tween = create_tween()
	_refine_tween.tween_property(_progress, "value", 100.0, REFINE_SECONDS)
	_refine_tween.tween_callback(_finish_refinement.bind(option_index))
	_refine_tween.tween_interval(1.4)
	_refine_tween.tween_callback(_eject_refined_rock)


func _finish_refinement(option_index: int) -> void:
	var option: Dictionary = REFINEMENTS[option_index]
	_rock.apply_refinement(option["stat"], randi_range(REFINE_MIN_GAIN, REFINE_MAX_GAIN))
	_bench.stop_tool()
	_update_pips()
	_set_status("The rock feels different...")


func _eject_refined_rock() -> void:
	if _rock != null and _rock.can_refine():
		_busy = false
		_progress.value = 0.0
		_refresh_rock_list()
		_update_controls()
		_set_status("%s\nYou can improve this rock once more." % _rock.hint())
		return
	_return_rock()
	_update_controls()
	_set_status("Pick another rock, or leave the workbench.")
