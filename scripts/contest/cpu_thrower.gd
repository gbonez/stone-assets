class_name CpuThrower
extends RefCounted
## Plans a CPU throw. It tries aims on noise-free simulations and keeps the best one, then "plays" the
## two meters with skill-dependent mistakes, just like a human would.

const RING_CANDIDATES := 4


static func make_throw(info: PlayerInfo, rock: RockData, contest_type: int, context: ThrowContext, origin: Vector3, rng: RandomNumberGenerator) -> ThrowParams:
	var skill := info.skill
	var style := _choose_style(info, contest_type, rng)
	var best_score := -INF
	var best_yaw := 0.0
	var best_pitch := 0.0
	var best_meter := style.sweet_center
	var best_curve := 0.0
	var pitch_steps := 3 + roundi(skill * 4.0)

	for plan: Vector2 in _plans(contest_type, context, origin, skill):
		for pitch in _pitch_candidates(style, pitch_steps):
			for meter in _meter_candidates(contest_type, style):
				var trial := ThrowLauncher.make_params(rock, style, meter, plan.x, pitch, origin, 0.0, plan.y)
				var score := _score(contest_type, ThrowSimulator.simulate(trial, context), context)
				if score > best_score:
					best_score = score
					best_yaw = plan.x
					best_pitch = pitch
					best_meter = meter
					best_curve = plan.y

	# Stopping the aim marker is the skill check; a perfect player lands inside the green zone.
	var marker := 0.5 + rng.randfn(0.0, accuracy_noise(skill))
	var aim_error := ThrowLauncher.accuracy_error(clampf(marker, 0.0, 1.0), style)
	var final_meter := clampf(best_meter + rng.randfn(0.0, power_noise(skill)), 0.15, 1.0)
	return ThrowLauncher.make_params(rock, style, final_meter, best_yaw, best_pitch, origin, aim_error, best_curve, rng.randf_range(-1.0, 1.0))


## Standard deviation of where a CPU stops the aim marker (the bar is 1.0 wide).
static func accuracy_noise(skill: float) -> float:
	return lerpf(0.4, 0.012, pow(skill, 0.6))


## Standard deviation of where a CPU stops the power meter.
static func power_noise(skill: float) -> float:
	return lerpf(0.32, 0.008, pow(skill, 0.6))


static func _choose_style(info: PlayerInfo, contest_type: int, rng: RandomNumberGenerator) -> ThrowStyle:
	var best: ThrowStyle = null
	var best_score := -INF
	for style in ThrowStyle.all():
		var score := float(style.affinity.get(contest_type, 0.0)) + rng.randf() * lerpf(1.5, 0.05, info.skill)
		if score > best_score:
			best = style
			best_score = score
	return best


static func _score(contest_type: int, result: ThrowResult, context: ThrowContext) -> float:
	if contest_type == GameTypes.ContestType.MOVING_TARGET:
		return (1000.0 if result.hit_target else 0.0) - result.closest_target_distance
	if contest_type == GameTypes.ContestType.TRICKSHOT:
		return result.airtime_total
	if contest_type == GameTypes.ContestType.RING_TOSS:
		return float(result.ring_points) * 10.0 + float(result.bounces) * 0.1
	return ContestEvaluator.metric(contest_type, result, context)


## Candidate (yaw, curve) pairs to try.
static func _plans(contest_type: int, context: ThrowContext, origin: Vector3, skill: float) -> Array[Vector2]:
	var plans: Array[Vector2] = []
	match contest_type:
		GameTypes.ContestType.TARGET_PRACTICE:
			plans.append(Vector2(_yaw_toward(origin, context.bullseye_center), 0.0))
		GameTypes.ContestType.MOVING_TARGET:
			var base := _yaw_toward(origin, context.moving_target.center)
			var steps := 3 + 2 * roundi(skill * 2.0)
			for k in range(steps):
				plans.append(Vector2(base + (float(k) - float(steps - 1) * 0.5) * 0.12, 0.0))
		GameTypes.ContestType.RING_TOSS:
			var rings := _best_rings(context, origin)
			for ring in rings:
				var yaw := _yaw_toward(origin, Vector2(ring.x_at(context.release_clock + 1.5), ring.z))
				plans.append(Vector2(yaw, 0.0))
				if skill > 0.4:
					plans.append(Vector2(yaw - 0.07, 0.5))
					plans.append(Vector2(yaw + 0.07, -0.5))
		_:
			plans.append(Vector2(0.0, 0.0))
	return plans


## The uncollected rings worth the most points, nearest first among equals.
static func _best_rings(context: ThrowContext, origin: Vector3) -> Array[RingData]:
	var open: Array[RingData] = []
	for ring in context.rings:
		if not ring.collected:
			open.append(ring)
	open.sort_custom(func(a: RingData, b: RingData) -> bool:
		var value_a := float(a.points) - absf(a.z - origin.z) * 0.02
		var value_b := float(b.points) - absf(b.z - origin.z) * 0.02
		return value_a > value_b)
	var result: Array[RingData] = []
	for i in range(mini(RING_CANDIDATES, open.size())):
		result.append(open[i])
	return result


static func _pitch_candidates(style: ThrowStyle, steps: int) -> Array[float]:
	var result: Array[float] = []
	for k in range(steps):
		result.append(deg_to_rad(lerpf(style.pitch_min, style.pitch_max, float(k) / float(steps - 1))))
	return result


static func _meter_candidates(contest_type: int, style: ThrowStyle) -> Array[float]:
	match contest_type:
		GameTypes.ContestType.TARGET_PRACTICE:
			return [0.4, 0.55, 0.7, 0.85, style.sweet_center]
		GameTypes.ContestType.MOST_SKIPS, GameTypes.ContestType.RING_TOSS:
			return [0.65, style.sweet_center]
	return [style.sweet_center]


static func _yaw_toward(origin: Vector3, point: Vector2) -> float:
	return atan2(-(point.x - origin.x), -(point.y - origin.z))
