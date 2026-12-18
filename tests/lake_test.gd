extends Node

var _failures := 0


func _ready() -> void:
	_test_boundary()
	_test_reflections()
	_test_ring_after_reflection()
	_test_sticks()
	await _test_scene_and_forest()
	await _test_standalone_preview()
	await _test_world_startup()
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	if _failures == 0:
		print("Lake tests passed.")
	get_tree().quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		push_error(message)


func _test_boundary() -> void:
	var marker := BeachBoundaryMarker.new()
	add_child(marker)
	var boundary := PlayBoundary.new()
	_check(boundary.configure(marker), "Default boundary configuration failed.")
	_check(boundary.normal_polygon == WorldShape.boundary_polygon(), "Default beach boundary changed.")
	_check(boundary.wide_polygon == WorldShape.stick_polygon(), "Default stick boundary changed.")
	marker.position = Vector3(4.0, 0.0, -3.0)
	marker.scale = Vector3(2.0, 1.5, 0.5)
	_check(boundary.configure(marker), "Resized boundary configuration failed.")
	var original := WorldShape.boundary_polygon()[0]
	_check(boundary.normal_polygon[0].is_equal_approx(Vector2(original.x * 2.0 + 4.0, original.y * 0.5 - 3.0)), "Marker transform did not move the wall.")
	var original_wide := WorldShape.stick_polygon()[0]
	_check(boundary.wide_polygon[0].is_equal_approx(Vector2(original_wide.x * 2.0 + 4.0, original_wide.y * 0.5 - 3.0)), "Marker transform did not move the stick-hunt wall.")
	_check(is_equal_approx(boundary.wall_height, PlayBoundary.WALL_HEIGHT * 1.5), "Marker height did not scale the wall.")
	var cpu := CpuBody.new()
	cpu.boundary_transform = marker.global_transform
	var cpu_spot := cpu._boundary_spot(2.0, 8.0)
	_check(Vector2(cpu_spot.x, cpu_spot.z).is_equal_approx(Vector2(8.0, 1.0)), "CPU wandering ignored the resized beach.")
	cpu.free()
	add_child(boundary)
	var wall := boundary.get_child(0) as CollisionShape3D
	_check(is_equal_approx((wall.shape as BoxShape3D).size.y, boundary.wall_height), "Wall collision has the wrong height.")
	boundary.free()
	marker.free()


func _test_reflections() -> void:
	var result := ThrowResult.new()
	var start := Vector3(WorldShape.ROCK_BORDER_MAX.x - 0.25, 100.0, -524.0)
	var velocity := Vector3(120.0, 5.0, 36.0)
	var moved := ThrowSimulator._advance_with_border(start, velocity, 0.0, result, null, false)
	_check(moved[0].is_equal_approx(Vector3(WorldShape.ROCK_BORDER_MAX.x - 0.75, 100.0 + 5.0 * ThrowSimulator.STEP, -523.7)), "Rock did not travel the remaining distance after reflection.")
	_check(moved[1].is_equal_approx(Vector3(-120.0, 5.0, 36.0)), "Wall reflection changed the wrong velocity components.")
	_check(is_equal_approx(moved[1].length(), velocity.length()), "Wall reflection changed rock speed.")

	start = Vector3(WorldShape.ROCK_BORDER_MAX.x - 0.25, 100.0, WorldShape.ROCK_BORDER_MIN.y + 0.25)
	moved = ThrowSimulator._advance_with_border(start, Vector3(120.0, 0.0, -120.0), 0.0, result, null, false)
	_check(moved[1].is_equal_approx(Vector3(-120.0, 0.0, 120.0)), "Corner reflection did not reverse both components.")
	_check(moved[0].is_equal_approx(Vector3(WorldShape.ROCK_BORDER_MAX.x - 0.75, 100.0, WorldShape.ROCK_BORDER_MIN.y + 0.75)), "Corner reflection ended at the wrong position.")

	moved = ThrowSimulator._advance_with_border(Vector3(0.0, 100.0, -524.0), Vector3(300000.0, 0.0, 0.0), 0.0, result, null, false)
	_check(is_equal_approx(moved[0].x, 104.0), "Multiple reflections ended at the wrong position.")
	_check(is_equal_approx(moved[1].x, 300000.0), "Multiple reflections ended with the wrong velocity.")

	var params := ThrowParams.new()
	params.origin = Vector3(WorldShape.ROCK_BORDER_MAX.x - 0.5, 100.0, -524.0)
	params.direction = Vector3.RIGHT
	params.speed = 120.0
	params.rock = RockData.new()
	params.style = ThrowStyle.new()
	var flight := ThrowSimulator.simulate(params)
	_check(flight.samples[2].x < flight.samples[1].x, "Full throw did not bounce off the border.")
	for point in flight.samples:
		_check(point.x >= WorldShape.ROCK_BORDER_MIN.x and point.x <= WorldShape.ROCK_BORDER_MAX.x, "Rock escaped the east/west border.")
		_check(point.z >= WorldShape.ROCK_BORDER_MIN.y and point.z <= WorldShape.ROCK_BORDER_MAX.y, "Rock escaped the north/south border.")


func _test_ring_after_reflection() -> void:
	var ring := RingData.make(17, 0, 0.0, WorldShape.ROCK_BORDER_MAX.y - 0.5, 0.0)
	var context := ThrowContext.new()
	context.rings.append(ring)
	var result := ThrowResult.new()
	var start := Vector3(0.0, ring.center_y(), WorldShape.ROCK_BORDER_MAX.y - 0.4)
	ThrowSimulator._advance_with_border(start, Vector3(0.0, 0.0, 120.0), 1.0, result, context, true)
	_check(result.rings_hit == [17], "Rock missed the ring after reflecting.")
	if not result.events.is_empty():
		_check(is_equal_approx(float(result.events[0]["time"]), 1.0075), "Ring crossing time is incorrect after reflection.")


func _test_scene_and_forest() -> void:
	var scene := (load("res://scenes/lake_scenery.tscn") as PackedScene).instantiate()
	add_child(scene)
	var marker := scene.get_node("BeachBoundary") as BeachBoundaryMarker
	_check(marker.get_child_count() == 0, "Editor boundary visualization appeared in the game.")
	_check(scene.get_node("Woods/Pines").get_child_count() == 2, "Baked pine foliage was not preserved.")
	_check(scene.get_node("Woods/BroadleafTrees").get_child_count() == 3, "Baked broadleaf foliage was not preserved.")
	var forest := Woods.new()
	forest.beach_polygon = marker.world_polygon(WorldShape.boundary_polygon())
	forest.clearing_polygon = marker.world_polygon(WorldShape.stick_polygon())
	add_child(forest)
	var batches: Array[MultiMeshInstance3D] = []
	for child in forest.get_children():
		if child is MultiMeshInstance3D:
			batches.append(child)
	_check(batches.size() == 20, "Forest did not use all ten tree assets.")
	_check(forest.has_node("ClearingDecor"), "The clearing behind the beach was not decorated.")
	var total := 0
	for batch in batches:
		if batch.name.ends_with("Trunk"):
			total += batch.multimesh.instance_count
	_check(total == Woods.NEAR_COUNT + Woods.FAR_COUNT + Woods.SHORE_COUNT, "Forest did not populate the requested number of trees.")
	if DisplayServer.get_name() != "headless":
		var pebbles := (scene.get_node("BeachProps/Pebbles") as MultiMeshInstance3D).multimesh
		_check(pebbles.get_instance_transform(0).origin.length() > 0.1, "Baked pebble placements were lost.")
		var near := 0
		var shore := 0
		for batch in batches:
			if not batch.name.ends_with("Trunk"):
				continue
			for i in range(batch.multimesh.instance_count):
				var pos := batch.multimesh.get_instance_transform(i).origin
				var point := Vector2(pos.x, pos.z)
				_check(not Geometry2D.is_point_in_polygon(point, forest.clearing_polygon), "A generated tree overlaps the clearing.")
				_check(point.distance_to(WorldShape.ISLAND_CENTER) >= 11.0, "A generated tree overlaps the island.")
				_check(point.distance_to(WorldShape.CABIN_POSITION) >= 9.0, "A generated tree overlaps the cabin.")
				if pos.x >= -70.0 and pos.x <= 70.0 and pos.z >= 12.0 and pos.z <= 72.0:
					near += 1
				var lake_t := WorldShape.lake_t(point.x, point.y)
				if lake_t <= 0.0 and lake_t >= -0.11:
					shore += 1
		_check(near >= Woods.NEAR_COUNT, "The forest is not dense near the play area.")
		_check(shore >= Woods.SHORE_COUNT, "The forest is missing the shoreline tree band.")
	await get_tree().process_frame
	forest.free()
	scene.free()


func _test_world_startup() -> void:
	GameManager._build_players()
	var menu := MainMenu.new()
	add_child(menu)
	_check(menu._collect_rules().is_freeplay, "Freeplay menu did not mark its contest mode.")
	var started_rules: Array[ContestRules] = []
	menu.start_requested.connect(func(_name: String, _color: Color, rules: ContestRules) -> void: started_rules.append(rules))
	menu._on_start_pressed()
	_check(started_rules.size() == 1 and not started_rules[0].is_freeplay, "Start Game did not select singleplayer.")
	menu.queue_free()
	var original_rules := GameManager.rules
	GameManager.rules = ContestRules.new()
	var world := World.new()
	add_child(world)
	_check(world.boundary != null, "Game boundary was not created.")
	_check(world.player.beach_polygon == world.boundary.normal_polygon, "Player does not use the scene boundary.")
	_check(world.get_node("LakeScenery/BeachBoundary").get_child_count() == 0, "Editor visualization is visible during gameplay.")
	_check(world.get_node("Forest").get_child_count() == 21, "The game did not populate the forest and clearing.")
	_check(world.get_node("LakeScenery/Dither").visible, "Dithering is not enabled in the contest.")
	_check((world.get_node("LakeScenery/SunsetEnvironment") as WorldEnvironment).environment == World.MIDDAY_ENVIRONMENT, "Start Game did not use midday lighting.")
	var old_phase := GameManager.phase
	GameManager.phase = GameTypes.Phase.PREP
	var slide := world.get_node("LakeScenery/CabinSlide") as CabinSlide
	slide._cinematics.stop()
	slide.activate()
	_check(slide._riding and not world.player.can_act(), "Contest slide did not start.")
	GameManager.set_phase(GameTypes.Phase.STICKS)
	_check(not slide._riding and world.player.can_act(), "A contest phase change did not cancel the slide safely.")
	var decor := world.get_node("Forest/ClearingDecor") as ClearingDecor
	_check((decor.get_node("Grass") as MultiMeshInstance3D).multimesh.instance_count > 1000, "The clearing has too little grass.")
	_check((decor.get_node("Shrubs") as MultiMeshInstance3D).multimesh.instance_count > 100, "The clearing has too few shrubs.")
	for batch_name in ["Ferns", "Flowers1", "MushroomsRed", "Pebbles", "FallenBranches"]:
		_check(decor.has_node(batch_name), "The clearing is missing %s." % batch_name)
	_check(decor.has_node("Campsite/Tent") and decor.has_node("Campsite/FirePit") and decor.has_node("Landmarks/Signpost") and decor.has_node("Landmarks/OldOak"), "The clearing landmarks were not built.")
	_check(ClearingDecor.is_blocked(WorldShape.CAMP_CENTER), "The campfire is not registered as solid.")
	var ground := world.find_child("GroundMesh", true, false) as MeshInstance3D
	_check(int((ground.material_override as ShaderMaterial).get_shader_parameter("path_count")) > 5, "The dirt path was not given to the ground shader.")
	var sticks := 0
	for child in world.find_children("*", "StickPickup", true, false):
		var stick := child as StickPickup
		sticks += 1
		_check(not ClearingDecor.is_blocked(Vector2(stick.global_position.x, stick.global_position.z)), "A stick spawned inside a solid prop.")
		var leaf_count := stick.find_children("*", "MeshInstance3D", true, false).filter(func(node: Node) -> bool: return node.is_in_group(&"stick_leaf")).size()
		_check(leaf_count == stick.data.leaves and leaf_count >= 1 and leaf_count <= 5, "A stick shows %d leaves for %d." % [leaf_count, stick.data.leaves])
	_check(sticks == StickGrove.STICK_COUNT, "The grove did not place all sticks.")
	var travel := world.get_node("CabinTravel") as CabinTravel
	(world.get_node("LakeScenery/Structures/Cabin/Entrance") as Interactable).activate()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(travel._interior != null and world.player._inside_cabin, "Contest cabin did not open.")
	var remaining := GameManager.prep_time_left
	await get_tree().create_timer(0.05).timeout
	_check(GameManager.prep_time_left < remaining, "Contest timer stopped inside the cabin.")
	GameManager.set_phase(GameTypes.Phase.PREP)
	_check(travel._interior == null and not world.player._inside_cabin, "Phase change did not return the player outside.")
	GameManager.phase = GameTypes.Phase.PREP
	var requests: Array[StringName] = []
	var record_request := func(kind: StringName) -> void: requests.append(kind)
	EventBus.ui_requested.connect(record_request)
	world.player._action = Callable()
	var e_key := InputEventAction.new()
	e_key.action = &"inventory"
	e_key.pressed = true
	world.player._unhandled_input(e_key)
	_check(requests.has(&"inventory"), "E no longer opens inventory.")
	EventBus.ui_requested.disconnect(record_request)
	for child in world.get_children():
		if child is UiController:
			for window in child.get_children():
				if window is ModalWindow:
					window.close()
	GameManager.phase = old_phase
	await get_tree().process_frame
	world.queue_free()
	await get_tree().process_frame
	GameManager.rules = ContestRules.new()
	GameManager.rules.is_freeplay = true
	var freeplay := World.new()
	add_child(freeplay)
	_check((freeplay.get_node("LakeScenery/SunsetEnvironment") as WorldEnvironment).environment != World.MIDDAY_ENVIRONMENT, "Freeplay lost its sunset lighting.")
	freeplay.queue_free()
	GameManager.rules = original_rules
	await get_tree().process_frame


func _test_standalone_preview() -> void:
	var original_scene := get_tree().current_scene
	var scene := (load("res://scenes/lake_scenery.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(scene)
	get_tree().current_scene = scene
	await get_tree().process_frame
	await get_tree().process_frame
	var player := scene.get_node("Player") as Player
	var slide := scene.get_node("CabinSlide") as CabinSlide
	_check(player.can_act(), "Standalone player cannot move.")
	_check(scene.has_node("PreviewForest"), "Standalone scene did not populate the forest.")
	_check((scene.get_node("SunsetEnvironment") as WorldEnvironment).environment != World.MIDDAY_ENVIRONMENT, "Standalone lake lost its sunset lighting.")
	await _test_dither_controls(scene, player)
	if DisplayServer.get_name() != "headless":
		await _test_dither(scene)
	var start := player.global_position
	Input.action_press("move_forward")
	for i in range(12):
		await get_tree().physics_frame
	Input.action_release("move_forward")
	_check(player.global_position.distance_to(start) > 0.1, "Standalone movement input did not move the player.")

	var marker := scene.get_node("BeachBoundary") as BeachBoundaryMarker
	var polygon := marker.world_polygon(WorldShape.boundary_polygon())
	_check(Geometry2D.is_point_in_polygon(Vector2(slide.global_position.x, slide.global_position.z), polygon), "Slide is outside the beach boundary.")
	var slide_approach := slide.to_global(Vector3(1.6, 0.0, 0.0))
	slide_approach.y = WorldShape.height_at(slide_approach.x, slide_approach.z) + 0.05
	player.global_position = slide_approach
	player.rotation.y = slide.global_rotation.y + PI * 0.5
	await get_tree().physics_frame
	await get_tree().physics_frame
	player._ray.force_raycast_update()
	player._update_prompt(true)
	_check(player._looked_at_interactable() == slide, "Slide cannot be targeted from the beach.")
	_check(player._prompt == "[F] Use slide", "Slide does not advertise F interaction.")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var e_key := InputEventAction.new()
	e_key.action = &"inventory"
	e_key.pressed = true
	player._unhandled_input(e_key)
	_check(not slide._riding, "E started the slide instead of only F.")
	var f_key := InputEventAction.new()
	f_key.action = &"use"
	f_key.pressed = true
	player._unhandled_input(f_key)
	_check(slide._riding and not player.can_act(), "F did not start and lock the slide cutscene.")
	_check(absf(player._body.rotation.x) > 0.1, "The player did not assume the sliding pose.")
	slide._cinematics.skip()
	_check(not slide._riding and player.can_act(), "Skipping the slide did not restore control.")
	_check(is_zero_approx(player._body.rotation.x), "The player's pose was not restored after the slide.")
	_check(Geometry2D.is_point_in_polygon(Vector2(player.global_position.x, player.global_position.z), polygon), "Slide exit is outside the beach boundary.")
	slide.activate()
	slide._cinematics._tween.custom_step(3.7)
	var progress_z := slide.to_local(player.global_position).z
	_check(slide._riding and progress_z < 2.0 and progress_z > -2.0, "The slide cutscene did not animate the player down the ramp.")
	_check(slide._cinematics._camera.global_position.distance_to(player.get_camera().global_position) < 0.01, "Slide is not in first person.")
	slide._cinematics._tween.custom_step(5.0)
	_check(not slide._riding and player.can_act(), "The slide cutscene did not return control after completion.")
	slide.activate()
	slide._on_phase_changed(GameTypes.Phase.STICKS, GameTypes.Phase.PREP)
	_check(not slide._riding and player.can_act() and not slide._cinematics.is_playing(), "Phase change did not safely cancel the slide.")
	await _test_interaction_rules(scene, player)
	await _test_beach_and_cabin_collision(scene)
	await _test_cabin(scene, player)
	get_tree().current_scene = original_scene
	scene.queue_free()
	await get_tree().process_frame


func _test_cabin(scene: Node3D, player: Player) -> void:
	var cabin := scene.get_node("Structures/Cabin") as Node3D
	var entrance := cabin.get_node("Entrance") as Interactable
	var travel := scene.get_node("CabinTravel") as CabinTravel
	await _test_porch_collision(cabin, player)
	var stair_start := cabin.to_global(Vector3(4.38, 0.0, 4.8))
	stair_start.y = WorldShape.height_at(stair_start.x, stair_start.z) + 0.05
	player.global_position = stair_start
	player.rotation.y = 0.0
	player.velocity = Vector3.ZERO
	Input.action_press("move_forward")
	for i in range(125):
		await get_tree().physics_frame
	Input.action_release("move_forward")
	_check(player.global_position.y > cabin.global_position.y + 3.5, "Player could not reach the cabin landing.")
	Input.action_press("move_left")
	for i in range(16):
		await get_tree().physics_frame
	Input.action_release("move_left")
	player.rotation.y = PI * 0.5
	await get_tree().physics_frame
	player._ray.force_raycast_update()
	player._update_prompt(true)
	_check(player._looked_at_interactable() == entrance and player._prompt == "[F] Enter cabin", "Cabin entrance is not reachable from the deck.")
	var before := player.global_transform
	var e_key := InputEventAction.new()
	e_key.action = &"inventory"
	e_key.pressed = true
	player._unhandled_input(e_key)
	await get_tree().process_frame
	_check(travel._interior == null, "E entered the cabin instead of only F.")
	var f_key := InputEventAction.new()
	f_key.action = &"use"
	f_key.pressed = true
	player._unhandled_input(f_key)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(travel._interior != null and player._inside_cabin, "Cabin interior did not open.")
	if travel._interior != null:
		_check(player.get_parent() == travel._interior, "Player was not moved into the cabin scene.")
		_check(player.get_camera().is_current(), "Cabin transition did not restore the player camera.")
		_check(travel._interior.has_node("Fireplace") and travel._interior.has_node("Trophy"), "Cabin interior is missing the fireplace or trophy.")
		var photo := travel._interior.get_node("Portrait/Photo") as MeshInstance3D
		var frame := travel._interior.get_node("Portrait/Frame") as MeshInstance3D
		var texture := (photo.material_override as StandardMaterial3D).albedo_texture
		var photo_size := (photo.mesh as QuadMesh).size
		var frame_size := (frame.mesh as BoxMesh).size
		_check(texture != null and is_equal_approx(photo_size.x / photo_size.y, float(texture.get_width()) / texture.get_height()), "Portrait was not loaded at its original aspect ratio.")
		_check(is_equal_approx(frame_size.x - photo_size.x, 0.16) and is_equal_approx(frame_size.y - photo_size.y, 0.16), "Portrait frame does not fit its photo.")
		player.rotation.y = PI
		await get_tree().physics_frame
		player._ray.force_raycast_update()
		player._update_prompt(true)
		_check(player._looked_at_interactable() == travel._interior.get_node("Exit") and player._prompt == "[F] Leave cabin", "Cabin exit cannot be targeted.")
		await _test_interior_props(travel._interior, player)
		player.rotation.y = PI
		await get_tree().physics_frame
		player._ray.force_raycast_update()
		player._update_prompt(true)
		player._unhandled_input(f_key)
		await get_tree().process_frame
		await get_tree().process_frame
		_check(travel._interior == null and not player._inside_cabin, "Cabin exit did not return the player.")
		_check(player.get_camera().is_current(), "Cabin exit did not restore the player camera.")
		_check(player.global_position.distance_to(before.origin) < 0.2, "Cabin exit did not preserve the outside position.")


func _test_porch_collision(cabin: Node3D, player: Player) -> void:
	player.global_position = cabin.to_global(Vector3(5.5, 3.8, -1.6))
	player.rotation.y = 0.0
	player.velocity = Vector3.ZERO
	await get_tree().physics_frame
	Input.action_press("move_right")
	for i in range(40):
		await get_tree().physics_frame
	Input.action_release("move_right")
	var at_rail := cabin.to_local(player.global_position)
	_check(at_rail.x < 6.5 and at_rail.y > 3.7, "Player clipped through the porch railing.")
	Input.action_press("move_left")
	for i in range(15):
		await get_tree().physics_frame
	Input.action_release("move_left")
	_check(cabin.to_local(player.global_position).x < at_rail.x - 0.5, "Player became stuck against the porch railing.")
	Input.action_press("move_forward")
	for i in range(40):
		await get_tree().physics_frame
	Input.action_release("move_forward")
	var at_north_rail := cabin.to_local(player.global_position)
	_check(at_north_rail.z > -3.1 and at_north_rail.y > 3.7, "Player clipped through the porch's side railing.")
	Input.action_press("move_back")
	for i in range(15):
		await get_tree().physics_frame
	Input.action_release("move_back")
	_check(cabin.to_local(player.global_position).z > at_north_rail.z + 0.5, "Player became stuck against the porch's side railing.")


func _close_windows() -> void:
	for window in get_tree().current_scene.find_children("*", "ModalWindow", true, false):
		(window as ModalWindow).close()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _look(player: Player, pitch: float, yaw: float = 0.0) -> void:
	player.rotation.y = yaw
	player._pitch = pitch
	player._head.rotation.x = pitch
	player._ray.force_raycast_update()
	player._update_prompt(true)


func _test_interaction_rules(scene: Node3D, player: Player) -> void:
	var cabin := scene.get_node("Structures/Cabin") as Node3D
	var original_phase := GameManager.phase
	GameManager.phase = GameTypes.Phase.PREP
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var f_key := InputEventAction.new()
	f_key.action = &"use"
	f_key.pressed = true
	var requests: Array[StringName] = []
	var record_request := func(kind: StringName) -> void: requests.append(kind)
	EventBus.ui_requested.connect(record_request)

	# On the ground, looking down offers the stones; F (not a click) examines them.
	var ground_point := Vector3(0.0, WorldShape.height_at(0.0, 9.0) + 0.05, 9.0)
	player.global_position = ground_point
	await get_tree().physics_frame
	_look(player, -1.2)
	_check(player._prompt == "[F] Examine stones", "Stones cannot be examined from the beach.")
	player._unhandled_input(f_key)
	_check(requests.has(&"rock_search"), "F did not examine the stones.")
	_close_windows()

	# On the porch the beach is far below the floor, so the same look offers nothing.
	player.global_position = cabin.to_global(Vector3(5.5, 3.85, -1.2))
	await get_tree().physics_frame
	_look(player, -1.2)
	_check(player._prompt.is_empty() and not player._can_examine_stones(), "Stones can be examined through the cabin deck.")

	# The workbench stands on the porch, and the tool board above it counts as the workbench.
	_look(player, 0.0)
	var bench := cabin.get_node("Workbench") as Workbench
	_check(player._looked_at_interactable() == bench and player._prompt == "[F] Use workbench", "The porch workbench cannot be used from the porch.")
	var deck_height := WorldShape.height_at(bench.global_position.x, bench.global_position.z)
	_check(bench.global_position.y - deck_height > 3.0, "The workbench is not up on the porch.")
	Inventory.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	Inventory.add_rock(RockFactory.generate(rng))
	player._unhandled_input(f_key)
	await get_tree().process_frame
	var windows := scene.find_children("*", "WorkbenchWindow", true, false)
	_check(windows.size() == 1, "Using the workbench did not open its window.")
	if windows.size() == 1:
		var window := windows[0] as WorkbenchWindow
		window._insert_rock(0)
		_check(window._rock != null and window._rock_title.text.contains("Stone") and window._pips.get_child_count() == RockData.MAX_REFINEMENTS, "The workbench window did not show the rock in the vise.")
		_check(window._refine_buttons.size() == WorkbenchWindow.REFINEMENTS.size() and not window._refine_buttons[0].disabled, "Improvement choices are unavailable.")
	_close_windows()
	_check(Inventory.count() == 1, "Closing the workbench lost the rock.")
	Inventory.clear()

	# Standing under the porch, nothing above the floor can be used through it.
	var under := bench.global_position
	player.global_position = Vector3(under.x, WorldShape.height_at(under.x, under.z) + 0.05, under.z)
	await get_tree().physics_frame
	_look(player, 1.45)
	_check(player._looked_at_interactable() == null, "The workbench can be used through the porch floor.")

	EventBus.ui_requested.disconnect(record_request)
	GameManager.phase = original_phase
	player.global_position = ground_point
	_look(player, 0.0)
	await get_tree().physics_frame


func _test_beach_and_cabin_collision(scene: Node3D) -> void:
	var space := scene.get_world_3d().direct_space_state
	var driftwood := scene.get_node("BeachProps/Driftwood01") as Node3D
	var from := driftwood.global_position + Vector3(0.0, 2.0, 0.0)
	var query := PhysicsRayQueryParameters3D.create(from, from - Vector3(0.0, 4.0, 0.0), WorldShape.LAYER_WORLD)
	var hit := space.intersect_ray(query)
	_check(not hit.is_empty() and driftwood.is_ancestor_of(hit["collider"] as Node), "Driftwood has no collision.")

	var cabin := scene.get_node("Structures/Cabin") as Node3D
	var post_face := cabin.to_global(Vector3(3.0, 1.5, 2.47))
	var post_query := PhysicsRayQueryParameters3D.create(post_face, post_face + Vector3(1.0, 0.0, 0.0), WorldShape.LAYER_WORLD)
	var post_hit := space.intersect_ray(post_query)
	_check(not post_hit.is_empty() and absf((post_hit["position"] as Vector3).x - cabin.to_global(Vector3(3.27, 0.0, 0.0)).x) < 0.05, "The cabin's stilts have no collision.")

	var worst := 0.0
	for i in range(30):
		var x := -30.0 + float(i) * 2.0
		var z := 5.0 + float(i % 7) * 2.0
		var ray := PhysicsRayQueryParameters3D.create(Vector3(x, 30.0, z), Vector3(x, -30.0, z), WorldShape.LAYER_WORLD)
		var ground := space.intersect_ray(ray)
		if ground.is_empty() or (ground["collider"] as Node).get_parent() != scene.get_node("Terrain"):
			continue
		worst = maxf(worst, absf((ground["position"] as Vector3).y - WorldShape.height_at(x, z)))
	_check(worst < 0.3, "The terrain collision does not match the visible beach (off by %.2f)." % worst)

	var props := BeachProps.new()
	scene.add_child(props)
	await get_tree().process_frame
	var solid_logs := 0
	for child in props.get_children():
		if child is MeshInstance3D and child.has_node("Collision"):
			solid_logs += 1
	_check(solid_logs == 3, "Regenerated driftwood has no collision.")
	props.free()


func _test_interior_props(interior: Node3D, player: Player) -> void:
	var f_key := InputEventAction.new()
	f_key.action = &"use"
	f_key.pressed = true
	var fire := interior.get_node("Fireplace/Fire") as PropFireplace
	var fire_light := fire.get_node("FireLight") as Light3D
	_check(fire.is_on and fire_light.visible, "The cabin fire is not burning.")
	fire.activate(player)
	_check(not fire.is_on and not fire_light.visible and fire.prompt_text == "Light the fire", "The fire could not be put out.")
	fire.activate(player)
	_check(fire.is_on and fire_light.visible, "The fire could not be relit.")

	var lamp := interior.get_node("LivingArea/TableLamp") as PropLight
	var lamp_light := lamp.get_node("Light") as Light3D
	lamp.activate(player)
	_check(not lamp.is_on and not lamp_light.visible, "The table lamp did not switch off.")
	lamp.activate(player)
	_check(lamp.is_on and lamp_light.visible, "The table lamp did not switch on.")

	var drawer := interior.get_node("Kitchen/Drawer1") as PropSlider
	var closed_x := drawer.position.x
	drawer.activate(player)
	await get_tree().create_timer(0.6).timeout
	_check(drawer.position.x < closed_x - 0.3, "The drawer did not slide open.")
	drawer.activate(player)
	await get_tree().create_timer(0.6).timeout
	_check(is_equal_approx(drawer.position.x, closed_x), "The drawer did not close again.")

	var curtains := interior.get_node("Windows/WindowRightKitchen/Curtains") as PropSlider
	var left_panel := curtains.get_node("CurtainLeft") as Node3D
	var open_x := left_panel.position.x
	curtains.activate(player)
	await get_tree().create_timer(0.6).timeout
	_check(left_panel.position.x > open_x + 0.5, "The curtains did not close.")

	var notes := 0
	for path in ["BackWall/Bookshelf", "BackWall/TrophyNote", "RockCollection", "FrontWall/FishingRods"]:
		var note := interior.get_node_or_null(path) as PropNote
		if note != null and not note.messages.is_empty():
			notes += 1
	_check(notes >= 3, "The cabin does not have enough things to read and examine.")
	var shelf := interior.get_node("BackWall/Bookshelf") as PropNote
	shelf.activate(player)
	await get_tree().process_frame
	_check(not get_tree().current_scene.find_children("*", "ConfirmDialog", true, false).is_empty(), "Examining the bookshelf showed nothing.")
	_close_windows()

	var chair := interior.get_node("LivingArea/ArmchairLeft") as PropSeat
	chair.activate(player)
	_check(player.is_seated() and player.global_position.distance_to(chair.to_global(chair.seat_offset)) < 0.01, "The armchair did not seat the player.")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	player._unhandled_input(f_key)
	_check(not player.is_seated(), "F did not stand the player up.")


func _test_sticks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var seen := {}
	for i in range(300):
		var stick := StickData.generate(rng)
		seen[stick.leaves] = true
		_check(stick.leaves >= 1 and stick.leaves <= 5, "A stick was generated with %d leaves." % stick.leaves)
	_check(seen.size() == 5, "Not every leaf count from one to five is generated.")
	var data := StickData.new()
	data.leaves = 4
	var pickup := StickPickup.new(data)
	add_child(pickup)
	var count := func() -> int: return pickup.find_children("*", "MeshInstance3D", true, false).filter(func(node: Node) -> bool: return node.is_in_group(&"stick_leaf")).size()
	_check(count.call() == 4, "The stick on the ground does not show its four leaves.")
	var other := StickData.new()
	other.leaves = 1
	pickup.data = other
	_check(count.call() == 1, "Swapping sticks did not update the leaves.")
	pickup.free()


func _test_dither_controls(scene: Node3D, player: Player) -> void:
	var controls := scene.get_node("DitherControls") as DitherControls
	var material := (scene.get_node("Dither/ScreenDither") as ColorRect).material as ShaderMaterial
	var original := float(material.get_shader_parameter("strength"))
	var escape := InputEventAction.new()
	escape.action = &"ui_cancel"
	escape.pressed = true
	player._unhandled_input(escape)
	_check(controls._panel.visible and not player.can_act(), "Escape did not open the dither controls.")
	var thrower := HumanThrower.new()
	thrower._player = player
	thrower._active = true
	thrower._stage = HumanThrower.Stage.ACCURACY
	thrower._process(0.5)
	_check(is_zero_approx(thrower._phase), "The throw meter advanced while adjusting dithering.")
	thrower.free()
	controls._slider.value = 0.4
	_check(is_equal_approx(float(material.get_shader_parameter("strength")), 0.4), "Dither slider did not change the visual effect.")
	player._unhandled_input(escape)
	_check(not controls._panel.visible and player.can_act(), "Escape did not resume player controls.")
	controls._slider.value = original
	await get_tree().process_frame


func _test_dither(scene: Node) -> void:
	var overlay := scene.get_node("Dither") as CanvasLayer
	var material := (scene.get_node("Dither/ScreenDither") as ColorRect).material as ShaderMaterial
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var dithered := get_viewport().get_texture().get_image()
	material.set_shader_parameter("dither_scale", 4.0)
	await RenderingServer.frame_post_draw
	var scaled := get_viewport().get_texture().get_image()
	overlay.hide()
	await RenderingServer.frame_post_draw
	var plain := get_viewport().get_texture().get_image()
	var effect_difference := 0.0
	var scale_difference := 0.0
	for y in range(50, 82):
		for x in range(50, 82):
			var a := dithered.get_pixel(x, y)
			var b := plain.get_pixel(x, y)
			var c := scaled.get_pixel(x, y)
			effect_difference += absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b)
			scale_difference += absf(a.r - c.r) + absf(a.g - c.g) + absf(a.b - c.b)
	effect_difference /= 32.0 * 32.0 * 3.0
	scale_difference /= 32.0 * 32.0 * 3.0
	_check(effect_difference > 0.001 and effect_difference < 0.04, "Dither is missing or not subtle.")
	_check(scale_difference > 0.001, "Changing the dither scale had no visual effect.")
	material.set_shader_parameter("dither_scale", 1.5)
	overlay.show()
	var hud := CanvasLayer.new()
	hud.layer = 10
	scene.add_child(hud)
	var hud_sample := ColorRect.new()
	hud_sample.color = Color(0.1, 0.6, 0.9)
	hud_sample.position = Vector2(10, 10)
	hud_sample.size = Vector2(30, 30)
	hud.add_child(hud_sample)
	material.set_shader_parameter("strength", 0.0)
	await RenderingServer.frame_post_draw
	var no_dither := get_viewport().get_texture().get_image()
	material.set_shader_parameter("strength", DitherControls.MAX_STRENGTH)
	await RenderingServer.frame_post_draw
	var strong_dither := get_viewport().get_texture().get_image()
	var strong_difference := 0.0
	for y in range(50, 82):
		for x in range(50, 82):
			var a := no_dither.get_pixel(x, y)
			var b := strong_dither.get_pixel(x, y)
			strong_difference += absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b)
	strong_difference /= 32.0 * 32.0 * 3.0
	_check(strong_difference > 0.02, "The slider maximum does not make dithering visibly stronger.")
	_check(no_dither.get_pixel(20, 20).is_equal_approx(strong_dither.get_pixel(20, 20)), "Dither affected a HUD element.")
	hud.queue_free()
	material.set_shader_parameter("strength", 0.035)
