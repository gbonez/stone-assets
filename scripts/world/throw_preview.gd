class_name ThrowPreview
extends Node3D
## Shows where a throw will first touch down: a dotted arc and a ring, red when the stone would sink on impact.

const DOT_COUNT := 26
const MIN_DOT_DISTANCE := 3.0
const GOOD := Color(0.35, 1.0, 0.45)
const SINK := Color(1.0, 0.3, 0.25)
const LAND := Color(1.0, 0.85, 0.3)

var _dots: Array[MeshInstance3D] = []
var _ring: MeshInstance3D
var _material: StandardMaterial3D
var _ring_material: StandardMaterial3D
var _time := 0.0


func _ready() -> void:
	visible = false
	_material = _make_material()
	_ring_material = _make_material()
	var dot_mesh := SphereMesh.new()
	dot_mesh.radius = 0.09
	dot_mesh.height = 0.18
	dot_mesh.radial_segments = 6
	dot_mesh.rings = 3
	for i in range(DOT_COUNT):
		var dot := MeshInstance3D.new()
		dot.mesh = dot_mesh
		dot.material_override = _material
		dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(dot)
		_dots.append(dot)

	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.85
	ring_mesh.outer_radius = 1.0
	ring_mesh.rings = 24
	ring_mesh.ring_segments = 6
	_ring = MeshInstance3D.new()
	_ring.mesh = ring_mesh
	_ring.material_override = _ring_material
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	var pulse := 1.0 + 0.08 * sin(_time * 6.0)
	_ring.scale = Vector3(_ring_size, 1.0, _ring_size) * pulse


var _ring_size := 1.0


func show_result(result: ThrowResult) -> void:
	var color := verdict_color(result)
	_material.albedo_color = color
	_ring_material.albedo_color = color
	var count := result.samples.size()
	for i in range(DOT_COUNT):
		var sample_index := clampi(roundi(float(i + 1) / float(DOT_COUNT) * float(count - 1)), 0, count - 1)
		var point := result.samples[sample_index]
		_dots[i].position = point
		_dots[i].visible = point.distance_to(result.origin) > MIN_DOT_DISTANCE
	var impact := result.first_impact if result.has_first_impact else result.samples[count - 1]
	_ring.position = Vector3(impact.x, maxf(impact.y, 0.0) + 0.1, impact.z)
	_ring_size = 1.0 + impact.distance_to(result.origin) * 0.025
	visible = true


func hide_preview() -> void:
	visible = false


static func verdict_color(result: ThrowResult) -> Color:
	if result.first_impact_sinks:
		return SINK
	if result.landed_on_land and result.bounces == 0:
		return LAND
	return GOOD


static func verdict_text(result: ThrowResult) -> String:
	if not result.has_first_impact:
		return "Out of range"
	var meters := roundi(Vector2(result.first_impact.x - result.origin.x, result.first_impact.z - result.origin.z).length())
	if result.first_impact_sinks:
		if result.sink_reason == "steep":
			return "WILL SINK at %d m: too steep. Aim lower or throw flatter" % meters
		return "WILL SINK at %d m: too slow. Wind up for more power" % meters
	if result.landed_on_land and result.bounces == 0:
		return "Lands on the shore at %d m" % meters
	return "First touchdown at %d m. It will skip" % meters


func _make_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.no_depth_test = true
	material.render_priority = 5
	return material
