class_name World
extends Node3D
## Assembles the lake scene: environment, terrain, water, boundary, structures, vegetation.

const MIDDAY_ENVIRONMENT := preload("res://scenes/midday_environment.tres")

var boundary: PlayBoundary
var player: Player
var _opening_parts_left := 0


func _ready() -> void:
	var scenery_scene := load("res://scenes/lake_scenery.tscn") as PackedScene
	var scenery := scenery_scene.instantiate()
	add_child(scenery)
	if not GameManager.rules.is_freeplay:
		(scenery.get_node("SunsetEnvironment") as WorldEnvironment).environment = MIDDAY_ENVIRONMENT
		var sun := scenery.get_node("SunsetSun") as DirectionalLight3D
		sun.rotation_degrees = Vector3(-65.0, -30.0, 0.0)
		sun.light_color = Color(1.0, 0.96, 0.87)
		sun.light_energy = 1.15
	var marker := scenery.get_node("BeachBoundary") as BeachBoundaryMarker
	boundary = PlayBoundary.new()
	if not boundary.configure(marker):
		boundary.free()
		return
	add_child(boundary)

	var woods := Woods.new()
	woods.name = "Forest"
	woods.beach_polygon = boundary.normal_polygon
	woods.clearing_polygon = boundary.wide_polygon
	add_child(woods)

	_place_station(ContestOfficial.new(), WorldShape.OFFICIAL_POSITION)
	var cpu_bodies := {}
	for index in range(GameManager.players.size()):
		var info := GameManager.players[index]
		if not info.is_human:
			var body := CpuBody.new(info)
			body.boundary_transform = marker.global_transform
			add_child(body)
			body.place_at(WorldShape.OPENING_SPOTS[index])
			cpu_bodies[index] = body

	player = scenery.get_node("Player") as Player
	player.activate_scene_player(boundary.normal_polygon)
	boundary.tracked_node = player
	var dither_controls := DitherControls.new()
	dither_controls.name = "DitherControls"
	dither_controls.setup(player, scenery.get_node("Dither/ScreenDither") as ColorRect)
	add_child(dither_controls)
	var cabin_travel := CabinTravel.new()
	cabin_travel.name = "CabinTravel"
	add_child(cabin_travel)
	cabin_travel.setup(player, scenery.get_node("Structures/Cabin/Entrance") as Interactable)

	var ui := UiController.new()
	add_child(ui)
	var hud := Hud.new()
	add_child(hud)

	var throw_hud := ThrowHud.new()
	add_child(throw_hud)
	var throw_camera := ThrowCamera.new()
	throw_camera.far = 1600.0
	add_child(throw_camera)
	var director := RoundDirector.new()
	add_child(director)

	var cinematics := Cinematics.new()
	add_child(cinematics)
	cinematics.setup(player)
	var slide := scenery.get_node("CabinSlide") as CabinSlide
	slide.setup(player, cinematics)
	slide.ride_started.connect(hud.set_slide_active.bind(true))
	slide.ride_finished.connect(hud.set_slide_active.bind(false))
	cinematics.started.connect(throw_hud.show_skip_hint.bind(true))
	cinematics.finished.connect(throw_hud.show_skip_hint.bind(false))
	var birds := BirdsEyeView.new()
	add_child(birds)
	var preview := ThrowPreview.new()
	add_child(preview)
	var grove := StickGrove.new()
	grove.boundary_transform = marker.global_transform
	add_child(grove)
	grove.setup(player)
	EventBus.phase_changed.connect(_on_phase_changed)
	director.setup(player, cpu_bodies, ui, throw_hud, throw_camera, cinematics, birds, preview)

	# Pan across the contestants, glide into the player's view, then start ready / set / go.
	_opening_parts_left = 2
	hud.announcement_finished.connect(_opening_part_done.bind(hud))
	cinematics.play(CutsceneShots.opening(), _opening_part_done.bind(hud), 1.6)


func _opening_part_done(hud: Hud) -> void:
	_opening_parts_left -= 1
	if _opening_parts_left == 0:
		hud.play_ready_set_go()


func _on_phase_changed(new_phase: int, _old_phase: int) -> void:
	boundary.set_extended(new_phase == GameTypes.Phase.STICKS)


func _place_station(station: Node3D, ground_position: Vector2) -> void:
	station.position = Vector3(ground_position.x, WorldShape.height_at(ground_position.x, ground_position.y), ground_position.y)
	add_child(station)


