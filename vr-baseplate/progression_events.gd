extends RefCounted

const Rules := preload("res://modpacks/registry.gd")

const TRIPMINES := 5
const MARTS := [6, 12, 18, 24, 30]
const ICE := 8
const GRINDRAILS := 10
const SEAMINES := 10
const HUSKS := [10, 25, 50, 75, 100]
const HEAVY_FLESH := 14
const STRONGER_FLESH := 28
const ICBMS := [16, 32]
const HIGHRISE := 18
const SPRINGERS := [20, 40]
const CURSE_SHOPS := 25
const ENEMY_SHOPS := 50

const NOTICES := [
	[[TRIPMINES], "#FF00FF", "You feel a sense of dread...", "Tripmines now appear."],
	[MARTS, "#00B4D8", "The humidity rises...", "Marts grow in size"],
	[[ICE], "#517DD4", "The air around you begins to freeze...", "Ice tiles can begin to appear."],
	[[GRINDRAILS], "#7D7D7D", "Steel fills the sky...", "Grindrails now appear."],
	[[SEAMINES], "#FF6900", "More familiar remnants make their way here...", "Seamines now appear."],
	[HUSKS, "#61009E", "The sound of footsteps echoes behind you...", "More Husks join the congaline."],
	[[HEAVY_FLESH], "#C80000", "A sickly sweet odor fills the air, the hivemind grows stronger...", "Flesh can now convert light flesh to heavy flesh."],
	[[STRONGER_FLESH], "#C80000", "A sickly sweet odor fills the air, the hivemind grows stronger...", "Flesh infection range and duration increase by 50%."],
	[ICBMS, "#78B922", "The sound of sirens blaring pierce your ears...", "More ICBMs now appear."],
	[[HIGHRISE], "#CB0000", "The smell of metal and smoke lingers...", "Highrise tiles can begin to appear."],
	[SPRINGERS, "#A8A8A8", "The ground beneath you rumbles...", "More Springers now appear."],
	[[CURSE_SHOPS], "#F30305", "The rules of this dimension grow more unstable...", "Curses appear more often."],
	[[ENEMY_SHOPS], "#9F242E", "Your body tenses up, the end is nearing...", "Enemies appear more often..."],
]


static func unlock(milestone: int) -> int:
	if Rules.casual and milestone == SEAMINES:
		return 15
	if Rules.extreme:
		match milestone:
			TRIPMINES, CURSE_SHOPS, ENEMY_SHOPS: return 3
			ICE: return 5
			HEAVY_FLESH: return 0
			STRONGER_FLESH: return 14
	return milestone


static func notices_at(level: int) -> Array[Array]:
	var notices: Array[Array] = []
	for notice in NOTICES:
		var levels: Array = notice[0]
		if levels.size() == 1:
			if Rules.casual and levels[0] in [TRIPMINES, CURSE_SHOPS]:
				continue
			levels = [unlock(levels[0])]
		if level in levels:
			notices.append(notice)
	return notices


static func milestones_reached(level: int, milestones: Array) -> int:
	var reached := 0
	for milestone: int in milestones:
		if level < milestone:
			break
		reached += 1
	return reached
