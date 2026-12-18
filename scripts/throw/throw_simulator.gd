class_name ThrowSimulator
extends RefCounted
## Deterministic flight and skipping model. Runs the whole throw at once and records it in a ThrowResult.
## All tuning constants live here.

const STEP := 1.0 / 120.0
const GRAVITY := 9.8
const AIR_DRAG := 0.05
const MAX_TIME := 14.0
const MIN_BOUNCE_SPEED := 3.0
const MIN_BOUNCE_RISE := 0.35
const TARGET_HIT_RADIUS := 1.7
const TARGET_HIT_HEIGHT := 0.9


static func simulate(params: ThrowParams, context: ThrowContext = null, first_hop_only: bool = false) -> ThrowResult:
	var rock := params.rock
	var result := ThrowResult.new()
	result.step = STEP
	result.origin = params.origin
	result.spin = params.spin
	result.release_quality = params.release_quality
	result.style_id = params.style.id

	var position := params.origin
	var velocity := params.direction * params.speed
	var spin := params.spin
	var time := 0.0
	var hop_start_time := 0.0
	var hop_start := position
	var origin_xz := Vector2(position.x, position.z)
	var aim_line := Vector2(-sin(params.aim_yaw), -cos(params.aim_yaw))
	var lateral_sum := 0.0
	var step_count := 0
	var has_target := context != null and context.moving_target != null
	var has_rings := context != null and not context.rings.is_empty()
	var finished := false
	result.samples.append(position)

	while time < MAX_TIME and not finished:
		velocity.y -= GRAVITY * STEP
		velocity *= 1.0 - AIR_DRAG * STEP
		if params.curve != 0.0:
			velocity = velocity.rotated(Vector3.UP, params.curve * STEP)
		var movement := _advance_with_border(position, velocity, time, result, context, has_rings)
		position = movement[0]
		velocity = movement[1]
		time += STEP
		step_count += 1
		var here := Vector2(position.x, position.z)
		var offset := here - origin_xz
		lateral_sum += absf(aim_line.x * offset.y - aim_line.y * offset.x)

		if has_target and position.y < TARGET_HIT_HEIGHT:
			var target_position := context.moving_target.position_at(context.release_clock + time)
			var gap := here.distance_to(target_position)
			result.closest_target_distance = minf(result.closest_target_distance, gap)
			if gap <= TARGET_HIT_RADIUS:
				position.y = maxf(position.y, WorldShape.WATER_LEVEL)
				result.hit_target = true
				result.sunk = true
				_finish_hop(result, hop_start_time, hop_start, time, position)
				_add_event(result, time, ThrowResult.EventType.HIT_TARGET, position)
				result.samples.append(position)
				break

		var ground := -1.0
		if position.y < 4.0 and not WorldShape.is_open_water(position.x, position.z):
			ground = WorldShape.height_at(position.x, position.z)
		var on_dock := velocity.y < 0.0 and position.y <= WorldShape.DOCK_DECK_Y and WorldShape.is_over_dock(position.x, position.z)

		if on_dock:
			position.y = WorldShape.DOCK_DECK_Y
			result.landed_on_land = true
			result.touched_dock = true
			_note_first_impact(result, position, false, "")
			_finish_hop(result, hop_start_time, hop_start, time, position)
			_add_event(result, time, ThrowResult.EventType.LAND, position)
			finished = true
		elif ground > WorldShape.WATER_LEVEL:
			if position.y <= ground:
				position.y = ground
				result.landed_on_land = true
				_note_first_impact(result, position, false, "")
				_finish_hop(result, hop_start_time, hop_start, time, position)
				_add_event(result, time, ThrowResult.EventType.LAND, position)
				finished = true
		elif position.y <= WorldShape.WATER_LEVEL and velocity.y < 0.0:
			var horizontal := Vector2(velocity.x, velocity.z)
			var horizontal_speed := horizontal.length()
			var vertical_speed := -velocity.y
			var impact_angle := atan2(vertical_speed, horizontal_speed)
			position.y = WorldShape.WATER_LEVEL
			_finish_hop(result, hop_start_time, hop_start, time, position)

			var smooth := rock.smoothness / 100.0
			var rise := vertical_speed * lerpf(0.5, 0.78, smooth)
			var critical := lerpf(deg_to_rad(10.0), deg_to_rad(38.0), _skip_quality(rock, spin, params.style.skip_bonus))
			critical += (rock.luck - 50) / 100.0 * deg_to_rad(8.0)

			if impact_angle < critical and horizontal_speed > MIN_BOUNCE_SPEED and rise >= MIN_BOUNCE_RISE:
				_note_first_impact(result, position, false, "")
				var friction := lerpf(0.14, 0.05, smooth) + 0.25 * impact_angle
				var kept_speed := horizontal_speed * (1.0 - clampf(friction, 0.02, 0.5))
				var heading := horizontal / horizontal_speed
				velocity = Vector3(heading.x * kept_speed, rise, heading.y * kept_speed)
				spin *= 0.9
				result.bounces += 1
				hop_start_time = time
				hop_start = position
				_add_event(result, time, ThrowResult.EventType.BOUNCE, position)
			else:
				_note_first_impact(result, position, true, "steep" if impact_angle >= critical else "slow")
				result.sunk = true
				_add_event(result, time, ThrowResult.EventType.SINK, position)
				finished = true
			if first_hop_only:
				finished = true

		result.samples.append(position)

	if not finished and not result.sunk:
		result.sunk = true
	result.total_time = time
	result.end_position = position
	result.distance = origin_xz.distance_to(Vector2(position.x, position.z))
	result.lateral_deviation = lateral_sum / float(maxi(step_count, 1))
	return result


## Sweep each step against the outer terrain bounds; the walls extend vertically without a ceiling.
static func _advance_with_border(start: Vector3, velocity: Vector3, start_time: float, result: ThrowResult, context: ThrowContext, has_rings: bool) -> Array[Vector3]:
	var position := start
	var remaining := STEP
	var elapsed := 0.0
	while remaining > 0.00000001:
		var tx := INF
		var tz := INF
		if velocity.x > 0.0:
			tx = maxf((WorldShape.ROCK_BORDER_MAX.x - position.x) / velocity.x, 0.0)
		elif velocity.x < 0.0:
			tx = maxf((WorldShape.ROCK_BORDER_MIN.x - position.x) / velocity.x, 0.0)
		if velocity.z > 0.0:
			tz = maxf((WorldShape.ROCK_BORDER_MAX.y - position.z) / velocity.z, 0.0)
		elif velocity.z < 0.0:
			tz = maxf((WorldShape.ROCK_BORDER_MIN.y - position.z) / velocity.z, 0.0)
		var duration := minf(remaining, minf(tx, tz))
		var previous := position
		position += velocity * duration
		position.x = clampf(position.x, WorldShape.ROCK_BORDER_MIN.x, WorldShape.ROCK_BORDER_MAX.x)
		position.z = clampf(position.z, WorldShape.ROCK_BORDER_MIN.y, WorldShape.ROCK_BORDER_MAX.y)
		if has_rings and previous.z > position.z:
			_check_rings(result, context, previous, position, start_time + elapsed, start_time + elapsed + duration)
		elapsed += duration
		remaining -= duration
		if tx <= duration:
			velocity.x = -velocity.x
		if tz <= duration:
			velocity.z = -velocity.z
	return [position, velocity]


## How well this rock keeps skipping: 0 (sinks easily) to 1 (skips at steep angles).
static func _skip_quality(rock: RockData, spin: float, style_bonus: float) -> float:
	var flat := clampf(1.0 - (rock.flatness() - 0.12) / 0.5, 0.0, 1.0)
	var quality := 0.4 * (rock.smoothness / 100.0) + 0.25 * flat + 0.15 * (rock.balance / 100.0) + 0.2 * spin + style_bonus
	return clampf(quality, 0.0, 1.0)


## Remembers where the stone first touched down, and why it sank if it did.
static func _note_first_impact(result: ThrowResult, at: Vector3, sinks: bool, reason: String) -> void:
	if result.has_first_impact:
		return
	result.has_first_impact = true
	result.first_impact = at
	result.first_impact_sinks = sinks
	result.sink_reason = reason


## Rings are upright hoops facing the thrower; the stone scores one when its path crosses the hoop's plane inside it.
static func _check_rings(result: ThrowResult, context: ThrowContext, previous: Vector3, position: Vector3, start_time: float, end_time: float) -> void:
	for ring: RingData in context.rings:
		if ring.collected or result.rings_hit.has(ring.id):
			continue
		if previous.z <= ring.z or position.z > ring.z:
			continue
		var t := (previous.z - ring.z) / (previous.z - position.z)
		var at := previous.lerp(position, t)
		var cross_time := lerpf(start_time, end_time, t)
		var dx := at.x - ring.x_at(context.release_clock + cross_time)
		var dy := at.y - ring.center_y()
		if dx * dx + dy * dy <= ring.radius * ring.radius:
			result.rings_hit.append(ring.id)
			result.ring_points += ring.points
			result.events.append({"time": cross_time, "type": ThrowResult.EventType.RING, "position": at, "ring": ring.id, "points": ring.points})


static func _finish_hop(result: ThrowResult, start_time: float, start: Vector3, time: float, end: Vector3) -> void:
	var length := Vector2(start.x, start.z).distance_to(Vector2(end.x, end.z))
	var duration := time - start_time
	result.hops.append({"start": start_time, "end": time, "length": length, "duration": duration})
	result.airtime_total += duration
	result.longest_hop_length = maxf(result.longest_hop_length, length)


static func _add_event(result: ThrowResult, time: float, type: int, at: Vector3) -> void:
	result.events.append({"time": time, "type": type, "position": at})
