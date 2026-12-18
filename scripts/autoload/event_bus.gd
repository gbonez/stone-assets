extends Node
## Signals only. Emitters and listeners live in other scripts.

@warning_ignore("unused_signal")
signal phase_changed(new_phase: int, old_phase: int)
@warning_ignore("unused_signal")
signal contest_configured(contest_type: int, round_count: int)
@warning_ignore("unused_signal")
signal prep_timer_tick(seconds_left: int)
@warning_ignore("unused_signal")
signal prep_ended
@warning_ignore("unused_signal")
signal sticks_ended
@warning_ignore("unused_signal")
signal rocks_granted(count: int)
@warning_ignore("unused_signal")
signal prompt_changed(text: String)
@warning_ignore("unused_signal")
signal ui_requested(kind: StringName)
@warning_ignore("unused_signal")
signal notice_requested(title: String, text: String)
@warning_ignore("unused_signal")
signal round_started(round_number: int, round_total: int)
@warning_ignore("unused_signal")
signal turn_started(player_index: int)
