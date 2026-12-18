class_name ModalWindow
extends Control
## Base for full-screen windows: dims the background, blocks the player, closes on Esc.
## Subclasses set window_title / close_action in _init() and override _build_content().

signal closed

var window_title := ""
var close_action: StringName = &""
var escape_closes := true

var _closed := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	GameManager.push_ui()
	EventBus.prep_ended.connect(_on_interrupted)
	EventBus.sticks_ended.connect(_on_interrupted)

	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.65)
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _panel_style())
	center.add_child(panel)

	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	panel.add_child(body)

	if not window_title.is_empty():
		var title := Label.new()
		title.text = window_title
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.add_theme_font_size_override("font_size", 28)
		body.add_child(title)

	_build_content(body)


func _input(event: InputEvent) -> void:
	var wants_close := escape_closes and event.is_action_pressed("ui_cancel")
	if not wants_close and close_action != &"":
		wants_close = event.is_action_pressed(close_action)
	if wants_close:
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	if _closed:
		return
	_closed = true
	GameManager.pop_ui()
	closed.emit()
	queue_free()


## Override to fill the window.
func _build_content(_body: VBoxContainer) -> void:
	pass


## Called when the prep timer ends; windows are closed (and anything unsaved is discarded).
func _on_interrupted() -> void:
	close()


func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.10, 0.13, 0.17, 0.97)
	style.border_color = Color(0.40, 0.55, 0.65)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(20.0)
	return style
