class_name RingData
extends RefCounted
## One Ring Toss hoop: an upright ring facing the thrower, standing in the water at depth z.

const SIZES := [
	{"name": "Huge", "radius": 3.4, "points": 1, "color": Color(0.35, 0.7, 1.0)},
	{"name": "Large", "radius": 2.3, "points": 5, "color": Color(0.3, 0.85, 0.45)},
	{"name": "Medium", "radius": 1.6, "points": 10, "color": Color(1.0, 0.85, 0.25)},
	{"name": "Small", "radius": 1.05, "points": 20, "color": Color(1.0, 0.5, 0.2)},
	{"name": "Moving", "radius": 1.05, "points": 50, "color": Color(1.0, 0.25, 0.7)},
]
const MOVING_INDEX := 4
const SWAY := 8.0
const SWAY_SPEED := 0.5

var id := 0
var size_index := 0
var base_x := 0.0
var z := 0.0
var radius := 1.0
var points := 1
var moves := false
var phase := 0.0
var collected := false


static func make(p_id: int, p_size_index: int, x: float, p_z: float, p_phase: float) -> RingData:
	var ring := RingData.new()
	var size: Dictionary = SIZES[p_size_index]
	ring.id = p_id
	ring.size_index = p_size_index
	ring.base_x = x
	ring.z = p_z
	ring.radius = size["radius"]
	ring.points = size["points"]
	ring.moves = p_size_index == MOVING_INDEX
	ring.phase = p_phase
	return ring


func x_at(clock: float) -> float:
	if moves:
		return base_x + SWAY * sin(SWAY_SPEED * clock + phase)
	return base_x


func center_y() -> float:
	return radius * 0.5


func color() -> Color:
	return SIZES[size_index]["color"]
