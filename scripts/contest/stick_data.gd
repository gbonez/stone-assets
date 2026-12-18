class_name StickData
extends RefCounted
## One stick. Every attribute is hidden from the players; only the official's rule for the round decides who wins.

const CRITERIA := [
	{"id": "longest", "title": "the LONGEST stick"},
	{"id": "shortest", "title": "the SHORTEST stick"},
	{"id": "widest", "title": "the WIDEST stick"},
	{"id": "skinniest", "title": "the SKINNIEST stick"},
	{"id": "leaves", "title": "the stick with the MOST LEAVES"},
	{"id": "smell", "title": "the stick that SMELLS the best"},
	{"id": "liked", "title": "the stick the official LIKES the best"},
]

const MIN_LEAVES := 1
const MAX_LEAVES := 5

var length_cm := 80.0
var width_mm := 20.0
var leaves := 3
var smell := 0.5
var liked := 0.5


static func generate(rng: RandomNumberGenerator) -> StickData:
	var stick := StickData.new()
	stick.length_cm = rng.randf_range(35.0, 140.0)
	stick.width_mm = rng.randf_range(8.0, 42.0)
	stick.leaves = rng.randi_range(MIN_LEAVES, MAX_LEAVES)
	stick.smell = rng.randf()
	stick.liked = rng.randf()
	return stick


## Higher is better for every criterion.
func value_for(criterion_id: String) -> float:
	match criterion_id:
		"longest":
			return length_cm
		"shortest":
			return -length_cm
		"widest":
			return width_mm
		"skinniest":
			return -width_mm
		"leaves":
			return float(leaves)
		"smell":
			return smell
		"liked":
			return liked
	return 0.0


## What the official announces for this stick under a criterion.
func describe_for(criterion_id: String) -> String:
	match criterion_id:
		"longest", "shortest":
			return "%d cm" % roundi(length_cm)
		"widest", "skinniest":
			return "%.1f mm thick" % width_mm
		"leaves":
			return "%d leaf" % leaves if leaves == 1 else "%d leaves" % leaves
		"smell":
			return "smell %d / 10" % roundi(smell * 10.0)
		"liked":
			return "liked %d / 10" % roundi(liked * 10.0)
	return ""


static func criterion_title(criterion_id: String) -> String:
	for criterion: Dictionary in CRITERIA:
		if criterion["id"] == criterion_id:
			return criterion["title"]
	return criterion_id
