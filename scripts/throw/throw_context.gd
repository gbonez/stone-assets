class_name ThrowContext
extends RefCounted
## The round's targets, shared by the simulator, the CPU planner and the scoring code.

var moving_target: MovingTarget
## The moving target's clock at the moment of release, so the simulator can predict where it is mid-flight.
var release_clock := 0.0
var has_bullseye := false
var bullseye_center := Vector2.ZERO
var has_landing_spot := false
var landing_spot := Vector2.ZERO
## Ring Toss hoops (shared by every player; a collected ring stays collected).
var rings: Array[RingData] = []
## The node that draws the rings and keeps the clock their motion follows.
var ring_field: RingField
