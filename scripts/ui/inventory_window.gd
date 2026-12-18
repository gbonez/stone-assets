class_name InventoryWindow
extends ModalWindow
## The player's pockets: a grid of slots. Select a rock to see what it is, and drop it if wanted.

const COLUMNS := 4
const SLOT_SIZE := 110.0

var _grid: GridContainer
var _count_label: Label
var _info_label: Label
var _drop_button: Button
var _slot_buttons: Array[Button] = []
var _selected := -1


func _init() -> void:
	window_title = "Pockets"
	close_action = &"inventory"


func _build_content(body: VBoxContainer) -> void:
	_count_label = Label.new()
	_count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(_count_label)

	_grid = GridContainer.new()
	_grid.columns = COLUMNS
	_grid.add_theme_constant_override("h_separation", 10)
	_grid.add_theme_constant_override("v_separation", 10)
	body.add_child(_grid)

	_info_label = Label.new()
	_info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_info_label.custom_minimum_size = Vector2(0.0, 28.0)
	body.add_child(_info_label)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 16)
	body.add_child(buttons)

	_drop_button = Button.new()
	_drop_button.text = "Drop rock"
	_drop_button.custom_minimum_size = Vector2(120.0, 36.0)
	_drop_button.pressed.connect(_on_drop_pressed)
	buttons.add_child(_drop_button)

	var close_button := Button.new()
	close_button.text = "Close"
	close_button.custom_minimum_size = Vector2(120.0, 36.0)
	close_button.pressed.connect(close)
	buttons.add_child(close_button)

	Inventory.changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	for child in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()
	_slot_buttons.clear()

	for i in range(Inventory.SLOT_COUNT):
		var button := Button.new()
		button.toggle_mode = true
		button.custom_minimum_size = Vector2(SLOT_SIZE, SLOT_SIZE)
		var rock := Inventory.slots[i]
		if rock != null:
			_grid.add_child(button)
			var preview := RockPreview.new(int(SLOT_SIZE) - 8)
			preview.show_rock(rock)
			button.add_child(preview)
			preview.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			button.mouse_entered.connect(preview.set_spinning.bind(true))
			button.mouse_exited.connect(preview.set_spinning.bind(false))
			button.pressed.connect(_on_slot_pressed.bind(i))
		else:
			button.text = "Empty"
			button.disabled = true
			_grid.add_child(button)
		_slot_buttons.append(button)

	if _selected >= 0 and Inventory.slots[_selected] == null:
		_selected = -1
	_update_selection()
	_count_label.text = "%d / %d rocks" % [Inventory.count(), Inventory.SLOT_COUNT]


func _update_selection() -> void:
	for i in range(_slot_buttons.size()):
		_slot_buttons[i].set_pressed_no_signal(i == _selected)
	var has_selection := _selected >= 0
	_drop_button.disabled = not has_selection
	if has_selection:
		_info_label.text = Inventory.slots[_selected].display_name()
	else:
		_info_label.text = "Select a rock"


func _on_slot_pressed(index: int) -> void:
	_selected = index
	_update_selection()


func _on_drop_pressed() -> void:
	if _selected < 0:
		return
	var dialog := ConfirmDialog.new(
		"Drop this rock?",
		"It will disappear forever, along with any drawings you added.",
		"Drop it",
		"Keep it",
	)
	dialog.confirmed.connect(_drop_selected)
	get_parent().add_child(dialog)


func _drop_selected() -> void:
	if _selected < 0:
		return
	Inventory.remove_at(_selected)
	_selected = -1
	_update_selection()
