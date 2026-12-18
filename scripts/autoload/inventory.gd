extends Node
## The player's pockets: a fixed number of slots, each holding a RockData or null.

signal changed

const SLOT_COUNT := 12

var slots: Array[RockData] = []


func _init() -> void:
	slots.resize(SLOT_COUNT)


func count() -> int:
	var total := 0
	for rock in slots:
		if rock != null:
			total += 1
	return total


func free_slots() -> int:
	return SLOT_COUNT - count()


func is_full() -> bool:
	return free_slots() == 0


func has_at_least(amount: int) -> bool:
	return count() >= amount


func add_rock(rock: RockData) -> bool:
	for i in range(SLOT_COUNT):
		if slots[i] == null:
			slots[i] = rock
			changed.emit()
			return true
	return false


func remove_at(index: int) -> RockData:
	var rock := slots[index]
	slots[index] = null
	changed.emit()
	return rock


## Returns a rock to its old slot when that slot is still free, otherwise to the first free slot.
func put_back(rock: RockData, preferred_index: int) -> void:
	if preferred_index >= 0 and preferred_index < SLOT_COUNT and slots[preferred_index] == null:
		slots[preferred_index] = rock
		changed.emit()
	else:
		add_rock(rock)


func clear() -> void:
	slots.fill(null)
	changed.emit()
