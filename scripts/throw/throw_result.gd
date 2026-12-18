class_name ThrowResult
extends RefCounted
## What happened during one throw. Recorded once by the simulator, then played back and scored.

enum EventType { BOUNCE, SINK, LAND, HIT_TARGET, RING }

var step := 1.0 / 120.0
var samples := PackedVector3Array()
## Dictionaries with "time", "type" (EventType) and "position".
var events: Array[Dictionary] = []
## Dictionaries with "start", "end", "length" and "duration" for every flight between water contacts.
var hops: Array[Dictionary] = []

var origin := Vector3.ZERO
var end_position := Vector3.ZERO
var total_time := 0.0
var distance := 0.0
var bounces := 0
var sunk := false
var landed_on_land := false
var hit_target := false
var closest_target_distance := INF
var airtime_total := 0.0
var longest_hop_length := 0.0
var lateral_deviation := 0.0
var release_quality := 0.0
var spin := 0.0
var style_id := 0
var trick_score := 0
var touched_dock := false
## Ring Toss: ids of the rings this throw passed through, and their combined points.
var rings_hit: Array[int] = []
var ring_points := 0
## Where the stone first touched water or land, and whether that touch sank it ("steep" or "slow").
var has_first_impact := false
var first_impact := Vector3.ZERO
var first_impact_sinks := false
var sink_reason := ""

## Dictionaries with "name", "points", "time" and "hop" for each trick performed.
var tricks: Array[Dictionary] = []
## Hidden total of all trick points. Players never see it.
var combo_score := 0.0
var trick_count := 0
var max_trick_complexity := 0
var max_tricks_in_hop := 0
var best_trick_name := ""
var best_trick_points := 0.0
## The three judges' cards (TRICKSHOT only).
var judge_scores: Array[int] = []

var _tricks_per_hop := {}


func add_trick(trick_name: String, inputs: String, points: float, hop_index: int, time: float) -> void:
	tricks.append({"name": trick_name, "points": points, "time": time, "hop": hop_index})
	combo_score += points
	trick_count += 1
	max_trick_complexity = maxi(max_trick_complexity, TrickLibrary.complexity(inputs))
	var in_hop := int(_tricks_per_hop.get(hop_index, 0)) + 1
	_tricks_per_hop[hop_index] = in_hop
	max_tricks_in_hop = maxi(max_tricks_in_hop, in_hop)
	if points > best_trick_points:
		best_trick_points = points
		best_trick_name = trick_name
