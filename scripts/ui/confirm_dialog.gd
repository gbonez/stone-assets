class_name ConfirmDialog
extends ModalWindow
## Small message box. Leave cancel_text empty for a message with a single OK button.

signal confirmed

var auto_close_seconds := 0.0

var _message: String
var _confirm_text: String
var _cancel_text: String


func _init(title: String, message: String, confirm_text: String = "OK", cancel_text: String = "Cancel") -> void:
	window_title = title
	_message = message
	_confirm_text = confirm_text
	_cancel_text = cancel_text


func _build_content(body: VBoxContainer) -> void:
	var label := Label.new()
	label.text = _message
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(380.0, 0.0)
	body.add_child(label)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 16)
	body.add_child(buttons)

	if not _cancel_text.is_empty():
		var cancel := Button.new()
		cancel.text = _cancel_text
		cancel.custom_minimum_size = Vector2(120.0, 36.0)
		cancel.pressed.connect(close)
		buttons.add_child(cancel)
		cancel.grab_focus()

	var confirm := Button.new()
	confirm.text = _confirm_text
	confirm.custom_minimum_size = Vector2(120.0, 36.0)
	confirm.pressed.connect(_on_confirm_pressed)
	buttons.add_child(confirm)
	if _cancel_text.is_empty():
		confirm.grab_focus()

	if auto_close_seconds > 0.0:
		create_tween().tween_callback(close).set_delay(auto_close_seconds)


func _on_confirm_pressed() -> void:
	confirmed.emit()
	close()
