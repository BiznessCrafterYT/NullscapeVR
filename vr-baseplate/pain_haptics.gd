extends RefCounted

const UPDATE_INTERVAL := 0.05
var causes: Array[StringName] = [&"", &""]
var ages := PackedFloat32Array([0.0, 0.0])
var injury_levels := PackedInt32Array([-1, -1])
var hunk_recovery_levels := PackedInt32Array([-1, -1])
var carry_to_restart := PackedByteArray([0, 0])
var pin := 0.0
var pulse_clock := 0.0
var last := PackedFloat32Array([0.0, 0.0])

func hand_lost(index: int, cause: StringName, level: int) -> void:
	causes[index] = cause
	ages[index] = 0.0
	injury_levels[index] = level
	if cause == &"hunk":
		hunk_recovery_levels[index] = level + 1
	pulse_clock = UPDATE_INTERVAL

func pin_started() -> void:
	pin = 0.25
	pulse_clock = UPDATE_INTERVAL

func pin_progress(progress: float) -> void:
	pin = lerpf(0.25, 0.5, progress) if progress < 1.0 else 0.0

func amplitude(index: int, level: int) -> float:
	var t := ages[index]
	var elapsed_levels := level - injury_levels[index]
	if elapsed_levels != 0:
		return 0.0
	match causes[index]:
		&"mart": return lerpf(0.5, 0.1, clampf(t / 0.75, 0.0, 1.0))
		&"baby": return lerpf(0.3, 0.75, t / 0.2) if t < 0.2 else lerpf(0.75, 0.0, clampf((t - 0.2) / 0.3, 0.0, 1.0))
		&"springer": return 1.0 if t < 0.25 else 0.0
		&"guardian": return 0.8 * (1.0 - clampf(t, 0.0, 1.0))
		&"guardian_beam", &"sigil": return 0.8 * (1.0 - clampf(t / 10.0, 0.0, 1.0))
		&"trih": return lerpf(1.0, 0.2, clampf(t / 10.0, 0.0, 1.0))
		&"hunk":
			if t < 1.0:
				return lerpf(0.6, 0.85, t)
			if t < 2.0:
				return 1.0
			return lerpf(1.0, 0.4, clampf((t - 2.0) / 4.0, 0.0, 1.0))
	return 0.0

func advance(delta: float, game) -> void:
	for i in 2:
		ages[i] += delta
	if game.tactilesensitive_mode == 2 or not game.in_level or game.level_starting or game.death_black_remaining > 0.0:
		stop_outputs(game)
		return
	if not game.get_viewport().use_xr:
		return
	pulse_clock += delta
	if pulse_clock < UPDATE_INTERVAL:
		return
	pulse_clock = 0.0
	var mode: int = game.tactilesensitive_mode
	var damping := 0.5 if game.shield_upgrade or game.traversal_upgrades.has(&"nano_fiber") else 1.0
	for i in 2:
		var injury := amplitude(i, game.level_number)
		var hunk_injury := injury if causes[i] == &"hunk" else 0.0
		var ordinary := injury if causes[i] != &"hunk" and mode == 0 else 0.0
		var recovery := 0.2 if mode == 0 and hunk_recovery_levels[i] == game.level_number else 0.0
		var hunk_strength := maxf(pin, hunk_injury) * (damping if mode == 1 else 1.0)
		var strength := maxf(ordinary * damping, maxf(hunk_strength, recovery))
		var controller: XRController3D = game.hands[i]
		if controller.get_is_active():
			if strength > 0.0 or last[i] > 0.0:
				controller.trigger_haptic_pulse("haptic", 0.0, strength, UPDATE_INTERVAL * 1.2, 0.0)
			last[i] = strength
		else:
			last[i] = 0.0

func stop_outputs(game) -> void:
	for i in 2:
		if last[i] > 0.0 and game.hands[i].get_is_active():
			game.hands[i].trigger_haptic_pulse("haptic", 0.0, 0.0, 0.01, 0.0)
		last[i] = 0.0

func leave_level(game) -> void:
	stop_outputs(game)
	pin = 0.0
	for i in 2:
		if game.level_number > hunk_recovery_levels[i]:
			hunk_recovery_levels[i] = -1
		if causes[i] != &"hunk" or game.level_number != injury_levels[i]:
			causes[i] = &""
			injury_levels[i] = -1
			ages[i] = 0.0

func reset(game) -> void:
	stop_outputs(game)
	pin = 0.0
	causes = [&"", &""]
	injury_levels.fill(-1)
	hunk_recovery_levels.fill(-1)
	ages.fill(0.0)


# Death during the injury level transfers the pending recovery to the
# first level of the next run, independently for each affected controller.
func on_death(game) -> void:
	stop_outputs(game)
	pin = 0.0
	for i in 2:
		if hunk_recovery_levels[i] == game.level_number + 1:
			carry_to_restart[i] = 1
		causes[i] = &""
		injury_levels[i] = -1
		ages[i] = 0.0
		hunk_recovery_levels[i] = -1


func restart_run(game) -> void:
	reset(game)
	for i in 2:
		if carry_to_restart[i] != 0:
			hunk_recovery_levels[i] = 1
		carry_to_restart[i] = 0


func retry_with_hope(game) -> void:
	for i in 2:
		if carry_to_restart[i] != 0:
			hunk_recovery_levels[i] = game.level_number
		carry_to_restart[i] = 0
