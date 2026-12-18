class_name StickJudge
extends RefCounted
## The official's turn-order decision from the sticks handed in.


## Returns {"criterion": String, "order": Array[int], "values": Array[String]}.
## `sticks` is one entry per player (null when a player brought no stick). Players without a stick go last.
static func decide(sticks: Array, criterion_id: String, rng: RandomNumberGenerator) -> Dictionary:
	var entries: Array[Dictionary] = []
	var missing: Array[int] = []
	for index in range(sticks.size()):
		var stick: StickData = sticks[index]
		if stick == null:
			missing.append(index)
		else:
			entries.append({"index": index, "value": stick.value_for(criterion_id), "tiebreak": rng.randf()})

	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if not is_equal_approx(a["value"], b["value"]):
			return a["value"] > b["value"]
		return a["tiebreak"] > b["tiebreak"])

	var order: Array[int] = []
	for entry in entries:
		order.append(entry["index"])
	order.append_array(missing)

	var values: Array[String] = []
	values.resize(sticks.size())
	for index in range(sticks.size()):
		var stick: StickData = sticks[index]
		values[index] = "no stick" if stick == null else stick.describe_for(criterion_id)
	return {"criterion": criterion_id, "order": order, "values": values}


static func random_criterion(rng: RandomNumberGenerator) -> String:
	var criteria := StickData.CRITERIA
	return criteria[rng.randi() % criteria.size()]["id"]
