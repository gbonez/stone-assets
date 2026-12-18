class_name RockSupply
extends RefCounted
## Rocks handed out when preparation ends: a top-up for the player and one fresh rock per round for each CPU.

## Which stats help in each contest. Ring Toss has none, so CPUs treat every rock alike there.
const CONTEST_STAT_WEIGHTS := {
	GameTypes.ContestType.LONGEST_THROW: {"lightness": 1.0, "balance": 0.5},
	GameTypes.ContestType.RING_TOSS: {},
	GameTypes.ContestType.MOST_SKIPS: {"smoothness": 1.0, "balance": 0.5},
	GameTypes.ContestType.TRICKSHOT: {"coolness": 1.0, "balance": 0.5},
	GameTypes.ContestType.TARGET_PRACTICE: {"handiness": 1.0, "balance": 0.5},
	GameTypes.ContestType.MOVING_TARGET: {"handiness": 1.0, "balance": 0.3},
}


## Gives the player random average rocks until they hold at least `required`. Returns the new rocks.
static func grant_missing_rocks(required: int) -> Array[RockData]:
	var granted: Array[RockData] = []
	var missing := required - Inventory.count()
	for i in range(maxi(missing, 0)):
		var rock := RockFactory.generate()
		if Inventory.add_rock(rock):
			granted.append(rock)
	return granted


## Adds one new rock to every CPU's supply. Better CPUs look through more stones and improve it twice,
## standing in for the time a human would spend searching and at the workbench.
static func add_cpu_round_rocks(players: Array[PlayerInfo], supply: Dictionary, contest_type: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for index in range(players.size()):
		var info := players[index]
		if info.is_human:
			continue
		var candidates := 1 + roundi(info.skill * 12.0)
		var best: RockData = null
		var best_score := -INF
		for k in range(candidates):
			var candidate := RockFactory.generate(rng)
			var score := contest_score(candidate, contest_type)
			if score > best_score:
				best = candidate
				best_score = score
		_improve(best, contest_type, info.skill)
		if not supply.has(index):
			supply[index] = []
		(supply[index] as Array).append(best)


static func contest_score(rock: RockData, contest_type: int) -> float:
	var weights: Dictionary = CONTEST_STAT_WEIGHTS[contest_type]
	var total := 0.0
	for stat_name: String in weights:
		total += float(weights[stat_name]) * float(rock.get_stat(stat_name))
	return total


static func _improve(rock: RockData, contest_type: int, skill: float) -> void:
	if skill < 0.2:
		return
	var weights: Dictionary = CONTEST_STAT_WEIGHTS[contest_type]
	var ranked: Array = weights.keys()
	ranked.sort_custom(func(a: String, b: String) -> bool: return float(weights[a]) > float(weights[b]))
	var stats: Array[String] = []
	for stat_name: String in ranked:
		stats.append(stat_name)
	if stats.is_empty():
		stats.append("curl")
	var amount := roundi(lerpf(5.0, 30.0, skill))
	rock.apply_refinement(stats[0], amount)
	if skill >= 0.4:
		rock.apply_refinement(stats[mini(1, stats.size() - 1)] if stats.size() > 1 else stats[0], amount)
