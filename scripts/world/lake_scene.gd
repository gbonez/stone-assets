extends Node3D
## Running this scene directly opens a free-roaming preview; contests use World instead.

var _preview_active := false
var _preview_prompt: Label


func _ready() -> void:
	call_deferred("_start_preview")


func _start_preview() -> void:
	if get_tree().current_scene != self:
		return
	_preview_active = true
	var marker := $BeachBoundary as BeachBoundaryMarker
	var boundary := PlayBoundary.new()
	if not boundary.configure(marker):
		boundary.free()
		return
	add_child(boundary)
	var woods := Woods.new()
	woods.name = "PreviewForest"
	woods.beach_polygon = boundary.normal_polygon
	woods.clearing_polygon = boundary.wide_polygon
	add_child(woods)

	var player := $Player as Player
	player.activate_scene_player(boundary.normal_polygon, true)
	boundary.tracked_node = player
	var dither_controls := DitherControls.new()
	dither_controls.name = "DitherControls"
	dither_controls.setup(player, $Dither/ScreenDither as ColorRect)
	add_child(dither_controls)
	var cabin_travel := CabinTravel.new()
	cabin_travel.name = "CabinTravel"
	add_child(cabin_travel)
	cabin_travel.setup(player, $Structures/Cabin/Entrance as Interactable)
	var ui := UiController.new()
	add_child(ui)
	var cinematics := Cinematics.new()
	add_child(cinematics)
	cinematics.setup(player)
	($CabinSlide as CabinSlide).setup(player, cinematics)
	_add_preview_hud(cinematics)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _exit_tree() -> void:
	if _preview_active:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _add_preview_hud(cinematics: Cinematics) -> void:
	var hud := CanvasLayer.new()
	hud.layer = 5
	add_child(hud)
	var crosshair := Crosshair.new()
	hud.add_child(crosshair)
	crosshair.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	cinematics.started.connect(crosshair.hide)
	cinematics.finished.connect(crosshair.show)
	var prompt := Label.new()
	prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	prompt.anchor_top = 0.5
	prompt.anchor_bottom = 0.5
	prompt.offset_top = 40.0
	prompt.offset_bottom = 75.0
	prompt.offset_left = -200.0
	prompt.offset_right = 200.0
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.add_theme_font_size_override("font_size", 22)
	prompt.add_theme_color_override("font_outline_color", Color.BLACK)
	prompt.add_theme_constant_override("outline_size", 4)
	hud.add_child(prompt)
	_preview_prompt = prompt
	EventBus.prompt_changed.connect(_on_preview_prompt_changed)
	var skip := Label.new()
	skip.text = "Space: skip"
	skip.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	skip.offset_left = -80.0
	skip.offset_right = 80.0
	skip.offset_top = -45.0
	skip.offset_bottom = -15.0
	skip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	skip.add_theme_color_override("font_outline_color", Color.BLACK)
	skip.add_theme_constant_override("outline_size", 3)
	skip.hide()
	hud.add_child(skip)
	cinematics.started.connect(skip.show)
	cinematics.finished.connect(skip.hide)


func _on_preview_prompt_changed(text: String) -> void:
	_preview_prompt.text = text
