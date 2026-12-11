extends RefCounted

const DURATION := 8
# Pool entries are offered only once their effects exist in the normal curse pool.
# The third Blueprint curse is pending its name and payout value.
const VALUES := {
	&"scattered_gihs": 300, &"more_trihs": 150, &"bigger_trihs": 200,
	&"barotrauma": 100, &"minefield": 100, &"run": 100, &"volatile_implosions": 150,
	&"beacon_mirage": 250, &"mighty_gong": 125, &"concussion": 150, &"concussive_blast": 150,
	&"beacon_imp": 200, &"big_baby": 200, &"problem_child": 150, &"baby_steps": 175,
	&"scorched_earth": 150, &"magic_missile": 150, &"incendiary_shrapnel": 150,
	&"husk_express": 200, &"springloaded": 200, &"airborne_flesh": 100, &"bloodier_meat": 225,
	&"shotgun": 200, &"smart_little_bird": 200, &"blade_carousel": 250,
	&"jumping_instruments": 200, &"alluring_arrangement": 200, &"deadly_melody": 300,
	&"leo": 150, &"sagittarius": 175, &"blueprint_cross_beams": 250, &"blueprint_efficient_coolant": 250,
}

var total_curse_value := 0
var active: Array[Dictionary] = []
var pending := false


# Integer division floors the positive payouts only after the final calculation.
@warning_ignore("integer_division")
func beacon_payout() -> int:
	return (600 + total_curse_value) / 15


@warning_ignore("integer_division")
func curse_payout(id: StringName) -> int:
	return int(VALUES[id]) * (600 + total_curse_value) / 1500


func choose(id: StringName, first_level: int, duration := DURATION) -> int:
	var payout := curse_payout(id)
	total_curse_value += VALUES[id]
	active.append({"id": id, "end_level": first_level + duration})
	return payout


func expire(level: int) -> void:
	active = active.filter(func(curse): return level < curse.end_level)


func active_count(id: StringName) -> int:
	var count := 0
	for curse in active:
		if curse.id == id:
			count += 1
	return count
