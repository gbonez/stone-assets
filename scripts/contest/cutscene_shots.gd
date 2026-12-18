class_name CutsceneShots
extends RefCounted
## The camera moves for each cutscene. Shots are described in Cinematics.


## Visits each contestant in the row, left to right (Red, Blue, you, Green).
static func opening() -> Array:
	var shots: Array = []
	var seconds := [1.0, 1.1, 1.1, 1.1]
	var order := [1, 2, 0, 3]
	for i in range(order.size()):
		var spot: Vector2 = WorldShape.OPENING_SPOTS[order[i]]
		shots.append({
			"to": Vector3(spot.x - 1.2, 1.6, spot.y - 3.4),
			"look_to": Vector3(spot.x, 1.2, spot.y),
			"seconds": seconds[i],
		})
	return shots


## Shows the thing to aim at (or the open lake when there is nothing to aim at).
static func objective(contest_type: int, context: ThrowContext) -> Array:
	var slot: Vector2 = WorldShape.THROW_SLOTS[0]
	match contest_type:
		GameTypes.ContestType.TARGET_PRACTICE:
			var focus := Vector3(context.bullseye_center.x, 0.0, context.bullseye_center.y)
			return [
				{"to": focus + Vector3(0.0, 9.0, 14.0), "look_to": focus, "seconds": 2.4},
				{"to": focus + Vector3(6.0, 7.0, 11.0), "look_to": focus, "seconds": 1.8},
			]
		GameTypes.ContestType.MOVING_TARGET:
			return [{"follow": context.moving_target, "offset": Vector3(0.0, 6.0, 12.0), "seconds": 4.2}]
		GameTypes.ContestType.TRICKSHOT:
			return [
				{"to": Vector3(5.5, 1.9, 9.5), "look_to": Vector3(8.0, 1.6, 4.5), "seconds": 1.8},
				{"to": Vector3(15.5, 1.9, 9.5), "look_to": Vector3(13.0, 1.6, 4.5), "seconds": 2.2},
			]
	return [
		{"to": Vector3(0.0, 9.0, -2.0), "look_to": Vector3(0.0, 0.0, -50.0), "seconds": 2.2},
		{"to": Vector3(0.0, 12.0, -25.0), "look_to": Vector3(0.0, 0.0, -80.0), "seconds": 2.2},
	]


## Circles a contestant in front of them. on_celebrate runs when the orbit starts.
static func winner(center: Vector3, radius: float, orbit_seconds: float, on_celebrate: Callable) -> Array:
	var look := center + Vector3(0.0, 1.2, 0.0)
	return [
		{"to": Cinematics.orbit_point(center, radius, 1.8, 2.6), "look_to": look, "seconds": 0.9},
		{
			"orbit": {"center": center, "radius": radius, "height": 1.8, "from": 2.6, "to": 3.7, "look_height": 1.2},
			"seconds": orbit_seconds,
			"on_start": on_celebrate,
		},
	]


## The judges' row: the camera arrives, then the cards go up, then the score is announced.
static func judging(on_cards_up: Callable, on_score: Callable) -> Array:
	var camera_position := Vector3(10.5, 1.7, 10.0)
	var look := Vector3(10.5, 0.7, 4.5)
	return [
		{"to": camera_position, "look_to": look, "seconds": 0.9},
		{"to": camera_position, "look_to": look, "seconds": 1.9, "on_start": on_cards_up},
		{"to": camera_position, "look_to": look, "seconds": 2.6, "on_start": on_score},
	]
