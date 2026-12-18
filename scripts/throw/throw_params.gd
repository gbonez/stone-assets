class_name ThrowParams
extends RefCounted
## Everything the simulator needs about one release.

var origin := Vector3.ZERO
var direction := Vector3.FORWARD
## Yaw the thrower aimed at, before any aim error. Used to measure how straight the throw was.
var aim_yaw := 0.0
var speed := 0.0
var spin := 0.0
## Turn rate of the horizontal heading in radians per second (positive turns left). The curve of the throw.
var curve := 0.0
var release_quality := 0.0
var rock: RockData
var style: ThrowStyle
