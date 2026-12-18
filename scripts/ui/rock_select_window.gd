class_name RockSelectWindow
extends ModalWindow
## Pick which rock to throw this round. Each rock can only be thrown once per contest.

signal rock_chosen(rock: RockData)

const COLUMNS := 4
const CARD_SIZE := 110.0

var _rocks: Array[RockData] = []
var _buttons: Array[Button] = []
var _selected := -1
var _use_button: Button


func _init() -> void:
	window_title = "Choose a rock for this round"
	escape_closes = false


func _build_content(body: VBoxContainer) -> void:
	var hint := Label.new()
	hint.text = "Round %d of %d. A thrown rock is gone for the rest of the contest." % [GameManager.current_round, GameManager.round_count]
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.modulate = Color(1.0, 1.0, 1.0, 0.7)
	body.add_child(hint)

	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	body.add_child(grid)

	for rock in Inventory.slots:
		if rock == null:
			continue
		var button := Button.new()
		button.toggle_mode = true
		button.custom_minimum_size = Vector2(CARD_SIZE, CARD_SIZE)
		grid.add_child(button)
		var preview := RockPreview.new(int(CARD_SIZE) - 8)
		preview.show_rock(rock)
		button.add_child(preview)
		preview.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		button.mouse_entered.connect(preview.set_spinning.bind(true))
		button.mouse_exited.connect(preview.set_spinning.bind(false))
		button.pressed.connect(_on_card_pressed.bind(_rocks.size()))
		_rocks.append(rock)
		_buttons.append(button)

	_use_button = Button.new()
	_use_button.text = "Use this rock"
	_use_button.custom_minimum_size = Vector2(160.0, 36.0)
	_use_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_use_button.disabled = true
	_use_button.pressed.connect(_on_use_pressed)
	body.add_child(_use_button)


func _on_card_pressed(index: int) -> void:
	_selected = index
	for i in range(_buttons.size()):
		_buttons[i].set_pressed_no_signal(i == _selected)
	_use_button.disabled = false


func _on_use_pressed() -> void:
	if _selected < 0:
		return
	rock_chosen.emit(_rocks[_selected])
	close()
