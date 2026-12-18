class_name WorldShape
extends RefCounted
## Single source of truth for the lake geometry. Terrain, boundary, props and gameplay all read from here.
## World axes: the lake lies toward -Z, the player's beach is on the +Z side, water surface is y = 0.

const WATER_LEVEL := 0.0

const LAYER_WORLD := 1
const LAYER_BOUNDARY := 2
const LAYER_INTERACTABLE := 4

# Lake: an ellipse. LAKE_CENTER.y is a Z coordinate.
const LAKE_CENTER := Vector2(0.0, -524.0)
const LAKE_RADII := Vector2(408.0, 528.0)
const LAKE_SCALE := 12.0
const INLAND_METERS_PER_UNIT := 40.0
const ISLAND_CENTER := Vector2(8.0, -50.0)

# Terrain grid: 1 m cells, odd sample count so the heightmap is centered on its body.
const TERRAIN_SIZE := 1201
const TERRAIN_HALF := 600
const TERRAIN_CENTER_Z := -524.0
const EDGE_RISE := 20.0
const ROCK_BORDER_MIN := Vector2(-599.0, TERRAIN_CENTER_Z - 599.0)
const ROCK_BORDER_MAX := Vector2(599.0, TERRAIN_CENTER_Z + 599.0)

# Playable beach (the boundary polygon is built from these).
const BEACH_HALF_WIDTH := 17.0
const BEACH_BACK_Z := 13.0
const WATER_MARGIN := 3.0
const SPAWN_POINT := Vector2(0.0, 9.0)

# Dock and cabin.
const DOCK_X := -12.0
const DOCK_START_Z := 6.1
const DOCK_LENGTH := 14.0
const DOCK_WIDTH := 2.2
const DOCK_DECK_Y := 0.25
const CABIN_POSITION := Vector2(-24.0, 9.0)

# Stations on the beach. The workbench stands on the cabin porch (see scenes/cabin_exterior.tscn).
const OFFICIAL_POSITION := Vector2(6.0, 11.0)

# Where each player stands to throw, in turn order (human first).
const THROW_SLOTS := [Vector2(0.0, 6.0), Vector2(-3.0, 6.0), Vector2(3.0, 6.0), Vector2(6.0, 6.0)]
# Land spots a thrown stone can be aimed at: the island, and a point on each side shore.
const LANDING_SPOTS := [Vector2(8.0, -50.0), Vector2(34.5, -26.0), Vector2(-34.5, -26.0)]

# Where everyone stands for the opening shot (human first) and where the trick judges stand.
const OPENING_ROW_Z := 9.0
const OPENING_SPOTS := [Vector2(0.0, 9.0), Vector2(-6.0, 9.0), Vector2(-3.0, 9.0), Vector2(3.0, 9.0)]
const JUDGE_POSITIONS := [Vector2(8.0, 4.5), Vector2(10.5, 4.5), Vector2(13.0, 4.5)]

# The clearing behind the beach where players hunt for sticks (the play area widens to it during the hunt).
const STICK_HALF_WIDTH := 22.0
const STICK_FRONT_Z := 14.5
const STICK_BACK_Z := 30.0

# The clearing behind the beach: a dirt path from the beach to a campsite.
const PATH_POINTS := [
	Vector2(1.0, 14.0), Vector2(3.5, 20.0), Vector2(1.5, 26.0), Vector2(-2.5, 31.0),
	Vector2(-1.0, 36.0), Vector2(4.5, 38.5), Vector2(10.0, 37.5),
]
const CAMP_CENTER := Vector2(12.5, 37.0)

static var _noise: FastNoiseLite


## Positive inside the lake (0 at the shoreline), negative on land.
static func lake_t(x: float, z: float) -> float:
	var qx := (x - LAKE_CENTER.x) / LAKE_RADII.x
	var qz := (z - LAKE_CENTER.y) / LAKE_RADII.y
	return 1.0 - sqrt(qx * qx + qz * qz)


## True where the ground is certainly below the water surface, so callers can skip height_at().
static func is_open_water(x: float, z: float) -> bool:
	return lake_t(x, z) * LAKE_SCALE > 0.08 and Vector2(x, z).distance_to(ISLAND_CENTER) > 11.0


static func is_over_dock(x: float, z: float) -> bool:
	return absf(x - DOCK_X) <= DOCK_WIDTH * 0.5 and z <= DOCK_START_Z and z >= DOCK_START_Z - DOCK_LENGTH


## Distance on the water plane from a point to the dock deck (0 on the dock).
static func distance_to_dock(point: Vector3) -> float:
	var dx := maxf(absf(point.x - DOCK_X) - DOCK_WIDTH * 0.5, 0.0)
	var dz := maxf(maxf((DOCK_START_Z - DOCK_LENGTH) - point.z, point.z - DOCK_START_Z), 0.0)
	return Vector2(dx, dz).length()


static func height_at(x: float, z: float) -> float:
	var t := lake_t(x, z) * LAKE_SCALE
	var h: float
	if t >= 0.0:
		var s := smoothstep(0.0, 0.8, t)
		h = -(2.0 * t + 2.0 * pow(s, 1.5))
	else:
		var inland := -t * INLAND_METERS_PER_UNIT
		h = 0.06 * minf(inland, 12.0) + 0.1 * maxf(inland - 12.0, 0.0)

	var island_distance := Vector2(x, z).distance_to(ISLAND_CENTER)
	h = maxf(h, lerpf(0.8, -4.0, smoothstep(3.0, 10.0, island_distance)))

	var noise_amplitude := lerpf(0.03, 0.14, smoothstep(-0.4, 0.2, h))
	h += _terrain_noise().get_noise_2d(x, z) * noise_amplitude

	var edge_distance := maxf(absf(x), absf(z - TERRAIN_CENTER_Z))
	h += EDGE_RISE * smoothstep(555.0, 598.0, edge_distance)
	return h


## Closed polygon (XZ, stored as Vector2(x, z)) around the beach and a strip of ankle-deep water.
static func boundary_polygon() -> PackedVector2Array:
	var points := PackedVector2Array()
	points.append(Vector2(-BEACH_HALF_WIDTH, BEACH_BACK_Z))
	points.append(Vector2(BEACH_HALF_WIDTH, BEACH_BACK_Z))
	var steps := 16
	for i in range(steps + 1):
		var x := lerpf(BEACH_HALF_WIDTH, -BEACH_HALF_WIDTH, float(i) / float(steps))
		points.append(Vector2(x, _water_front_z(x)))
	return points


## The wider play area used while hunting for sticks: the beach plus the clearing behind it.
static func stick_polygon() -> PackedVector2Array:
	var points := PackedVector2Array()
	points.append(Vector2(-STICK_HALF_WIDTH, STICK_BACK_Z))
	points.append(Vector2(STICK_HALF_WIDTH, STICK_BACK_Z))
	var steps := 16
	for i in range(steps + 1):
		var x := lerpf(STICK_HALF_WIDTH, -STICK_HALF_WIDTH, float(i) / float(steps))
		points.append(Vector2(x, _water_front_z(x)))
	return points


static func expanded_boundary(margin: float) -> PackedVector2Array:
	var polygon := boundary_polygon()
	var result := Geometry2D.offset_polygon(polygon, margin)
	if result.is_empty():
		return polygon
	return result[0]


static func _water_front_z(x: float) -> float:
	var radius_x := LAKE_RADII.x - WATER_MARGIN
	var radius_z := LAKE_RADII.y - WATER_MARGIN
	var ratio := clampf(x / radius_x, -1.0, 1.0)
	return LAKE_CENTER.y + radius_z * sqrt(1.0 - ratio * ratio)


static func _terrain_noise() -> FastNoiseLite:
	if _noise == null:
		_noise = FastNoiseLite.new()
		_noise.seed = 1337
		_noise.frequency = 0.05
		_noise.fractal_octaves = 3
	return _noise
