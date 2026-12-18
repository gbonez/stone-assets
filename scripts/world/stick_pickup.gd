class_name StickPickup
extends Interactable
## A stick lying on the ground. Every stick looks alike; its hidden StickData decides turn order.

var data: StickData:
	set(value):
		data = value
		_refresh_leaves()

var _holder: Node3D


func _init(p_data: StickData = null) -> void:
	super()
	data = p_data
	collision_layer = WorldShape.LAYER_INTERACTABLE


func _ready() -> void:
	prompt_text = "Pick up stick"

	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.42, 0.28, 0.16)
	wood.roughness = 0.95

	_holder = Node3D.new()
	_holder.rotation.y = randf() * TAU
	add_child(_holder)
	var holder := _holder

	var main := CylinderMesh.new()
	main.top_radius = 0.022
	main.bottom_radius = 0.03
	main.height = 0.95
	main.radial_segments = 6
	main.rings = 1
	var main_instance := MeshInstance3D.new()
	main_instance.mesh = main
	main_instance.material_override = wood
	main_instance.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	main_instance.position.y = 0.04
	holder.add_child(main_instance)

	for i in range(2):
		var twig := CylinderMesh.new()
		twig.top_radius = 0.01
		twig.bottom_radius = 0.016
		twig.height = 0.25
		twig.radial_segments = 5
		twig.rings = 1
		var twig_instance := MeshInstance3D.new()
		twig_instance.mesh = twig
		twig_instance.material_override = wood
		twig_instance.position = Vector3(-0.2 + float(i) * 0.35, 0.1, 0.07)
		twig_instance.rotation_degrees = Vector3(55.0, 0.0, 0.0)
		holder.add_child(twig_instance)

	add_box_collision(Vector3(1.1, 0.5, 0.5), Vector3(0.0, 0.25, 0.0))
	_refresh_leaves()


func _process(_delta: float) -> void:
	prompt_text = "Swap for this stick" if GameManager.held_stick != null else "Pick up stick"


## The leaves on the ground stick always match the stick's data, including after a swap.
func _refresh_leaves() -> void:
	if _holder == null:
		return
	var anchor := _holder.get_node_or_null("Leaves") as Node3D
	if anchor == null:
		anchor = Node3D.new()
		anchor.name = "Leaves"
		anchor.position.y = 0.05
		_holder.add_child(anchor)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	StickLeaves.attach(anchor, data.leaves if data != null else 0, Vector3.RIGHT, 0.95, rng)
