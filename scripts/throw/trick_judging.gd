class_name TrickJudging
extends RefCounted
## Three judges turn a hidden combo total into cards of 1 to 10. Doing nothing scores low; a big run scores 8-10.

const TIERS := [
	{"min": 0.0, "low": 1, "high": 2},
	{"min": 1.0, "low": 2, "high": 4},
	{"min": 30.0, "low": 3, "high": 6},
	{"min": 80.0, "low": 5, "high": 7},
	{"min": 150.0, "low": 6, "high": 9},
	{"min": 250.0, "low": 7, "high": 10},
	{"min": 400.0, "low": 8, "high": 10},
]
## Each judge is a little harsher or more generous than the next.
const HARSHNESS := [-1, 0, 1]


static func judge(combo_total: float, rng: RandomNumberGenerator) -> Array[int]:
	var tier: Dictionary = TIERS[0]
	for candidate: Dictionary in TIERS:
		if combo_total >= float(candidate["min"]):
			tier = candidate

	var cards: Array[int] = []
	for harshness: int in HARSHNESS:
		var card := rng.randi_range(int(tier["low"]), int(tier["high"])) + harshness
		if int(tier["low"]) >= 8:
			card = maxi(card, 8)
		cards.append(clampi(card, 1, 10))
	return cards
