extends RefCounted

const ANGLE := 15.0
const ROTATE_SECONDS := 0.2
const HOLD_SECONDS := 0.8
const CYCLE_SECONDS := ROTATE_SECONDS + HOLD_SECONDS

static func angle_at(elapsed: float, letter_index: int) -> float:
	# Stable independent starting signs, without changing between frames.
	var start := ANGLE if hash(letter_index) & 1 else -ANGLE
	var time := maxf(elapsed, 0.0)
	var cycle := floori(time / CYCLE_SECONDS)
	if cycle % 2 != 0:
		start = -start
	var progress := clampf(fposmod(time, CYCLE_SECONDS) / ROTATE_SECONDS, 0.0, 1.0)
	return lerpf(start, -start, progress)
