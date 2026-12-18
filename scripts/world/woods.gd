class_name Woods
extends Node3D
## Populates the shores from reusable tree scenes, using batched instances.

const TREES: Array[PackedScene] = [
	preload("res://scenes/trees/tree_01.tscn"),
	preload("res://scenes/trees/tree_02.tscn"),
	preload("res://scenes/trees/tree_03.tscn"),
	preload("res://scenes/trees/tree_04.tscn"),
	preload("res://scenes/trees/tree_05.tscn"),
	preload("res://scenes/trees/tree_06.tscn"),
	preload("res://scenes/trees/tree_07.tscn"),
	preload("res://scenes/trees/tree_08.tscn"),
	preload("res://scenes/trees/tree_09.tscn"),
	preload("res://scenes/trees/tree_10.tscn"),
]
const NEAR_COUNT := 2000
const FAR_COUNT := 700
const SHORE_COUNT := 400
const MIN_GROUND_HEIGHT := 0.6

var beach_polygon := PackedVector2Array()
var clearing_polygon := PackedVector2Array()
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 424242
	var expanded := Geometry2D.offset_polygon(beach_polygon, 3.0)
	var keep_out := expanded[0] if not expanded.is_empty() else beach_polygon
	var placements: Array[Array] = []
	for i in range(TREES.size()):
		placements.append([])
	_scatter(NEAR_COUNT, Rect2(-70.0, 12.0, 140.0, 60.0), keep_out, placements)
	_scatter(FAR_COUNT, Rect2(-590.0, WorldShape.TERRAIN_CENTER_Z - 590.0, 1180.0, 1180.0), keep_out, placements)
	_scatter_shore(SHORE_COUNT, keep_out, placements)
	for i in range(TREES.size()):
		_add_batch(TREES[i], placements[i], i + 1)
	var decor := ClearingDecor.new()
	decor.name = "ClearingDecor"
	decor.beach_polygon = beach_polygon
	decor.clearing_polygon = clearing_polygon
	add_child(decor)


func _scatter(count: int, window: Rect2, keep_out: PackedVector2Array, placements: Array[Array]) -> void:
	var placed := 0
	var attempts := 0
	while placed < count and attempts < count * 30:
		attempts += 1
		var point := Vector2(_rng.randf_range(window.position.x, window.end.x), _rng.randf_range(window.position.y, window.end.y))
		if _place_tree(point, keep_out, placements):
			placed += 1
	if placed < count:
		push_warning("Only placed %d of %d forest trees in %s." % [placed, count, window])


func _scatter_shore(count: int, keep_out: PackedVector2Array, placements: Array[Array]) -> void:
	var placed := 0
	var attempts := 0
	while placed < count and attempts < count * 30:
		attempts += 1
		var angle := _rng.randf_range(0.0, TAU)
		var direction := Vector2(cos(angle), sin(angle))
		var edge := WorldShape.LAKE_CENTER + direction * WorldShape.LAKE_RADII
		var normal := Vector2(direction.x / WorldShape.LAKE_RADII.x, direction.y / WorldShape.LAKE_RADII.y).normalized()
		var point := edge + normal * _rng.randf_range(10.0, 38.0)
		if _place_tree(point, keep_out, placements):
			placed += 1
	if placed < count:
		push_warning("Only placed %d of %d shoreline trees." % [placed, count])


func _place_tree(point: Vector2, keep_out: PackedVector2Array, placements: Array[Array]) -> bool:
	if Geometry2D.is_point_in_polygon(point, keep_out) or Geometry2D.is_point_in_polygon(point, clearing_polygon):
		return false
	if point.distance_to(WorldShape.CABIN_POSITION) < 9.0 or point.distance_to(WorldShape.ISLAND_CENTER) < 11.0:
		return false
	var ground := WorldShape.height_at(point.x, point.y)
	if ground < MIN_GROUND_HEIGHT:
		return false
	var size := _rng.randf_range(0.8, 1.6)
	var basis := Basis(Vector3.UP, _rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * size)
	var asset_index := _rng.randi_range(0, TREES.size() - 1)
	placements[asset_index].append(Transform3D(basis, Vector3(point.x, ground - 0.15, point.y)))
	return true


func _add_batch(asset: PackedScene, placements: Array, index: int) -> void:
	if placements.is_empty():
		return
	var tree := asset.instantiate() as Node3D
	for part_name in ["Trunk", "Foliage"]:
		var part := tree.get_node(part_name) as MeshInstance3D
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = part.mesh
		multimesh.instance_count = placements.size()
		for i in range(placements.size()):
			multimesh.set_instance_transform(i, placements[i] * tree.transform * part.transform)
		var batch := MultiMeshInstance3D.new()
		batch.name = "Tree%02d%s" % [index, part_name]
		batch.multimesh = multimesh
		batch.material_override = part.material_override
		add_child(batch)
	tree.free()
