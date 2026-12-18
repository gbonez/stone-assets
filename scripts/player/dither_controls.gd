class_name DitherControls
extends CanvasLayer

const MAX_STRENGTH := 0.6

var _player: Player
var _material: ShaderMaterial
var _panel: PanelContainer
var _slider: HSlider
var _value_label: Label


func setup(player: Player, overlay: ColorRect) -> void:
	_player = player
	_material = overlay.material.duplicate() as ShaderMaterial
	overlay.material = _material
	_player.dither_settings_requested.connect(_toggle)
	_player.mouse_recaptured.connect(_hide_panel)
	EventBus.phase_changed.connect(_on_phase_changed)


func _ready() -> void:
	layer = 30
	_panel = PanelContainer.new()
	_panel.name = "DitherPanel"
	_panel.theme = MenuTheme.build()
	_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_panel.offset_left = -370
	_panel.offset_top = 25
	_panel.offset_right = -25
	_panel.offset_bottom = 205
	add_child(_panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 10)
	_panel.add_child(content)
	var title := Label.new()
	title.text = "Dither strength"
	content.add_child(title)
	_slider = HSlider.new()
	_slider.name = "Strength"
	_slider.min_value = 0.0
	_slider.max_value = MAX_STRENGTH
	_slider.step = 0.005
	_slider.custom_minimum_size = Vector2(280, 32)
	_slider.value = float(_material.get_shader_parameter("strength"))
	content.add_child(_slider)
	_value_label = Label.new()
	content.add_child(_value_label)
	_slider.value_changed.connect(_set_strength)
	_set_strength(_slider.value)
	var resume := Button.new()
	resume.text = "Resume  [Esc]"
	resume.pressed.connect(_player.recapture_mouse)
	content.add_child(resume)
	_panel.hide()


func _toggle() -> void:
	if _panel.visible:
		_player.recapture_mouse()
	else:
		_player.set_dither_controls_open(true)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_panel.show()


func _hide_panel() -> void:
	_panel.hide()
	_player.set_dither_controls_open(false)


func _set_strength(value: float) -> void:
	_material.set_shader_parameter("strength", value)
	_value_label.text = "%d%%" % roundi(value / MAX_STRENGTH * 100.0)


func _on_phase_changed(_new_phase: int, _old_phase: int) -> void:
	if _panel.visible:
		_hide_panel()
