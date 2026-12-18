class_name UiController
extends CanvasLayer
## Opens windows in response to EventBus.ui_requested.

const FULL_POCKETS_TEXT := "Your pockets are full. Empty your pockets before looking for more rocks."
const ALREADY_FOUND_TEXT := "You already found a rock this round. Improve it at the workbench, or lock in with the official."
const WORKBENCH_CLOSED_TEXT := "The workbench is closed until the next preparation."


func _ready() -> void:
	layer = 20
	EventBus.ui_requested.connect(_on_ui_requested)
	EventBus.notice_requested.connect(_on_notice_requested)


func open_window(window: ModalWindow) -> void:
	add_child(window)


func _on_notice_requested(title: String, text: String) -> void:
	if not GameManager.is_ui_open():
		_show_notice(title, text, 3.0 + float(text.length()) * 0.05)


func _on_ui_requested(kind: StringName) -> void:
	if GameManager.is_ui_open():
		return
	match kind:
		&"inventory":
			add_child(InventoryWindow.new())
		&"trick_book":
			add_child(TrickBookWindow.new())
		&"workbench":
			if GameManager.phase == GameTypes.Phase.PREP:
				add_child(WorkbenchWindow.new())
			else:
				_show_notice("Workbench", WORKBENCH_CLOSED_TEXT)
		&"official":
			add_child(OfficialDialog.new())
		&"rock_search":
			_open_rock_search()


func _show_notice(title: String, text: String, seconds: float = 4.0) -> void:
	var notice := ConfirmDialog.new(title, text, "OK", "")
	notice.auto_close_seconds = seconds
	add_child(notice)


func _open_rock_search() -> void:
	if GameManager.phase != GameTypes.Phase.PREP:
		return
	if GameManager.rock_found_this_round:
		_show_notice("One rock per round", ALREADY_FOUND_TEXT)
		return
	if Inventory.is_full():
		_show_notice("Pockets full", FULL_POCKETS_TEXT)
		return
	add_child(RockPickerWindow.new())
