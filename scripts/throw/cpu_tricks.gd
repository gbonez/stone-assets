class_name CpuTricks
extends RefCounted
## Fills in the tricks a CPU player performed during a throw, based on its flights and skill.

const INPUT_SECONDS := 0.28
const MAX_ATTEMPTS_PER_HOP := 3


static func perform(result: ThrowResult, rock: RockData, style: ThrowStyle, info: PlayerInfo, contest_type: int, rng: RandomNumberGenerator) -> void:
	var trick_contest := contest_type == GameTypes.ContestType.TRICKSHOT
	var performed: Array[String] = []
	for hop_index in range(result.hops.size()):
		var hop := result.hops[hop_index]
		var duration := float(hop["duration"])
		var clock := float(hop["start"]) + 0.15
		var hop_end := float(hop["end"]) - 0.1

		for attempt in range(MAX_ATTEMPTS_PER_HOP):
			var max_length := mini(floori((hop_end - clock - 0.2) / INPUT_SECONDS), TrickLibrary.MAX_INPUTS)
			if not trick_contest:
				max_length = mini(max_length, 4)
			if max_length < TrickLibrary.MIN_INPUTS:
				break
			if not trick_contest and rng.randf() > 0.05 + 0.4 * info.skill:
				break

			var trick := _pick(max_length, trick_contest, rng)
			var inputs := trick["inputs"] as String
			clock += float(inputs.length()) * INPUT_SECONDS
			var success_chance := lerpf(0.1, 0.95, info.skill) * (1.0 - 0.07 * float(inputs.length() - TrickLibrary.MIN_INPUTS))
			if rng.randf() <= success_chance:
				var points := TrickScoring.points(trick, duration, performed, rock, style)
				result.add_trick(trick["name"], inputs, points, hop_index, clock)
				performed.append(trick["name"])
			clock += 0.1


## In a trick contest CPUs go for hard combos; otherwise they stick to easy ones.
static func _pick(max_length: int, trick_contest: bool, rng: RandomNumberGenerator) -> Dictionary:
	var options: Array[Dictionary] = []
	for trick: Dictionary in TrickLibrary.TRICKS:
		if (trick["inputs"] as String).length() <= max_length:
			options.append(trick)
	if trick_contest:
		options.sort_custom(_by_base_descending)
		options = options.slice(0, 4)
	return options[rng.randi() % options.size()]


static func _by_base_descending(a: Dictionary, b: Dictionary) -> bool:
	return a["base"] > b["base"]
