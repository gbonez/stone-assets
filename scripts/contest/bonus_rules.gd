class_name BonusRules
extends RefCounted
## Bonus rounds: a bonus criterion rewards extra points to whoever does best at something other than the contest itself.

const CRITERIA := [
	{"id": "farthest", "name": "Farthest throw", "excludes": [GameTypes.ContestType.LONGEST_THROW]},
	{"id": "shortest", "name": "Shortest throw", "excludes": [GameTypes.ContestType.LONGEST_THROW]},
	{"id": "complex_trick", "name": "Most complex trick", "excludes": [GameTypes.ContestType.TRICKSHOT]},
	{"id": "most_tricks", "name": "Most tricks in one throw", "excludes": [GameTypes.ContestType.TRICKSHOT]},
	{"id": "tricks_one_bounce", "name": "Most tricks in a single bounce", "excludes": [GameTypes.ContestType.TRICKSHOT]},
	{"id": "most_bounces", "name": "Most bounces", "excludes": [GameTypes.ContestType.MOST_SKIPS]},
	{"id": "least_bounces", "name": "Fewest bounces", "excludes": [GameTypes.ContestType.MOST_SKIPS]},
	{"id": "airtime", "name": "Most time in the air", "excludes": []},
	{"id": "air_distance", "name": "Longest single flight", "excludes": []},
	{"id": "straightest", "name": "Straightest throw", "excludes": []},
	{"id": "perfect_release", "name": "Most perfect release", "excludes": []},
	{"id": "dock_ding", "name": "Closest to the dock", "excludes": []},
]
const TRICK_CRITERIA := ["complex_trick", "most_tricks", "tricks_one_bounce"]
const BONUS_POINTS := 3
const FINAL_ROUND_BONUS_POINTS := 6


## One entry per round: a criterion id, or "" for no bonus. Round 1 never has one; later rounds roll against `chance`.
static func roll_bonuses(contest_type: int, round_count: int, rng: RandomNumberGenerator, chance: float, allowed: Array[String]) -> Array[String]:
	var eligible := eligible_ids(contest_type, allowed)
	var result: Array[String] = []
	for round_index in range(round_count):
		if round_index > 0 and not eligible.is_empty() and rng.randf() < chance:
			result.append(eligible[rng.randi() % eligible.size()])
		else:
			result.append("")
	return result


static func all_ids() -> Array[String]:
	var ids: Array[String] = []
	for criterion: Dictionary in CRITERIA:
		ids.append(criterion["id"])
	return ids


static func eligible_ids(contest_type: int, allowed: Array[String]) -> Array[String]:
	var ids: Array[String] = []
	for criterion: Dictionary in CRITERIA:
		if (criterion["excludes"] as Array).has(contest_type):
			continue
		if allowed.has(criterion["id"]):
			ids.append(criterion["id"])
	return ids


static func display_name(id: String) -> String:
	for criterion: Dictionary in CRITERIA:
		if criterion["id"] == id:
			return criterion["name"]
	return id


## Indices of the players with the best value. Nobody wins when everyone is equal, or when a
## trick criterion was never achieved.
static func winners(id: String, results: Array[ThrowResult]) -> Array[int]:
	var best := -INF
	var worst := INF
	for result in results:
		var value := value_of(id, result)
		best = maxf(best, value)
		worst = minf(worst, value)

	var winning: Array[int] = []
	if is_equal_approx(best, worst):
		return winning
	if TRICK_CRITERIA.has(id) and best <= 0.0:
		return winning
	for i in range(results.size()):
		if value_of(id, results[i]) >= best - 0.0001:
			winning.append(i)
	return winning


## Higher is always better.
static func value_of(id: String, result: ThrowResult) -> float:
	match id:
		"farthest":
			return result.distance
		"shortest":
			return -result.distance
		"complex_trick":
			return float(result.max_trick_complexity)
		"most_tricks":
			return float(result.trick_count)
		"tricks_one_bounce":
			return float(result.max_tricks_in_hop)
		"most_bounces":
			return float(result.bounces)
		"least_bounces":
			return -float(result.bounces)
		"airtime":
			return result.airtime_total
		"air_distance":
			return result.longest_hop_length
		"straightest":
			return -result.lateral_deviation
		"perfect_release":
			return result.release_quality
		"dock_ding":
			return -WorldShape.distance_to_dock(result.end_position)
	return 0.0
