extends Node
## Boots the game: shows the menu, and builds the world when a contest starts.

var _menu: MainMenu
var _world: World


func _ready() -> void:
	EventBus.phase_changed.connect(_on_phase_changed)
	_show_menu()


func _show_menu() -> void:
	_clear_world()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_menu = MainMenu.new()
	_menu.start_requested.connect(_on_start_requested)
	add_child(_menu)


func _on_start_requested(player_name: String, color: Color, rules: ContestRules) -> void:
	GameManager.start_contest(player_name, color, rules)


func _on_phase_changed(new_phase: int, _old_phase: int) -> void:
	match new_phase:
		GameTypes.Phase.MENU:
			_show_menu()
		GameTypes.Phase.ANNOUNCE:
			_start_world()


func _start_world() -> void:
	if _menu != null:
		_menu.queue_free()
		_menu = null
	_world = World.new()
	add_child(_world)


func _clear_world() -> void:
	if _world != null:
		_world.queue_free()
		_world = null
