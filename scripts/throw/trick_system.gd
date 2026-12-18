class_name TrickSystem
extends Node
## Reads W/A/S/D while the human's rock is in the air and turns key sequences into tricks.
## A trick is a full match of a combo. When a longer combo could still follow, it waits briefly before counting.

const SEQUENCE_TIMEOUT := 0.6
const COMMIT_DELAY := 0.35
const KEYS := {
	&"move_forward": "W",
	&"move_left": "A",
	&"move_back": "S",
	&"move_right": "D",
}

var _active := false
var _result: ThrowResult
var _rock: RockData
var _style: ThrowStyle
var _playback: ThrowPlayback
var _hud: ThrowHud
var _sequence := ""
var _pending := {}
var _last_key_time := 0.0
var _hop_index := -1
var _performed: Array[String] = []


func begin(result: ThrowResult, rock: RockData, style: ThrowStyle, playback: ThrowPlayback, hud: ThrowHud) -> void:
	_result = result
	_rock = rock
	_style = style
	_playback = playback
	_hud = hud
	_sequence = ""
	_pending = {}
	_hop_index = -1
	_performed.clear()
	_active = true


func end() -> void:
	if not _active:
		return
	_commit_pending()
	_active = false
	_hud.set_key_echo("")


func _unhandled_input(event: InputEvent) -> void:
	if not _active:
		return
	for action: StringName in KEYS:
		if event.is_action_pressed(action):
			_on_key(KEYS[action])
			return


func _process(_delta: float) -> void:
	if not _active or not is_instance_valid(_playback):
		return
	var time := _playback.get_time()
	var hop := _hop_at(time)
	if hop != _hop_index:
		_commit_pending()
		_hop_index = hop
	if _sequence.is_empty():
		return
	var idle := time - _last_key_time
	if not _pending.is_empty() and idle >= COMMIT_DELAY:
		_commit_pending()
	elif idle >= SEQUENCE_TIMEOUT:
		_clear_sequence()


func _on_key(letter: String) -> void:
	var time := _playback.get_time()
	var hop := _hop_at(time)
	if hop < 0:
		return
	if hop != _hop_index:
		_commit_pending()
		_hop_index = hop
	_last_key_time = time

	var candidate := _sequence + letter
	if TrickLibrary.has_prefix(candidate):
		_sequence = candidate
	else:
		_commit_pending()
		_sequence = letter if TrickLibrary.has_prefix(letter) else ""
		_pending = {}

	var exact := TrickLibrary.find_exact(_sequence)
	if not exact.is_empty():
		_pending = exact
		if not TrickLibrary.has_longer(_sequence):
			_commit_pending()
			return
	_hud.set_key_echo(" ".join(_sequence.split()))


func _commit_pending() -> void:
	if not _pending.is_empty() and _hop_index >= 0:
		var hop := _result.hops[_hop_index]
		var points := TrickScoring.points(_pending, float(hop["duration"]), _performed, _rock, _style)
		var time := _playback.get_time()
		_result.add_trick(_pending["name"], _pending["inputs"], points, _hop_index, time)
		_performed.append(_pending["name"])
		_playback.play_trick_visual(TrickLibrary.index_of(_pending))
		_hud.show_trick("%s  +%d" % [_pending["name"], roundi(points)])
	_clear_sequence()


func _clear_sequence() -> void:
	_sequence = ""
	_pending = {}
	_hud.set_key_echo("")


## Index of the flight (between water contacts) happening at this time, or -1 when not airborne.
func _hop_at(time: float) -> int:
	for i in range(_result.hops.size()):
		var hop := _result.hops[i]
		if time >= float(hop["start"]) and time < float(hop["end"]):
			return i
	return -1
