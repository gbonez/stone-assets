class_name RockData
extends Resource
## One rock: its look (mesh and colors) and its hidden stats (1-100). Stats are never shown to the player.

const STAT_NAMES := ["smoothness", "lightness", "handiness", "coolness", "balance", "luck", "curl"]
const MAX_REFINEMENTS := 2
const HINTS := {
	"smoothness": "This stone feels silky smooth under your thumb.",
	"lightness": "This rock seems to be light in your hand.",
	"handiness": "It sits snugly in your grip, as if it wants to be aimed.",
	"coolness": "Something about this rock just looks cool.",
	"balance": "It balances perfectly on a single fingertip.",
	"luck": "You get a funny feeling that today is your lucky day.",
	"curl": "One edge is worn into a gentle bend. It wants to curve.",
}
const PAINT_SIZE := Vector2i(512, 256)

@export var id: int = 0
@export var rock_type: String = ""
@export var noise_seed: int = 0

## Full size in meters: x = length, y = thickness, z = width.
@export var dimensions: Vector3 = Vector3(0.07, 0.025, 0.055)
@export var lumpiness: float = 0.08

@export var base_color: Color = Color(0.5, 0.5, 0.5)
@export var accent_color: Color = Color(0.35, 0.35, 0.35)
@export var speckle_amount: float = 0.3
@export var band_strength: float = 0.0
@export var vein_strength: float = 0.0
@export var shininess: float = 0.3

@export var smoothness: int = 50
@export var lightness: int = 50
@export var handiness: int = 50
@export var coolness: int = 50
@export var balance: int = 50
@export var luck: int = 50
@export var curl: int = 50

## Stats improved at the workbench (one entry per refinement, at most MAX_REFINEMENTS).
@export var refinements: Array[String] = []

## Player drawing, laid over the rock by the shader. Created on first use; u wraps around the rock, v runs pole to pole.
var paint_image: Image
var paint_texture: ImageTexture


func ensure_paint() -> void:
	if paint_image != null:
		return
	paint_image = Image.create(PAINT_SIZE.x, PAINT_SIZE.y, false, Image.FORMAT_RGBA8)
	paint_image.fill(Color(0.5, 0.5, 0.5, 0.0))
	paint_texture = ImageTexture.create_from_image(paint_image)


func apply_refinement(stat_name: String, amount: int) -> void:
	set_stat(stat_name, get_stat(stat_name) + amount)
	refinements.append(stat_name)


func can_refine() -> bool:
	return refinements.size() < MAX_REFINEMENTS


func refinements_left() -> int:
	return MAX_REFINEMENTS - refinements.size()


## A vague sentence about what this rock is best at.
func hint() -> String:
	var best := ""
	var best_value := -1
	var lowest := 101
	for stat_name: String in STAT_NAMES:
		var value := get_stat(stat_name)
		lowest = mini(lowest, value)
		if value > best_value:
			best_value = value
			best = stat_name
	if best_value < 58:
		return "A perfectly ordinary stone. Nothing about it stands out."
	return HINTS[best]


func display_name() -> String:
	return "%s stone" % rock_type


func largest_dimension() -> float:
	return maxf(maxf(dimensions.x, dimensions.y), dimensions.z)


## Thickness relative to the average face size; lower means flatter.
func flatness() -> float:
	return dimensions.y / ((dimensions.x + dimensions.z) * 0.5)


func get_stat(stat_name: String) -> int:
	return get(stat_name)


func set_stat(stat_name: String, value: int) -> void:
	set(stat_name, clampi(value, 1, 100))
