class_name PropFireplace
extends PropLight
## The cabin fire: lights, flickers and throws sparks, and can be put out or lit again.

@export var flames: Array[NodePath] = []
@export var sparks: NodePath
@export var flicker_light: NodePath

var _flame_nodes: Array[Node3D] = []
var _flame_scales: Array[Vector3] = []
var _light: Light3D
var _light_energy := 1.0
var _time := 0.0


func _ready() -> void:
	for path in flames:
		var flame := get_node_or_null(path) as Node3D
		if flame != null:
			_flame_nodes.append(flame)
			_flame_scales.append(flame.scale)
	_light = get_node_or_null(flicker_light) as Light3D
	if _light != null:
		_light_energy = _light.light_energy
	super()


func _process(delta: float) -> void:
	if not is_on:
		return
	_time += delta
	for i in range(_flame_nodes.size()):
		var wobble := 1.0 + 0.22 * sin(_time * 9.0 + float(i) * 1.7) + 0.1 * sin(_time * 17.0 + float(i) * 3.1)
		_flame_nodes[i].scale = _flame_scales[i] * Vector3(1.0 / sqrt(wobble), wobble, 1.0 / sqrt(wobble))
	if _light != null:
		_light.light_energy = _light_energy * (0.88 + 0.12 * sin(_time * 13.0) + 0.06 * sin(_time * 31.0))


func _state_changed() -> void:
	for flame in _flame_nodes:
		flame.visible = is_on
	var particles := get_node_or_null(sparks) as CPUParticles3D
	if particles != null:
		particles.emitting = is_on
