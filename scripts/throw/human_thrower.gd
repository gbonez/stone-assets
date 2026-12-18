class_name HumanThrower
extends Node
## Handles the human's throw: aim with the mouse, stop the aim meter, then stop the power meter.

signal thrown(params: ThrowParams)
signal birds_eye_toggled(active: bool)

enum Stage { AIM, ACCURACY, POWER }

const YAW_LIMIT := 0.96
const MIN_CHARGE := 0.08
const CURVE_SPEED := 1.6
const LOCK_PAUSE := 0.3

var _player: Player
var _hud: ThrowHud
var _rock: RockData
var _preview: ThrowPreview
var _active := false
var _stage := Stage.AIM
var _birds_active := false
var _style_index := 2
var _phase := 0.0
var _marker := 0.5
var _meter := 0.0
var _locked_error := 0.0
var _curve := 0.0
var _pause := 0.0
var _rng := RandomNumberGenerator.new()


func begin(player: Player, hud: ThrowHud, rock: RockData, preview: ThrowPreview = null) -> void:
	_player = player
	_hud = hud
	_rock = rock
	_preview = preview
	_active = true
	_birds_active = false
	_curve = 0.0
	_locked_error = 0.0
	_rng.randomize()
	_hud.show_aim(rock, _style_index)
	_enter_stage(Stage.AIM)


func toggle_birds_eye() -> void:
	if not _active or _stage != Stage.AIM:
		return
	_birds_active = not _birds_active
	if _birds_active and _preview != null:
		_preview.hide_preview()
	birds_eye_toggled.emit(_birds_active)


func _unhandled_input(event: InputEvent) -> void:
	if not _active or GameManager.is_ui_open() or _player.is_dither_controls_open():
		return
	if event.is_action_pressed("birds_eye"):
		toggle_birds_eye()
		return
	if _birds_active:
		return
	var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED

	if event is InputEventMouseMotion:
		if captured and _stage == Stage.AIM:
			_player.aim_look((event as InputEventMouseMotion).relative, YAW_LIMIT)
		return

	if event.is_action_pressed("rotate_view") and _stage != Stage.AIM:
		_enter_stage(Stage.AIM)
		return

	if _stage == Stage.AIM:
		var styles := ThrowStyle.all()
		for i in range(styles.size()):
			if event.is_action_pressed("throw_style_%d" % (i + 1)):
				_set_style(i, 0)
				return
		if event.is_action_pressed("style_next"):
			_set_style((_style_index + 1) % styles.size(), 1)
			return
		if event.is_action_pressed("style_prev"):
			_set_style((_style_index + styles.size() - 1) % styles.size(), -1)
			return
		if event.is_action_pressed("trick_book"):
			EventBus.ui_requested.emit(&"trick_book")
			return

	if event.is_action_pressed("interact") and captured:
		_on_click()


func _on_click() -> void:
	var style := ThrowStyle.all()[_style_index]
	match _stage:
		Stage.AIM:
			_enter_stage(Stage.ACCURACY)
		Stage.ACCURACY:
			_locked_error = ThrowLauncher.accuracy_error(_marker, style)
			_hud.set_accuracy(_marker, style, true)
			_enter_stage(Stage.POWER)
		Stage.POWER:
			if _pause > 0.0 or _meter < MIN_CHARGE:
				return
			_release()


func _enter_stage(stage: Stage) -> void:
	_stage = stage
	_meter = 0.0
	_pause = 0.0
	var style := ThrowStyle.all()[_style_index]
	match stage:
		Stage.AIM:
			_phase = 0.0
			_hud.set_charge(0.0, style)
		Stage.ACCURACY:
			_phase = _rng.randf() * 2.0
			_marker = pingpong(_phase, 1.0)
		Stage.POWER:
			_phase = 0.0
			_pause = LOCK_PAUSE
	_hud.set_stage(int(stage))


func _process(delta: float) -> void:
	if not _active or _birds_active or _player.is_dither_controls_open():
		return
	var style := ThrowStyle.all()[_style_index]
	match _stage:
		Stage.AIM:
			var axis := Input.get_axis("move_right", "move_left")
			if axis != 0.0:
				_curve = clampf(_curve + axis * CURVE_SPEED * delta, -1.0, 1.0)
			if Input.is_action_just_pressed("move_forward") or Input.is_action_just_pressed("move_back"):
				_curve = 0.0
			_hud.set_curve(_curve)
		Stage.ACCURACY:
			_phase += delta * style.aim_speed
			_marker = pingpong(_phase, 1.0)
			_hud.set_accuracy(_marker, style)
		Stage.POWER:
			if _pause > 0.0:
				_pause -= delta
			else:
				_phase += delta * style.meter_speed
				_meter = pingpong(_phase, 1.0)
			_hud.set_charge(_meter, style)
	_update_preview(style)


## Predicts the first touchdown with the current aim, curve and (once winding up) power.
func _update_preview(style: ThrowStyle) -> void:
	var meter := _meter if _stage == Stage.POWER else style.sweet_center
	var error := _locked_error if _stage == Stage.POWER else 0.0
	var params := ThrowLauncher.make_params(_rock, style, meter, _player.get_aim_yaw(), _player.get_aim_pitch(), _player.get_hand_origin(), error, _curve)
	var result := ThrowSimulator.simulate(params, null, true)
	_hud.show_prediction(ThrowPreview.verdict_text(result), ThrowPreview.verdict_color(result))
	if _preview != null:
		_preview.show_result(result)


func _set_style(index: int, direction: int) -> void:
	_style_index = index
	_hud.set_style_index(index, direction)


func _release() -> void:
	var style := ThrowStyle.all()[_style_index]
	var params := ThrowLauncher.make_params(_rock, style, _meter, _player.get_aim_yaw(), _player.get_aim_pitch(), _player.get_hand_origin(), _locked_error, _curve, _rng.randf_range(-1.0, 1.0))
	_active = false
	_hud.hide_prediction()
	if _preview != null:
		_preview.hide_preview()
	_hud.hand.play_throw()
	thrown.emit(params)
