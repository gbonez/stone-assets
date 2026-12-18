class_name ThrowStyle
extends RefCounted
## The eight ways to throw. Pure data; angles are in degrees, hand poses are in HandView units.
## Each style leans into one boost (power, precision, curve, skips or tricks) at the cost of something else.

var id := 0
var style_name := ""
## Speed multiplier. The biggest lever for distance.
var power := 1.0
var pitch_min := 0.0
var pitch_max := 0.0
var spin := 0.5
## Largest aim error (degrees) when the aim meter is stopped at its edge.
var aim_error_deg := 15.0
## Half-width of the perfect zone on the aim meter (fraction of the bar).
var aim_zone := 0.06
## Aim meter sweeps per second.
var aim_speed := 1.0
## Power meter sweeps per second.
var meter_speed := 1.0
var sweet_center := 0.85
var sweet_width := 0.2
## How hard the rock can bend (1 = normal).
var curve_mult := 1.0
## Added to the rock's skipping quality (0 to 1 scale).
var skip_bonus := 0.0
var trick_mult := 1.0
## Short description of this style's boost, shown on the style wheel.
var boost_text := ""
var windup_offset := Vector3.ZERO
var windup_rotation := Vector3.ZERO
## Contest type -> how well this style suits it (0 to 1). Only the CPU players read this.
var affinity := {}

static var _all: Array[ThrowStyle] = []


static func all() -> Array[ThrowStyle]:
	if _all.is_empty():
		_build()
	return _all


static func _build() -> void:
	var longest := GameTypes.ContestType.LONGEST_THROW
	var rings := GameTypes.ContestType.RING_TOSS
	var skips := GameTypes.ContestType.MOST_SKIPS
	var trick := GameTypes.ContestType.TRICKSHOT
	var target := GameTypes.ContestType.TARGET_PRACTICE
	var moving := GameTypes.ContestType.MOVING_TARGET

	_add("Lob", {"power": 0.55, "pitch": Vector2(25.0, 60.0), "spin": 0.2, "err": 7.0, "zone": 0.13, "aim_speed": 0.8, "meter": 0.8, "sweet": Vector2(0.8, 0.3), "curve": 0.6,
		"boost": "PRECISION  huge aim zone, soft high arc, short range", "windup": [Vector3(0.0, -0.2, 0.1), Vector3(0.9, 0.0, 0.0)]},
		{target: 1.0, longest: 0.1, moving: 0.4, trick: 0.7, rings: 0.3, skips: 0.0})
	_add("Underhand", {"power": 0.75, "pitch": Vector2(-3.0, 14.0), "spin": 0.35, "err": 9.0, "zone": 0.1, "aim_speed": 0.9, "meter": 0.9, "sweet": Vector2(0.75, 0.28), "curve": 0.8, "skip": 0.1,
		"boost": "STEADY  forgiving meters, low flat skips", "windup": [Vector3(0.05, -0.3, 0.2), Vector3(0.8, 0.0, 0.0)]},
		{skips: 0.6, target: 0.7, moving: 0.7, longest: 0.1, rings: 0.8, trick: 0.3})
	_add("Sidearm", {"power": 1.0, "pitch": Vector2(-10.0, 10.0), "spin": 0.8, "err": 15.0, "zone": 0.065, "aim_speed": 1.1, "meter": 1.0, "sweet": Vector2(0.85, 0.2), "curve": 1.0, "skip": 0.1,
		"boost": "ALL-ROUNDER  good power, good skips", "windup": [Vector3(0.35, 0.0, 0.1), Vector3(0.0, 0.9, 0.3)]},
		{skips: 1.0, longest: 0.7, moving: 0.5, target: 0.4, rings: 0.7, trick: 0.4})
	_add("Spin Throw", {"power": 0.95, "pitch": Vector2(-10.0, 10.0), "spin": 1.0, "err": 22.0, "zone": 0.04, "aim_speed": 1.3, "meter": 1.1, "sweet": Vector2(0.85, 0.16), "curve": 1.7, "skip": 0.25,
		"boost": "CURVE + SKIPS  huge bend, wild aim", "windup": [Vector3(0.4, 0.05, 0.1), Vector3(0.0, 1.2, 0.5)]},
		{skips: 0.9, longest: 0.8, moving: 0.2, target: 0.2, rings: 1.0, trick: 0.4})
	_add("Precision", {"power": 0.8, "pitch": Vector2(-5.0, 25.0), "spin": 0.4, "err": 4.0, "zone": 0.17, "aim_speed": 0.75, "meter": 0.7, "sweet": Vector2(0.8, 0.1), "curve": 0.5,
		"boost": "ACCURACY  tiny aim error, widest zone", "windup": [Vector3(0.0, -0.05, 0.25), Vector3(0.4, 0.0, 0.0)]},
		{target: 1.0, moving: 1.0, longest: 0.2, skips: 0.3, rings: 0.6, trick: 0.2})
	_add("Trickshot", {"power": 0.9, "pitch": Vector2(10.0, 40.0), "spin": 0.5, "err": 14.0, "zone": 0.06, "aim_speed": 1.0, "meter": 1.0, "sweet": Vector2(0.8, 0.2), "curve": 1.0, "trick": 1.6,
		"boost": "TRICKS  1.6x trick points", "windup": [Vector3(0.1, -0.15, 0.15), Vector3(0.6, 0.3, 0.0)]},
		{trick: 1.0, target: 0.2, moving: 0.2, longest: 0.1, skips: 0.1, rings: 0.2})
	_add("Overhand Heave", {"power": 1.5, "pitch": Vector2(5.0, 38.0), "spin": 0.3, "err": 26.0, "zone": 0.035, "aim_speed": 1.4, "meter": 1.2, "sweet": Vector2(0.9, 0.14), "curve": 0.3,
		"boost": "POWER  1.5x speed, sloppy aim", "windup": [Vector3(0.0, 0.3, 0.3), Vector3(-0.8, 0.0, 0.0)]},
		{longest: 1.0, skips: 0.4, rings: 0.3, target: 0.0, moving: 0.0, trick: 0.2})
	_add("Wrist Flick", {"power": 0.85, "pitch": Vector2(-15.0, 0.0), "spin": 0.95, "err": 18.0, "zone": 0.05, "aim_speed": 1.5, "meter": 1.4, "sweet": Vector2(0.8, 0.18), "curve": 1.3, "skip": 0.3,
		"boost": "SKIPS  heavy spin, fast meters", "windup": [Vector3(0.2, 0.0, 0.1), Vector3(0.0, 0.5, 0.8)]},
		{skips: 1.0, longest: 0.3, moving: 0.2, target: 0.1, rings: 0.8, trick: 0.3})


static func _add(style_name: String, values: Dictionary, affinity: Dictionary) -> void:
	var style := ThrowStyle.new()
	style.id = _all.size() + 1
	style.style_name = style_name
	style.power = values["power"]
	var pitch_range: Vector2 = values["pitch"]
	style.pitch_min = pitch_range.x
	style.pitch_max = pitch_range.y
	style.spin = values["spin"]
	style.aim_error_deg = values["err"]
	style.aim_zone = values["zone"]
	style.aim_speed = values["aim_speed"]
	style.meter_speed = values["meter"]
	var sweet: Vector2 = values["sweet"]
	style.sweet_center = sweet.x
	style.sweet_width = sweet.y
	style.curve_mult = values["curve"]
	style.skip_bonus = values.get("skip", 0.0)
	style.trick_mult = values.get("trick", 1.0)
	style.boost_text = values["boost"]
	var windup: Array = values["windup"]
	style.windup_offset = windup[0]
	style.windup_rotation = windup[1]
	style.affinity = affinity
	_all.append(style)
