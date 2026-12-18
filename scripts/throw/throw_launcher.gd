class_name ThrowLauncher
extends RefCounted
## Turns an aim, an aim-meter error, a power meter value and a rock into launch parameters.

const BASE_SPEED := 30.0
const MIN_METER_POWER := 0.3
## Heading turn rate (radians per second) at full curve for an average rock and a style with curve 1.
const CURVE_RATE := 0.14


## 1 at the center of the sweet spot, falling to 0 half a meter away.
static func release_quality(meter: float, style: ThrowStyle) -> float:
	return 1.0 - clampf(absf(meter - style.sweet_center) / 0.5, 0.0, 1.0)


## Aim meter: the marker (0..1) against the style's perfect zone gives an error from -1 (left edge) to 1 (right edge).
static func accuracy_error(marker: float, style: ThrowStyle) -> float:
	var offset := marker - 0.5
	var beyond := absf(offset) - style.aim_zone
	if beyond <= 0.0:
		return 0.0
	return signf(offset) * clampf(beyond / (0.5 - style.aim_zone), 0.0, 1.0)


## Largest curve turn rate this rock and style can produce.
static func max_curve(rock: RockData, style: ThrowStyle) -> float:
	return CURVE_RATE * style.curve_mult * lerpf(0.55, 1.7, rock.curl / 100.0)


## aim_error is the signed aim-meter result (-1..1) and pitch_jitter a -1..1 factor for the vertical slip.
## curve_input (-1..1) bends the throw; positive curves to the left.
static func make_params(rock: RockData, style: ThrowStyle, meter: float, yaw: float, pitch: float, origin: Vector3, aim_error: float = 0.0, curve_input: float = 0.0, pitch_jitter: float = 0.0) -> ThrowParams:
	var quality := release_quality(meter, style)
	var launch_pitch := clampf(pitch, deg_to_rad(style.pitch_min), deg_to_rad(style.pitch_max))

	var grip := lerpf(1.35, 0.65, rock.handiness / 100.0)
	var max_error := deg_to_rad(style.aim_error_deg) * grip
	var yaw_error := aim_error * max_error
	var pitch_error := pitch_jitter * absf(aim_error) * max_error * 0.4

	var params := ThrowParams.new()
	params.origin = origin
	params.aim_yaw = yaw
	params.direction = direction_from(yaw + yaw_error, launch_pitch + pitch_error)
	params.speed = BASE_SPEED * style.power * lerpf(MIN_METER_POWER, 1.0, clampf(meter, 0.0, 1.0)) * lerpf(0.85, 1.15, rock.lightness / 100.0)
	params.spin = clampf(style.spin * lerpf(0.6, 1.1, quality) * lerpf(0.7, 1.2, rock.balance / 100.0), 0.0, 1.0)
	params.curve = clampf(curve_input, -1.0, 1.0) * max_curve(rock, style)
	params.release_quality = quality
	params.rock = rock
	params.style = style
	return params


## Yaw 0 faces the lake (-Z); positive yaw turns left, like Node3D.rotation.y.
static func direction_from(yaw: float, pitch: float) -> Vector3:
	return Vector3(-sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))
