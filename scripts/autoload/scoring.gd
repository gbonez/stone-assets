extends Node
## Running contest totals, indexed like GameManager.players.

var totals: Array[int] = []
## Points earned in the most recent round, per player.
var last_deltas: Array[int] = []
## How many rounds each player has won outright or tied for 1st.
var first_places: Array[int] = []
## Best single results of the contest: {"index", "value"} (plus "name" for tricks).
var bests := {}


func reset(player_count: int) -> void:
	totals.clear()
	totals.resize(player_count)
	totals.fill(0)
	last_deltas.clear()
	last_deltas.resize(player_count)
	last_deltas.fill(0)
	first_places.clear()
	first_places.resize(player_count)
	first_places.fill(0)
	bests = {
		"distance": {"index": -1, "value": 0.0},
		"bounces": {"index": -1, "value": 0.0},
		"trick": {"index": -1, "value": 0.0, "name": ""},
	}


func add_points(player_index: int, points: int) -> void:
	totals[player_index] += points


func record_round(points: Array[int], placements: Array[int]) -> void:
	for i in range(points.size()):
		totals[i] += points[i]
		last_deltas[i] = points[i]
		if placements[i] == 1:
			first_places[i] += 1


## Keeps the best distance, bounce count and single trick of the whole contest for the final screen.
func note_result(player_index: int, result: ThrowResult) -> void:
	if result.distance > float(bests["distance"]["value"]):
		bests["distance"] = {"index": player_index, "value": result.distance}
	if float(result.bounces) > float(bests["bounces"]["value"]):
		bests["bounces"] = {"index": player_index, "value": float(result.bounces)}
	if result.best_trick_points > float(bests["trick"]["value"]):
		bests["trick"] = {"index": player_index, "value": result.best_trick_points, "name": result.best_trick_name}


## Index of the single player with the highest total, or -1 when the top spot is tied.
func leading_player() -> int:
	var best := -1
	var tied := false
	for i in range(totals.size()):
		if best < 0 or totals[i] > totals[best]:
			best = i
			tied = false
		elif totals[i] == totals[best]:
			tied = true
	return -1 if tied else best


## placement is 1-based; 1st place is worth player_count points, last place is worth 1.
static func placement_points(placement: int, player_count: int) -> int:
	return maxi(player_count - placement + 1, 1)
