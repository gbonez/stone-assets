class_name Hud
extends CanvasLayer
## In-contest HUD: goal (top left), timer (top middle), rounds (top right), crosshair and prompt.
## Also plays the contest announcement and the ready / set / go sequence on creation.

const GOAL_FONT_SIZE := 72
const GOAL_SHRUNK_SCALE := 0.3
const GOAL_FINAL_POSITION := Vector2(20.0, 8.0)

signal announcement_finished

var _root: Control
var _goal_label: Label
var _goal_subtitle: Label
var _timer_label: Label
var _rounds_label: Label
var _prompt_label: Label
var _word_label: Label
var _message_label: Label
var _notice_label: Label
var _crosshair: Crosshair
var _timer_tween: Tween
var _notice_tween: Tween
var _slide_active := false


func _ready() -> void:
	layer = 5
	_root = Control.new()
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_goal_label = _make_label("", GOAL_FONT_SIZE)
	_goal_label.modulate.a = 0.0
	_goal_subtitle = _make_label("", 26)
	_goal_subtitle.modulate.a = 0.0
	_word_label = _make_label("", 120)
	_word_label.modulate.a = 0.0

	_timer_label = _make_label(_format_time(int(GameManager.PREP_SECONDS)), 36)
	_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_timer_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_timer_label.offset_top = 10.0
	_timer_label.offset_bottom = 10.0 + _timer_label.get_combined_minimum_size().y

	_rounds_label = _make_label("Rounds: %d" % GameManager.round_count, 28)
	_rounds_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_rounds_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_rounds_label.offset_left -= 20.0
	_rounds_label.offset_right = -20.0
	_rounds_label.offset_top = 14.0
	_rounds_label.offset_bottom = 14.0 + _rounds_label.get_combined_minimum_size().y

	_crosshair = Crosshair.new()
	_root.add_child(_crosshair)
	_crosshair.set_anchors_and_offsets_preset(Control.PRESET_CENTER)

	_prompt_label = _make_label("", 22)
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.anchor_left = 0.0
	_prompt_label.anchor_right = 1.0
	_prompt_label.anchor_top = 0.5
	_prompt_label.anchor_bottom = 0.5
	_prompt_label.offset_left = 0.0
	_prompt_label.offset_right = 0.0
	_prompt_label.offset_top = 40.0
	_prompt_label.offset_bottom = 74.0

	_message_label = _make_label("", 64)
	_message_label.modulate.a = 0.0
	_notice_label = _make_label("", 30)
	_notice_label.modulate.a = 0.0

	EventBus.prep_timer_tick.connect(_on_prep_timer_tick)
	EventBus.prep_ended.connect(_on_prep_ended)
	EventBus.rocks_granted.connect(_on_rocks_granted)
	EventBus.round_started.connect(_on_round_started)
	EventBus.phase_changed.connect(_on_phase_changed)
	EventBus.prompt_changed.connect(_on_prompt_changed)

	_play_announcement()


func _process(_delta: float) -> void:
	_crosshair.visible = not GameManager.is_ui_open() and not _slide_active


func set_slide_active(active: bool) -> void:
	_slide_active = active


func _make_label(text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color.WHITE)
	label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.85))
	label.add_theme_constant_override("outline_size", maxi(floori(font_size / 8.0), 3))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(label)
	return label


func _place_centered(label: Label, vertical_fraction: float) -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	label.size = label.get_combined_minimum_size()
	label.position = Vector2((viewport_size.x - label.size.x) * 0.5, viewport_size.y * vertical_fraction)
	label.pivot_offset = label.size * 0.5


func _play_announcement() -> void:
	_goal_label.text = GameTypes.contest_name(GameManager.contest_type)
	_place_centered(_goal_label, 0.12)
	_goal_subtitle.text = GameTypes.contest_goal(GameManager.contest_type)
	_place_centered(_goal_subtitle, 0.12)
	_goal_subtitle.position.y = _goal_label.position.y + _goal_label.size.y + 4.0

	var tween := create_tween()
	tween.tween_property(_goal_label, "scale", Vector2.ONE, 0.5).from(Vector2(0.4, 0.4)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(_goal_label, "modulate:a", 1.0, 0.3)
	tween.parallel().tween_property(_goal_subtitle, "modulate:a", 1.0, 0.5)
	tween.tween_interval(2.0)
	tween.tween_callback(_goal_label.set_pivot_offset.bind(Vector2.ZERO))
	tween.tween_property(_goal_label, "scale", Vector2.ONE * GOAL_SHRUNK_SCALE, 0.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.parallel().tween_property(_goal_label, "position", GOAL_FINAL_POSITION, 0.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.parallel().tween_property(_goal_subtitle, "modulate:a", 0.0, 0.4)
	tween.tween_callback(announcement_finished.emit)


func play_ready_set_go() -> void:
	GameManager.set_phase(GameTypes.Phase.READY_SET_GO)
	var tween := create_tween()
	for word in ["READY", "SET", "GO!"]:
		tween.tween_callback(_show_word.bind(word))
		tween.tween_property(_word_label, "scale", Vector2.ONE, 0.35).from(Vector2(1.8, 1.8)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(_word_label, "modulate:a", 1.0, 0.2).from(0.0)
		tween.tween_interval(0.35)
		tween.tween_property(_word_label, "modulate:a", 0.0, 0.2)
	tween.tween_callback(GameManager.begin_prep)


func _show_word(word: String) -> void:
	_word_label.text = word
	_place_centered(_word_label, 0.32)


func _on_prep_timer_tick(seconds_left: int) -> void:
	_timer_label.text = _timer_prefix() + _format_time(seconds_left)
	var warning_at := 15 if GameManager.phase == GameTypes.Phase.STICKS else 30
	if seconds_left > warning_at:
		return
	_timer_label.add_theme_color_override("font_color", Color(1.0, 0.35, 0.3))
	_timer_label.pivot_offset = _timer_label.size * 0.5
	if _timer_tween != null and _timer_tween.is_valid():
		_timer_tween.kill()
	_timer_tween = create_tween()
	_timer_tween.tween_property(_timer_label, "scale", Vector2.ONE, 0.3).from(Vector2(1.25, 1.25))


func _on_prep_ended() -> void:
	_prompt_label.text = ""
	_message_label.text = "ROCKS LOCKED IN!" if GameManager.ended_early else "TIME'S UP!"
	_place_centered(_message_label, 0.5)
	var tween := create_tween()
	tween.tween_property(_message_label, "modulate:a", 1.0, 0.2)
	tween.tween_interval(1.8)
	tween.tween_property(_message_label, "modulate:a", 0.0, 0.5)


func _on_rocks_granted(count: int) -> void:
	_show_notice("The official handed you %d rock%s." % [count, "" if count == 1 else "s"], 2.5)


func _show_notice(text: String, seconds: float) -> void:
	_notice_label.text = text
	_place_centered(_notice_label, 0.64)
	if _notice_tween != null and _notice_tween.is_valid():
		_notice_tween.kill()
	_notice_tween = create_tween()
	_notice_tween.tween_property(_notice_label, "modulate:a", 1.0, 0.2)
	_notice_tween.tween_interval(seconds)
	_notice_tween.tween_property(_notice_label, "modulate:a", 0.0, 0.5)


func _timer_prefix() -> String:
	if GameManager.phase == GameTypes.Phase.STICKS:
		return "STICKS  "
	if GameManager.phase == GameTypes.Phase.PREP:
		return "ROCKS  "
	return ""


func _on_prompt_changed(text: String) -> void:
	_prompt_label.text = text


func _on_round_started(round_number: int, round_total: int) -> void:
	_rounds_label.text = "Round %d / %d" % [round_number, round_total]


func _on_phase_changed(new_phase: int, _old_phase: int) -> void:
	_timer_label.visible = new_phase in [GameTypes.Phase.ANNOUNCE, GameTypes.Phase.READY_SET_GO, GameTypes.Phase.PREP, GameTypes.Phase.STICKS]
	if new_phase == GameTypes.Phase.PREP or new_phase == GameTypes.Phase.STICKS:
		_timer_label.add_theme_color_override("font_color", Color.WHITE)
		var seconds := GameManager.STICK_SECONDS if new_phase == GameTypes.Phase.STICKS else GameManager.PREP_SECONDS
		_timer_label.text = _timer_prefix() + _format_time(int(seconds))
	if new_phase == GameTypes.Phase.PREP:
		_show_notice("Round %d: look for a rock and improve it. Lock in with the official when ready." % (GameManager.current_round + 1), 4.0)
	elif new_phase == GameTypes.Phase.STICKS:
		_show_notice("Find a stick in the clearing behind the beach and bring it to the official.", 5.0)


func _format_time(total_seconds: int) -> String:
	return "%d:%02d" % [floori(total_seconds / 60.0), total_seconds % 60]
