class_name ContestEvaluator
extends RefCounted
## Turns throw results into scores and placements for each competition type.


## Higher is better for every contest type.
static func metric(contest_type: int, result: ThrowResult, context: ThrowContext) -> float:
	match contest_type:
		GameTypes.ContestType.LONGEST_THROW:
			return result.distance
		GameTypes.ContestType.RING_TOSS:
			return float(result.ring_points)
		GameTypes.ContestType.MOST_SKIPS:
			return float(result.bounces)
		GameTypes.ContestType.TARGET_PRACTICE:
			return -_distance_to(result, context.bullseye_center)
		GameTypes.ContestType.MOVING_TARGET:
			return 1.0 if result.hit_target else 0.0
		GameTypes.ContestType.TRICKSHOT:
			return float(result.trick_score)
	return 0.0


## 1-based placements. Players with equal metrics share the better place, and the next place is skipped.
## In MOVING_TARGET every hitter is 1st and every miss is last.
static func placements(contest_type: int, metrics: Array[float]) -> Array[int]:
	var ranks: Array[int] = []
	var count := metrics.size()
	for i in range(count):
		if contest_type == GameTypes.ContestType.MOVING_TARGET:
			ranks.append(1 if metrics[i] > 0.5 else count)
			continue
		var better := 0
		for j in range(count):
			if metrics[j] > metrics[i] + 0.0001:
				better += 1
		ranks.append(better + 1)
	return ranks


static func describe(contest_type: int, result: ThrowResult, context: ThrowContext) -> String:
	match contest_type:
		GameTypes.ContestType.LONGEST_THROW:
			return "%.1f m" % result.distance
		GameTypes.ContestType.RING_TOSS:
			if result.rings_hit.is_empty():
				return "No rings"
			return "%d point%s (%d ring%s)" % [result.ring_points, "" if result.ring_points == 1 else "s", result.rings_hit.size(), "" if result.rings_hit.size() == 1 else "s"]
		GameTypes.ContestType.MOST_SKIPS:
			return "%d skip%s" % [result.bounces, "" if result.bounces == 1 else "s"]
		GameTypes.ContestType.TARGET_PRACTICE:
			return "%.1f m from the center" % _distance_to(result, context.bullseye_center)
		GameTypes.ContestType.MOVING_TARGET:
			return "Hit the target!" if result.hit_target else "Missed"
		GameTypes.ContestType.TRICKSHOT:
			return "%d / 30" % result.trick_score
	return ""


static func _distance_to(result: ThrowResult, point: Vector2) -> float:
	return Vector2(result.end_position.x, result.end_position.z).distance_to(point)
