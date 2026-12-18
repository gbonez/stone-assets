class_name TrickScoring
extends RefCounted
## Points for one trick. A shorter flight (less airtime) is worth more, repeats are worth half.

const REFERENCE_AIRTIME := 0.9


static func points(trick: Dictionary, hop_duration: float, performed: Array, rock: RockData, style: ThrowStyle) -> float:
	var airtime_factor := clampf(REFERENCE_AIRTIME / maxf(hop_duration, 0.05), 0.75, 2.0)
	var repeat_factor := 0.5 if performed.has(trick["name"]) else 1.0
	var cool_factor := 0.8 + 0.5 * (rock.coolness / 100.0)
	return float(trick["base"]) * airtime_factor * repeat_factor * cool_factor * style.trick_mult
