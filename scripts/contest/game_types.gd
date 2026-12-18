class_name GameTypes
extends RefCounted
## Shared enums and display text for phases and competition types.

enum Phase {
	MENU,
	ANNOUNCE,
	READY_SET_GO,
	PREP,
	STICKS,
	STICK_RESULTS,
	ROUND_INTRO,
	ROCK_SELECT,
	TURNS,
	ROUND_RESULTS,
	LEADERBOARD,
	FINAL_RESULTS,
}

enum ContestType {
	LONGEST_THROW,
	MOST_SKIPS,
	TRICKSHOT,
	TARGET_PRACTICE,
	MOVING_TARGET,
	RING_TOSS,
}

const CONTEST_NAMES := {
	ContestType.LONGEST_THROW: "LONGEST THROW",
	ContestType.MOST_SKIPS: "MOST SKIPS",
	ContestType.TRICKSHOT: "TRICKSHOT",
	ContestType.TARGET_PRACTICE: "TARGET PRACTICE",
	ContestType.MOVING_TARGET: "MOVING TARGET",
	ContestType.RING_TOSS: "RING TOSS",
}

const CONTEST_GOALS := {
	ContestType.LONGEST_THROW: "Throw your stone the farthest",
	ContestType.MOST_SKIPS: "Get the most bounces across the water",
	ContestType.TRICKSHOT: "Impress the judges with the coolest tricks",
	ContestType.TARGET_PRACTICE: "Land closest to the bullseye",
	ContestType.MOVING_TARGET: "Hit the moving target",
	ContestType.RING_TOSS: "Skip your stone through the rings. Smaller rings score more",
}


static func contest_name(contest_type: int) -> String:
	return CONTEST_NAMES.get(contest_type, "UNKNOWN")


static func contest_goal(contest_type: int) -> String:
	return CONTEST_GOALS.get(contest_type, "")
