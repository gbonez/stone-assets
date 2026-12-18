class_name PropNote
extends Interactable
## Something to look at or read. Using it shows one of its messages (a random one, if there are several).

@export var note_prompt := "Look closer"
@export var title := "Cabin"
@export var messages := PackedStringArray()

var _last := -1


func _ready() -> void:
	prompt_text = note_prompt
	activated.connect(_show_message)


func _show_message() -> void:
	if messages.is_empty():
		return
	var index := randi() % messages.size()
	if messages.size() > 1 and index == _last:
		index = (index + 1) % messages.size()
	_last = index
	EventBus.notice_requested.emit(title, messages[index])
