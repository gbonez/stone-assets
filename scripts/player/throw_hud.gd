class_name ThrowHud
extends CanvasLayer
## Everything shown while rounds are played: throw style bar, power meter, hand, turn label, banners and results.

signal birds_eye_pressed

const STAGE_HINTS := [
	"Mouse: aim   |   A / D: curve   |   Scroll: throw style   |   Click: start aim meter   |   Tab: tricks   |   B: bird's-eye",
	"Click to lock your aim. The closer to the green zone, the truer the throw.   |   Right click: back",
	"Winding up... click to throw! Aim for the green band for the best skips.   |   Right click: back",
]

var hand: HandView
var meter: PowerMeter

var _root: Control
var _wheel: StyleWheel
var _aim_meter: AimMeter
var _aim_title: Label
var _curve_gauge: CurveGauge
var _curve_title: Label
var _prediction_label: Label
var _stage := 0
var _hint_label: Label
var _turn_label: Label
var _banner_title: Label
var _banner_subtitle: Label
var _result_label: Label
var _banner_tween: Tween
var _result_tween: Tween
var _hand_tween: Tween
var _trick_label: Label
var _echo_label: Label
var _trick_tween: Tween
var _birds_button: Button
var _birds_banner: Label
var _skip_hint: Label
var _aim_visible := false
var _birds_active := false


func _ready() -> void:
	layer = 6
	_root = Control.new()
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE

	hand = HandView.new()
	_root.add_child(hand)
	hand.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	hand.offset_left = -370.0
	hand.offset_top = -370.0
	hand.offset_right = -10.0
	hand.offset_bottom = -10.0
	hand.visible = false

	meter = PowerMeter.new()
	_root.add_child(meter)
	meter.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	meter.offset_left += 70.0
	meter.offset_right += 70.0
	meter.visible = false

	_wheel = StyleWheel.new()
	_root.add_child(_wheel)
	_wheel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	_wheel.offset_left = 18.0
	_wheel.offset_right = 18.0 + StyleWheel.WIDTH
	_wheel.offset_top = -150.0
	_wheel.offset_bottom = 120.0
	_wheel.visible = false

	_aim_meter = AimMeter.new()
	_root.add_child(_aim_meter)
	_aim_meter.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_aim_meter.offset_left = -160.0
	_aim_meter.offset_right = 160.0
	_aim_meter.offset_top = 120.0
	_aim_meter.offset_bottom = 146.0
	_aim_meter.visible = false

	_aim_title = _make_label("AIM  click to lock", 18)
	_aim_title.anchor_left = 0.5
	_aim_title.anchor_right = 0.5
	_aim_title.anchor_top = 0.5
	_aim_title.anchor_bottom = 0.5
	_aim_title.offset_left = -160.0
	_aim_title.offset_right = 160.0
	_aim_title.offset_top = 94.0
	_aim_title.offset_bottom = 118.0
	_aim_title.visible = false

	_curve_gauge = CurveGauge.new()
	_root.add_child(_curve_gauge)
	_curve_gauge.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_curve_gauge.offset_left = -130.0
	_curve_gauge.offset_right = 130.0
	_curve_gauge.offset_top = -170.0
	_curve_gauge.offset_bottom = -148.0
	_curve_gauge.visible = false

	_curve_title = _make_label("CURVE  hold A / D to bend, W to straighten", 16)
	_curve_title.anchor_left = 0.0
	_curve_title.anchor_right = 1.0
	_curve_title.anchor_top = 1.0
	_curve_title.anchor_bottom = 1.0
	_curve_title.offset_top = -200.0
	_curve_title.offset_bottom = -174.0
	_curve_title.visible = false

	_prediction_label = _make_label("", 26)
	_band(_prediction_label, 0.62, 0.0, 40.0)
	_prediction_label.visible = false

	_hint_label = _make_label("", 18)
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label.anchor_left = 0.0
	_hint_label.anchor_right = 1.0
	_hint_label.anchor_top = 1.0
	_hint_label.anchor_bottom = 1.0
	_hint_label.offset_top = -100.0
	_hint_label.offset_bottom = -76.0
	_hint_label.visible = false

	_turn_label = _make_label("", 34)
	_band(_turn_label, 0.0, 12.0, 46.0)

	_banner_title = _make_label("", 72)
	_band(_banner_title, 0.18, 0.0, 90.0)
	_banner_subtitle = _make_label("", 28)
	_band(_banner_subtitle, 0.18, 94.0, 130.0)

	_result_label = _make_label("", 40)
	_band(_result_label, 0.3, 0.0, 56.0)

	_trick_label = _make_label("", 44)
	_band(_trick_label, 0.6, 0.0, 60.0)
	_trick_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.4))
	_trick_label.modulate.a = 0.0

	_echo_label = _make_label("", 40)
	_band(_echo_label, 0.75, 0.0, 56.0)
	_echo_label.add_theme_color_override("font_color", Color(0.8, 0.95, 1.0))

	_birds_button = Button.new()
	_birds_button.text = "Bird's-eye view  [B]"
	_birds_button.focus_mode = Control.FOCUS_NONE
	_birds_button.pressed.connect(_on_birds_pressed)
	_birds_button.visible = false
	_root.add_child(_birds_button)
	_birds_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_birds_button.offset_left = 16.0
	_birds_button.offset_bottom = -16.0
	_birds_button.offset_top = -56.0
	_birds_button.offset_right = 230.0

	_birds_banner = _make_label("BIRD'S-EYE VIEW      yellow: you      orange: last throw      red: target      B: back", 24)
	_band(_birds_banner, 0.0, 62.0, 100.0)
	_birds_banner.visible = false

	_skip_hint = _make_label("Space: skip", 20)
	_skip_hint.anchor_left = 0.0
	_skip_hint.anchor_right = 1.0
	_skip_hint.anchor_top = 1.0
	_skip_hint.anchor_bottom = 1.0
	_skip_hint.offset_top = -44.0
	_skip_hint.offset_bottom = -14.0
	_skip_hint.modulate = Color(1.0, 1.0, 1.0, 0.7)
	_skip_hint.visible = false


func show_aim(rock: RockData, style_index: int) -> void:
	_kill(_hand_tween)
	_aim_visible = true
	_birds_active = false
	_stage = 0
	hand.show_rock(rock)
	set_style_index(style_index)
	set_curve(0.0)
	_apply_aim_visibility()


func hide_aim() -> void:
	_aim_visible = false
	_birds_active = false
	_apply_aim_visibility()
	_kill(_hand_tween)
	_hand_tween = create_tween()
	_hand_tween.tween_interval(0.8)
	_hand_tween.tween_callback(hand.hide)


## Stage 0 = aiming, 1 = aim meter sweeping, 2 = power meter (winding up).
func set_stage(stage: int) -> void:
	_stage = stage
	_apply_aim_visibility()


func set_accuracy(marker: float, style: ThrowStyle, locked: bool = false) -> void:
	_aim_meter.set_state(marker, style.aim_zone, locked)


func set_curve(value: float) -> void:
	_curve_gauge.set_value(value)


func show_prediction(text: String, color: Color) -> void:
	_prediction_label.text = text
	_prediction_label.add_theme_color_override("font_color", color)
	_prediction_label.visible = _aim_visible and not _birds_active


func hide_prediction() -> void:
	_prediction_label.visible = false


func show_skip_hint(shown: bool) -> void:
	_skip_hint.visible = shown


## In bird's-eye view the throwing controls are hidden and a legend is shown.
func set_birds_eye(active: bool) -> void:
	_birds_active = active
	_apply_aim_visibility()


func _apply_aim_visibility() -> void:
	var controls_shown := _aim_visible and not _birds_active
	_wheel.visible = controls_shown and _stage == 0
	_hint_label.visible = controls_shown
	_hint_label.text = STAGE_HINTS[clampi(_stage, 0, 2)]
	_curve_gauge.visible = controls_shown and _stage == 0
	_curve_title.visible = controls_shown and _stage == 0
	_aim_meter.visible = controls_shown and _stage >= 1
	_aim_title.visible = controls_shown and _stage >= 1
	_aim_title.text = "AIM  click to lock" if _stage == 1 else "AIM  locked"
	meter.visible = controls_shown and _stage == 2
	if not controls_shown:
		_prediction_label.visible = false
	if _aim_visible:
		hand.visible = not _birds_active
	_birds_button.visible = _aim_visible and _stage == 0
	_birds_banner.visible = _aim_visible and _birds_active
	_turn_label.modulate.a = 0.0 if _birds_active else 1.0


func _on_birds_pressed() -> void:
	birds_eye_pressed.emit()


func set_style_index(index: int, direction: int = 0) -> void:
	var style := ThrowStyle.all()[index]
	_wheel.set_index(index, direction)
	hand.set_style(style)
	meter.set_state(0.0, style.sweet_center, style.sweet_width)
	hand.set_charge(0.0)


func set_charge(value: float, style: ThrowStyle) -> void:
	meter.set_state(value, style.sweet_center, style.sweet_width)
	hand.set_charge(value)


func show_turn(text: String, color: Color) -> void:
	_turn_label.text = text
	_turn_label.add_theme_color_override("font_color", color.lightened(0.35))
	_turn_label.visible = true


func hide_turn() -> void:
	_turn_label.visible = false


func show_banner(title: String, subtitle: String, seconds: float) -> void:
	_banner_title.text = title
	_banner_subtitle.text = subtitle
	_kill(_banner_tween)
	_banner_title.modulate.a = 0.0
	_banner_subtitle.modulate.a = 0.0
	_banner_tween = create_tween()
	_banner_tween.tween_property(_banner_title, "modulate:a", 1.0, 0.25)
	_banner_tween.parallel().tween_property(_banner_subtitle, "modulate:a", 1.0, 0.25)
	_banner_tween.tween_interval(maxf(seconds - 0.75, 0.1))
	_banner_tween.tween_property(_banner_title, "modulate:a", 0.0, 0.5)
	_banner_tween.parallel().tween_property(_banner_subtitle, "modulate:a", 0.0, 0.5)


func show_result(text: String, seconds: float) -> void:
	_result_label.text = text
	_kill(_result_tween)
	_result_label.modulate.a = 0.0
	_result_tween = create_tween()
	_result_tween.tween_property(_result_label, "modulate:a", 1.0, 0.2)
	_result_tween.tween_interval(maxf(seconds - 0.7, 0.1))
	_result_tween.tween_property(_result_label, "modulate:a", 0.0, 0.5)


## Flashes a trick name and its points for a moment.
func show_trick(text: String) -> void:
	_trick_label.text = text
	_kill(_trick_tween)
	_trick_label.modulate.a = 1.0
	_trick_tween = create_tween()
	_trick_tween.tween_interval(0.7)
	_trick_tween.tween_property(_trick_label, "modulate:a", 0.0, 0.4)


func set_key_echo(text: String) -> void:
	_echo_label.text = text


func _make_label(text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color.WHITE)
	label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.85))
	label.add_theme_constant_override("outline_size", maxi(floori(font_size / 8.0), 3))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(label)
	return label


## Full-width band at a fraction of the screen height.
func _band(label: Label, fraction: float, top: float, bottom: float) -> void:
	label.anchor_left = 0.0
	label.anchor_right = 1.0
	label.anchor_top = fraction
	label.anchor_bottom = fraction
	label.offset_left = 0.0
	label.offset_right = 0.0
	label.offset_top = top
	label.offset_bottom = bottom


func _style_box(selected: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.2, 0.45, 0.6, 0.95) if selected else Color(0.0, 0.0, 0.0, 0.55)
	style.set_corner_radius_all(6)
	style.set_border_width_all(2 if selected else 0)
	style.border_color = Color.WHITE
	style.set_content_margin_all(6.0)
	return style


func _kill(tween: Tween) -> void:
	if tween != null and tween.is_valid():
		tween.kill()
