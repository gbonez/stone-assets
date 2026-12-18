class_name TrickLibrary
extends RefCounted
## Every trick combo. "inputs" uses W, A, S, D. "base" is the hidden combo score used in M9.

const TRICKS := [
	{"name": "Pop Shove-It", "inputs": "ADA", "base": 10},
	{"name": "Nollie Nudge", "inputs": "WWS", "base": 10},
	{"name": "Heelflip Hop", "inputs": "DAD", "base": 12},
	{"name": "Stone Slide", "inputs": "SWS", "base": 12},
	{"name": "Tiny Twister", "inputs": "AWD", "base": 14},
	{"name": "Boardslide Bob", "inputs": "DSA", "base": 14},
	{"name": "Rock Flip", "inputs": "WASD", "base": 20},
	{"name": "Reverse Rock Flip", "inputs": "WDSA", "base": 20},
	{"name": "Gravel Grinder", "inputs": "WSWS", "base": 22},
	{"name": "Double Dip", "inputs": "SSWW", "base": 22},
	{"name": "Corkscrew", "inputs": "AWDS", "base": 24},
	{"name": "Zig Zag Zip", "inputs": "ADAD", "base": 24},
	{"name": "Skipper's Salute", "inputs": "WWAD", "base": 26},
	{"name": "Moonwalk Pebble", "inputs": "SASD", "base": 28},
	{"name": "Pinwheel", "inputs": "DWAS", "base": 30},
	{"name": "Triple Twist", "inputs": "AADDW", "base": 40},
	{"name": "Skimmer Supreme", "inputs": "WAWDW", "base": 45},
	{"name": "Boulder Buster", "inputs": "WWSSA", "base": 48},
	{"name": "Lakeside Loop", "inputs": "WDSAW", "base": 50},
	{"name": "Hurricane Hop", "inputs": "SAWDS", "base": 52},
	{"name": "Tidal Wave", "inputs": "WASDWA", "base": 75},
	{"name": "Stone Cold Spiral", "inputs": "AWDSAW", "base": 80},
	{"name": "Double Cork", "inputs": "WSADWS", "base": 85},
	{"name": "Skip-Master Special", "inputs": "WWAASS", "base": 95},
	{"name": "The Lake Monster", "inputs": "WASDSAW", "base": 130},
	{"name": "Grand Slam Skipper", "inputs": "ADWSDAW", "base": 150},
]

const MIN_INPUTS := 3
const MAX_INPUTS := 7


static func tricks_with_length(length: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for trick: Dictionary in TRICKS:
		if (trick["inputs"] as String).length() == length:
			result.append(trick)
	return result


## True if some trick starts with these keys (or is exactly these keys).
static func has_prefix(sequence: String) -> bool:
	for trick: Dictionary in TRICKS:
		if (trick["inputs"] as String).begins_with(sequence):
			return true
	return false


## True if some trick is longer than this sequence and starts with it.
static func has_longer(sequence: String) -> bool:
	for trick: Dictionary in TRICKS:
		var inputs := trick["inputs"] as String
		if inputs.length() > sequence.length() and inputs.begins_with(sequence):
			return true
	return false


## The trick with exactly these inputs, or an empty Dictionary.
static func find_exact(sequence: String) -> Dictionary:
	for trick: Dictionary in TRICKS:
		if trick["inputs"] == sequence:
			return trick
	return {}


static func index_of(trick: Dictionary) -> int:
	for i in range(TRICKS.size()):
		if TRICKS[i]["name"] == trick["name"]:
			return i
	return 0


## Number of inputs plus the number of direction changes.
static func complexity(inputs: String) -> int:
	var changes := 0
	for i in range(1, inputs.length()):
		if inputs[i] != inputs[i - 1]:
			changes += 1
	return inputs.length() + changes
