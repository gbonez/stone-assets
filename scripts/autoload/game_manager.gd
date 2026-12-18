extends Node
## Master state machine and the settings of the current contest.

const DEFAULT_NAME := "Player"
const MAX_NAME_LENGTH := 12
const MIN_ROUNDS := 1
const MAX_ROUNDS := 5
const PREP_SECONDS := 150.0
const STICK_SECONDS := 60.0
const PROFILE_PATH := "user://profile.cfg"
const DEFAULT_PLAYER_COLOR := Color(0.55, 0.55, 0.58)

var phase: int = GameTypes.Phase.MENU
var player_name: String = DEFAULT_NAME
var player_color: Color = DEFAULT_PLAYER_COLOR
var rules := ContestRules.new()
var contest_type: int = GameTypes.ContestType.LONGEST_THROW
var round_count: int = MIN_ROUNDS
var current_round: int = 0
var players: Array[PlayerInfo] = []
var prep_time_left: float = PREP_SECONDS
var ended_early := false
## One entry per round: a BonusRules criterion id, or "" when that round has no bonus.
var round_bonuses: Array[String] = []
## Player index -> Array[RockData]; each CPU gains one rock per round when preparation ends.
var cpu_rocks := {}
## The player found their rock for this round already (one rock per round).
var rock_found_this_round := false
## The stick the player is carrying, and whether they handed it to the official.
var held_stick: StickData
var stick_given := false
## Result of the official's decision this round: turn order (player indices), the rule, and each player's stick text.
var turn_order: Array[int] = []
var stick_criterion := ""
var stick_values: Array[String] = []

## True once a name and colour were entered, now or in an earlier session.
var has_profile := false
var _last_tick_second := -1
var _ui_depth := 0


func _ready() -> void:
	InputSetup.register()
	load_profile()


## Restores the name and colour chosen the last time the game was played.
func load_profile() -> void:
	var config := ConfigFile.new()
	if config.load(PROFILE_PATH) != OK:
		return
	player_name = sanitize_name(str(config.get_value("profile", "name", DEFAULT_NAME)))
	player_color = config.get_value("profile", "color", DEFAULT_PLAYER_COLOR)
	has_profile = true


func save_profile() -> void:
	var config := ConfigFile.new()
	config.set_value("profile", "name", player_name)
	config.set_value("profile", "color", player_color)
	config.save(PROFILE_PATH)


func _process(delta: float) -> void:
	if phase != GameTypes.Phase.PREP and phase != GameTypes.Phase.STICKS:
		return
	prep_time_left = maxf(prep_time_left - delta, 0.0)
	var whole_seconds := ceili(prep_time_left)
	if whole_seconds != _last_tick_second:
		_last_tick_second = whole_seconds
		EventBus.prep_timer_tick.emit(whole_seconds)
	if prep_time_left <= 0.0:
		if phase == GameTypes.Phase.PREP:
			end_prep()
		else:
			end_sticks()


func start_contest(raw_name: String, color: Color = DEFAULT_PLAYER_COLOR, new_rules: ContestRules = null) -> void:
	player_name = sanitize_name(raw_name)
	player_color = color
	has_profile = true
	save_profile()
	rules = new_rules if new_rules != null else ContestRules.new()
	_build_players()
	contest_type = rules.contest_type if rules.contest_type >= 0 else randi() % GameTypes.ContestType.size()
	round_count = rules.round_count if rules.round_count > 0 else randi_range(MIN_ROUNDS, maxi(rules.round_max, MIN_ROUNDS))
	var bonus_rng := RandomNumberGenerator.new()
	bonus_rng.randomize()
	var bonus_chance := rules.bonus_chance if rules.bonus_enabled else 0.0
	round_bonuses = BonusRules.roll_bonuses(contest_type, round_count, bonus_rng, bonus_chance, rules.enabled_bonuses)
	current_round = 0
	prep_time_left = PREP_SECONDS
	_last_tick_second = -1
	_ui_depth = 0
	ended_early = false
	cpu_rocks = {}
	held_stick = null
	stick_given = false
	turn_order = []
	for i in range(players.size()):
		turn_order.append(i)
	Inventory.clear()
	Scoring.reset(players.size())
	EventBus.contest_configured.emit(contest_type, round_count)
	set_phase(GameTypes.Phase.ANNOUNCE)


func return_to_menu() -> void:
	set_phase(GameTypes.Phase.MENU)


## Starts the preparation before a round: look for a rock and improve it.
func begin_prep() -> void:
	prep_time_left = PREP_SECONDS
	_last_tick_second = -1
	rock_found_this_round = false
	set_phase(GameTypes.Phase.PREP)


## Called when the timer runs out (early = false) or the player locks in with the official (early = true).
func end_prep(early: bool = false) -> void:
	if phase != GameTypes.Phase.PREP:
		return
	ended_early = early
	EventBus.prep_ended.emit()
	var granted := RockSupply.grant_missing_rocks(1)
	if not granted.is_empty():
		EventBus.rocks_granted.emit(granted.size())
	RockSupply.add_cpu_round_rocks(players, cpu_rocks, contest_type)
	begin_sticks()


## One minute to find a stick and bring it to the official.
func begin_sticks() -> void:
	held_stick = null
	stick_given = false
	prep_time_left = STICK_SECONDS
	_last_tick_second = -1
	set_phase(GameTypes.Phase.STICKS)


## The player hands their stick to the official.
func give_stick() -> void:
	if phase != GameTypes.Phase.STICKS or held_stick == null:
		return
	stick_given = true
	end_sticks()


## Time is up or the player handed in a stick: the official decides who throws first.
func end_sticks() -> void:
	if phase != GameTypes.Phase.STICKS:
		return
	EventBus.sticks_ended.emit()
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var sticks: Array = []
	for i in range(players.size()):
		if players[i].is_human:
			sticks.append(held_stick if stick_given else null)
		else:
			sticks.append(StickData.generate(rng))
	var decision := StickJudge.decide(sticks, StickJudge.random_criterion(rng), rng)
	stick_criterion = decision["criterion"]
	turn_order = decision["order"]
	stick_values = decision["values"]
	held_stick = null
	set_phase(GameTypes.Phase.STICK_RESULTS)


func is_ui_open() -> bool:
	return _ui_depth > 0


func push_ui() -> void:
	_ui_depth += 1
	apply_mouse_mode()


func pop_ui() -> void:
	_ui_depth = maxi(_ui_depth - 1, 0)
	apply_mouse_mode()


func apply_mouse_mode() -> void:
	if _ui_depth == 0 and phase != GameTypes.Phase.MENU:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func set_phase(new_phase: int) -> void:
	if new_phase == phase:
		return
	var old_phase := phase
	phase = new_phase
	apply_mouse_mode()
	EventBus.phase_changed.emit(new_phase, old_phase)


static func sanitize_name(raw_name: String) -> String:
	var cleaned := raw_name.strip_edges().left(MAX_NAME_LENGTH).strip_edges()
	if cleaned.is_empty():
		return DEFAULT_NAME
	return cleaned


## 2 on the final round (or every round when the rules say so), otherwise 1.
func round_multiplier() -> int:
	if rules.always_double or current_round == round_count:
		return 2
	return 1


func _build_players() -> void:
	players.clear()
	players.append(PlayerInfo.new(player_name, player_color, true))
	var cpu_names := ["Red", "Blue", "Green"]
	var cpu_colors := [Color(0.85, 0.15, 0.15), Color(0.15, 0.3, 0.85), Color(0.15, 0.7, 0.25)]
	for i in range(cpu_names.size()):
		var difficulty := rules.cpu_difficulty[i] if i < rules.cpu_difficulty.size() else 12
		players.append(PlayerInfo.new(cpu_names[i], cpu_colors[i], false, ContestRules.skill_from_difficulty(difficulty)))
