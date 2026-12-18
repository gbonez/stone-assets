class_name MainMenu
extends CanvasLayer
## Title screen with name and colour entry, plus the Freeplay screen where the rules can be changed.

signal start_requested(player_name: String, color: Color, rules: ContestRules)

const RANDOM_CONTEST_ID := 100
const CPU_NAMES := ["Red", "Blue", "Green"]
const CPU_COLORS := [Color(0.95, 0.3, 0.3), Color(0.35, 0.55, 1.0), Color(0.35, 0.85, 0.45)]

var _title_screen: Control
var _freeplay_screen: Control
var _name_edit: LineEdit
var _picker: ColorPicker
var _preview: Label
var _rounds_edit: LineEdit
var _random_rounds_check: CheckBox
var _contest_option: OptionButton
var _double_check: CheckBox
var _bonus_check: CheckBox
var _chance_slider: HSlider
var _chance_label: Label
var _bonus_boxes: Array[CheckBox] = []
var _difficulty_sliders: Array[HSlider] = []
var _difficulty_labels: Array[Label] = []
var _started := false


func _ready() -> void:
	var root := Control.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.theme = MenuTheme.build()

	_build_backdrop(root)

	_title_screen = _build_title_screen()
	root.add_child(_title_screen)
	_title_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_freeplay_screen = _build_freeplay_screen()
	root.add_child(_freeplay_screen)
	_freeplay_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_freeplay_screen.visible = false

	_update_preview()
	_name_edit.grab_focus()


func _build_backdrop(root: Control) -> void:
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color(0.03, 0.07, 0.13), Color(0.05, 0.22, 0.3)])
	gradient.offsets = PackedFloat32Array([0.0, 1.0])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_LINEAR
	texture.fill_from = Vector2(0.0, 0.0)
	texture.fill_to = Vector2(0.0, 1.0)
	texture.width = 8
	texture.height = 256

	var background := TextureRect.new()
	background.texture = texture
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_SCALE
	root.add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var ripples := RippleBackdrop.new()
	root.add_child(ripples)
	ripples.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _build_title_screen() -> Control:
	var center := CenterContainer.new()
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	center.add_child(column)

	column.add_child(_make_label("STONE SKIPPING", 66, Color.WHITE, true))
	column.add_child(_make_label("CONTEST", 40, MenuTheme.ACCENT, true))
	column.add_child(_centered(_make_label("Pick your stones. Beat the lake. Beat the rest.", 20, Color(1.0, 1.0, 1.0, 0.7), false)))
	column.add_child(_spacer(14.0))

	var card := PanelContainer.new()
	column.add_child(card)
	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 36)
	card.add_child(split)

	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 12)
	left.custom_minimum_size = Vector2(340.0, 0.0)
	split.add_child(left)

	left.add_child(_make_label("Your name", 20, MenuTheme.ACCENT, false))
	_name_edit = LineEdit.new()
	_name_edit.placeholder_text = GameManager.DEFAULT_NAME
	_name_edit.max_length = GameManager.MAX_NAME_LENGTH
	if GameManager.has_profile:
		_name_edit.text = GameManager.player_name
	_name_edit.text_changed.connect(_on_name_changed)
	_name_edit.text_submitted.connect(_on_name_submitted)
	left.add_child(_name_edit)

	_preview = _make_label("", 26, Color.WHITE, true)
	left.add_child(_preview)
	left.add_child(_spacer(8.0))

	var start := Button.new()
	start.text = "Start Game"
	start.custom_minimum_size = Vector2(0.0, 52.0)
	start.pressed.connect(_on_start_pressed)
	left.add_child(start)

	var freeplay := Button.new()
	freeplay.text = "Freeplay"
	freeplay.custom_minimum_size = Vector2(0.0, 52.0)
	freeplay.pressed.connect(_show_freeplay.bind(true))
	left.add_child(freeplay)

	var quit := Button.new()
	quit.text = "Quit"
	quit.pressed.connect(_on_quit_pressed)
	left.add_child(quit)

	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 8)
	split.add_child(right)
	right.add_child(_make_label("Your colour (wheel or hex code)", 20, MenuTheme.ACCENT, false))

	_picker = ColorPicker.new()
	_picker.picker_shape = ColorPicker.SHAPE_HSV_WHEEL
	_picker.edit_alpha = false
	_picker.sampler_visible = false
	_picker.presets_visible = false
	_picker.color_modes_visible = false
	_picker.sliders_visible = false
	_picker.hex_visible = true
	_picker.color = GameManager.player_color
	_picker.color_changed.connect(_on_color_changed)
	right.add_child(_picker)
	return center


func _build_freeplay_screen() -> Control:
	var scroll := ScrollContainer.new()
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	center.add_child(column)
	column.add_child(_make_label("FREEPLAY", 52, Color.WHITE, true))
	column.add_child(_centered(_make_label("Set your own rules", 20, Color(1.0, 1.0, 1.0, 0.7), false)))

	var cards := HBoxContainer.new()
	cards.add_theme_constant_override("separation", 20)
	column.add_child(cards)

	var rules_card := _add_card(cards, "Rules")
	rules_card.add_child(_make_label("Rounds (type a number)", 18, Color(1.0, 1.0, 1.0, 0.75), false))
	_rounds_edit = LineEdit.new()
	_rounds_edit.placeholder_text = str(ContestRules.DEFAULT_MAX_ROUNDS)
	_rounds_edit.max_length = 2
	_rounds_edit.text_changed.connect(_on_rounds_changed)
	rules_card.add_child(_rounds_edit)
	_random_rounds_check = CheckBox.new()
	_random_rounds_check.text = "Random: 1 up to this number"
	rules_card.add_child(_random_rounds_check)

	rules_card.add_child(_make_label("Contest type", 18, Color(1.0, 1.0, 1.0, 0.75), false))
	_contest_option = OptionButton.new()
	_contest_option.add_item("Random", RANDOM_CONTEST_ID)
	for contest_type: int in GameTypes.ContestType.values():
		_contest_option.add_item(GameTypes.contest_name(contest_type).capitalize(), contest_type)
	rules_card.add_child(_contest_option)

	_double_check = CheckBox.new()
	_double_check.text = "Double points every round"
	rules_card.add_child(_double_check)
	rules_card.custom_minimum_size = Vector2(270.0, 0.0)

	var bonus_card := _add_card(cards, "Bonus rounds")
	_bonus_check = CheckBox.new()
	_bonus_check.text = "Bonus rounds can appear"
	_bonus_check.button_pressed = true
	_bonus_check.toggled.connect(_on_bonus_toggled)
	bonus_card.add_child(_bonus_check)
	_chance_label = _make_label("", 18, Color(1.0, 1.0, 1.0, 0.75), false)
	bonus_card.add_child(_chance_label)
	_chance_slider = HSlider.new()
	_chance_slider.min_value = 0.0
	_chance_slider.max_value = 100.0
	_chance_slider.step = 1.0
	_chance_slider.value = roundf(ContestRules.DEFAULT_BONUS_CHANCE * 100.0)
	_chance_slider.value_changed.connect(_on_chance_changed)
	bonus_card.add_child(_chance_slider)
	bonus_card.add_child(_make_label("Which bonuses may appear", 18, Color(1.0, 1.0, 1.0, 0.75), false))

	var bonus_scroll := ScrollContainer.new()
	bonus_scroll.custom_minimum_size = Vector2(300.0, 230.0)
	bonus_card.add_child(bonus_scroll)
	var bonus_list := VBoxContainer.new()
	bonus_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bonus_scroll.add_child(bonus_list)
	for criterion: Dictionary in BonusRules.CRITERIA:
		var box := CheckBox.new()
		box.text = criterion["name"]
		box.button_pressed = true
		box.set_meta("id", criterion["id"])
		bonus_list.add_child(box)
		_bonus_boxes.append(box)

	var cpu_card := _add_card(cards, "Opponent difficulty")
	cpu_card.custom_minimum_size = Vector2(320.0, 0.0)
	for i in range(CPU_NAMES.size()):
		cpu_card.add_child(_make_label(CPU_NAMES[i], 20, CPU_COLORS[i], false))
		var slider := HSlider.new()
		slider.min_value = ContestRules.MIN_DIFFICULTY
		slider.max_value = ContestRules.MAX_DIFFICULTY
		slider.step = 1.0
		slider.value = 12 - i
		slider.custom_minimum_size = Vector2(0.0, 24.0)
		slider.value_changed.connect(_on_difficulty_changed.bind(i))
		cpu_card.add_child(slider)
		var value_label := _make_label("", 18, Color.WHITE, false)
		cpu_card.add_child(value_label)
		_difficulty_sliders.append(slider)
		_difficulty_labels.append(value_label)
		_on_difficulty_changed(slider.value, i)
	cpu_card.add_child(_make_label("1 barely tries, 20 is very hard to beat", 16, Color(1.0, 1.0, 1.0, 0.6), false))

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 20)
	column.add_child(buttons)
	var back := Button.new()
	back.text = "Back"
	back.custom_minimum_size = Vector2(160.0, 50.0)
	back.pressed.connect(_show_freeplay.bind(false))
	buttons.add_child(back)
	var go := Button.new()
	go.text = "Start Freeplay"
	go.custom_minimum_size = Vector2(240.0, 50.0)
	go.pressed.connect(_on_freeplay_start_pressed)
	buttons.add_child(go)

	_on_chance_changed(_chance_slider.value)
	return scroll


func _add_card(parent: Container, title: String) -> VBoxContainer:
	var panel := PanelContainer.new()
	parent.add_child(panel)
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 10)
	panel.add_child(inner)
	inner.add_child(_make_label(title, 26, MenuTheme.ACCENT, true))
	return inner


func _make_label(text: String, font_size: int, color: Color, outlined: bool) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if font_size >= 40 else HORIZONTAL_ALIGNMENT_LEFT
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if outlined:
		label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.7))
		label.add_theme_constant_override("outline_size", maxi(floori(font_size / 10.0), 2))
	return label


func _centered(label: Label) -> Label:
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


func _spacer(height: float) -> Control:
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0.0, height)
	return spacer


func _show_freeplay(show: bool) -> void:
	_freeplay_screen.visible = show
	_title_screen.visible = not show


func _update_preview() -> void:
	var shown_name := _name_edit.text.strip_edges()
	if shown_name.is_empty():
		shown_name = GameManager.DEFAULT_NAME
	_preview.text = "● " + shown_name
	_preview.add_theme_color_override("font_color", _picker.color)


func _on_name_changed(_text: String) -> void:
	_update_preview()


func _on_color_changed(_color: Color) -> void:
	_update_preview()


func _on_name_submitted(_text: String) -> void:
	_on_start_pressed()


func _on_start_pressed() -> void:
	_emit_start(ContestRules.new())


func _on_freeplay_start_pressed() -> void:
	_emit_start(_collect_rules())


func _on_quit_pressed() -> void:
	get_tree().quit()


func _on_bonus_toggled(enabled: bool) -> void:
	_chance_slider.editable = enabled
	for box in _bonus_boxes:
		box.disabled = not enabled


func _on_rounds_changed(text: String) -> void:
	var digits := ""
	for character in text:
		if character >= "0" and character <= "9":
			digits += character
	if digits != text:
		_rounds_edit.text = digits
		_rounds_edit.caret_column = digits.length()


func _on_chance_changed(value: float) -> void:
	_chance_label.text = "Chance each round: %d%%" % int(value)


func _on_difficulty_changed(value: float, index: int) -> void:
	_difficulty_labels[index].text = "%d  -  %s" % [int(value), ContestRules.difficulty_name(int(value))]


func _collect_rules() -> ContestRules:
	var rules := ContestRules.new()
	rules.is_freeplay = true
	# A blank or invalid rounds box counts as 5.
	var typed := _rounds_edit.text.strip_edges()
	var rounds := ContestRules.DEFAULT_MAX_ROUNDS
	if typed.is_valid_int() and typed.to_int() > 0:
		rounds = mini(typed.to_int(), ContestRules.MAX_FREEPLAY_ROUNDS)
	if _random_rounds_check.button_pressed:
		rules.round_count = 0
		rules.round_max = rounds
	else:
		rules.round_count = rounds
	var contest_id := _contest_option.get_selected_id()
	rules.contest_type = -1 if contest_id == RANDOM_CONTEST_ID else contest_id
	rules.always_double = _double_check.button_pressed
	rules.bonus_enabled = _bonus_check.button_pressed
	rules.bonus_chance = _chance_slider.value / 100.0
	rules.enabled_bonuses.clear()
	for box in _bonus_boxes:
		if box.button_pressed:
			rules.enabled_bonuses.append(box.get_meta("id"))
	for i in range(_difficulty_sliders.size()):
		rules.cpu_difficulty[i] = int(_difficulty_sliders[i].value)
	return rules


func _emit_start(rules: ContestRules) -> void:
	if _started:
		return
	_started = true
	start_requested.emit(_name_edit.text, _picker.color, rules)
