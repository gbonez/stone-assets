class_name JudgeStand
extends Node3D
## Three judge cylinders in a row on the beach. After a trick throw each one raises a scorecard above their head.

const COLORS := [Color(0.85, 0.8, 0.65), Color(0.7, 0.55, 0.35), Color(0.5, 0.55, 0.25)]
const RAISE_SECONDS := 0.55
const GAP_SECONDS := 0.2
const SHOULDER_HEIGHT := 1.5
const ARM_LENGTH := 0.78

var _arms: Array[Node3D] = []
var _cards: Array[Node3D] = []
var _labels: Array[Label3D] = []
var _tween: Tween


func _ready() -> void:
	for i in range(COLORS.size()):
		var spot: Vector2 = WorldShape.JUDGE_POSITIONS[i]
		var judge := Node3D.new()
		judge.position = Vector3(spot.x, WorldShape.height_at(spot.x, spot.y), spot.y)
		add_child(judge)

		var body_mesh := CylinderMesh.new()
		body_mesh.height = 1.8
		body_mesh.top_radius = 0.35
		body_mesh.bottom_radius = 0.35
		var body_material := StandardMaterial3D.new()
		body_material.albedo_color = COLORS[i]
		var body := MeshInstance3D.new()
		body.mesh = body_mesh
		body.material_override = body_material
		body.position.y = 0.9
		judge.add_child(body)

		var tag := Label3D.new()
		tag.text = "Judge"
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.pixel_size = 0.005
		tag.font_size = 40
		tag.outline_size = 10
		tag.position.y = 2.1
		judge.add_child(tag)

		var arm := Node3D.new()
		arm.position = Vector3(0.0, SHOULDER_HEIGHT, 0.34)
		judge.add_child(arm)
		var arm_mesh := BoxMesh.new()
		arm_mesh.size = Vector3(0.1, ARM_LENGTH * 0.9, 0.1)
		var arm_material := StandardMaterial3D.new()
		arm_material.albedo_color = COLORS[i].darkened(0.2)
		var arm_visual := MeshInstance3D.new()
		arm_visual.mesh = arm_mesh
		arm_visual.material_override = arm_material
		arm_visual.position.y = -ARM_LENGTH * 0.45
		arm.add_child(arm_visual)

		var card_mesh := QuadMesh.new()
		card_mesh.size = Vector2(0.8, 0.8)
		var card_material := StandardMaterial3D.new()
		card_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		card_material.cull_mode = BaseMaterial3D.CULL_DISABLED
		card_material.albedo_color = Color.WHITE
		var card := MeshInstance3D.new()
		card.mesh = card_mesh
		card.material_override = card_material
		card.position = Vector3(0.0, -(ARM_LENGTH + 0.4), 0.0)
		card.rotation.x = PI
		card.visible = false
		arm.add_child(card)

		var label := Label3D.new()
		label.font_size = 180
		label.pixel_size = 0.004
		label.modulate = Color(0.1, 0.1, 0.1)
		label.outline_size = 0
		label.position = Vector3(0.0, 0.0, 0.01)
		card.add_child(label)

		_arms.append(arm)
		_cards.append(card)
		_labels.append(label)


## Each judge in turn lifts their card up above their head.
func reveal(scores: Array[int]) -> void:
	hide_cards()
	_tween = create_tween()
	for i in range(_arms.size()):
		_tween.tween_callback(_show_card.bind(i, scores[i]))
		_tween.tween_property(_arms[i], "rotation:x", -PI, RAISE_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_tween.tween_interval(GAP_SECONDS)


func hide_cards() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	for i in range(_arms.size()):
		_arms[i].rotation.x = 0.0
		_cards[i].visible = false


func _show_card(index: int, score: int) -> void:
	_labels[index].text = str(score)
	_cards[index].visible = true
