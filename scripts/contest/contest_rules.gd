class_name ContestRules
extends RefCounted
## The rules of one contest. Start Game uses the defaults; Freeplay lets the player change them.

const DEFAULT_BONUS_CHANCE := 1.0 / 6.0
const DEFAULT_MAX_ROUNDS := 5
const MAX_FREEPLAY_ROUNDS := 99
const MIN_DIFFICULTY := 1
const MAX_DIFFICULTY := 20

var is_freeplay := false
## 0 means a random number of rounds (1 to round_max).
var round_count := 0
## Upper limit for the random number of rounds.
var round_max := DEFAULT_MAX_ROUNDS
## -1 means a random competition type.
var contest_type := -1
var bonus_enabled := true
## Chance, per round after the first, that a bonus is active.
var bonus_chance := DEFAULT_BONUS_CHANCE
## BonusRules criterion ids that may appear.
var enabled_bonuses: Array[String] = []
## Every round pays double instead of only the final one.
var always_double := false
## 1 (barely tries) to 20 (very hard to beat) for Red, Blue and Green.
var cpu_difficulty: Array[int] = [12, 11, 10]


func _init() -> void:
	enabled_bonuses = BonusRules.all_ids()


## 0 for difficulty 1, 1 for difficulty 20.
static func skill_from_difficulty(difficulty: int) -> float:
	return clampf(float(difficulty - MIN_DIFFICULTY) / float(MAX_DIFFICULTY - MIN_DIFFICULTY), 0.0, 1.0)


static func difficulty_name(difficulty: int) -> String:
	if difficulty <= 3:
		return "Baby"
	if difficulty <= 6:
		return "Easy"
	if difficulty <= 10:
		return "Casual"
	if difficulty <= 14:
		return "Skilled"
	if difficulty <= 17:
		return "Expert"
	return "Brutal"
