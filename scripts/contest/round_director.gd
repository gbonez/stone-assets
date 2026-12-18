class_name RoundDirector
extends Node
## Runs the rounds: intro banner, rock choice, each player's throw, scoring, results and leaderboard.

const BANNER_SECONDS := 3.2
const CPU_THINK_SECONDS := 1.0
const RESULT_SECONDS := 2.2
const JUDGE_RESULT_SECONDS := 3.0
const WINNER_ORBIT_SECONDS := 3.4
const CHAMPION_ORBIT_SECONDS := 4.2

var _player: Player
var _cpu_bodies := {}
var _ui: UiController
var _hud: ThrowHud
var _camera: ThrowCamera
var _cinematics: Cinematics
var _birds: BirdsEyeView
var _preview: ThrowPreview
var _ring_field: RingField
var _turn_position := 0
var _human := HumanThrower.new()
var _tricks := TrickSystem.new()
var _judges: JudgeStand
var _context := ThrowContext.new()
var _objects: Node3D
var _results: Array[ThrowResult] = []
var _rocks: Array[RockData] = []
var _last_human_result: ThrowResult


func setup(player: Player, cpu_bodies: Dictionary, ui: UiController, hud: ThrowHud, camera: ThrowCamera, cinematics: Cinematics, birds: BirdsEyeView, preview: ThrowPreview) -> void:
	_player = player
	_cpu_bodies = cpu_bodies
	_ui = ui
	_hud = hud
	_camera = camera
	_cinematics = cinematics
	_birds = birds
	_preview = preview
	add_child(_human)
	_human.thrown.connect(_on_human_thrown)
	_human.birds_eye_toggled.connect(_on_birds_eye_toggled)
	_hud.birds_eye_pressed.connect(_human.toggle_birds_eye)
	add_child(_tricks)
	EventBus.phase_changed.connect(_on_phase_changed)


func _on_birds_eye_toggled(active: bool) -> void:
	_hud.set_birds_eye(active)
	if active:
		_birds.show_view(_context, GameManager.contest_type, WorldShape.THROW_SLOTS[0], GameManager.players[0].color, _last_human_result, _player.get_camera())
	else:
		_birds.hide_view()


func _on_phase_changed(new_phase: int, _old_phase: int) -> void:
	match new_phase:
		GameTypes.Phase.STICK_RESULTS:
			var window := StickResultsWindow.new()
			window.closed.connect(GameManager.set_phase.bind(GameTypes.Phase.ROUND_INTRO))
			_ui.open_window(window)
		GameTypes.Phase.ROUND_INTRO:
			_begin_round()
		GameTypes.Phase.ROCK_SELECT:
			_open_rock_select()


func _begin_round() -> void:
	GameManager.current_round += 1
	var round_number := GameManager.current_round
	var total := GameManager.round_count
	EventBus.round_started.emit(round_number, total)

	_clear_objects()
	_context = ThrowContext.new()
	_build_contest_objects()

	_results.clear()
	_rocks.clear()
	for i in range(GameManager.players.size()):
		_results.append(null)
		_rocks.append(null)
	_place_players()

	var subtitle := GameTypes.contest_goal(GameManager.contest_type)
	var bonus_id := GameManager.round_bonuses[round_number - 1]
	if not bonus_id.is_empty():
		subtitle = "BONUS: %s (+%d points)" % [BonusRules.display_name(bonus_id), _bonus_points()]
	if round_number == total:
		subtitle += "   FINAL ROUND - DOUBLE POINTS"
	_hud.hide_turn()
	_hud.show_banner("ROUND %d OF %d" % [round_number, total], subtitle, BANNER_SECONDS)
	_cinematics.play(CutsceneShots.objective(GameManager.contest_type, _context), GameManager.set_phase.bind(GameTypes.Phase.ROCK_SELECT))


func _build_contest_objects() -> void:
	_objects = Node3D.new()
	get_parent().add_child(_objects)
	var rng := RandomNumberGenerator.new()
	rng.randomize()

	match GameManager.contest_type:
		GameTypes.ContestType.TARGET_PRACTICE:
			var center := Vector2(rng.randf_range(-14.0, 14.0), rng.randf_range(-35.0, -12.0))
			_context.has_bullseye = true
			_context.bullseye_center = center
			var bullseye := BullseyeTarget.new()
			_objects.add_child(bullseye)
			bullseye.setup(center)
			_add_arrow(Vector3(center.x, 5.5, center.y), 1.3)
		GameTypes.ContestType.MOVING_TARGET:
			var target := MovingTarget.new()
			target.center = Vector2(0.0, rng.randf_range(-30.0, -20.0))
			target.phase = rng.randf_range(0.0, TAU)
			_objects.add_child(target)
			_context.moving_target = target
			var target_arrow := TargetArrow.new()
			target_arrow.position = Vector3(0.0, 2.6, 0.0)
			target.add_child(target_arrow)
		GameTypes.ContestType.RING_TOSS:
			_context.rings = _roll_rings(rng)
			_ring_field = RingField.new()
			_objects.add_child(_ring_field)
			_ring_field.setup(_context.rings)
			_context.ring_field = _ring_field
		GameTypes.ContestType.TRICKSHOT:
			_judges = JudgeStand.new()
			_objects.add_child(_judges)


## A big floating arrow so the spot to land on is easy to find.
func _add_arrow(at: Vector3, arrow_scale: float) -> void:
	var arrow := TargetArrow.new()
	arrow.position = at
	arrow.scale = Vector3.ONE * arrow_scale
	_objects.add_child(arrow)


## Scatters hoops of every size across the lake without letting them overlap or sit on the island.
func _roll_rings(rng: RandomNumberGenerator) -> Array[RingData]:
	var rings: Array[RingData] = []
	var counts := [3, 4, 4, 3, 2]
	var next_id := 0
	for size_index in range(counts.size()):
		for n in range(counts[size_index]):
			for attempt in range(60):
				var z := rng.randf_range(-70.0, -20.0)
				var x := rng.randf_range(-24.0, 24.0)
				var radius: float = RingData.SIZES[size_index]["radius"]
				var reach := radius + (RingData.SWAY if size_index == RingData.MOVING_INDEX else 0.0) + 3.0
				if WorldShape.lake_t(x - reach, z) * WorldShape.LAKE_SCALE < 0.12 or WorldShape.lake_t(x + reach, z) * WorldShape.LAKE_SCALE < 0.12:
					continue
				if Vector2(x, z).distance_to(WorldShape.ISLAND_CENTER) < reach + 6.0:
					continue
				var clear := true
				for other in rings:
					var other_reach := other.radius + (RingData.SWAY if other.moves else 0.0)
					if absf(other.z - z) < 4.0 and absf(other.base_x - x) < reach + other_reach:
						clear = false
						break
				if not clear:
					continue
				rings.append(RingData.make(next_id, size_index, x, z, rng.randf_range(0.0, TAU)))
				next_id += 1
				break
	return rings


func _clear_objects() -> void:
	_judges = null
	_ring_field = null
	if _objects != null:
		_objects.queue_free()
		_objects = null


func _place_players() -> void:
	var slots := WorldShape.THROW_SLOTS
	_player.enter_throw_stance(slots[0])
	for index: int in _cpu_bodies:
		(_cpu_bodies[index] as CpuBody).place_at(slots[index])


func _open_rock_select() -> void:
	var window := RockSelectWindow.new()
	window.rock_chosen.connect(_on_human_rock_chosen)
	_ui.open_window(window)


func _on_human_rock_chosen(rock: RockData) -> void:
	for i in range(Inventory.SLOT_COUNT):
		if Inventory.slots[i] == rock:
			Inventory.remove_at(i)
			break
	_rocks[0] = rock
	GameManager.set_phase(GameTypes.Phase.TURNS)
	_start_turn(0)


func _start_turn(order_position: int) -> void:
	if order_position >= GameManager.turn_order.size():
		_finish_round()
		return
	_turn_position = order_position
	var index: int = GameManager.turn_order[order_position]
	var info := GameManager.players[index]
	EventBus.turn_started.emit(index)
	if _judges != null:
		_judges.hide_cards()
	_hud.show_turn("%s's turn  (%d of %d)" % [info.display_name, order_position + 1, GameManager.turn_order.size()], info.color)
	if info.is_human:
		_human.begin(_player, _hud, _rocks[0], _preview)
	else:
		_delay(CPU_THINK_SECONDS, _cpu_throw.bind(index))


func _cpu_throw(index: int) -> void:
	var info := GameManager.players[index]
	var rock := _pick_cpu_rock(index)
	_rocks[index] = rock
	var body := _cpu_bodies[index] as CpuBody
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	_context.release_clock = _target_clock()
	var params := CpuThrower.make_throw(info, rock, GameManager.contest_type, _context, body.get_hand_origin(), rng)
	body.play_throw()
	_launch(params, index)


func _pick_cpu_rock(index: int) -> RockData:
	var available: Array = GameManager.cpu_rocks.get(index, [])
	if available.is_empty():
		return RockFactory.generate()
	var best_position := 0
	var best_score := -INF
	for i in range(available.size()):
		var score := RockSupply.contest_score(available[i], GameManager.contest_type)
		if score > best_score:
			best_score = score
			best_position = i
	var chosen: RockData = available[best_position]
	available.remove_at(best_position)
	return chosen


func _on_human_thrown(params: ThrowParams) -> void:
	_context.release_clock = _target_clock()
	_launch(params, 0)


func _launch(params: ThrowParams, index: int) -> void:
	_hud.hide_aim()
	var result := ThrowSimulator.simulate(params, _context)
	_results[index] = result
	# A ring is gone for everyone the moment a throw is known to pass through it.
	for ring in _context.rings:
		if result.rings_hit.has(ring.id):
			ring.collected = true
	if index == 0:
		_last_human_result = result
	var info := GameManager.players[index]
	if not info.is_human:
		var trick_rng := RandomNumberGenerator.new()
		trick_rng.randomize()
		CpuTricks.perform(result, params.rock, params.style, info, GameManager.contest_type, trick_rng)

	_camera.global_transform = _player.get_camera().global_transform
	_camera.travel_direction = Vector3(params.direction.x, 0.0, params.direction.z).normalized()
	_camera.make_current()

	var playback := ThrowPlayback.new()
	_objects.add_child(playback)
	playback.scheduled_tricks = not info.is_human
	playback.scheduled_trick.connect(_on_scheduled_trick.bind(info.display_name))
	playback.ring_passed.connect(_on_ring_passed.bind(info.display_name))
	playback.start(result, params.rock, _camera)
	playback.finished.connect(_on_playback_finished.bind(index))
	if info.is_human:
		_tricks.begin(result, params.rock, params.style, playback, _hud)


func _on_scheduled_trick(trick_name: String, points: int, player_name: String) -> void:
	_hud.show_trick("%s: %s  +%d" % [player_name, trick_name, points])


func _on_ring_passed(ring_id: int, points: int, player_name: String) -> void:
	if _ring_field != null:
		_ring_field.collect(ring_id)
	_hud.show_trick("%s: RING  +%d" % [player_name, points])


func _on_playback_finished(index: int) -> void:
	_tricks.end()
	_player.make_camera_current()
	var info := GameManager.players[index]
	var result := _results[index]

	if GameManager.contest_type == GameTypes.ContestType.TRICKSHOT and _judges != null:
		var judge_rng := RandomNumberGenerator.new()
		judge_rng.randomize()
		result.judge_scores = TrickJudging.judge(result.combo_score, judge_rng)
		result.trick_score = 0
		for card in result.judge_scores:
			result.trick_score += card
		Scoring.note_result(index, result)
		var text := "%s: %s" % [info.display_name, ContestEvaluator.describe(GameManager.contest_type, result, _context)]
		var shots := CutsceneShots.judging(
			_judges.reveal.bind(result.judge_scores),
			_hud.show_result.bind(text, JUDGE_RESULT_SECONDS),
		)
		_cinematics.play(shots, _start_turn.bind(_turn_position + 1))
		return

	Scoring.note_result(index, result)
	var summary := ContestEvaluator.describe(GameManager.contest_type, result, _context)
	_hud.show_result("%s: %s" % [info.display_name, summary], RESULT_SECONDS)
	_delay(RESULT_SECONDS, _start_turn.bind(_turn_position + 1))


func _finish_round() -> void:
	_hud.hide_turn()
	var contest := GameManager.contest_type
	var count := GameManager.players.size()
	var metrics: Array[float] = []
	for i in range(count):
		metrics.append(ContestEvaluator.metric(contest, _results[i], _context))
	var ranks := ContestEvaluator.placements(contest, metrics)

	var multiplier := GameManager.round_multiplier()
	var bonus_id := GameManager.round_bonuses[GameManager.current_round - 1]
	var bonus_winners: Array[int] = []
	if not bonus_id.is_empty():
		bonus_winners = BonusRules.winners(bonus_id, _results)
	var points: Array[int] = []
	var rows: Array = []
	for i in range(count):
		var bonus := _bonus_points() if bonus_winners.has(i) else 0
		var earned := Scoring.placement_points(ranks[i], count) * multiplier + bonus
		points.append(earned)
		var info := GameManager.players[i]
		rows.append({
			"index": i,
			"name": info.display_name,
			"color": info.color,
			"text": ContestEvaluator.describe(contest, _results[i], _context),
			"rank": ranks[i],
			"points": earned,
			"bonus": bonus,
		})
	Scoring.record_round(points, ranks)

	GameManager.set_phase(GameTypes.Phase.ROUND_RESULTS)
	var window := RoundResultsWindow.new("Round %d results" % GameManager.current_round, rows)
	window.closed.connect(_show_leaderboard)

	var winner := -1
	var firsts := 0
	for i in range(count):
		if ranks[i] == 1:
			winner = i
			firsts += 1
	if firsts == 1:
		_play_winner_cutscene(winner, "%s WINS THE ROUND!" % GameManager.players[winner].display_name.to_upper(), WINNER_ORBIT_SECONDS, 3.2, _ui.open_window.bind(window))
	else:
		_ui.open_window(window)


## Circles one contestant while they celebrate, then runs on_done.
func _play_winner_cutscene(index: int, title: String, orbit_seconds: float, radius: float, on_done: Callable) -> void:
	var body: Node3D = _player if index == 0 else _cpu_bodies[index]
	_hud.show_banner(title, "", orbit_seconds + 0.9)
	var shots := CutsceneShots.winner(body.global_position, radius, orbit_seconds, Callable(body, "celebrate"))
	_cinematics.play(shots, on_done)


func _show_leaderboard() -> void:
	var is_final := GameManager.current_round == GameManager.round_count
	var champion := Scoring.leading_player() if is_final else -1
	if champion >= 0:
		GameManager.set_phase(GameTypes.Phase.FINAL_RESULTS)
		var window := LeaderboardWindow.new(true)
		_play_winner_cutscene(champion, "%s WINS THE CONTEST!" % GameManager.players[champion].display_name.to_upper(), CHAMPION_ORBIT_SECONDS, 4.6, _ui.open_window.bind(window))
		return
	GameManager.set_phase(GameTypes.Phase.FINAL_RESULTS if is_final else GameTypes.Phase.LEADERBOARD)
	var window := LeaderboardWindow.new(is_final)
	if not is_final:
		window.closed.connect(_start_next_round)
	_ui.open_window(window)


func _start_next_round() -> void:
	_clear_objects()
	_hud.hide_turn()
	_player.return_to_beach()
	GameManager.begin_prep()


func _bonus_points() -> int:
	if GameManager.current_round == GameManager.round_count:
		return BonusRules.FINAL_ROUND_BONUS_POINTS
	return BonusRules.BONUS_POINTS


func _target_clock() -> float:
	if _context.moving_target != null:
		return _context.moving_target.clock
	if _ring_field != null:
		return _ring_field.clock
	return 0.0


func _delay(seconds: float, action: Callable) -> void:
	var tween := create_tween()
	tween.tween_interval(seconds)
	tween.tween_callback(action)
