class_name OfficialDialog
extends ModalWindow
## The official lets the player lock in their rock early, and takes the stick that decides turn order.

const TYPE_SECONDS_PER_CHARACTER := 0.015

var _message: Label
var _lock_button: Button


func _init() -> void:
	window_title = "Contest official"


func _build_content(body: VBoxContainer) -> void:
	var sticks := GameManager.phase == GameTypes.Phase.STICKS
	_message = Label.new()
	_message.text = _stick_text() if sticks else _rock_text()
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.custom_minimum_size = Vector2(480.0, 110.0)
	_message.visible_ratio = 0.0
	body.add_child(_message)

	create_tween().tween_property(_message, "visible_ratio", 1.0, maxf(_message.text.length() * TYPE_SECONDS_PER_CHARACTER, 0.5))

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 16)
	body.add_child(buttons)

	_lock_button = Button.new()
	_lock_button.custom_minimum_size = Vector2(220.0, 36.0)
	if sticks:
		if GameManager.held_stick != null:
			_lock_button.text = "Give this stick"
		else:
			_lock_button.text = "Find a stick first"
			_lock_button.disabled = true
		_lock_button.pressed.connect(_on_give_pressed)
	else:
		if Inventory.count() >= 1:
			_lock_button.text = "Lock in my rock"
		else:
			_lock_button.text = "Find a rock first"
			_lock_button.disabled = true
		_lock_button.pressed.connect(_on_lock_pressed)
	buttons.add_child(_lock_button)

	var not_yet := Button.new()
	not_yet.text = "Not yet"
	not_yet.custom_minimum_size = Vector2(120.0, 36.0)
	not_yet.pressed.connect(close)
	buttons.add_child(not_yet)
	not_yet.grab_focus()


func _rock_text() -> String:
	return (
		"Welcome! Today's contest is %s, round %d of %d.\n"
		+ "Each round you may find one rock and improve it twice. You are carrying %d.\n"
		+ "If time runs out and you have no rock, I will hand you a random one. "
		+ "Lock in now and you cannot gather or improve rocks any more this round."
	) % [
		GameTypes.contest_name(GameManager.contest_type),
		GameManager.current_round + 1,
		GameManager.round_count,
		Inventory.count(),
	]


func _stick_text() -> String:
	return (
		"Time for the stick draw! Bring me ONE stick and I will use a rule of my own to set the throwing order. "
		+ "I will not tell you the rule until I have seen every stick. Bring me nothing and you throw last."
	)


func _on_lock_pressed() -> void:
	var dialog := ConfirmDialog.new(
		"Lock in your rock?",
		"You will not be able to gather or improve rocks after this. The stick hunt begins right away.",
		"Lock in",
		"Wait",
	)
	dialog.confirmed.connect(_lock_in)
	get_parent().add_child(dialog)


func _on_give_pressed() -> void:
	var dialog := ConfirmDialog.new(
		"Give this stick?",
		"You can only hand over one stick, and you cannot take it back.",
		"Give it",
		"Keep looking",
	)
	dialog.confirmed.connect(_give_stick)
	get_parent().add_child(dialog)


func _lock_in() -> void:
	GameManager.end_prep(true)


func _give_stick() -> void:
	GameManager.give_stick()
