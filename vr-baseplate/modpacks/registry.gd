extends RefCounted

# Stable, case-insensitive pack keys. New content is vanilla unless explicitly
# registered here or its offer declares a modpack.
const PACKS := {"casual mode": "Casual Mode", "community": "Community", "extreme difficulty": "Extreme Difficulty", "vanilla+": "Vanilla+", "vr+": "VR+"}
# One active solo run. Set only at Begin Game and cleared on run reset.
static var extreme := false
static var casual := false
const CASUAL_EXCLUDED := [&"more_trihs", &"bigger_trihs", &"barotrauma", &"minefield",
	&"defuse_kit", &"radar_tripmines", &"war_horse"]
const CONTENT := {&"hunger": "community", &"enhancing_thew": "vanilla+", &"war_horse": "vanilla+",
	&"high_pain_tolerance": "vr+", &"nano_fiber": "vr+"}

static func excluded(id: StringName) -> bool:
	return casual and id in CASUAL_EXCLUDED


static func normalize(name: String) -> String:
	return name.strip_edges().to_lower()

static func allows(id: StringName, enabled: Dictionary, declared: String = "") -> bool:
	if excluded(id):
		return false
	var pack := normalize(declared if not declared.is_empty() else String(CONTENT.get(id, "")))
	return pack.is_empty() or bool(enabled.get(pack, false))

static func filter_offers(offers: Array[Dictionary], enabled: Dictionary) -> Array[Dictionary]:
	return offers.filter(func(offer): return allows(offer.id, enabled, String(offer.get("modpack", ""))))

