class_name PropSlider
extends Interactable
## Drawers and curtains: slides the listed nodes by their offsets, and back again.
## Use "." as a target to slide this node itself (a drawer carries its own collision).

@export var idle_prompt := "Open"
@export var moved_prompt := "Close"
@export var targets: Array[NodePath] = []
@export var offsets: Array[Vector3] = []
@export var seconds := 0.35

var is_moved := false

var _home: Array[Vector3] = []
var _tween: Tween


func _ready() -> void:
	prompt_text = idle_prompt
	activated.connect(toggle)
	for path in targets:
		var node := get_node_or_null(path) as Node3D
		_home.append(node.position if node != null else Vector3.ZERO)


func toggle() -> void:
	is_moved = not is_moved
	prompt_text = moved_prompt if is_moved else idle_prompt
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween().set_parallel(true)
	for i in range(targets.size()):
		var node := get_node_or_null(targets[i]) as Node3D
		if node == null or i >= offsets.size():
			continue
		var goal := _home[i] + (offsets[i] if is_moved else Vector3.ZERO)
		_tween.tween_property(node, "position", goal, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
