class_name PropLight
extends Interactable
## A lamp, lantern or candle that can be switched on and off. Lights and glowing meshes are
## listed by path relative to this node, so a copy placed anywhere in a scene just works.

@export var on_prompt := "Switch on"
@export var off_prompt := "Switch off"
@export var lights: Array[NodePath] = []
@export var glow_meshes: Array[NodePath] = []
@export var start_on := true

var is_on := true


func _ready() -> void:
	activated.connect(toggle)
	set_on(start_on)


func toggle() -> void:
	set_on(not is_on)


func set_on(on: bool) -> void:
	is_on = on
	prompt_text = off_prompt if on else on_prompt
	for path in lights:
		var light := get_node_or_null(path) as Light3D
		if light != null:
			light.visible = on
	for path in glow_meshes:
		var mesh := get_node_or_null(path) as MeshInstance3D
		if mesh != null and mesh.material_override is StandardMaterial3D:
			(mesh.material_override as StandardMaterial3D).emission_enabled = on
	_state_changed()


## Subclasses react to the new state here.
func _state_changed() -> void:
	pass
