extends Node3D

const PLATE_HALF_SIZE:= 10.0
const LEVEL:= preload("res://level.tscn")
const INTERMISSION_SHOP:= preload("res://intermission_shop.gd")
const MEDAL := preload("res://medal.gd")
const MEDAL_CURSES := preload("res://medal_curses.gd")
const MEDAL_ICON := preload("res://icons/Medal.jpg")
var medal_equipped := false
var medal: MEDAL
var medal_curses := MEDAL_CURSES.new()
var medal_buttons := PackedInt32Array([0, 0])
var previous_medal_hands := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
const CHANCE_ALTAR:= preload("res://chance_altar.gd")
const FLESH_MIN_LEVEL:= 5
const SPRINGER_JUMP_SPEED_SCALE:= 1.75
const SPRINGER_JUMP_COOLDOWN_SCALE:= 0.5
const SHIELD_COLORS:= [Color.CYAN, Color("#be62ff"), Color.GREEN, Color.YELLOW, Color.WHITE]
var altar_button_held:= false
const DUALITY := preload("res://duality_altar.gd")
const HOARDING_ENEMIES := [&"bell", &"flesh", &"telefragger", &"husk", &"operator", &"kolona",
	&"cadence", &"guardian", &"sigil", &"baby", &"icbm", &"springer", &"mart"]
const HOARDING_STACKS := [&"bigger_trihs", &"jackpot", &"volatile_implosions", &"big_baby",
	&"baby_steps", &"bigger_blast", &"bigger_marts", &"bloodier_meat", &"horse_skipping", &"leo"]
const ENEMY_CURSES := {
	&"scrapmaw": [&"efficient_coolant", &"supersonic_lasers", &"cross_beams"],
	&"bell": [&"more_ringing", &"concussion", &"mighty_gong", &"concussive_blast", &"resonating_shockwaves", &"alluring_arrangement"],
	&"flesh": [&"bloodier_meat", &"airborne_flesh"],
	&"telefragger": [&"ambush", &"accurate_telefragger"],
	&"husk": [&"closer_husk", &"further_husk", &"taller_husk", &"husk_express"],
	&"operator": [&"malfunction"],
	&"kolona": [&"lost_embers"],
	&"cadence": [&"jumping_instruments", &"alluring_arrangement", &"encore"],
	&"guardian": [&"shotgun", &"camouflage"],
	&"sigil": [&"leo", &"sagittarius"],
	&"baby": [&"problem_child", &"big_baby", &"baby_steps"],
	&"icbm": [&"bigger_blast", &"scorched_earth", &"incendiary_shrapnel", &"magic_missile"],
	&"springer": [&"springloaded", &"horse_skipping", &"seahorse", &"jumping_instruments", &"resonating_shockwaves", &"airborne_flesh"],
	&"mart": [&"red_marts", &"bigger_marts", &"beacon_mart"],
}
const MAX_DELUSIONS := 3
const CONFLICTING_DELUSIONS := [&"gambling", &"dependance", &"burnout"]
const DELUSIONS := {
	&"corrosion": ["Corrosion", "Fanny Pack tiles start at 4× value and fade to normal over 40s · Tiles last 10s longer · 20% faster collapse from the center out", preload("res://delusions/corrosion.png")],
	&"conceit": ["Conceit", "+1 stackable upgrades · Rerolls permanent enemies and normal curses", preload("res://delusions/conceit.png")],
	&"arrogance": ["Arrogance", "+1 stackable upgrades · Pairs of temporary enemies become permanent", preload("res://delusions/arrogance.png")],
	&"assurance": ["Assurance", "Extra rerolls · Double future reroll gains · Permanent ??? every 8 levels", preload("res://delusions/assurance.png")],
	&"burnout": ["Burnout", "+2 altar slots · Altar activations roll temporary effects", preload("res://delusions/burnout.png")],
	&"perseverance": ["Perseverance", "More Medal rewards · Longer temporary curses · Weaker while carrying the Medal", preload("res://delusions/perseverance.png")],
	&"greed": ["Greed", "More Purgatory yield and stronger enemies · No Delay", preload("res://delusions/greed.png")],
	&"gambling": ["Gambling", "Chance also activates another altar", preload("res://delusions/gambling.png")],
	&"dependance": ["Dependance", "Stronger Protection after 20% of Gihs · Shield upgrade disabled", preload("res://delusions/dependance.png")],
	&"desire": ["Desire", "", preload("res://delusions/desire.png")],
	&"hope": ["Hope", "Gain an extra life · Permanent", preload("res://delusions/hope.png")],
	&"vandalism": ["Vandalism", "Large Passage biome · Guardians always enraged", preload("res://delusions/vandalism.png")],
	&"overconfidence": ["Overconfidence", "Temporary curses become permanent · +0.3× yield each", preload("res://delusions/overconfidence.png")],
	&"ignorance": ["Ignorance", "Shorter temporary curses · Stronger Altar of Curses", preload("res://delusions/ignorance.png")],
	&"hoarding": ["Hoarding", "More enemies and curse stacks · Yield for cursed enemies", preload("res://delusions/hoarding.png")],
}
var hope_lives := 0
var casual_life_milestones := 0
var conceit_pending := false
var temporary_enemy_counts := {}
var assurance_milestones := 0
var burnout_effects := [0, 0, 0, 0, 0]
var burnout_movement := 1.0
const BURNOUT_LABELS := ["+30% movement speed while on Fire", "−10% movement speed while infected with Flesh",
	"Lower Gravity", "Higher Gravity", "+20% debuff duration"]
var desire_curses_pending := 0
var overconfidence_conversions := 0
var hoarding_yield_applied := 0.0
var mania_active: Array[StringName] = []
var owned_delusions: Array[StringName] = []
var duality_pending: StringName = &""
var duality_next_level := DUALITY.FIRST_LEVEL
var duality_activated_level := 0
const PROTECTION := preload("res://protection_altar.gd")
const REROLL_ALTAR := preload("res://reroll_altar.gd")
const PERFECTION := preload("res://perfection_altar.gd")
const WISHES := preload("res://wishes_altar.gd")
const CHAOS := preload("res://chaos_altar.gd")
const PASSAGE := preload("res://passage_altar.gd")
const ECHO := preload("res://echo_altar.gd")
const CURSES := preload("res://curses_altar.gd")
var previous_altar: StringName = &""
const PURGATORY := preload("res://purgatory_altar.gd")
const PURIFICATION := preload("res://purification_altar.gd")
const PURIFICATION_HARD_CAPS := {&"operator": 1, &"cadence": 1, &"kolona": 1, &"sigil": 2, &"scrapmaw": 1, &"void_icbm": 1}
var purification_blocked_through := 0
var purification_pending := false
var purification_wished := false
var permanent_curses := {}
var purgatory_blocked_through := 0
var nearby_altar: CHANCE_ALTAR
const PROGRESSION := preload("res://progression_events.gd")
var altar_popup: Label3D
var progression_detail: Label3D
var progression_notices: Array[Array] = []
var progression_time := 0.0
var intermission_waiting_for_notices: Variant = null
const ALTAR_POPUP_SECONDS:= 6.0
var altar_result_time:= 0.0
const GREATER_CURSE_ICONS := {
	&"one_less_choice": preload("res://icons/One_Less_Choice.png"),
	&"mania": preload("res://icons/Mania.png"),
	&"trap_card": preload("res://icons/Trap_Card.png"),
	&"void_implosions": preload("res://icons/Void_Implosions.png"),
}
var greater_owned := {}
var barrier_stacks := 0
var barrier_hits := 0
var shield_upgrade := false
var temporary_backup := {}
var altar_curse_rewards: Array[Dictionary] = []
var temporary_curse_bar := Label3D.new()
var normal_stacks := {}
var savory_since := -1
var spawn_center := Vector3.ZERO
var spawn_angle := 0.0
var spawn_pad: StaticBody3D
var pad_idle := 0.0
var last_pose := PackedVector3Array()
const VOID_FIELDS := preload("res://void_implosions.gd")
const INSANITY := preload("res://insanity.gd")
const TRAVERSAL := preload("res://traversal_objects.gd")
const GRINDRAILS := preload("res://grindrails.gd")
var grindrails: GRINDRAILS
const RADAR := preload("res://radar.gd")
var radar: RADAR
const HAND_LOSS_FX := preload("res://hand_loss_fx.gd")
const SPECIALTY_MAGNETS := [&"aggro_magnet", &"debuff_magnet"]
const SHIELD_BUFF_UPGRADES := {&"panic_necklace": &"fleeting_fate", &"fleeting_fate": &"panic_necklace"}
const SHIELD_BUFF_SECONDS := 40.0
const DEFUSE_KIT_MAX_STACKS := 3
const STACKED_UPGRADES := {
	&"defuse_kit": {"title": "Defuse Kit", "detail": "+20% chance to defuse touched Tripmines per stack · up to 60%", "minimum": 5, "prices": [30, 30, 30], "icon": preload("res://icons/DefuseKit.png")},
	&"gih_idol": {"title": "Gih Idol", "detail": "1% per stack to collect 10 nearby Gihs · Guaranteed after 100 when possible", "minimum": 20, "prices": [3000, 6000, 9000, 12000, 15000], "icon": preload("res://icons/GihIdol.png")},
	&"magnified_levels": {"title": "Magnified Levels", "detail": "Divides the generated route size by 1.1, 1.2, or 1.3", "minimum": 30, "prices": [2000, 5000, 12500], "icon": preload("res://icons/MagnifiedLevels.png")},
}
var stacked_upgrades := {}
var gih_idol_pity := {"remaining": 100}
var void_shields := 0
const WAR_HORSE_RANGE := 20.0
const TRAVERSAL_UPGRADES := {
	&"propeller_hat": {"title": "Propeller Hat", "detail": "Double jump while Bonked · Uses all jumps · Bell and Springer waves restore jumps and Booster boosts", "minimum": 15, "cost": 650, "icon": preload("res://icons/PropellerHat.png")},
	&"war_horse": {"title": "War Horse", "detail": "Springers target and detonate nearby Tripmines every second jump · Requires Birthday Pony", "minimum": 23, "cost": 10000, "icon": preload("res://icons/WarHorse.png")},
	&"soul_tracers": {"title": "Soul Tracers", "detail": "+0.3× Golden Gift yield for the level each time you lose a Shield", "minimum": 12, "cost": 800, "icon": preload("res://icons/SoulTracers.png")},
	&"spring_step": {"title": "Spring Step", "detail": "Grip + trigger redirects jumps at 1 m · Ground redirects extend both hands and body 1 m down for Gihs until landing", "minimum": 8, "cost": 799, "icon": preload("res://icons/SpringStep.png")},
	&"drowned_aegis": {"title": "Drowned Ægis", "detail": "Guarantees Protection · Its bubble also grants a Void Shield", "minimum": 20, "cost": 5499, "icon": preload("res://icons/DrownedAegis.png")},
	&"jet_boosters": {"title": "Jet Boosters", "detail": "Stops horizontal momentum before a double jump", "minimum": 25, "cost": 6000, "icon": preload("res://icons/JetBoosters.png")},
	&"panic_necklace": {"title": "Panic Necklace", "detail": "Last shield break grants Panic for 40 s and 4 s of invincibility", "minimum": 15, "cost": 2250, "icon": preload("res://icons/PanicNecklace.png")},
	&"fleeting_fate": {"title": "Fleeting Fate", "detail": "Collapse grants Confidence for 40 s", "minimum": 18, "cost": 2250, "icon": preload("res://icons/FleetingFate.png")},
	&"aggro_magnet": {"title": "Aggro Magnet", "detail": "+0.028 m Gih range per enemy targeting you · up to +0.28 m", "minimum": 15, "cost": 2500, "icon": preload("res://icons/AggroMagnet.png")},
	&"debuff_magnet": {"title": "Debuff Magnet", "detail": "+0.07 m Gih range with a debuff · doubles per extra debuff", "minimum": 15, "cost": 2500, "icon": preload("res://icons/DebuffMagnet.png")},
	&"birthday_pony": {"title": "Birthday Pony", "detail": "Springers collect Gihs they land on", "minimum": 10, "cost": 300, "icon": preload("res://icons/BirthdayPony.png")},
	&"more_altars": {"title": "More Altars", "detail": "+1 Altar slot per level", "minimum": 10, "cost": 450, "icon": preload("res://icons/MoreAltars.png")},
	&"altar_boons": {"title": "Altar Boons", "detail": "Paycheck pays +20% per Altar used this level", "minimum": 8, "cost": 525, "icon": preload("res://icons/AltarBoons.png")},
	&"advanced_gravity_coil": {"title": "Advanced Gravity Coil", "detail": "Hold a trigger with its hand above your head for 25% less gravity", "minimum": 8, "cost": 600, "icon": preload("res://icons/AdvancedGravityCoil.png")},
	&"star_marts": {"title": "Star Marts", "detail": "Touch a Star Mart for +25% movement strength, +0.56 m Gih range and debuff immunity for 25 s", "minimum": 8, "cost": 300, "icon": preload("res://icons/StarMarts.png")},
	&"high_pain_tolerance": {"title": "High Pain Tolerance", "detail": "Survive certain hand hits by losing the hand for the level", "minimum": 8, "cost": 225},
	&"nano_fiber": {"title": "Nano-Fiber", "detail": "Each shield protects your body and each hand separately · Pain haptics reduced by 50%", "minimum": 28, "cost": 11000},
	&"radar": {"title": "Radar", "detail": "Highlights Gihs within 8 m", "cost": 125},
	&"radar_enemies": {"title": "Radar Module: Enemies", "detail": "Marks trackable enemies", "cost": 150},
	&"radar_altars": {"title": "Radar Module: Altars", "detail": "Pulses available Altars every 12 s", "cost": 250},
	&"radar_tripmines": {"title": "Radar Module: Tripmines", "detail": "Marks Trihs through walls", "cost": 300},
	&"radar_instruments": {"title": "Radar Module: Instruments", "detail": "Marks Cadence’s instruments every 12 s", "minimum": 15, "cost": 750},
	&"helmet": {"title": "Helmet", "detail": "Redirects Bonk upward · Quick Drop clears Bonk", "minimum": 8, "cost": 325, "icon": preload("res://icons/Helmet.png")},
	&"ice_skates": {"title": "Ice Skates", "detail": "Full pushes on ice · slide to a stop in 1 second", "minimum": 8, "cost": 325},
	&"larger_grapple_points": {"title": "Larger Grapple Points", "detail": "Grapple Points are 25% bigger", "minimum": 13, "cost": 300, "icon": preload("res://icons/LargerGrapplePoints.png")},
	&"grapple_point": {"title": "Grapple Points", "detail": "Touch to launch 12 m up · steer up to 30°", "icon": preload("res://icons/GrapplePoints.png")},
	&"tria_orb": {"title": "Tria Orbs", "detail": "Grip inside an orb to make temporary solid ground", "icon": preload("res://icons/TriaOrbs.png")},
	&"better_jump_pads": {"title": "Better Jump Pads", "detail": "Traversal objects spawn more often and farther apart", "icon": preload("res://icons/BetterJumpPads.png")},
}
var traversal_upgrades := {}
var traversal: TRAVERSAL
var tria_regrab_blocked := [false, false]
const BOOST_VIEW_PEAK := 0.15
const BOOST_VIEW_LENGTH := 1.5
const BOOST_FOV_DELTA := -2.0
var boost_view_time := BOOST_VIEW_LENGTH
var boost_lines_hidden := false
var boost_clear_time := BOOST_VIEW_PEAK
var boost_clear_fov := 0.0
var boost_clear_lines := 0.0
var seamine_bonk_pending := false
var insanity: INSANITY
var last_mirage := -1
const NEGATIVE_CHANCE_EFFECTS := [&"yield_minus", &"all_flesh", &"martpocalypse", &"random_enemies", &"mart_and_springer", &"its_here", &"less_jump_pads", &"more_seamines"]
var fields: VOID_FIELDS
const NORMAL_STATE := [&"normal_stacks",&"savory_since",&"husk_curses",&"more_trihs",&"bigger_trihs",&"more_ringing",&"mighty_gong",&"concussion_curse",&"lower_gravity",&"higher_gravity",&"odds_curse",&"jackpot_curse"]
var shields:= 0
var hand_shields := [0, 0]
var hand_shield_invincibility := [0.0, 0.0]
var level_start_golden_gihs := 0
var wish_charges := 0
var wishes_available_next_level := false
var wishes_activated := false
var wishes_blocked_through := 0
var free_reroll_shops := 0
var perfection_uses := 0
var perfection_skip_pending := false
var perfection_curses_pending := false
var perfection_extra_enemies := 0
var perfection_discount_level := 0
var skipped_progression_notices: Array[Array] = []
const SPIRIT := preload("res://spirit/spirit.gd")
var spirit := SPIRIT.new()
var shield_invincibility:= 0.0
var shield_shells: Array[MeshInstance3D] = []
var shield_material:= StandardMaterial3D.new()
var mart_altar_speed := 1.0
const OPERATOR:= preload("res://operator/encounter.gd")
const KOLONA := preload("res://kolona/encounter.gd")
var kolona: KOLONA
var wings_active := false
const OPERATOR_MIN_LEVEL:= 5
const OPERATOR_DEATH_SECONDS:= 0.5
const OPERATOR_BUTTONS:= [&"trigger_click", &"grip_click", &"primary_click", &"secondary_click", 
	&"menu_button", &"select_button", &"ax_button", &"by_button"]
var operator_encounter: OPERATOR
var operator_death:= false
var malfunction:= false
var photosensitivity_mode:= false
var tactilesensitive_mode := 0 # 0 Off, 1 On, 2 Super On
const MODPACKS := preload("res://modpacks/registry.gd")
var selected_modpacks := {}
var active_modpacks := {}
var run_start_pending := true
var tactile_warning_seen := false
var tactile_warning_pending := false
var tactile_warning_selected := false
var tactile_warning_remaining := 0.0
var tactile_warning_direction := 1
var tactile_warning_label: Label3D
const TACTILE_WARNING := "Warning: The Hunk will still have haptic feedback, as it’s an extremely powerful entity. You can turn Tactilesensitive Mode \"Super On\" to disable even The Hunk, however this is not recommended as The Hunk is supposed to be STRONG BUFF ANGY DUDE."
const PAIN_HAPTICS := preload("res://pain_haptics.gd")
var pain_haptics := PAIN_HAPTICS.new()
var operator_transition_seconds:= OPERATOR_DEATH_SECONDS

const FLESH:= preload("res://flesh/enemy.gd")
const INFECTION:= preload("res://flesh/infection.gd")
var flesh_enemies: Array[FLESH] = []
var infection: INFECTION
const TELEFRAGGER:= preload("res://telefragger.gd")
const MART:= preload("res://mart_enemy.gd")
const STAR_MART := preload("res://mart/star_mart.gd")
var star_mart: STAR_MART
var star_mart_respawn := 0.0
var star_mart_buff := 0.0
var panic_remaining := 0.0
var body_panic_remaining := 0.0
var hand_panic_remaining := [0.0, 0.0]
var confidence_remaining := 0.0
var altars_used_this_level := 0
const BEACON_MART := preload("res://mart/beacon/enemy.gd")
const RED_MART := preload("res://mart/red/enemy.gd")
var red_marts: Array[RED_MART] = []
const VOID_MART := preload("res://mart/voidbound/enemy.gd")
var voidbound_mart: VOID_MART
const HUNGER_PICKUP := preload("res://mart/voidbound/pickup_effect.gd")
var hunger_player := preload("res://mart/voidbound/player_effect.gd").new()
var hunger_red_serial := 0
var hunger_removed_red: Array[int] = []
var hunger_removed_objects: Array[int] = []
var hunger_removed_rails: Array[int] = []
const GUARDIAN := preload("res://guardian/enemy.gd")
var guardians: Array[GUARDIAN] = []
var guardian_enraged := false
var enhanced_greed_used := false
const SCRAPMAW := preload("res://scrapmaw/encounter.gd")
var scrapmaw: SCRAPMAW
const SIGIL := preload("res://sigil/enemy.gd")
var sigils: Array[SIGIL] = []
const BABY := preload("res://baby/enemy.gd")
var babies: Array[BABY] = []
const VOID_ICBM := preload("res://voidbound/icbm/enemy.gd")
var void_icbm: VOID_ICBM
const ICBM := preload("res://icbm/enemy.gd")
var icbms: Array[ICBM] = []
const SPRINGER := preload("res://springer/enemy.gd")
var springers: Array[SPRINGER] = []
var springer_spots := {}
var check_spawn_hands := false
var spawn_surface_y := 0.0
var springer_jump_speed := 1.0
var springer_idle_multiplier := 1.0
var airborne_ability_used := false
const CADENCE := preload("res://cadence/enemy.gd")
var cadences: Array[CADENCE] = []
var cadence_locations := {}
const BELL:= preload("res://bell_enemy.gd")
const INITIAL_GOLDEN_MULTIPLIER:= 1
const HAND_SIZE:= Vector3.ONE * 0.1
const SIZE_STEPS := [0.05, 0.10, 0.15, 0.20, 0.25, 0.50, 0.75, 1.00, 1.25, 1.50, 1.75, 2.00, 2.50, 3.00, 3.50, 4.00, 4.50, 5.00]
const SIZE_MENU_ROW := 14
const SIZE_PROBES := preload("res://gorilla/size_probes.gd")
var size_index := 7
var player_size := 1.0
var calibrated_body_depth := 0.55
var base_camera_near := 0.05
var size_blocked := false
var body_depth:= 0.55
var calibration_time:= 0.0
var reach_integral:= 0.0

@onready var port = $Rig
@onready var base_jump_multiplier: float = port.jump_multiplier
@onready var base_max_jump_speed: float = port.max_jump_speed
@onready var rig: CharacterBody3D = $Rig / Player
@onready var tracking_origin: XROrigin3D = $Rig / Player / XROrigin3D
@onready var head: XRCamera3D = $Rig / Player / XROrigin3D / Head
@onready var normal_head_fov: float = head.fov
@onready var hands: Array[XRController3D] = [tracking_origin.get_node("LeftHand"), tracking_origin.get_node("RightHand")]
@onready var hand_visuals: Array[MeshInstance3D] = [
	$Rig / LeftHandFollower / CollisionShape3D / MeshInstance3D, 
	$Rig / RightHandFollower / CollisionShape3D / MeshInstance3D]
var xr: OpenXRInterface
var a_held:= false
var b_held:= false
var aimed_boost_held:= false
var cleanse_cooldown:= 0.0
const CLEANSE_COOLDOWN:= 30.0
const HOURGLASS_CLEANSE_COOLDOWN:= 15.0
var double_jump_purchase_level:= -1
const FLIGHT_SECONDS_PER_WING := 1.5
const FLIGHT_UPGRADES := [&"quixotic_wing", &"transient_pennon"]
const BOOSTER_UPGRADES:= {
	&"quixotic_wing": {"title": "Quixotic Wing", "level": 30, "cost": 25000, "detail": "+1.5 s Flight · Hold both triggers to fly", "icon": preload("res://icons/FlightWing.png")},
	&"transient_pennon": {"title": "Transient Pennon", "level": 30, "cost": 25000, "detail": "+1.5 s Flight · Hold both triggers to fly", "icon": preload("res://icons/TransientPennon.png")},
	&"matrix_tetrahedron": {"title": "Matrix Tetrahedron", "level": 15, "cost": 2000, "detail": "No effect yet"}, 
	&"enhancing_thew": {"title": "Enhancing Thew", "level": 23, "cost": 2250, "detail": "Hold boost to charge for up to 1.20 s"}, 
	&"grace_wings": {"title": "Grace Wings", "level": 8, "cost": 200, "detail": "Hold both sticks tilted to steer with your headset"}, 
	&"double_jump": {"title": "Double Jump", "level": 5, "cost": 150, "detail": "Grip in midair to create a moving surface"}, 
	&"pocket_bell": {"title": "Pocket Bell", "level": 5, "cost": 300, "detail": "+1 air jump", "requires_bell": true}, 
	&"ninja_belt": {"title": "Ninja Belt", "level": 13, "cost": 500, "detail": "Quick Drop cleanses debuffs · 30 s cooldown"}, 
	&"shark_tail": {"title": "Shark Tail", "level": 15, "cost": 1000, "detail": "Y aims your boost in 3D"}, 
	&"miniature_hourglass": {"title": "Miniature Hourglass", "level": 20, "cost": 3000, "detail": "Spend remaining air jumps for a second boost"}, 
}
var booster_upgrades:= {}
var height_calibrated:= false
var geometry: Node3D
const ENEMY_CAP:= 4
const RANDOM_ENEMY_CAP:= 45
const HUSK:= preload("res://husk/trail.gd")
var husk: HUSK
const HUNK := preload("res://husk/hunk.gd")
var hunk: HUNK
var husk_curses:= {}
var enemy_counts:= {&"bell": 0, &"mart": 0, &"telefragger": 0, &"flesh": 0, &"husk": 0, &"operator": 0, &"kolona": 0, &"cadence": 0, &"springer": 0, &"icbm": 0, &"baby": 0, &"guardian": 0, &"void_baby": 0, &"void_icbm": 0, &"void_guardian": 0, &"sigil": 0, &"scrapmaw": 0, &"random": 0}
var more_ringing:= false
var mighty_gong:= false
const CONCUSSION_SECONDS:= 7.0
var concussion_curse:= false
var concussion_remaining:= 0.0
var concussion_duration := CONCUSSION_SECONDS
var concussion_stars: MeshInstance3D
var concussion_material: ShaderMaterial
var odds_curse: Dictionary = {}
var chaos_pending: StringName = &""
var infinite_gihconomy := false
const DEBUG_ALTARS := ["None", "Chance", "Purgatory", "Echo", "Chaos", "Protection", "Duality", "Passage", "Curses", "Purification", "Reroll", "Wishes"]
var debug_altar := 0
var debug_level := 1
const DEBUG_GRID := preload("res://debug_menu.gd")
var debug_grid: DEBUG_GRID
var debug_edits: Array[Dictionary] = []
const PYLON_MIN_LEVEL := 8
var queued_events := {}
var level_events := {}
const BLOSSOM := &"blossom"
const BLOSSOM_ICON := preload("res://icons/Blossom.png")
var boss_level := -1
var pyloned_levels := 0
var last_pyloned_level := -1
const CELESTIAL_PRESENTATION := preload("res://celestial/presentation.gd")
var celestial: CELESTIAL_PRESENTATION
var celestial_presented_pylons := 0
var event_delay := 0.0
var debug_maw_only := false
var debug_temporary_enemies: Array[Dictionary] = []
var debug_temporary_curses: Array[Dictionary] = []
const GRACE_WINGS_ACCELERATION := 15.0
const AIR_STRAFE_ACCELERATION := 1.5
var forced_altar := ""
var jackpot_curse:= false
var more_trihs:= 0
var bigger_trihs:= false
var lower_gravity:= false
var higher_gravity:= false
var telefraggers: Array[TELEFRAGGER] = []
var marts: Array[MART] = []
var water_gravity_remaining := 0.0
var water_gravity_multiplier := 1.0
var arms_up:= false
const FIRE_HAZARDS := preload("res://fire_hazards.gd")
var fire_hazards: FIRE_HAZARDS
var fire_status := preload("res://fire_status.gd").new()
enum AirBrake { IDLE, BRAKING, RECOVERING }
var air_brake := AirBrake.IDLE
var previous_strafe_velocity := Vector2.INF
var air_strafe_speed_limit := 0.0
var just_raised:= false
var overtuned_bells:= 0
var hazard_overtuned_remaining := 0.0
var view_effect:= preload("res://view_effect.gd").new()
var redwash:= 0.0
var redwash_target:= 0.0
var redwash_start:= 0.0
var redwash_elapsed:= 0.2
const BELL_RAGDOLL_SECONDS:= 0.75
const DEATH_BLACK_SECONDS:= 1.0
var death_black_remaining:= 0.0
var death_fade_duration:= 0.25
var death_fade_in_elapsed:= 0.0
var death_fade_out_remaining:= 0.0
var level_starting:= false
var bell_death_elapsed:= -1.0
var death_quad: MeshInstance3D
var bell_ring_strength:= 0.0
var bell_ring_fade: Tween
var bells: Array[BELL] = []
var joined_bells_spawned := 0
var desktop_preview:= false
var intermission_shop: Node3D
var level_selections: Dictionary = {}
var in_level:= false
var level_number:= 1
var first_level_tiles:= randi_range(5, 7)
@export_range(0.0, 10.0, 0.05, "or_greater") var collection_radius:= 1.0
const TILE_GROWTH_TRANSITION_LEVEL := 20
const TILE_GROWTH_RETENTION := 0.88
const MIN_ROUTE_TILE_GROWTH := 6.0
var next_tile_budget := float(first_level_tiles)
var generated_route_tile_count := 0
var paycheck_stacks:= 1
var business_stacks:= 0
const MOVEMENT_UPGRADES:= {
	&"weight_band": {"title": "Weight Band", "cost": 80, "cap": 3, "level": 1, "bonus": 5},
	&"adrenaline": {"title": "Adrenaline", "cost": 50, "cap": 1, "level": 1, "bonus": 10},
	&"tough_glove": {"title": "Tough Glove", "cost": 1250, "cap": 1, "level": 15, "bonus": 25},
}
var movement_upgrade_stacks: Dictionary = {}
var gift_magnet_stacks:= 0
var fanny_pack_equipped := false
var rerolls:= {&"enemy": 2, &"curse": 3, &"greater": 0}
var alternate_colors:= false
var menu_held:= false
var menu_axis_held:= 0
var menu_row:= 0
var classes_open:= false
const MENU_CLASSES := ["Booster", "Prisoner", "Spirit", "Diver"]
const PRISONER_DESCRIPTIONS := {
	&"double_jump": "You think you get to jump twice?",
	&"pocket_bell": "The Bell's chimes have faded due to your actions.",
	&"grace_wings": "The wings have been torn by your sins.",
	&"advanced_gravity_coil": "Your actions are weighing you down.",
	&"helmet": "Why? What do you gain from this?",
	&"barrier": "You can't hide from your failures.",
	&"ninja_belt": "There is nothing for you to gain.",
	&"propeller_hat": "There is... What? Why are you even trying this?",
}
const PRISONER_RED_DESCRIPTIONS := {
	&"shark_tail": "You're the prey of this food chain.",
	&"gift_magnet": "It's meaningless to repel yourself from those you wronged.",
	&"shield": "Your actions have consequences.",
	&"matrix_tetrahedron": "Nothing.",
	&"aggro_magnet": "Your arrogance is repulsive.",
	&"debuff_magnet": "You must live with your sins.",
	&"miniature_hourglass": "Time will not heal the wounds of those affected by your heinous actions.",
	&"jet_boosters": "There is no point in trying to run from your past.",
	&"quixotic_wing": "You are forgotten. Give up.",
	&"transient_pennon": "Everything you try is futile.",
}
const PLAYER_SETTINGS := "user://player_settings.cfg"
var class_cursor:= 0
var selected_class:= "Booster"
var prisoner: bool:
	get: return selected_class == "Prisoner"
var menu_panel: Label3D
var menu_list := Node3D.new()
var menu_labels: Array[Label3D] = []
var menu_center := 2.0
var menu_target := 2
var menu_scroll: Tween
var menu_rows: Array[String] = []
var warning_index := -1
var update_prompt := preload("res://update_check.gd").new()
var golden_gihs:= 0
var golden_multiplier:= float(INITIAL_GOLDEN_MULTIPLIER)
var golden_remainder:= 0.0
var wrist_anchors: Array[Node3D] = [Node3D.new(), Node3D.new()]
var jump_strip := Node3D.new()
var jump_bars: Array[MeshInstance3D] = []
var jump_bar_count := 0
var flight_bar: MeshInstance3D
var gih_wrist:= Label3D.new()


var online := preload("res://online/session.gd").new()

func _ready() -> void :
	XRServer.world_scale = 1.0
	base_camera_near = head.near
	if OS.has_feature("android") or OS.has_feature("steam_frame"):
		load_player_settings()
	sync_class_equipment()
	apply_jump_upgrades()
	port.air_jump_used.connect(on_air_jump_used)
	port.boost_launched.connect(start_boost_view)
	port.boost_launched.connect($SoundEffects.play_cue.bind(&"booster_boost"))
	port.helmet_bonk_cleared.connect(fade_boost_view)
	make_environment()
	setup_death_black()
	setup_concussion_stars()
	head.add_child(fire_status)
	for i in wrist_anchors.size():
		hand_visuals[i].add_child(wrist_anchors[i])
	update_wrist_frames()
	spirit.setup(self)
	wrist_anchors[1].add_child(jump_strip)
	flight_bar = spirit.panel(wrist_anchors[1], preload("res://spirit/stamina.gdshader"), Vector2(0.16, 0.016))
	shield_material.cull_mode = BaseMaterial3D.CULL_FRONT
	shield_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shield_material.emission_enabled = true
	menu_panel = Label3D.new()
	menu_panel.font_size = 52
	menu_panel.pixel_size = 0.0014
	menu_panel.outline_size = 12
	menu_panel.no_depth_test = true
	menu_panel.render_priority = 120
	menu_panel.position = Vector3(0, 0.03, -1.0)
	head.add_child(menu_panel)
	menu_panel.add_child(menu_list)
	menu_list.position.y = -menu_panel.position.y
	menu_list.hide()
	tactile_warning_label = Label3D.new()
	tactile_warning_label.font_size = 28
	tactile_warning_label.pixel_size = menu_panel.pixel_size
	tactile_warning_label.outline_size = 6
	tactile_warning_label.no_depth_test = true
	tactile_warning_label.render_priority = 121
	tactile_warning_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tactile_warning_label.width = 1120
	tactile_warning_label.modulate = Color(1.0, 0.86, 0.56)
	menu_list.add_child(tactile_warning_label)
	tactile_warning_label.hide()
	debug_grid = DEBUG_GRID.new()
	head.add_child(debug_grid)
	debug_grid.setup(self)
	temporary_curse_bar.position = Vector3(0,0.34,-1.1)
	temporary_curse_bar.pixel_size = 0.0007
	temporary_curse_bar.font_size = 38
	temporary_curse_bar.no_depth_test = true
	head.add_child(temporary_curse_bar)
	temporary_curse_bar.hide()
	menu_panel.hide()
	altar_popup = Label3D.new()
	altar_popup.font_size = 48
	altar_popup.pixel_size = 0.0012
	altar_popup.outline_size = 12
	altar_popup.no_depth_test = true
	altar_popup.render_priority = 119
	altar_popup.position = Vector3(0.0, -0.23, -1.0)
	head.add_child(altar_popup)
	altar_popup.hide()
	progression_detail = Label3D.new()
	progression_detail.font_size = 30
	progression_detail.pixel_size = altar_popup.pixel_size
	progression_detail.outline_size = 8
	progression_detail.no_depth_test = true
	progression_detail.render_priority = altar_popup.render_priority
	progression_detail.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	progression_detail.position.y = -0.012
	altar_popup.add_child(progression_detail)
	progression_detail.hide()
	for i in hands.size():
		hand_visuals[i].material_override = material([Color("#6be3dc"), Color("#ffca71")][i])
		hand_visuals[i].hide()
		var shell:= MeshInstance3D.new()
		shell.mesh = hand_visuals[i].mesh
		shell.scale = Vector3.ONE * 1.14
		shell.material_override = shield_material.duplicate()
		shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hand_visuals[i].add_child(shell)
		shell.hide()
		shield_shells.append(shell)
	gih_wrist.font_size = 40
	gih_wrist.pixel_size = 0.00085
	gih_wrist.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	gih_wrist.modulate = Color("#ffe49b")
	gih_wrist.hide()
	wrist_anchors[1].add_child(gih_wrist)
	gih_wrist.position = Vector3.UP * 0.1

	xr = XRServer.find_interface("OpenXR") as OpenXRInterface
	if xr and xr.is_initialized():
		get_viewport().use_xr = true
		xr.session_visible.connect(sync_headset_rate)
		xr.refresh_rate_changed.connect(apply_headset_rate)
		sync_headset_rate()
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	else:
		head.position = Vector3(0, 1.65, 3.0)
		head.rotation_degrees.x = -18
		var notice:= Label.new()
		notice.text = "Desktop preview · Open on a headset for arm movement"
		notice.position = Vector2(20, 20)
		add_child(notice)
		desktop_preview = true
	add_child(online)
	online.setup(self)
	make_intermission(true)
	head.add_child(update_prompt)
	if not desktop_preview:
		if OS.has_feature("android") or OS.has_feature("steam_frame"):
			update_prompt.check(str(ProjectSettings.get_setting("application/config/version")))
		menu_panel.text = "Reach both hands straight up\nand hold them there briefly."
		menu_panel.show()


func sync_headset_rate() -> void :
	apply_headset_rate(xr.get_display_refresh_rate())


func apply_headset_rate(rate: float) -> void :
	if rate >= 60.0 and rate <= 144.0:
		Engine.physics_ticks_per_second = roundi(rate)


func _physics_process(delta: float) -> void :
	if online.frozen or (online.guest() and online.dead and in_level):
		return
	pain_haptics.advance(delta, self)
	update_tactile_warning(delta)
	if death_black_remaining > 0.0:
		death_fade_in_elapsed += delta
		var screen:= death_quad.material_override as ShaderMaterial
		if operator_death:
			var fade_in:= death_fade_duration if photosensitivity_mode else 0.0
			var progress:= maxf(0.0, death_fade_in_elapsed - fade_in)
			var flash_end:= fade_in + operator_transition_seconds
			if fade_in > 0.0:
				screen.set_shader_parameter("opacity", minf(1.0, death_fade_in_elapsed / fade_in))
			screen.set_shader_parameter("operator_flash", 1.0 - minf(1.0, progress / operator_transition_seconds))
			if death_fade_in_elapsed >= flash_end - 1e-06 and death_fade_in_elapsed - delta < flash_end - 1e-06:
				death_black_remaining += $SoundEffects.play_death_quote() + DEATH_BLACK_SECONDS
		else:
			screen.set_shader_parameter("opacity", minf(1.0, death_fade_in_elapsed / death_fade_duration))
		death_black_remaining = maxf(0.0, death_black_remaining - delta)
		if death_black_remaining == 0.0:
			if hope_lives > 0:
				open_hope_intermission()
			else:
				reset_after_death()
			death_fade_out_remaining = death_fade_duration
			death_quad.material_override.set_shader_parameter("opacity", 1.0)
		return
	if death_fade_out_remaining > 0.0:
		death_fade_out_remaining = maxf(0.0, death_fade_out_remaining - delta)
		death_quad.material_override.set_shader_parameter("opacity", death_fade_out_remaining / death_fade_duration)
		if death_fade_out_remaining == 0.0:
			death_quad.hide()
	if level_starting:
		return
	if not get_viewport().use_xr:
		return

	if not height_calibrated:
		var head_tracker:= XRServer.get_tracker(&"head") as XRPositionalTracker
		var head_pose:= head_tracker.get_pose(&"default") if head_tracker else null
		var valid:= head_pose != null and head_pose.has_tracking_data and head_pose.tracking_confidence != XRPose.XR_TRACKING_CONFIDENCE_NONE
		var reach:= 0.0
		for controller in hands:
			var pose:= controller.get_pose()
			var rise:= controller.global_position.y - head.global_position.y
			valid = valid and controller.get_is_active() and pose != null and pose.has_tracking_data and pose.tracking_confidence != XRPose.XR_TRACKING_CONFIDENCE_NONE and rise >= 0.12
			reach += rise * 0.5
		if not valid:
			calibration_time = 0.0
			reach_integral = 0.0
			return
		reach_integral += reach * delta
		calibration_time += delta
		if calibration_time < 0.8:
			return
		body_depth = maxf(0.25, reach_integral / calibration_time)
		calibrated_body_depth = body_depth
		var capsule:= port.player_collision.shape as CapsuleShape3D
		capsule.height = body_depth + 0.05
		port.collider_center_depth = body_depth - capsule.height * 0.5
		tracking_origin.position.y = body_depth - head.position.y
		height_calibrated = true
		apply_player_size(size_index, false)
		menu_panel.hide()
		place_player(geometry.get_node("Spawn").global_position if in_level else Vector3.ZERO)
	if is_instance_valid(oblivion) and oblivion.killing:
		oblivion.advance_death(delta, self)
		return
	if is_instance_valid(hunk) and hunk.crushing:
		hunk.advance_crush(delta, self)
		return
	if check_spawn_hands:
		clear_spawn_hand_overlap()
	if bell_death_elapsed >= 0.0:
		step_bell_death(delta)
		return
	var b_pressed: bool = hands[1].is_button_pressed(&"by_button")
	var a_pressed: bool = hands[1].is_button_pressed(&"ax_button")
	var quick_drop:= a_pressed and not a_held
	var forward_boost:= b_pressed and not b_held
	a_held = a_pressed
	b_held = b_pressed
	var left:= hands[0]
	var x_pressed: bool = left.is_button_pressed(&"ax_button")
	var y_pressed: bool = left.is_button_pressed(&"by_button")
	var medal_blocks_abilities := update_medal_grab(delta)
	var aimed_boost := y_pressed and not aimed_boost_held and selected_class == "Booster" and booster_upgrades.has(&"shark_tail")
	var tail_edge := y_pressed and not aimed_boost_held
	aimed_boost_held = y_pressed
	var menu_pressed:= left.is_button_pressed(&"menu_button")
	var menu_edge:= menu_pressed and not menu_held
	menu_held = menu_pressed
	update_prompt.visible = not in_level and update_prompt.has_update_prompt()
	if update_prompt.visible:
		menu_panel.hide()
		update_prompt.handle_choice(left.get_vector2(&"primary"), quick_drop, save_player_settings)
		quick_drop = false
		menu_edge = false
	if menu_edge and debug_grid.active():
		debug_grid.close_group()
		menu_edge = false
	# Closing the menu while the first-use warning is pending acts as a
	# downward scroll instead, ensuring the warning receives focus.
	if menu_edge and menu_panel.visible and tactile_warning_pending and tactilesensitive_mode == 1 and not debug_grid.active():
		menu_row = 2
		classes_open = false
		menu_axis_held = 0
		update_player_menu(Vector2(0.0, -1.0), false)
		menu_edge = false
	if menu_edge:
		menu_panel.visible = not menu_panel.visible
		if menu_panel.visible:
			classes_open = false
			menu_row = 0
			menu_axis_held = 0
			if menu_scroll:
				menu_scroll.kill()
			menu_center = 2.0
			menu_target = 2
			menu_rows.clear()
			debug_level = level_number
			refresh_menu()
	if debug_grid.active() and not menu_panel.visible:
		debug_grid.close_group()
	if menu_panel.visible:
		if debug_grid.active():
			debug_grid.step(left.get_vector2(&"primary"), a_pressed, b_pressed, x_pressed, y_pressed)
		else:
			update_player_menu(left.get_vector2(&"primary"), quick_drop)
		quick_drop = false
		forward_boost = false
		aimed_boost = false
	hunger_player.advance(delta)
	update_tracking(delta, medal_blocks_abilities)
	var abilities_enabled := can_use_abilities(medal_blocks_abilities)
	cleanse_cooldown = maxf(0.0, cleanse_cooldown - delta)
	if not in_level:
		recover_intermission_hands()
	if traversal:
		update_tria_anchors(medal_allows_grip_traversal() and not port.bonked and not port.diver.active())
	if rig.is_on_floor():
		airborne_ability_used = false
	var was_boosting: bool = port.boost_bonk_window > 0.0
	port.instrument_pull = Vector3.ZERO
	for cadence in cadences:
		port.instrument_pull += cadence.instrument_pull(head.global_position - Vector3.UP * body_depth * 0.5)
	water_gravity_remaining = maxf(0.0, water_gravity_remaining - delta)
	if water_gravity_remaining <= 0.0:
		water_gravity_multiplier = 1.0
	port.gravity_scale = burnout_gravity() * (0.75 if gravity_coil_active(abilities_enabled) else 1.0) * water_gravity_multiplier
	var spirit_action := false
	if selected_class == "Spirit":
		if in_level:
			var allowed: bool = abilities_enabled and not menu_panel.visible and not port.bonked
			spirit_action = spirit.advance(self, delta, forward_boost and (allowed or spirit.active),
				quick_drop and allowed, tail_edge and allowed, a_pressed and allowed, y_pressed and allowed)
			if death_black_remaining > 0.0:
				return
			if spirit_action:
				airborne_ability_used = true
			port.gravity_scale *= 0.5 if spirit.active else 1.0 + spirit.extra_gravity
			spirit.present(self)
		quick_drop = false
		forward_boost = false
	port.flight_active_this_step = false
	var flight_requested := not menu_panel.visible and left.get_float(&"trigger") >= 0.65 and hands[1].get_float(&"trigger") >= 0.65
	port.hunger_acceleration = voidbound_mart.acceleration_at(head.global_position - Vector3.UP * body_depth * 0.5) if in_level and is_instance_valid(voidbound_mart) and not hunger_player.immune() else Vector3.ZERO
	var dive_action := false
	if selected_class == "Diver":
		port.diver.advance_bonus(delta)
		if abilities_enabled and not port.bonked and (forward_boost or (quick_drop and booster_upgrades.has(&"ninja_belt"))):
			dive_action = port.dive_input(quick_drop and not forward_boost, booster_upgrades.has(&"enhancing_thew"),
				booster_upgrades.has(&"miniature_hourglass"), booster_upgrades.has(&"shark_tail"))
			if dive_action and grindrails and grindrails.riding:
				grindrails.detach()
		quick_drop = false
		forward_boost = false
	if port.diver.active() or dive_action or not step_grindrails(delta):
		port.step(delta, quick_drop, forward_boost or aimed_boost, aimed_boost, abilities_enabled,
			selected_class == "Booster" and booster_upgrades.has(&"enhancing_thew"), b_pressed, y_pressed, concussion_remaining <= 0.0, flight_requested)
	if spirit.flinging and port.has_ground_contact():
		spirit.end_fling()
	seamine_bonk_pending = was_boosting or port.boost_bonk_window > 0.0
	if is_instance_valid(medal):
		medal.sync_carry_pose()
	if dive_action or port.diver.active() or port.quick_dropped or port.boost_active_this_step or port.flight_active_this_step or wings_active:
		airborne_ability_used = true
	if port.quick_dropped:
		boost_lines_hidden = true
		cleanse_booster_debuffs()
	if in_level:
		if is_instance_valid(kolona):
			var ability_active: bool = abilities_enabled and (dive_action or port.diver.active() or spirit_action or port.quick_dropped or port.boost_active_this_step or port.patch_hand >= 0 or port.flight_active_this_step or wings_active)
			update_kolona(delta, ability_active)
			if death_black_remaining > 0.0:
				return
		if is_instance_valid(operator_encounter):
			update_operator(delta)
			if death_black_remaining > 0.0:
				return
		update_altar(delta, not medal_blocks_abilities and x_pressed and not altar_button_held and not menu_panel.visible)
		altar_button_held = x_pressed
		update_level(delta)
		if port.has_ground_contact() or rig.velocity.y >= 0.0:
			port.pad_quick_drop = false
	else:
		var tips_edge := x_pressed and not altar_button_held
		altar_button_held = x_pressed
		recover_intermission_hands()
		update_intermission(tips_edge, tail_edge)


func update_player_menu(stick: Vector2, confirm: bool) -> void :
	var axis:= 0
	if absf(stick.x) > absf(stick.y) and absf(stick.x) >= 0.55:
		axis = 1 if stick.x > 0 else -1
	elif absf(stick.y) >= 0.55:
		axis = 2 if stick.y > 0 else -2
	if axis != menu_axis_held:
		if absi(axis) == 2:
			if classes_open:
				class_cursor = clampi(class_cursor + (-1 if axis > 0 else 1), 0, MENU_CLASSES.size() - 1)
			else:
				var direction := -1 if axis > 0 else 1
				if tactile_warning_selected:
					tactile_warning_selected = false
					if direction == tactile_warning_direction:
						menu_row = clampi(2 + direction, 0, SIZE_MENU_ROW)
					else:
						menu_row = 2
				elif menu_row == 2 and tactile_warning_pending and tactilesensitive_mode == 1:
					tactile_warning_pending = false
					tactile_warning_seen = true
					tactile_warning_direction = direction
					tactile_warning_selected = true
					tactile_warning_remaining = 12.0
					save_player_settings()
				elif tactile_warning_remaining > 0.0 and ((menu_row == 2 and direction == tactile_warning_direction) or (menu_row == 2 + tactile_warning_direction and direction == -tactile_warning_direction)):
					menu_row = 2
					tactile_warning_selected = true
				else:
					menu_row = clampi(menu_row + direction, 0, SIZE_MENU_ROW)
		elif absi(axis) == 1 and not classes_open and not tactile_warning_selected:
			if menu_row == 0:
				set_alternate_colors(axis > 0)
			elif menu_row == 1:
				photosensitivity_mode = axis > 0
				stop_bell_ring_flash()
				if in_level and is_instance_valid(geometry):
					apply_bell_visuals()
			elif menu_row == 2:
				tactilesensitive_mode = clampi(tactilesensitive_mode + axis, 0, 2)
				tactile_warning_pending = tactilesensitive_mode == 1 and not tactile_warning_seen
				if tactilesensitive_mode != 1:
					tactile_warning_remaining = 0.0
					tactile_warning_selected = false
				pain_haptics.stop_outputs(self)
				save_player_settings()
			elif menu_row == SIZE_MENU_ROW:
				apply_player_size(clampi(size_index + axis, 0, SIZE_STEPS.size() - 1))
			elif menu_row == 13:
				spirit.vertical = axis > 0
				save_player_settings()
			elif menu_row == 5:
				debug_altar = posmod(debug_altar + axis, DEBUG_ALTARS.size())
			elif menu_row == 6:
				debug_level = clampi(debug_level + axis, 1, maxi(level_number, 60))
		menu_axis_held = axis
	if confirm and menu_row == 3 and run_start_pending and not tactile_warning_selected:
		if classes_open:
			selected_class = MENU_CLASSES[class_cursor]
			sync_class_equipment()
			apply_jump_upgrades()
			save_player_settings()
		else:
			class_cursor = MENU_CLASSES.find(selected_class)
		classes_open = not classes_open
	if confirm and menu_row == SIZE_MENU_ROW and not tactile_warning_selected:
		apply_player_size(7)
	if confirm and menu_row == 13 and not tactile_warning_selected:
		spirit.vertical = not spirit.vertical
		save_player_settings()
	if confirm and menu_row >= 4 and menu_row <= 12 and not tactile_warning_selected:
		run_debug_action()
	refresh_menu()


func refresh_menu() -> void :
	var colors:= "Alternate Colors   ‹ %s ›" % ("On" if alternate_colors else "Off")
	var classes := "Classes   %s   " % selected_class
	classes += ("▴" if classes_open else "▾") if run_start_pending else "(locked for run)"
	var photosensitivity:= "Photosensitivity Mode   ‹ %s ›" % ("On" if photosensitivity_mode else "Off")
	var tactile := "Tactilesensitive Mode   ‹ %s ›" % ["Off", "On", "Super On"][tactilesensitive_mode]
	menu_list.visible = not debug_grid.active()
	if not menu_list.visible:
		return
	var rows: Array[String] = [
		colors, photosensitivity, tactile, classes,
		"Infinite Gihconomy   " + ("On" if infinite_gihconomy else "Off"),
		"Force an Altar   ‹ %s ›" % DEBUG_ALTARS[debug_altar],
		"Skip to Level   ‹ %d ›" % debug_level,
		"Enemies  ›", "Curses  ›", "Greater Curses  ›", "Delusions  ›", "Upgrades  ›", "Events  ›",
	]
	rows.append("Spirit stamina   ‹ %s ›" % ["Left · vertical" if spirit.vertical else "Bottom · horizontal"])
	rows.append("Player Size   ‹ %.2f× ›  (A: reset)%s" % [player_size, " · Cannot resize here" if size_blocked else ""])
	if menu_row == 5 and not forced_altar.is_empty():
		rows[5] += "  (Queued: %s)" % forced_altar
	var focus := menu_row
	if classes_open:
		for i in MENU_CLASSES.size():
			rows.insert(4 + i, "    %s%s" % [MENU_CLASSES[i], " ✓" if MENU_CLASSES[i] == selected_class else ""])
		focus = 4 + class_cursor
	warning_index = -1
	if tactilesensitive_mode == 1 and (tactile_warning_remaining > 0.0 or tactile_warning_selected):
		warning_index = 2 if tactile_warning_direction < 0 else 3
		rows.insert(warning_index, TACTILE_WARNING)
		if tactile_warning_selected:
			focus = warning_index
		elif focus >= warning_index:
			focus += 1
	rows[focus] = "› " + rows[focus]
	menu_panel.text = ""
	if rows == menu_rows and focus >= menu_target - 2 and focus <= menu_target + 2:
		return
	menu_rows = rows

	while menu_labels.size() <= menu_rows.size():
		var label := Label3D.new()
		label.font_size = menu_panel.font_size
		label.pixel_size = menu_panel.pixel_size * 0.8
		label.outline_size = menu_panel.outline_size
		label.no_depth_test = true
		label.render_priority = menu_panel.render_priority
		menu_list.add_child(label)
		menu_labels.append(label)
	menu_labels[0].text = "Options"
	menu_labels[0].position.y = 0.55
	for i in menu_rows.size():
		if i == warning_index:
			tactile_warning_label.text = rows[i]
		else:
			menu_labels[i + 1].text = rows[i]
	# Keep the window still until focus crosses one of its two edges.
	var target := clampi(clampi(menu_target, focus - 2, focus + 2), 2, menu_rows.size() - 3)
	if target != menu_target:
		menu_target = target
		if menu_scroll:
			menu_scroll.kill()
		menu_scroll = create_tween()
		menu_scroll.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		menu_scroll.tween_method(layout_menu_rows, menu_center, float(target), 0.25)
	layout_menu_rows(menu_center)


func layout_menu_rows(center: float) -> void:
	menu_center = center
	tactile_warning_label.hide()
	for i in menu_labels.size() - 1:
		var label := menu_labels[i + 1]
		if i >= menu_rows.size():
			label.hide()
			continue
		var distance := float(i) - center
		var size_factor := clampf(1.0 - 0.25 * (absf(distance) - 2.0), 0.0, 1.0)
		if size_factor <= 0.001:
			label.hide()
			continue
		if i == warning_index:
			label.hide()
			label = tactile_warning_label
		# Reserve extra space above and below the wrapped warning.
		var y := -distance * 0.082
		if warning_index >= 0:
			var weight := clampf(1.0 - 0.25 * (absf(warning_index - center) - 2.0), 0.0, 1.0)
			y += 0.06 * weight * (clampf(center - warning_index, -1.0, 1.0) - signf(i - warning_index))
		label.position.y = y
		label.scale = Vector3.ONE * size_factor * (0.8 if i == warning_index else 1.0)
		label.show()


func load_player_settings() -> void:
	var settings := ConfigFile.new()
	if settings.load(PLAYER_SETTINGS) != OK:
		return
	alternate_colors = bool(settings.get_value("player", "alternate_colors", false))
	photosensitivity_mode = bool(settings.get_value("player", "photosensitivity_mode", false))
	tactilesensitive_mode = clampi(int(settings.get_value("player", "tactilesensitive_mode", 0)), 0, 2)
	tactile_warning_seen = bool(settings.get_value("player", "tactile_warning_seen", false))
	tactile_warning_pending = tactilesensitive_mode == 1 and not tactile_warning_seen
	spirit.vertical = bool(settings.get_value("player", "spirit_vertical", false))
	size_index = clampi(int(settings.get_value("player", "size_index", 7)), 0, SIZE_STEPS.size() - 1)
	var saved_class := str(settings.get_value("player", "selected_class", selected_class))
	if saved_class in MENU_CLASSES:
		selected_class = saved_class


func save_player_settings() -> Error:
	var settings := ConfigFile.new()
	settings.load(PLAYER_SETTINGS)
	settings.set_value("player", "alternate_colors", alternate_colors)
	settings.set_value("player", "photosensitivity_mode", photosensitivity_mode)
	settings.set_value("player", "tactilesensitive_mode", tactilesensitive_mode)
	settings.set_value("player", "tactile_warning_seen", tactile_warning_seen)
	settings.set_value("player", "selected_class", selected_class)
	settings.set_value("player", "spirit_vertical", spirit.vertical)
	settings.set_value("player", "size_index", size_index)
	var temporary := PLAYER_SETTINGS + ".tmp"
	var result := settings.save(temporary)
	if result != OK:
		return result
	return DirAccess.rename_absolute(temporary, PLAYER_SETTINGS)


func apply_player_size(index: int, check_clearance := true) -> void:
	index = clampi(index, 0, SIZE_STEPS.size() - 1)
	var next_size: float = SIZE_STEPS[index]
	var ratio := next_size / player_size
	size_blocked = false
	if is_equal_approx(next_size, player_size):
		size_index = index
		return
	var feet := head.global_position - Vector3.UP * body_depth
	var next_depth := calibrated_body_depth * next_size
	var capsule := CapsuleShape3D.new()
	capsule.radius = minf(0.15, (calibrated_body_depth + 0.05) * 0.5) * next_size
	capsule.height = (calibrated_body_depth + 0.05) * next_size
	if check_clearance and ratio > 1.0:
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = capsule
		query.collision_mask = 1
		query.transform.origin = feet + Vector3.UP * capsule.height * 0.5
		# A tiny inset avoids rejecting growth solely for standing contact.
		query.transform.origin.y += 0.002 * next_size
		if not get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
			size_blocked = true
			return
	if spirit.active:
		size_blocked = true
		return
	if grindrails:
		grindrails.detach()
	for i in 2:
		clear_tria(i)
	var saved_velocity := rig.velocity
	var head_position := head.position * ratio
	var hand_positions := [hands[0].position * ratio, hands[1].position * ratio]
	tracking_origin.position *= ratio
	XRServer.world_scale = next_size
	# Apply the matching tracked offsets now instead of waiting a render frame.
	head.position = head_position
	for i in hands.size():
		hands[i].position = hand_positions[i]
	body_depth = next_depth
	player_size = next_size
	size_index = index
	port.set_player_size(next_size, capsule, body_depth)
	for child in head.get_children():
		if child is Node3D:
			child.position *= ratio
			child.scale *= ratio
	head.near = maxf(0.001, base_camera_near * next_size)
	rig.global_position += feet + Vector3.UP * body_depth - head.global_position
	port.reset_motion()
	check_spawn_hands = true
	spawn_surface_y = feet.y
	rig.velocity = saved_velocity * ratio
	previous_strafe_velocity = Vector2.INF
	update_wrist_frames()
	apply_jump_upgrades()
	if check_clearance:
		save_player_settings()


func set_alternate_colors(enabled: bool) -> void :
	alternate_colors = enabled
	if in_level and is_instance_valid(geometry):
		geometry.alternate_colors = enabled
		geometry.update_pickup_colors()
		apply_bell_visuals()
		for sigil in sigils:
			sigil.apply_colors(enabled)


func run_debug_action() -> void :
	if online.guest():
		return
	if menu_row >= 7 and menu_row <= 12:
		# Provide a text snapshot for the blurred backdrop.
		menu_panel.text = "Options\n\n" + "\n".join(menu_rows)
		debug_grid.open_group(menu_row - 7)
		menu_panel.text = ""
		return
	match menu_row:
		4:
			infinite_gihconomy = not infinite_gihconomy
			if is_instance_valid(intermission_shop):
				intermission_shop.set_balance(shop_balance())
			refresh_wrists()
		5:
			forced_altar = "" if debug_altar == 0 else DEBUG_ALTARS[debug_altar]
		6:
			menu_panel.hide()
			var target := debug_level
			if target != level_number:
				var offset := target - level_number
				for curse in medal_curses.active:
					curse.end_level += mini(offset, 0)
				for reward in altar_curse_rewards:
					reward.start_level += mini(offset, 0)
					reward.end_level += mini(offset, 0)
				if target > level_number:
					for upcoming in range(level_number + 1, target + 1):
						if upcoming % 5 == 0: rerolls[&"enemy"] += reroll_gain()
						if upcoming % 7 == 0: rerolls[&"curse"] += reroll_gain()
				award_casual_lives(target)
				level_number = target
				next_tile_budget = float(first_level_tiles)
				generated_route_tile_count = 0
				for upcoming in range(2, target + 1):
					next_tile_budget = next_tile_count(next_tile_budget, upcoming)
				return_to_intermission()


func recover_intermission_hands() -> void :
	if head.global_position.y <= 0.0:
		return
	for index in hands.size():
		var follower: CharacterBody3D = port.left_hand_follower if index == 0 else port.right_hand_follower
		var position:= follower.global_position
		if absf(position.x) <= PLATE_HALF_SIZE and absf(position.z) <= PLATE_HALF_SIZE and position.y < 0.0:
			position.y = (HAND_SIZE.y * 0.5 + 0.002) * player_size
			follower.global_position = position
			follower.reset_physics_interpolation()


func update_intermission(tips_edge := false, choose_edge := false) -> void :
	if not is_instance_valid(intermission_shop):
		return
	if update_prompt.visible:
		intermission_shop.set_focus(-1)
		return
	if head.global_position.y - body_depth < -2.0:
		intermission_shop.set_focus(-1)
		place_player(Vector3.ZERO)
		return

	var hand_boxes: Array[AABB] = []
	for hand in hand_visuals:
		if hand.visible:
			hand_boxes.append(AABB(hand.global_position - HAND_SIZE * player_size * 0.5, HAND_SIZE * player_size))
	var feet:= head.global_position - Vector3.UP * body_depth
	if online.guest():
		intermission_shop.set_focus(intermission_shop.closest_slot(feet) if not menu_panel.visible else -1)
		intermission_shop.handle_selection_input(tips_edge, false)
	else:
		intermission_shop.update_pads(hand_boxes, feet, tips_edge, choose_edge, not menu_panel.visible)


func available_enemies(ignore_caps := false, ignore_level := false, bypass_unlock := false) -> Array[Dictionary]:
	var enemies: Array[Dictionary] = []
	for enemy in [
		{"id": &"bell", "title": "Bell", "detail": "Ringing it launches you", 
			"icon": preload("res://bell/Bell.png"), "min_level": 1, "cap": ENEMY_CAP}, 
		{"id": &"flesh", "title": "Flesh", "detail": "Infects tiles for 10 seconds", 
			"icon": preload("res://flesh/icon.png"), "min_level": FLESH_MIN_LEVEL, "cap": 2}, 
		{"id": &"telefragger", "title": "Telefragger", "detail": "Teleports ahead of you", 
			"icon": preload("res://telefragger/icon.png"), "min_level": 8, "cap": 2}, 
		{"id": &"husk", "title": "Husk", "detail": "Follows your hand trail", "icon": preload("res://husk/Husk_Icon.png"), "min_level": 1, "cap": ENEMY_CAP}, 
		{"id": &"operator", "title": "Operator", "detail": "Release every button and hold still to dismiss him", 
			"icon": preload("res://operator/Operator.png"), "min_level": OPERATOR_MIN_LEVEL, "cap": 1}, 
		{"id": &"kolona", "title": "Kolóna", "detail": "Use an ability when her eyes open",
			"icon": preload("res://kolona/Kolona.png"), "min_level": KOLONA.FIRST_LEVEL, "cap": KOLONA.STACK_CAP},
		{"id": &"cadence", "title": "Cadence", "detail": "Collect instruments before the clock runs out",
			"icon": preload("res://cadence/icon.png"), "min_level": CADENCE.FIRST_LEVEL, "cap": 1},
		{"id": &"guardian", "title": "Guardian", "detail": "Dashes in and fires predicted shots", "icon": preload("res://guardian/Guardian.png"), "min_level": 8, "cap": ENEMY_CAP},
		{"id": &"scrapmaw", "title": "Scrapmaw", "detail": "Listen for the horn. Dodge between the orange beams.",
			"icon": preload("res://scrapmaw/600px-Scrapmaw.png"), "min_level": SCRAPMAW.FIRST_LEVEL, "cap": 1},
		{"id": &"sigil", "title": "Sigil", "detail": "Dashes to your flank and sweeps a tracking beam",
			"icon": preload("res://sigil/icon.png"), "min_level": SIGIL.FIRST_LEVEL, "cap": SIGIL.SHOP_CAP},
		{"id": &"void_baby", "title": "Voidbound Baby", "detail": "Requires two Babies · faster, longer dashes", "icon": preload("res://voidbound/baby/VoidboundBaby.webp"), "min_level": 10, "cap": 2, "base_enemy": &"baby", "base_count": 2},
		{"id": &"void_icbm", "title": "Voidbound ICBM", "detail": "A tracking barrage that follows your altitude", "icon": preload("res://voidbound/icbm/VoidboundICBM.webp"), "min_level": 15, "cap": 1, "base_enemy": &"icbm"},
		{"id": &"void_guardian", "title": "Voidbound Guardian", "detail": "Fires volleys that turn into beams on impact", "icon": preload("res://voidbound/guardian/VoidboundGuardian.webp"), "min_level": 20, "cap": 3, "base_enemy": &"guardian"},
		{"id": &"baby", "title": "Baby", "detail": "Telegraphs lethal dashes", "icon": preload("res://baby/icon.png"), "min_level": 1, "cap": 2},
		{"id": &"icbm", "title": "ICBM", "detail": "Tracks your position before striking", "icon": preload("res://icbm/icon.png"), "min_level": 1, "cap": 2},
		{"id": &"springer", "title": "Springer", "detail": "Targets a landing spot and sends out a shockwave",
			"icon": preload("res://springer/Springer.png"), "min_level": 1, "cap": 2},
		{"id": &"mart", "title": "Mart", "detail": "The Waterimp", 
			"icon": preload("res://mart/Mart.png"), "min_level": 1, "cap": ENEMY_CAP}, 
	]:
		if enemy.has("base_enemy") and ((not bypass_unlock and level_number < enemy.min_level) or enemy_counts[enemy.base_enemy] < enemy.get("base_count", 1)):
			continue
		if enemy.id == &"scrapmaw" and (level_number < SCRAPMAW.FIRST_LEVEL or enemy_counts[enemy.id] > 0 or is_instance_valid(scrapmaw) or debug_temporary_count(enemy.id) > 0):
			continue
		if enemy.id == &"void_icbm" and (enemy_counts[&"void_icbm"] > 0 or is_instance_valid(void_icbm)):
			continue
		var random_capped: bool = enemy_counts[&"random"] >= RANDOM_ENEMY_CAP
		var eligible: bool = enemy.id == &"mart" if random_capped else enemy_counts[enemy.id] < enemy.cap
		if enemy.id == &"sigil" and not bypass_unlock and level_number < SIGIL.FIRST_LEVEL:
			continue
		if (ignore_level or level_number >= enemy.min_level) and (eligible or ignore_caps):
			enemies.append(enemy)
	return enemies


func boss_round() -> bool:
	return boss_level == level_number


func has_shop_wings() -> bool:
	return FLIGHT_UPGRADES.any(func(id): return booster_upgrades.has(id))


func blossom_needed() -> bool:
	return boss_round() and not has_shop_wings() and not booster_upgrades.has(BLOSSOM)


func resolve_blossom(selections: Dictionary) -> bool:
	# Desire can award a Wing before this final pedestal.
	if selections.get(&"delusion") == &"desire":
		settle_duality(selections)
	return blossom_needed()


func intermission_stages() -> Array[Dictionary]:
	var stages: Array[Dictionary] = []
	if purification_pending:
		stages.append({"kind": &"purification", "title": "Purification", "pool": purification_offers()})
	if not chaos_pending.is_empty():
		var pool := chaos_pool(chaos_pending == &"wish")
		if not pool.is_empty():
			stages.append({"kind": &"chaos", "title": "Chaos Shop · Free Upgrade" if chaos_pending == &"wish" else "Chaos Shop", "pool": pool})
	var greater := level_number == 10 or (level_number >= 20 and level_number % 5 == 0)
	var enemy_shop := level_number % 2 == 0 if level_number < PROGRESSION.ENEMY_SHOPS else not greater
	var curse_shop := not greater and (level_number % 2 == 0 or level_number >= PROGRESSION.CURSE_SHOPS)
	if MODPACKS.extreme and level_number >= 3:
		greater = level_number >= 10 and level_number % 5 == 0
		enemy_shop = true
		curse_shop = not greater
	elif MODPACKS.casual:
		greater = level_number == 15 or (level_number >= 25 and level_number % 5 == 0)
		curse_shop = not greater and level_number % 3 == 0
	var void_icbm_shop: bool = level_number == 15 and enemy_counts[&"icbm"] > 0 and enemy_counts[&"void_icbm"] == 0
	if level_number == 1 or enemy_shop or void_icbm_shop:
		var enemies:= available_enemies()
		if enemies.is_empty() and enemy_counts[&"random"] < RANDOM_ENEMY_CAP:
			enemies.append({"id": &"random", "title": "???", "detail": "Random enemy each level", 
				"icon": preload("res://icons/Random.png")})
		if not enemies.is_empty():
			stages.append({"kind": &"enemy", "title": "Choose Enemy", "pool": enemies})
	if medal_curses.pending:
		var medal_offers: Array[Dictionary] = []
		for offer in normal_pool(false, true):
			if MEDAL_CURSES.VALUES.has(offer.id):
				var label: String = offer.get("detail", "")
				offer.detail = "%s%s+%d Golden Gihs · %d levels" % [label, "\n" if not label.is_empty() else "",
					medal_selection_payout(offer.id), temporary_curse_length(MEDAL_CURSES.DURATION)]
				medal_offers.append(offer)
		if not medal_offers.is_empty():
			stages.append({"kind": &"medal_choice", "title": "Medal Reward", "pool": [
				{"id": &"medal_curses", "title": "Medal Curses", "icon": MEDAL_ICON},
				{"id": &"curse", "title": "Curses"},
			]})
			stages.append({"kind": &"medal_curse", "title": "Choose Medal Curse", "pool": medal_offers})
	if curse_shop:
		var curses := normal_pool(false, true)
		if not curses.is_empty():
			stages.append({"kind": &"curse", "title": "Choose Curse", "pool": curses})
	if not blossom_needed() and (PERFECTION.has_regular_upgrade_shop(level_number) or level_number == perfection_discount_level):
		var upgrades: Array[Dictionary] = []
		for id: StringName in [&"paycheck", &"business", &"gift_magnet", &"medal", &"fanny_pack", &"shield", &"barrier"] + MOVEMENT_UPGRADES.keys() + BOOSTER_UPGRADES.keys() + TRAVERSAL_UPGRADES.keys() + STACKED_UPGRADES.keys():
			var offer:= upgrade_offer(id)
			if not offer.is_empty():
				upgrades.append(offer)
		if not upgrades.is_empty():
			var title := "Upgrade Shop · 10% off" if level_number == perfection_discount_level else "Upgrade Shop"
			var stage := {"kind": &"shop", "title": title, "pool": upgrades}
			if level_number == 15 and gift_magnet_stacks == 0:
				stage.pinned_upgrade = &"gift_magnet"
			stages.append(stage)
	if greater:
		var offers := greater_pool(false, true)
		if not offers.is_empty():
			stages.append({"kind": &"greater","title":"Choose Greater Curse","pool":offers})
	if duality_pending == &"delusion":
		var offers := delusion_offers(false)
		if not offers.is_empty():
			stages.append({"kind": &"delusion", "title": "Delusion Shop", "pool": offers,
				"rerolls": DUALITY.reroll_count(offers.size()) * reroll_gain(), "pool_provider": delusion_offers.bind(false)})
	elif duality_pending == &"clarity":
		var offers := delusion_offers(true)
		if not offers.is_empty():
			stages.append({"kind": &"clarity", "title": "Clarity", "pool": offers})
	if level_number >= PROGRESSION.CURSE_SHOPS:
		stages.append({"kind": &"empty_intermission", "title": "Intermission",
			"pool": [{"id": &"continue", "title": "Continue"}]})
	if blossom_needed():
		stages.append({"kind": &"blossom", "title": "Blossom", "can_offer": resolve_blossom, "pool": [
			{"id": BLOSSOM, "title": "Blossom", "detail": "TO MAKE THINGS EVEN.", "icon": BLOSSOM_ICON}]})
	var has_chaos_shop := stages.any(func(stage): return stage.kind == &"chaos")
	for stage in stages:
		stage.enemy_counts = enemy_counts.duplicate()
		stage.skip_enemy_requirements = &"hoarding" in owned_delusions
		stage.free_rerolls = free_reroll_shops > 0 and (stage.kind == &"chaos" if has_chaos_shop
			else stage.kind in [&"curse", &"greater", &"medal_curse"])
	return stages


func delusion_offers(removing: bool) -> Array[Dictionary]:
	var offers: Array[Dictionary] = []
	if not removing and owned_delusions.size() >= MAX_DELUSIONS:
		return offers
	for id: StringName in DELUSIONS:
		if owned_delusions.has(id) != removing or (removing and id == &"hope"):
			continue
		if not removing and ((id == &"ignorance" and &"perseverance" in owned_delusions)
			or (id == &"perseverance" and &"ignorance" in owned_delusions)):
			continue
		if not removing and not delusion_requirements_met(id):
			continue
		var info: Array = DELUSIONS[id]
		var detail: String = "Remove this Delusion" if removing else info[1]
		if id == &"desire" and not removing:
			var upgrades := desire_upgrades()
			if upgrades.is_empty():
				continue
			var titles := PackedStringArray()
			var costs := PackedStringArray()
			for offer in upgrades:
				titles.append(offer.title)
				var curse_count := str(desire_curse_count(offer.id))
				if curse_count not in costs:
					costs.append(curse_count)
			detail = "Gain the most expensive upgrade available (%s), but gain %s random permanent curses." % [
				", ".join(titles), " or ".join(costs)]
		offers.append({"id": id, "title": info[0], "detail": detail, "icon": info[2]})
	return offers


func delusion_requirements_met(id: StringName) -> bool:
	if id in CONFLICTING_DELUSIONS and owned_delusions.any(func(owned): return owned in CONFLICTING_DELUSIONS):
		return false
	match id:
		&"conceit": return level_number >= 20 and &"arrogance" not in owned_delusions
		&"arrogance": return &"conceit" not in owned_delusions
		&"corrosion": return fanny_pack_equipped
		&"perseverance": return medal_equipped
		&"gambling": return odds_curse.has(&"high_roller")
		&"dependance": return shield_upgrade
	return true


func settle_duality(selections: Dictionary) -> void:
	if duality_pending.is_empty():
		return
	var picked: StringName = selections.get(&"delusion", &"")
	var gained := delusion_offers(false).any(func(offer): return offer.id == picked)
	if gained:
		owned_delusions.append(picked)
		if picked == &"hope":
			hope_lives += 1
		elif picked in [&"conceit", &"arrogance"]:
			grant_stackable_upgrade_bonus()
			conceit_pending = picked == &"conceit"
		elif picked == &"assurance":
			rerolls[&"enemy"] += 4
			rerolls[&"curse"] += 4
			rerolls[&"greater"] += 1
			apply_assurance_milestone(level_number)
		elif picked == &"overconfidence":
			convert_existing_temporary_curses()
		elif picked == &"desire":
			var upgrade: Dictionary = desire_upgrades().pick_random()
			grant_upgrade(upgrade.id)
			desire_curses_pending = desire_curse_count(upgrade.id)
	var removed: StringName = selections.get(&"clarity", &"")
	var can_remove := removed != &"hope" and removed in owned_delusions
	if can_remove:
		owned_delusions.erase(removed)
	var changed := gained or can_remove
	if removed == &"overconfidence" and can_remove:
		overconfidence_conversions = 0
	duality_next_level = duality_activated_level + (5 if changed else randi_range(3, 4))
	duality_pending = &""


func grant_stackable_upgrade_bonus() -> void:
	for id in [&"paycheck", &"business", &"gift_magnet"]:
		grant_upgrade(id)
	for id in MOVEMENT_UPGRADES:
		if MOVEMENT_UPGRADES[id].cap > 1:
			grant_upgrade(id)
	for id in STACKED_UPGRADES:
		grant_upgrade(id)
	grant_upgrade(&"barrier")


func reroll_gain() -> int:
	return 2 if &"assurance" in owned_delusions else 1


func apply_assurance_milestone(upcoming: int) -> void:
	if &"assurance" not in owned_delusions:
		return
	var reached := floori(upcoming / 8.0)
	if reached > assurance_milestones:
		enemy_counts[&"random"] += reached - assurance_milestones
		assurance_milestones = reached


func apply_conceit_reroll() -> void:
	conceit_pending = false
	var old_enemies := enemy_counts.duplicate()
	var original_enemies := old_enemies.duplicate()
	var old_curses: Array[StringName] = []
	for id: StringName in permanent_curses:
		for i in int(permanent_curses[id].get("stacks", 1)):
			old_curses.append(id)
	for id: StringName in permanent_curses.keys():
		remove_permanent_curse(id)
	for id in enemy_counts:
		enemy_counts[id] = 0
	# Trap Card owns three permanent ??? stacks as part of the Greater Curse.
	if greater_owned.has(&"trap_card"):
		enemy_counts[&"random"] = mini(3, old_enemies[&"random"])
		old_enemies[&"random"] -= enemy_counts[&"random"]
	for id in old_enemies:
		for i in old_enemies[id]:
			var pool := available_enemies().map(func(offer): return offer.id)
			if enemy_counts[&"random"] < RANDOM_ENEMY_CAP:
				pool.append(&"random")
			pool.erase(id)
			record_enemy_selection(pool.pick_random() if not pool.is_empty() else id)
	if enemy_counts == original_enemies and enemy_counts[&"random"] < RANDOM_ENEMY_CAP:
		for id in enemy_counts:
			if id != &"random" and enemy_counts[id] > 0:
				enemy_counts[id] -= 1
				record_enemy_selection(&"random")
				break
	for id in old_curses:
		var pool := normal_pool().filter(func(offer):
			return offer.id != id and (&"hoarding" in owned_delusions or INTERMISSION_SHOP.enemy_requirements_met(offer, enemy_counts)))
		add_permanent_curse(pool.pick_random().id if not pool.is_empty() else id)


func desire_curse_count(id: StringName) -> int:
	return 4 if id in FLIGHT_UPGRADES else 2


func desire_upgrades() -> Array[Dictionary]:
	var highest: Array[Dictionary] = []
	var highest_cost := -1
	var counts := enemy_counts.duplicate()
	if is_instance_valid(intermission_shop) and not in_level:
		for id in [intermission_shop.selections.get(&"enemy"), intermission_shop.selections.get(&"chaos", {}).get("id")]:
			if counts.has(id):
				counts[id] += 1
	for id: StringName in [&"paycheck", &"business", &"gift_magnet", &"medal", &"fanny_pack", &"shield", &"barrier"] + MOVEMENT_UPGRADES.keys() + BOOSTER_UPGRADES.keys() + TRAVERSAL_UPGRADES.keys() + STACKED_UPGRADES.keys():
		var offer := upgrade_offer(id)
		if offer.is_empty() or not INTERMISSION_SHOP.enemy_requirements_met(offer, counts):
			continue
		if offer.cost > highest_cost:
			highest.clear()
			highest_cost = offer.cost
		if offer.cost == highest_cost:
			highest.append(offer)
	return highest


func curse_stack_cap(id: StringName, normal_cap: int) -> int:
	return normal_cap + int(&"hoarding" in owned_delusions and id in HOARDING_STACKS)


func curse_stack_available(id: StringName, normal_cap := 1) -> bool:
	return normal_stacks.get(id, 0) < curse_stack_cap(id, normal_cap)


func mart_size_stacks() -> int:
	var stacks: int = normal_stacks.get(&"bigger_marts", 0)
	return mini(stacks, 2) if &"hoarding" in owned_delusions else stacks


func update_hoarding_yield() -> void:
	var bonus := 0.0
	if &"hoarding" in owned_delusions:
		var temporary: Array[StringName] = mania_active.duplicate()
		for curse in medal_curses.active:
			temporary.append(curse.id)
		for reward in altar_curse_rewards:
			if reward.id != &"" and level_number >= reward.start_level and level_number < reward.end_level:
				temporary.append(reward.id)
		for enemy: StringName in ENEMY_CURSES:
			var total := 0
			var timed := 0
			for curse: StringName in ENEMY_CURSES[enemy]:
				var permanent := int(permanent_curses.has(curse) or (curse == &"malfunction" and malfunction))
				var active := maxi(permanent, normal_stacks.get(curse, 0))
				var timed_stacks := mini(temporary.count(curse), maxi(active - permanent, 0)) if permanent > 0 else temporary.count(curse)
				timed += timed_stacks
				total += maxi(active, permanent + timed_stacks)
			if total >= 3:
				bonus += maxf(0.2, 0.8 - 0.3 * timed)
	golden_multiplier += bonus - hoarding_yield_applied
	hoarding_yield_applied = bonus


func temporary_curse_length(length: int) -> int:
	if &"perseverance" in owned_delusions:
		return ceili(length * 1.5)
	return ceili(length * 0.5) if &"ignorance" in owned_delusions else length


func convert_existing_temporary_curses() -> void:
	for curse in medal_curses.active:
		convert_temporary_curse(curse.id)
	medal_curses.active.clear()
	for reward in altar_curse_rewards:
		if reward.id != &"":
			convert_temporary_curse(reward.id)
			reward.id = &""
			reward.title = ""
	altar_curse_rewards = altar_curse_rewards.filter(func(reward): return reward.get("yield_bonus", CURSES.YIELD_BONUS) > 0.0)


func convert_temporary_curse(id: StringName, live := false) -> void:
	# Also write to the permanent snapshot when a curse is converted during a level.
	var live_state := {}
	for key in temporary_backup:
		live_state[key] = get(key)
		var value = temporary_backup[key]
		set(key, value.duplicate() if value is Dictionary else value)
	add_permanent_curse(id)
	for key in live_state:
		temporary_backup[key] = get(key)
		set(key, live_state[key])
	if live:
		apply_live_curse(id)
	elif not live_state.is_empty():
		apply_curse(id)
	overconfidence_conversions += 1


func greater_pool(ignore_level := false, defer_enemy_requirement := false) -> Array[Dictionary]:
	var offers: Array[Dictionary] = []
	if normal_stacks.has(&"red_marts") and not greater_owned.has(&"hunger"):
		offers.append({"id": &"hunger", "title": "Hunger", "detail": "Requires Red Marts · A Mart and Red Mart merge into a devouring Voidbound Mart", "icon": preload("res://mart/voidbound/Hunger.png")})
	if level_number >= 20 and normal_stacks.has(&"bigger_marts") and not greater_owned.has(&"water_planet") and not greater_owned.has(&"mart_slide") and not normal_stacks.has(&"mart_slide"):
		offers.append({"id": &"water_planet", "title": "Water Planet", "requires_enemy": &"mart", "detail": "Blue and Pink Marts alter gravity by 40% for 15 seconds", "icon": preload("res://mart/water/blue.png")})
	if level_number >= 10 and enemy_counts[&"husk"] >= 2 and not greater_owned.has(&"ouroboros"):
		offers.append({"id": &"ouroboros", "title": "Ouroboros", "detail": "Requires 2 permanent Husks · Punch the Hunk before it enrages", "icon": preload("res://husk/Ouroboros.png")})
	if not greater_owned.has(&"joined_symphony") and (defer_enemy_requirement or (enemy_counts[&"cadence"] > 0 and enemy_counts[&"bell"] > 0)):
		offers.append({"id": &"joined_symphony", "title": "Joined Symphony", "requires_enemy": &"cadence", "detail": "Requires Bell · Ring chained Bells to collect instruments automatically", "icon": preload("res://cadence/JoinedSymphony.png")})
	if level_number > 15 and not greater_owned.has(&"hollow_tiles") and (defer_enemy_requirement or enemy_counts[&"icbm"] > 0):
		offers.append({"id": &"hollow_tiles", "title": "Hollow Tiles", "requires_enemy": &"icbm", "detail": "ICBM blasts carve double-radius holes for 15 s · +10–15 s cooldown", "icon": preload("res://icbm/HollowTiles.png")})
	if level_number >= 20 and not greater_owned.has(&"mass_infection") and (defer_enemy_requirement or enemy_counts[&"flesh"] > 0):
		var mass_offer := {"id": &"mass_infection", "title": "Mass Infection", "requires_enemy": &"flesh", "detail": "Light-infected geometry becomes Heavy after 2 seconds"}
		if ResourceLoader.exists("res://icons/MassInfection.png"):
			mass_offer.icon = load("res://icons/MassInfection.png")
		offers.append(mass_offer)
	if not greater_owned.has(&"oblivion"):
		offers.append({"id": &"oblivion", "title": "Oblivion", "detail": "The Convergence punishes exposure to the void", "icon": preload("res://oblivion/icon.png")})
	if not greater_owned.has(&"destroyer") and (defer_enemy_requirement or enemy_counts[&"husk"] > 0):
		offers.append({"id": &"destroyer", "title": "Destroyer", "requires_enemy": &"husk", "detail": "Up to 20 nearest Husks lock on and fire every 8 s", "icon": preload("res://icons/Destroyer.png")})
	if level_number >= 10 and not greater_owned.has(&"dimensional_beams") and (defer_enemy_requirement or enemy_counts[&"scrapmaw"] > 0):
		offers.append({"id": &"dimensional_beams", "title": "Blueprint: Dimensional Beams",
			"requires_enemy": &"scrapmaw", "requires_permanent": true,
			"detail": "Scrapmaw fires a vertical stack of horizontal beams 2s later. Dodge up or down.",
			"icon": preload("res://scrapmaw/DimensionalBeams.png")})
	if level_number >= 15 and not greater_owned.has(&"tantrum") and (defer_enemy_requirement or enemy_counts[&"baby"] > 0):
		offers.append({"id": &"tantrum", "title": "Tantrum", "requires_enemy": &"baby", "detail": "Distant Babies enrage for 10 s · 3× speed · +10 m dash", "icon": preload("res://icons/Tantrum.png")})
	if not malfunction and (defer_enemy_requirement or &"hoarding" in owned_delusions or enemy_counts[&"operator"] > 0):
		offers.append({"id": &"malfunction", "requires_enemy": &"operator", "title": "Malfunction", "icon": preload("res://operator/voidbound/Malfunction_Icon.png")})
	for id in [&"void_implosions", &"trap_card", &"mania"]:
		if (ignore_level or level_number >= (10 if id == &"void_implosions" else 20)) and not greater_owned.has(id):
			offers.append({"id": id, "title": String(id).capitalize(), "icon": GREATER_CURSE_ICONS[id]})
	if level_number >= 20 and not greater_owned.has(&"one_less_choice"):
		offers.append({"id": &"one_less_choice", "title": "One Less Choice",
			"detail": "Removes the middle Enemy or Curse option", "icon": GREATER_CURSE_ICONS[&"one_less_choice"]})
	return MODPACKS.filter_offers(offers, active_modpacks)


func chaos_pool(wished: bool) -> Array[Dictionary]:
	var pool: Array[Dictionary] = []
	if wished:
		for id: StringName in [&"paycheck", &"business", &"gift_magnet", &"medal", &"fanny_pack", &"shield", &"barrier"] + MOVEMENT_UPGRADES.keys() + BOOSTER_UPGRADES.keys() + TRAVERSAL_UPGRADES.keys() + STACKED_UPGRADES.keys():
			var offer := base_offer(id, true)
			if not offer.is_empty():
				offer.cost = 0
				offer.category = &"upgrade"
				pool.append(offer)
		return pool
	var enemies := available_enemies(true, true)
	enemies = enemies.filter(func(o): return level_number >= CADENCE.FIRST_LEVEL if o.id == &"cadence" else enemy_counts[o.id] < o.cap)
	if enemy_counts[&"random"] < RANDOM_ENEMY_CAP:
		enemies.append({"id": &"random", "title": "???", "icon": preload("res://icons/Random.png")})
	for group in [[&"enemy", enemies], [&"curse", normal_pool(true)], [&"greater", greater_pool(true)]]:
		for option: Dictionary in group[1]:
			if &"hoarding" not in owned_delusions and not INTERMISSION_SHOP.enemy_requirements_met(option, enemy_counts):
				continue
			option.category = group[0]
			pool.append(option)
	return pool


func normal_pool(chaos := false, defer_scrapmaw := false) -> Array[Dictionary]:
	var curses: Array[Dictionary] = []
	if not normal_stacks.has(&"cross_beams") and (enemy_counts[&"scrapmaw"] > 0 or defer_scrapmaw):
		curses.append({"id": &"cross_beams", "title": "Blueprint: Cross Beams",
			"requires_enemy": &"scrapmaw", "requires_permanent": true,
			"detail": "Scrapmaw’s horizontal volleys form a grid. Extreme also crosses aimed shots after vertical volleys.",
			"icon": preload("res://scrapmaw/CrossBeams.png")})
	if not normal_stacks.has(&"supersonic_lasers") and (enemy_counts[&"scrapmaw"] > 0 or defer_scrapmaw):
		curses.append({"id": &"supersonic_lasers", "title": "Blueprint: Supersonic Lasers",
			"requires_enemy": &"scrapmaw", "requires_permanent": true,
			"detail": "Scrapmaw’s beams drift sideways at 1 m/s until firing. Vertical stacks drift up or down.",
			"icon": preload("res://scrapmaw/SupersonicLasers.png")})
	if not normal_stacks.has(&"efficient_coolant") and (enemy_counts[&"scrapmaw"] > 0 or defer_scrapmaw):
		curses.append({"id": &"efficient_coolant", "title": "Blueprint: Efficient Coolant",
			"requires_enemy": &"scrapmaw", "requires_permanent": true,
			"detail": "Scrapmaw leaves after the first volley. The beam pattern repeats with 2s between volleys.",
			"icon": preload("res://scrapmaw/EfficientCoolant.png")})
	if not more_ringing:
		curses.append({"id": &"more_ringing", "title": "More Ringing", 
			"detail": "Enemies ring Bell · 25% shorter cooldown", 
			"requires_bell": true, "icon": preload("res://icons/MoreRinging.png")})
	if not concussion_curse:
		curses.append({"id": &"concussion", "title": "Concussion", 
			"detail": "Bell blocks Double Jump and Grace Wings for 7 seconds", 
			"requires_bell": true, "icon": preload("res://icons/Concussion.png")})
	if not mighty_gong:
		curses.append({"id": &"mighty_gong", "title": "Mighty Gong", 
			"detail": "Bell grows and blasts before teleporting", 
			"requires_bell": true, "icon": preload("res://icons/MightyGong.png")})
	if not lower_gravity and (chaos or not higher_gravity):
		curses.append({"id": &"lower_gravity", "title": "Lower Gravity", "detail": "−14% player gravity", 
			"icon": preload("res://icons/LowerGravity.png")})
	if not higher_gravity and (chaos or not lower_gravity):
		curses.append({"id": &"higher_gravity", "title": "Higher Gravity", "detail": "+20% player gravity", 
			"icon": preload("res://icons/HigherGravity.png")})
	for offer in [
		{"id": &"tweaked_odds", "title": "Tweaked Odds", "icon": preload("res://icons/TweakedOdds.png")},
		{"id": &"high_roller", "title": "High Roller", "icon": preload("res://icons/HighRoller.png")},
	]:
		if (chaos and not odds_curse.has(offer.id)) or (level_number >= 5 and odds_curse.is_empty()):
			curses.append(offer)
	if (chaos or level_number >= 5) and more_trihs < 2:
		curses.append({"id": &"more_trihs", "title": "More Trihs", "detail": "Doubles the number of Trihs", 
			"icon": preload("res://icons/MoreTrihs.png")})
	if (chaos or level_number >= 5) and curse_stack_available(&"bigger_trihs"):
		curses.append({"id": &"bigger_trihs", "title": "Bigger Trihs", "detail": "Trihs are 30% bigger", 
			"icon": preload("res://icons/BiggerTrihs.jpg")})
	if (chaos or (level_number >= 10 and not odds_curse.is_empty())) and curse_stack_available(&"jackpot"):
		curses.append({"id": &"jackpot", "title": "Jackpot", "detail": "Roll the Altar of Chance at the start of each level", 
			"icon": preload("res://icons/Jackpot.png")})
	for offer in [
		{"id": &"closer_husk", "title": "Closer Husk", "min_husks": 1, "icon": preload("res://husk/Closer_Husk.png")}, 
		{"id": &"further_husk", "title": "Further Husk", "min_husks": 1, "icon": preload("res://husk/Farther_Husk.png")}, 
		{"id": &"taller_husk", "title": "Taller Husk", "min_husks": 1, "icon": preload("res://husk/Taller_Husk.png")}, 
		{"id": &"husk_express", "title": "Husk Express", "min_husks": 2, "icon": preload("res://husk/Husk_Express.png")}]:
		if not chaos and offer.id in [&"closer_husk", &"further_husk"] and (husk_curses.has(&"closer_husk") or husk_curses.has(&"further_husk")):
			continue
		if not husk_curses.has(offer.id):
			curses.append(offer)
	for offer in [
		{"id":&"weaker_jump_pads","title":"Weaker Jump Pads","level":1,"detail":"Jump Pads and Grapple Points launch 40% slower","icon":preload("res://icons/WeakerJumpPads.png")},
		{"id": &"bloodier_meat", "title": "Bloodier Meat", "level": 5, "requires_enemy": &"flesh",
			"detail": "Increases Flesh spread per stack", "icon": preload("res://icons/BloodierMeat.png")},
		{"id": &"airborne_flesh", "title": "Airborne Flesh", "level": 5, "requires_enemy": &"flesh",
			"requires_additional_enemy": &"springer", "detail": "Flesh infects fully enclosed Jump Pads, Grapple Points, and Springers",
			"icon": preload("res://icons/AirborneFlesh.png")},
		{"id":&"problem_child","title":"Problem Child","level":5,"requires_enemy":&"baby","detail":"40% chance to feint before a dash","icon":preload("res://baby/ProblemChildIcon.png")},
		{"id":&"big_baby","title":"Big Baby","level":1,"requires_enemy":&"baby","detail":"25% bigger · 15 m dashes","icon":preload("res://baby/BigBaby.png")},
		{"id":&"shotgun","title":"Shotgun","level":5,"requires_enemy":&"guardian","detail":"Adds six spreading bullets","icon":preload("res://guardian/ShotgunIcon.png")},
		{"id":&"baby_steps","title":"Baby Steps","level":5,"requires_enemy":&"baby","detail":"Plans and performs two dashes per cycle","icon":preload("res://baby/BabySteps.png")},
		{"id":&"springloaded","title":"Springloaded","level":6,"requires_enemy":&"springer","detail":"Every second jump sends out two shockwaves","icon":preload("res://springer/Springloaded.png")},
		{"id":&"horse_skipping","title":"Horse Skipping","level":1,"requires_enemy":&"springer","detail":"Every third jump comes two seconds sooner","icon":preload("res://springer/HorseSkipping.png")},
		{"id":&"random_spawn","title":"Random Spawn","level":5,"icon":preload("res://icons/Random_Spawn.png")},
		{"id":&"scattered_gihs","title":"Scattered Gihs","level":1,"icon":preload("res://icons/Scattered_Gihs.png")},
		{"id":&"savory_ring","title":"Savory Ring","level":8,"icon":preload("res://icons/Savory_Ring.png")},
		{"id":&"nothing","title":"Nothing?","level":8,"icon":preload("res://icons/Nothing.png")},
		{"id":&"red_marts","title":"Red Marts","level":1,"requires_mart":true,"detail":"Each Mart spawns an explosive Red Mart","icon":preload("res://mart/red/curse.png")},
		{"id":&"bigger_marts","title":"Bigger Marts","level":1,"requires_mart":true,"icon":preload("res://icons/Bigger_Marts.png")}]:
		if (level_number >= offer.level or (chaos and offer.id not in [&"springloaded", &"bloodier_meat", &"airborne_flesh"])) and ((offer.id == &"bigger_marts" and &"hoarding" not in owned_delusions) or curse_stack_available(offer.id)):
			curses.append(offer)
	if (level_number >= 5 or chaos) and curse_stack_available(&"bigger_blast", 2):
		curses.append({"id": &"bigger_blast", "title": "Bigger Blast", "requires_enemy": &"icbm",
			"detail": "+30% ICBM blast radius", "icon": preload("res://icbm/bigger_blast.png")})
	if level_number >= 15 and greater_owned.has(&"void_implosions") and curse_stack_available(&"volatile_implosions"):
		curses.append({"id": &"volatile_implosions", "title": "Volatile Implosions", "detail": "Six implosions per wave · detonate 0.5s sooner",
			"icon": preload("res://icons/Volatile_Implosions.png")})
	if level_number >= 18 and not normal_stacks.has(&"beacon_mart"):
		curses.append({"id": &"beacon_mart", "title": "Beacon Mart", "requires_mart": true,
			"detail": "A Mart becomes the moving Beacon", "icon": preload("res://icons/BeaconMart.png")})
	if level_number >= 25 and not normal_stacks.has(&"beacon_mirage"):
		curses.append({"id": &"beacon_mirage", "title": "Beacon Mirage", "detail": "Five decoy beacons inflict Insanity",
			"icon": preload("res://icons/Beacon_Mirage.png")})
	if level_number >= 8 and not normal_stacks.has(&"fragile_gihs") and not normal_stacks.has(&"lap_two"):
		curses.append({"id": &"fragile_gihs", "title": "Fragile Gihs", "excludes_curse": &"lap_two",
			"detail": "+0.75× Golden Gift yield · faster Collapse", "icon": preload("res://icons/Fragile_Gihs.png")})
		curses.append({"id": &"lap_two", "title": "Lap 2", "excludes_curse": &"fragile_gihs",
			"detail": "+0.25× Golden Gih yield · gather 40% gold or outlast Collapse to open the Beacon",
			"icon": preload("res://icons/Lap_2.png")})

	for offer in [
		{"id": &"run", "title": "Run", "level": 15, "detail": "Armed Seamines chase you at 5 m/s", "icon": preload("res://icons/Run.png")},
		{"id": &"barotrauma", "title": "Barotrauma", "level": 15, "detail": "+20% Seamine size and radii · double knockback", "icon": preload("res://icons/Barotrauma.png")},
		{"id": &"minefield", "title": "Minefield", "level": 15, "cap": 2, "detail": "+50% Seamines", "icon": preload("res://icons/Minefield.png")},
		{"id": &"concussive_blast", "title": "Concussive Blast", "level": 10, "requires_bell": true,
			"detail": "Seamines Concuss and Overtune · outer blast kills while Overtuned", "icon": preload("res://icons/Concussive_Blast.png")},
		{"id": &"seahorse", "title": "Seahorse", "level": 15, "requires_enemy": &"springer",
			"detail": "Springers occasionally bounce off and detonate Seamines", "icon": preload("res://icons/Seahorse.png")},
	]:
		if level_number >= offer.level and normal_stacks.get(offer.id, 0) < offer.get("cap", 1):
			curses.append(offer)
	for offer in [
		{"id": &"jumping_instruments", "title": "Jumping Instruments", "level": 15, "requires_enemy": &"springer",
			"requires_additional_enemy": &"cadence", "detail": "Every third instrument rides a Springer", "icon": preload("res://icons/Jumping_Instruments.png")},
		{"id": &"resonating_shockwaves", "title": "Resonating Shockwaves", "level": 5, "requires_enemy": &"springer",
			"requires_bell": true, "detail": "Springer waves Overtune for 15 s", "icon": preload("res://icons/Resonating_Shockwaves.png")},
		{"id": &"alluring_arrangement", "title": "Alluring Arrangement", "level": 1, "requires_enemy": &"cadence",
			"requires_bell": true, "detail": "One instrument at a time pulls you toward it", "icon": preload("res://icons/Alluring_Arrangement.png")},
		{"id": &"encore", "title": "Encore", "level": 15, "requires_enemy": &"cadence",
			"detail": "Collect six instruments to unlock the Beacon", "icon": preload("res://cadence/icon.png")},
	]:
		if level_number >= offer.level and not normal_stacks.has(offer.id):
			curses.append(offer)

	for offer in [
		{"id": &"leo", "title": "Leo", "requires_enemy": &"sigil",
			"detail": "Sigil’s beam grows to 3 m across", "icon": preload("res://icons/Leo.png")},
		{"id": &"sagittarius", "title": "Sagittarius", "requires_enemy": &"sigil",
			"detail": "Sigil’s heat bubbles ignite you after 5 s inside", "icon": preload("res://icons/Sagittarius.png")},
		{"id": &"lost_embers", "title": "Lost Embers", "requires_enemy": &"kolona",
			"detail": "Kolóna hides her number while counting", "icon": preload("res://icons/LostEmbers.png")},
		{"id": &"scorched_earth", "title": "Scorched Earth", "requires_enemy": &"icbm",
			"detail": "Missiles leave lingering pools of fire", "icon": preload("res://icons/ScorchedEarth.png")},
		{"id": &"incendiary_shrapnel", "title": "Incendiary Shrapnel", "requires_enemy": &"icbm",
			"detail": "Missiles scatter six fireballs", "icon": preload("res://icons/IncendiaryShrapnel.png")},
		{"id": &"magic_missile", "title": "Magic Missile", "requires_enemy": &"icbm", "requires_curse": &"scorched_earth",
			"detail": "Scorched Earth pools inflict a debuff based on their color", "icon": preload("res://icons/MagicMissile.png")},
	]:
		if curse_stack_available(offer.id) and (not offer.has("requires_curse") or normal_stacks.has(offer.requires_curse)):
			curses.append(offer)

	for offer in [
		{"id": &"camouflage", "title": "Camouflage", "requires_enemy": &"guardian", "level": 8,
			"detail": "Guardians vanish while moving and fire faster bullets", "icon": preload("res://icons/Camouflage.png")},
		{"id": &"ambush", "title": "Ambush", "requires_enemy": &"telefragger", "level": 1,
			"detail": "Telefragger can teleport behind you and dash", "icon": preload("res://icons/Ambush.png")},
		{"id": &"accurate_telefragger", "title": "Accurate Telefragger", "requires_enemy": &"telefragger", "level": 1,
			"detail": "Telefragger has the chance to lock in.", "icon": preload("res://icons/AccurateTelefragger.png")},
	]:
		if level_number >= offer.level and not normal_stacks.has(offer.id):
			curses.append(offer)

	if not in_level:
		curses = curses.filter(func(offer):
			var active := medal_curses.active_count(offer.id)
			return (active == 0 or (offer.id == &"more_trihs" and more_trihs + active < 2)) and not altar_reward_reserves(offer))
	return MODPACKS.filter_offers(curses, active_modpacks)


func upgrade_offer(id: StringName) -> Dictionary:
	var offer := base_offer(id)
	if offer.has("cost") and (normal_stacks.has(&"nothing") or (is_instance_valid(intermission_shop) and intermission_shop.selections.get(&"curse") == &"nothing")):
		offer.cost = roundi(offer.cost * 0.85)
	if offer.has("cost") and level_number == perfection_discount_level:
		offer.cost = roundi(offer.cost * (1.0 - PERFECTION.DISCOUNT))
	return offer

const PRICES := preload("res://modpacks/prices.gd")


func upgrade_limit(id: StringName, standard: int) -> int:
	if PRICES.ROWS.has(id) and (&"conceit" in owned_delusions or &"arrogance" in owned_delusions):
		return PRICES.ROWS[id][0].size()
	return standard


func base_offer(id: StringName, ignore_requirements := false) -> Dictionary:
	if not MODPACKS.allows(id, active_modpacks):
		return {}
	if MODPACKS.extreme and id in [&"health_insurance", &"soul_tracers"]:
		return {}
	var offer := eligible_upgrade(id, ignore_requirements)
	if offer.is_empty():
		return {}
	if MODPACKS.casual and PRICES.CASUAL.has(id):
		var row: Array = PRICES.CASUAL[id]
		var index := 0 if id == &"paycheck" else owned_count(&"upgrade", id)
		if index >= row.size():
			return {}
		offer.cost = row[index]
	elif PRICES.ROWS.has(id):
		var count := owned_count(&"upgrade", id)
		var prices: Array = PRICES.ROWS[id][int(MODPACKS.extreme)]
		if count >= prices.size():
			return {}
		offer.cost = prices[count]
	if selected_class == "Spirit" and SPIRIT.DETAILS.has(id):
		offer.detail = SPIRIT.DETAILS[id]
	if prisoner:
		if PRISONER_RED_DESCRIPTIONS.has(id):
			offer.detail = PRISONER_RED_DESCRIPTIONS[id]
			offer.red_detail = offer.detail
		elif PRISONER_DESCRIPTIONS.has(id):
			offer.detail = PRISONER_DESCRIPTIONS[id]
			offer.red_detail = "There is..." if id == &"propeller_hat" else ""
		elif id == &"ice_skates":
			offer.detail = "Full vertical pushes · You still slip for 4 seconds."
	return offer


func eligible_upgrade(id: StringName, ignore_requirements: bool) -> Dictionary:
	if id == &"war_horse" and (level_number < 23 or not traversal_upgrades.has(&"birthday_pony")):
		return {}
	if id == &"drowned_aegis" and (level_number < 20 or not traversal_upgrades.has(&"more_altars")):
		return {}
	if id == &"jet_boosters" and level_number < 25:
		return {}
	if STACKED_UPGRADES.has(id):
		var upgrade: Dictionary = STACKED_UPGRADES[id]
		var stacks: int = stacked_upgrades.get(id, 0)
		if level_number < upgrade.minimum or stacks >= upgrade_limit(id, upgrade.prices.size()):
			return {}
		return {"id": id, "title": upgrade.title, "detail": upgrade.detail, "cost": upgrade.prices[mini(stacks, upgrade.prices.size() - 1)], "icon": upgrade.icon}
	if traversal_upgrades.has(SHIELD_BUFF_UPGRADES.get(id, &"")):
		return {}
	if id in SPECIALTY_MAGNETS and (level_number < 15 or gift_magnet_stacks == 0
			or traversal_upgrades.has(&"aggro_magnet") or traversal_upgrades.has(&"debuff_magnet")):
		return {}
	if String(id).begins_with("radar_") and not traversal_upgrades.has(&"radar"):
		return {}
	if id == &"radar_instruments" and enemy_counts[&"cadence"] <= 0 and (not is_instance_valid(intermission_shop) or intermission_shop.selections.get(&"enemy") != &"cadence"):
		return {}
	if TRAVERSAL_UPGRADES.has(id):
		if id == &"larger_grapple_points" and not traversal_upgrades.has(&"grapple_point"):
			return {}
		var minimum: int = TRAVERSAL_UPGRADES[id].get("minimum", 5)
		if (ignore_requirements or level_number >= minimum) and owned_count(&"upgrade", id) < upgrade_limit(id, 1):
			var upgrade: Dictionary = TRAVERSAL_UPGRADES[id].duplicate()
			if selected_class == "Diver" and id == &"helmet":
				upgrade.detail = "Bonk launches upward at |vertical speed| + 3 m/s; steer opposite facing"
			upgrade.id = id
			upgrade.cost = upgrade.get("cost", 100)
			return upgrade
		return {}
	if id == &"medal" and (ignore_requirements or level_number >= 5) and not medal_equipped:
		return {"id": id, "title": "Medal", "cost": 100,
			"detail": "Bring the Medal to the Beacon after it opens", "icon": MEDAL_ICON}
	if id == &"fanny_pack" and (ignore_requirements or level_number >= 8) and not fanny_pack_equipped:
		return {"id": id, "title": "Fanny Pack", "cost": 275,
			"detail": "Triple Golden Gih yield for clearing marked tiles",
			"icon": preload("res://icons/Fanny_Pack.png")}
	if id == &"shield" and &"dependance" not in owned_delusions and (ignore_requirements or level_number >= 15) and not shield_upgrade:
		return {"id":id,"title":"Shield","cost":2000}
	if id == &"barrier" and (ignore_requirements or level_number >= 10) and barrier_stacks < upgrade_limit(id, 2) \
			and (MODPACKS.casual or stacked_upgrades.get(&"defuse_kit", 0) >= DEFUSE_KIT_MAX_STACKS):
		return {"id":id,"title":"Subspacial Barrier","icon":preload("res://icons/Subspacial_Barrier.png"),"cost":500 if barrier_stacks == 0 else 1250}

	if BOOSTER_UPGRADES.has(id):
		if id in FLIGHT_UPGRADES and level_number < BOOSTER_UPGRADES[id].level:
			return {}
		if not ignore_requirements and id == &"shark_tail" and not booster_upgrades.has(&"ninja_belt"):
			return {}
		if not ignore_requirements and id == &"enhancing_thew" and not (booster_upgrades.has(&"ninja_belt") and booster_upgrades.has(&"matrix_tetrahedron")):
			return {}
		if not ignore_requirements and id == &"pocket_bell" and (double_jump_purchase_level < 0 or double_jump_purchase_level >= level_number):
			return {}
		var upgrade: Dictionary = BOOSTER_UPGRADES[id]
		if (ignore_requirements or level_number >= upgrade.level) and not booster_upgrades.has(id):
			var offer := upgrade.duplicate()
			offer.id = id
			if selected_class == "Diver":
				match id:
					&"ninja_belt": offer.detail = "A: Powered Dive at 1.5× horizontal speed + 2.5 m/s"
					&"shark_tail": offer.detail = "B or A during a Dive: convert horizontal speed into upward velocity"
					&"miniature_hourglass": offer.detail = "Powered Dive collection range ×1.25"
					&"enhancing_thew": offer.detail = "Powered Dive uses full 3D speed; Hourglass works on both dives"
			return offer
		return {}
	if MOVEMENT_UPGRADES.has(id):
		var upgrade: Dictionary = MOVEMENT_UPGRADES[id]
		if (ignore_requirements or level_number >= upgrade.level) and movement_upgrade_stacks.get(id, 0) < upgrade_limit(id, upgrade.cap):
			return {"id": id, "title": upgrade.title, "cost": upgrade.cost, 
				"detail": "+%d%% Movement Strength" % upgrade.bonus}
		return {}
	match id:
		&"paycheck":
			if paycheck_stacks < 5:
				return {"id": id, "title": "Paycheck", "detail": "+50 Gihs per clear", "cost": 55}
		&"business":
			if business_stacks < upgrade_limit(id, 2):
				return {"id": id, "title": "Business License", "detail": "+0.25× Golden Gihs", 
					"cost": 75 * (business_stacks + 1)}
		&"gift_magnet":
			if (ignore_requirements or level_number >= 15) and gift_magnet_stacks < upgrade_limit(id, 3):
				return {"id": id, "title": "Gih Magnet", "detail": "+0.14× base pull range",
					"cost": 1250 + 500 * gift_magnet_stacks}
	return {}


func buy_upgrade(id: StringName) -> void :
	if online.guest() or not MODPACKS.allows(id, active_modpacks):
		return
	var offer: Dictionary = {}
	for shown in intermission_shop.options:
		if shown.get("id") == id:
			offer = shown
			break
	if offer.get("requires_bell", false) and enemy_counts[&"bell"] == 0 and intermission_shop.selections.get(&"enemy") != &"bell" and intermission_shop.selections.get(&"chaos", {}).get("id") != &"bell":
		return
	if offer.is_empty() or ((id in SPECIALTY_MAGNETS or id in SHIELD_BUFF_UPGRADES) and base_offer(id).is_empty()) or not spend_golden_gihs(offer.cost):
		return
	var first_gih_magnet := id == &"gift_magnet" and gift_magnet_stacks == 0
	grant_upgrade(id)
	var revealed: Array[Dictionary] = []
	if id == &"defuse_kit" and stacked_upgrades[id] == DEFUSE_KIT_MAX_STACKS:
		var barrier_offer := upgrade_offer(&"barrier")
		if not barrier_offer.is_empty():
			intermission_shop.upgrade_queue.push_front(barrier_offer)
	if first_gih_magnet:
		for magnet in SPECIALTY_MAGNETS:
			var unlocked := upgrade_offer(magnet)
			if not unlocked.is_empty():
				revealed.append(unlocked)
	$SoundEffects.play_cue(&"pick_upgrade")
	var excluded: StringName = SHIELD_BUFF_UPGRADES.get(id, &"")
	if id in SPECIALTY_MAGNETS:
		excluded = &"debuff_magnet" if id == &"aggro_magnet" else &"aggro_magnet"
	intermission_shop.replace_upgrade(id, shop_balance(), revealed, excluded)
	refresh_wrists()


# Ownership still controls prices, stacking and prerequisites, even for inert purchases.
func reset_upgrade_defenses() -> void:
	barrier_hits = 0 if prisoner else barrier_stacks
	shields = int(not prisoner and shield_upgrade and &"dependance" not in owned_delusions)
	hand_shields.fill(shields)


func sync_class_equipment() -> void:
	if port.diver_enabled != (selected_class == "Diver"):
		port.interrupt_dive(true)
		port.diver.reset()
	port.diver_enabled = selected_class == "Diver"
	port.ice_skates_equipped = traversal_upgrades.has(&"ice_skates")
	port.skate_traction = not prisoner
	port.spring_step_equipped = traversal_upgrades.has(&"spring_step") and not prisoner
	port.propeller_hat_equipped = traversal_upgrades.has(&"propeller_hat") and not prisoner
	port.helmet_equipped = traversal_upgrades.has(&"helmet") and not prisoner
	port.jet_boosters_equipped = traversal_upgrades.has(&"jet_boosters") and not prisoner
	port.hourglass_equipped = booster_upgrades.has(&"miniature_hourglass") and not prisoner
	var jumps := int(booster_upgrades.has(&"double_jump")) + int(booster_upgrades.has(&"pocket_bell"))
	port.max_air_jumps = 0 if prisoner else jumps
	port.air_jumps = mini(port.air_jumps, port.max_air_jumps)
	var wings := int(booster_upgrades.has(&"quixotic_wing")) + int(booster_upgrades.has(&"transient_pennon"))
	if wings > 0:
		booster_upgrades.erase(BLOSSOM)
	var capacity := 0.0 if prisoner else (3.0 if booster_upgrades.has(BLOSSOM) else FLIGHT_SECONDS_PER_WING * wings)
	if capacity > port.flight_capacity:
		port.add_flight_time(capacity - port.flight_capacity)
	else:
		port.flight_capacity = capacity
		port.flight_remaining = minf(port.flight_remaining, capacity)


func grant_upgrade(id: StringName) -> void:
	if id == BLOSSOM:
		if not has_shop_wings():
			booster_upgrades[BLOSSOM] = true
			sync_class_equipment()
		return
	if not MODPACKS.allows(id, active_modpacks):
		return
	if id in FLIGHT_UPGRADES:
		booster_upgrades.erase(BLOSSOM)
	if STACKED_UPGRADES.has(id):
		stacked_upgrades[id] = mini(stacked_upgrades.get(id, 0) + 1, upgrade_limit(id, STACKED_UPGRADES[id].prices.size()))
		return
	if TRAVERSAL_UPGRADES.has(id):
		if id == &"war_horse" and (level_number < 23 or not traversal_upgrades.has(&"birthday_pony")):
			return
		if id == &"altar_boons":
			traversal_upgrades[id] = int(traversal_upgrades.get(id, 0)) + 1
			return
		traversal_upgrades[id] = true
		sync_class_equipment()
		return
	match id:
		&"medal": medal_equipped = true
		&"fanny_pack": fanny_pack_equipped = true
		&"shield": shield_upgrade = true
		&"barrier":
			if MODPACKS.casual or stacked_upgrades.get(&"defuse_kit", 0) >= DEFUSE_KIT_MAX_STACKS:
				barrier_stacks += 1
		&"quixotic_wing", &"transient_pennon", &"ninja_belt", &"shark_tail", &"miniature_hourglass", &"double_jump", &"pocket_bell", &"grace_wings", &"matrix_tetrahedron", &"enhancing_thew":
			booster_upgrades[id] = true
			if id == &"double_jump":
				double_jump_purchase_level = level_number
			sync_class_equipment()
		&"paycheck":
			paycheck_stacks += 1
		&"business":
			business_stacks += 1
			golden_multiplier += 0.25
		&"gift_magnet":
			gift_magnet_stacks += 1
		_:
			movement_upgrade_stacks[id] = movement_upgrade_stacks.get(id, 0) + 1
			apply_jump_upgrades()


func play_shop_pick(kind: StringName) -> void :
	match kind:
		&"enemy": $SoundEffects.play_cue(&"pick_enemy")
		&"curse": $SoundEffects.play_cue(&"pick_curse")
		&"greater": $SoundEffects.play_cue(&"pick_greater")
		&"delusion": $SoundEffects.play_cue(&"pick_delusion")
		&"upgrade", &"blossom": $SoundEffects.play_cue(&"pick_upgrade")


func cleanse_booster_debuffs() -> void :
	if prisoner:
		return
	water_gravity_remaining = 0.0
	water_gravity_multiplier = 1.0
	if cleanse_cooldown > 0.0 or not booster_upgrades.has(&"ninja_belt"):
		return
	if infection and infection.severity >= 2:
		return
	var cleansed:= overtuned_bells > 0 or concussion_remaining > 0.0
	concussion_remaining = 0.0
	if hazard_overtuned_remaining > 0.0:
		hazard_overtuned_remaining = 0.0
		update_overtuned(false)
	for bell in bells:
		bell.clear_overtuned()
	if infection and infection.clear_player():
		apply_jump_upgrades()
		cleansed = true
	if cleansed:
		cleanse_cooldown = HOURGLASS_CLEANSE_COOLDOWN if port.hourglass_equipped else CLEANSE_COOLDOWN


func can_use_abilities(medal_blocks_abilities: bool) -> bool:
	return not prisoner and not medal_blocks_abilities and (not infection or infection.severity < 2)


func gravity_coil_active(abilities_enabled: bool) -> bool:
	if prisoner or not abilities_enabled or menu_panel.visible or not traversal_upgrades.has(&"advanced_gravity_coil"):
		return false
	for i in hands.size():
		if hand_visuals[i].visible and hands[i].global_position.y > head.global_position.y and hands[i].get_float(&"trigger") >= 0.65:
			return true
	return false


func apply_jump_upgrades() -> void :
	var strength := 1.2 if prisoner else (1.1 if spirit.active else 1.0)
	for id in movement_upgrade_stacks:
		strength += MOVEMENT_UPGRADES[id].bonus * movement_upgrade_stacks[id] / 100.0
	if infection and infection.severity > 0:
		strength *= 0.9
	if &"perseverance" in owned_delusions and is_instance_valid(medal) and medal.holder >= 0:
		strength *= 0.75
	strength *= burnout_movement * (1.25 if star_mart_buff > 0.0 else 1.0)
	strength *= 1.4 if confidence_remaining > 0.0 else (1.1 if panic_remaining > 0.0 else 1.0)
	port.jump_multiplier = base_jump_multiplier * strength
	port.max_jump_speed = base_max_jump_speed * strength * player_size


func spend_reroll(kind: StringName) -> void :
	if online.guest():
		return
	rerolls[kind] -= 1


func medal_selection_payout(id: StringName) -> int:
	var payout: int = medal_curses.curse_payout(id)
	return floori(payout * 1.5) if &"perseverance" in owned_delusions else payout


func accept_medal_curse(id: StringName) -> void:
	golden_gihs += medal_selection_payout(id)
	medal_curses.choose(id, level_number, temporary_curse_length(MEDAL_CURSES.DURATION))
	if &"overconfidence" in owned_delusions:
		convert_temporary_curse(id)
		medal_curses.active.pop_back()
	$SoundEffects.play_cue(&"pick_curse")
	intermission_shop.set_balance(shop_balance())
	refresh_wrists()


func finish_intermission(selections: Dictionary) -> void :
	if online.guest():
		return
	if run_start_pending:
		return
	if progression_time > 0.0:
		intermission_waiting_for_notices = selections
		return
	medal_curses.pending = false
	purification_pending = false
	purification_wished = false
	settle_duality(selections)
	level_selections = selections.duplicate()
	chaos_pending = &""
	var chaos_pick: Dictionary = selections.get(&"chaos", {})
	if not chaos_pick.is_empty():
		match chaos_pick.category:
			&"enemy": record_enemy_selection(chaos_pick.id)
			&"curse": add_permanent_curse(chaos_pick.id)
			&"greater": apply_greater(chaos_pick.id)
			&"upgrade": grant_upgrade(chaos_pick.id)
	if selections.get(&"blossom") == BLOSSOM:
		grant_upgrade(BLOSSOM)
	enter_level()


func record_enemy_selection(id: StringName) -> void:
	if id == &"scrapmaw" and level_number < SCRAPMAW.FIRST_LEVEL:
		return
	if id in [&"void_icbm", &"scrapmaw"]:
		enemy_counts[id] = 1
	else:
		enemy_counts[id] += 1


func enter_level() -> void :
	if in_level:
		return
	# A force queued during shopping or a retry must preserve the completed choices.
	if not online.guest() and queued_events.has(&"pylons") and level_number < PYLON_MIN_LEVEL:
		progress_to_level(PYLON_MIN_LEVEL, false)
	var carried_celestial: CELESTIAL_PRESENTATION
	if is_instance_valid(celestial):
		celestial_presented_pylons = maxi(celestial_presented_pylons, pyloned_levels)
		if celestial.running and celestial.cutscene:
			carried_celestial = celestial
			if celestial.get_parent() != self:
				celestial.reparent(self, true)
			celestial = null
	in_level = true
	level_starting = true
	online.begin()
	spawn_slots.clear()
	menu_panel.hide()
	$Music.stop()
	discard_geometry()
	celestial = carried_celestial
	debug_apply_edits()

	await get_tree().process_frame
	await get_tree().process_frame
	geometry = LEVEL.instantiate()
	geometry.level_number = level_number
	geometry.boss_round = boss_round()
	if level_number < TILE_GROWTH_TRANSITION_LEVEL:
		geometry.gih_tile_count = roundi(next_tile_budget)
	else:
		geometry.route_tile_target = roundi(scaled_route_budget())
	level_start_golden_gihs = golden_gihs
	geometry.echo_allowed = level_number >= ECHO.FIRST_LEVEL
	geometry.duality_eligible = level_number >= duality_next_level
	geometry.delusions_available = not delusion_offers(false).is_empty() or (wish_charges > 0 and not delusion_offers(true).is_empty())
	geometry.burnout = &"burnout" in owned_delusions
	geometry.more_altars = traversal_upgrades.has(&"more_altars")
	geometry.gambling = &"gambling" in owned_delusions
	geometry.greed_delusion = &"greed" in owned_delusions
	geometry.vandalism = not boss_round() and &"vandalism" in owned_delusions
	guardian_enraged = geometry.vandalism
	geometry.curses_forced = &"ignorance" in owned_delusions
	geometry.protection_allowed = level_number >= PROTECTION.FIRST_LEVEL
	geometry.protection_forced = traversal_upgrades.has(&"drowned_aegis")
	geometry.purgatory_allowed = level_number >= PURGATORY.FIRST_LEVEL and level_number > purgatory_blocked_through
	geometry.purification_allowed = level_number >= PURIFICATION.FIRST_LEVEL and level_number > purification_blocked_through and not geometry.curses_forced
	geometry.perfection_allowed = level_number >= PERFECTION.FIRST_LEVEL and level_selections.get(&"upgrade_shop_opened", false)
	geometry.reroll_allowed = rerolls[&"curse"] >= REROLL_ALTAR.COST
	geometry.wishes_altar_present = wishes_available_next_level and not boss_round()
	if level_number > wishes_blocked_through:
		geometry.wishes_spawn_weight = 0.04 if wishes_activated else 0.2
	geometry.altar_count = CHANCE_ALTAR.slots_for_level(level_number)
	geometry.forced_altar = forced_altar
	forced_altar = ""
	geometry.focus_gih_glow = level_number >= 25
	geometry.first_level = level_number == 1
	geometry.alternate_colors = alternate_colors
	geometry.intermission_choices = level_selections.duplicate()
	var choice: StringName = level_selections.get(&"enemy", &"placeholder")
	if enemy_counts.has(choice):
		record_enemy_selection(choice)
	var greater: StringName = level_selections.get(&"greater",&"")
	apply_greater(greater)
	add_permanent_curse(level_selections.get(&"curse", &""))
	if conceit_pending:
		apply_conceit_reroll()
	var desire_curses: Array[StringName] = []
	for i in desire_curses_pending:
		var pool := normal_pool().filter(func(offer):
			return offer.id not in desire_curses and (&"hoarding" in owned_delusions or INTERMISSION_SHOP.enemy_requirements_met(offer, enemy_counts)))
		if pool.is_empty():
			break
		var curse: StringName = pool.pick_random().id
		add_permanent_curse(curse)
		desire_curses.append(curse)
	desire_curses_pending = 0
	if greater_owned.has(&"mania") or not medal_curses.active.is_empty() or not altar_curse_rewards.is_empty() or perfection_curses_pending:
		save_permanent_curse_state()
		for curse in medal_curses.active:
			apply_curse(curse.id)
		var timed_names := PackedStringArray()
		for curse in medal_curses.active:
			timed_names.append("%s (%d)" % [String(curse.id).capitalize(), curse.end_level - level_number])
		if not timed_names.is_empty():
			temporary_curse_bar.text = "Medal   " + "  •  ".join(timed_names)
		apply_altar_curse_rewards()
		if perfection_curses_pending:
			apply_perfection_curses()
		if greater_owned.has(&"mania"):
			roll_mania()
		temporary_curse_bar.visible = not temporary_curse_bar.text.is_empty()
	debug_apply_temporary_curses()
	if &"overconfidence" in owned_delusions:
		golden_multiplier += 0.3 * overconfidence_conversions
	update_hoarding_yield()
	geometry.fragile_gihs = normal_stacks.has(&"fragile_gihs")
	geometry.lap_two = normal_stacks.has(&"lap_two")
	if geometry.fragile_gihs:
		golden_multiplier += 0.75
	elif geometry.lap_two:
		golden_multiplier += 0.25
	geometry.scattered = normal_stacks.has(&"scattered_gihs")
	geometry.beacon_mirage = normal_stacks.has(&"beacon_mirage")
	reset_upgrade_defenses()
	hand_shield_invincibility.fill(0.0)
	update_shield_visuals()
	if savory_since >= 0:
		golden_multiplier += 0.15 + 0.05 * floori((level_number - savory_since) / 5.0)
	geometry.gih_idol_stacks = stacked_upgrades.get(&"gih_idol", 0)
	geometry.gih_idol_pity = gih_idol_pity
	geometry.fanny_pack_equipped = fanny_pack_equipped
	geometry.corrosion = &"corrosion" in owned_delusions
	geometry.trih_multiplier = (1 << more_trihs) if level_number >= PROGRESSION.unlock(PROGRESSION.TRIPMINES) else 0
	geometry.trih_scale = 1.0 + 0.3 * normal_stacks.get(&"bigger_trihs", 0)
	if online.active():
		seed(online.world_seed)
		if online.guest():
			geometry.set_meta(&"replica",true)
	add_child(geometry)
	if is_instance_valid(celestial):
		celestial.reparent(geometry, true)
		celestial.move_above_spawn(geometry.get_node("Spawn").global_position)
	if greater_owned.has(&"hollow_tiles"):
		geometry.prepare_hollow()
	generated_route_tile_count = geometry.route_tiles.size()
	if level_number >= TILE_GROWTH_TRANSITION_LEVEL:
		# The growth curve carries the unscaled budget and any generation retry overage.
		generated_route_tile_count += roundi(next_tile_budget) - geometry.route_tile_target
	if not boss_round():
		wishes_available_next_level = geometry.wishes_altar_present
	if geometry.vandalism:
		geometry.generate_passage(geometry.get_node("Spawn").global_position, true)
	if traversal_upgrades.has(&"radar"):
		radar = RADAR.new()
		geometry.add_child(radar)
	cache_cadence_locations()
	geometry.gihs_changed.connect(on_gihs_changed)
	geometry.golden_gihs_collected.connect(add_golden_gihs)
	geometry.fanny_pack_tile_completed.connect(credit_golden_gihs)
	geometry.all_golden_gihs_collected.connect($SoundEffects.play_cue.bind(&"all_gold"))
	geometry.beacon_opening.connect(convert_beacon_marts, CONNECT_ONE_SHOT)
	geometry.beacon_opened.connect(on_beacons_opened)
	geometry.collapse_started.connect(on_pylon_collapse, CONNECT_ONE_SHOT)
	geometry.collapse_started.connect(begin_cadence_encore, CONNECT_ONE_SHOT)
	geometry.collapse_started.connect(activate_confidence, CONNECT_ONE_SHOT)
	if medal_equipped:
		geometry.beacon_opened.connect(spawn_medal, CONNECT_ONE_SHOT)
	port.gravity_scale = burnout_gravity()
	spawn_center = geometry.get_node("Spawn").global_position
	spawn_angle = 0.0
	if normal_stacks.has(&"random_spawn") and not geometry.pickups.is_empty():
		spawn_center = geometry.safe_gih_location()
		spawn_angle = randf() * TAU
		make_spawn_pad()
		place_player(spawn_center + Vector3.UP * 0.20)
	else:
		reset_level_spawn()
	geometry.golden_phase_started.connect(on_savory_collapse, CONNECT_ONE_SHOT)
	refresh_wrists()
	if desktop_preview:
		rig.position = Vector3.ZERO
		head.position = Vector3(9, 11, 15)
		head.look_at(Vector3.ZERO)
	await get_tree().create_timer(1.0, false).timeout
	setup_traversal()
	if online.active():
		seed(online.world_seed ^ 0x4342)
	spawn_level_enemies()
	debug_spawn_temporary_enemies()
	if traversal_upgrades.has(&"star_marts"):
		spawn_star_mart()
	if &"hoarding" in owned_delusions:
		for enemy: StringName in HOARDING_ENEMIES:
			if enemy_counts.get(enemy, 0) == 0 and (enemy != &"operator" or not malfunction):
				spawn_enemy(enemy, Vector3.INF, 0.0, 1.0, false, true, true)
	for i in perfection_extra_enemies:
		var pool := available_enemies(true).filter(func(enemy): return encounter_can_spawn(enemy.id))
		if not pool.is_empty():
			spawn_enemy(pool.pick_random().id, Vector3.INF, 0.0, 1.0, false, false, true)
	perfection_extra_enemies = 0
	if jackpot_curse and not boss_round():
		var spawn: Node3D = geometry.get_node("Spawn")
		roll_chance("Jackpot", spawn.global_position, null, false, maxi(1, normal_stacks.get(&"jackpot", 0)))
	$Music.play_level(level_number)
	$SoundEffects.play_cue(&"level_start")
	level_events = queued_events
	queued_events = {}
	event_delay = 5.0
	debug_maw_only = false
	if not boss_round() and level_events.has(&"hunk") and not is_instance_valid(husk):
		# Record a trail without adding a damaging Husk or changing ownership.
		husk = HUSK.new()
		husk.moving = true
		geometry.add_child(husk)
	level_starting = false
	online.ready_world()


func apply_greater(id: StringName) -> void:
	if id == &"hunger":
		if MODPACKS.allows(id, active_modpacks) and normal_stacks.has(&"red_marts"):
			greater_owned[id] = true
		return
	if id == &"mart_slide" and greater_owned.has(&"water_planet"):
		return
	if id == &"water_planet" and level_number >= 20 and normal_stacks.has(&"bigger_marts") and not greater_owned.has(&"mart_slide") and not normal_stacks.has(&"mart_slide"):
		greater_owned[id] = true
		return
	if id == &"ouroboros" and level_number >= 10 and enemy_counts[&"husk"] >= 2:
		greater_owned[id] = true
		return
	if id == &"joined_symphony" and enemy_counts[&"cadence"] > 0 and enemy_counts[&"bell"] > 0:
		greater_owned[id] = true
		return
	if id == &"hollow_tiles" and level_number > 15 and enemy_counts[&"icbm"] > 0:
		greater_owned[id] = true
		return
	if id == &"mass_infection" and level_number >= 20 and enemy_counts[&"flesh"] > 0:
		greater_owned[id] = true
		return
	if id == &"oblivion":
		greater_owned[id] = true
		return
	if id == &"destroyer" and enemy_counts[&"husk"] > 0:
		greater_owned[id] = true
		return
	if id == &"dimensional_beams" and level_number >= 10 and enemy_counts[&"scrapmaw"] > 0:
		greater_owned[id] = true
		return
	if id == &"tantrum" and level_number >= 15 and enemy_counts[&"baby"] > 0:
		greater_owned[id] = true
		return
	if id == &"malfunction" and (enemy_counts[&"operator"] > 0 or &"hoarding" in owned_delusions):
		malfunction = true
	elif id in [&"trap_card", &"void_implosions", &"mania", &"one_less_choice"] and not greater_owned.has(id):
		greater_owned[id] = true
		if id == &"trap_card":
			enemy_counts[&"random"] += 3


func apply_curse(curse: StringName) -> void:
	if MODPACKS.excluded(curse):
		return
	if curse == &"mart_slide" and greater_owned.has(&"water_planet"):
		return
	if curse in [&"run", &"barotrauma", &"minefield", &"concussive_blast", &"seahorse",
		&"jumping_instruments", &"resonating_shockwaves", &"alluring_arrangement", &"encore",
		&"leo", &"sagittarius", &"lost_embers", &"scorched_earth", &"incendiary_shrapnel", &"magic_missile",
		&"camouflage", &"ambush", &"accurate_telefragger", &"beacon_mart", &"efficient_coolant", &"supersonic_lasers", &"cross_beams"]:
		normal_stacks[curse] = mini(normal_stacks.get(curse, 0) + 1, curse_stack_cap(curse, 2 if curse == &"minefield" else 1))
		return
	if curse in [&"fragile_gihs", &"lap_two"]:
		if level_number >= 8 and not normal_stacks.has(&"fragile_gihs") and not normal_stacks.has(&"lap_two"):
			normal_stacks[curse] = 1
		return
	if curse in [&"random_spawn", &"scattered_gihs", &"savory_ring", &"nothing", &"bigger_marts", &"volatile_implosions", &"beacon_mirage", &"weaker_jump_pads", &"bloodier_meat", &"airborne_flesh", &"springloaded", &"horse_skipping", &"bigger_blast", &"problem_child", &"big_baby", &"baby_steps", &"red_marts", &"shotgun"]:
		var stacks: int = normal_stacks.get(curse, 0) + 1
		if curse in HOARDING_STACKS and curse != &"bigger_marts":
			stacks = mini(stacks, curse_stack_cap(curse, 2 if curse == &"bigger_blast" else 1))
		normal_stacks[curse] = stacks
		if curse == &"savory_ring":
			savory_since = level_number
	if curse in [&"closer_husk", &"further_husk", &"taller_husk", &"husk_express"]:
		husk_curses[curse] = true
	if curse == &"more_trihs":
		more_trihs = mini(more_trihs + 1, 2)
	elif curse == &"bigger_trihs":
		bigger_trihs = true
		normal_stacks[curse] = mini(normal_stacks.get(curse, 0) + 1, curse_stack_cap(curse, 1))
	if curse == &"more_ringing":
		more_ringing = true
	if curse == &"concussion":
		concussion_curse = true
	if curse == &"mighty_gong":
		mighty_gong = true
	if curse in [&"tweaked_odds", &"high_roller"]:
		odds_curse[curse] = true
	elif curse == &"jackpot":
		jackpot_curse = true
		normal_stacks[curse] = mini(normal_stacks.get(curse, 0) + 1, curse_stack_cap(curse, 1))
	lower_gravity = lower_gravity or curse == &"lower_gravity"
	higher_gravity = higher_gravity or curse == &"higher_gravity"


func roll_mania() -> void:
	var rolled := []
	var names := PackedStringArray()
	for i in 2:
		var pool := normal_pool().filter(func(offer):
			return offer.id not in rolled and (&"hoarding" in owned_delusions or INTERMISSION_SHOP.enemy_requirements_met(offer, enemy_counts)))
		if pool.is_empty(): break
		var option: Dictionary = pool.pick_random()
		if &"overconfidence" in owned_delusions:
			convert_temporary_curse(option.id)
		else:
			apply_curse(option.id)
			mania_active.append(option.id)
			if temporary_curse_length(1) > 1:
				altar_curse_rewards.append({"id": option.id, "title": option.title, "start_level": level_number + 1,
					"end_level": level_number + temporary_curse_length(1), "yield_bonus": 0.0})
		rolled.append(option.id)
		names.append(option.title)
	if not names.is_empty():
		if not temporary_curse_bar.text.is_empty():
			temporary_curse_bar.text += "\n"
		temporary_curse_bar.text += "Mania   " + "  •  ".join(names)

func spend_barrier() -> bool:
	if barrier_hits == 0: return false
	barrier_hits -= 1
	return true

# All ring spawns draw from one shuffled set per level. Keep offsets local
# so Random Spawn can move and rotate the entire formation.
var spawn_slots: Array[Vector3] = []


func spawn_point() -> Vector3:
	if spawn_slots.is_empty():
		for ring in range(1, 2 + floori(level_number / 5.0)):
			var spots := 8 * ring
			for slot in spots:
				var direction := Vector3.FORWARD.rotated(Vector3.UP, TAU * slot / spots)
				spawn_slots.append(direction * (16.0 * ring))
		spawn_slots.shuffle()
	var offset: Vector3 = spawn_slots.pop_back()
	offset.y = 2.0 + randi_range(-3, 3)
	return geometry.to_local(spawn_center) + offset.rotated(Vector3.UP, spawn_angle)


func temporary_enemies(count: int) -> void:
	if boss_round():
		return
	for i in count:
		var pool := altar_enemy_pool().filter(func(o): return o.id != &"cadence")
		if pool.is_empty(): return
		spawn_enemy(pool.pick_random().id, Vector3.INF, 0.0, 1.0, true, false, true)

func on_savory_collapse() -> void:
	if savory_since < 0:
		return
	spawn_budgeted_enemies(floori(level_number / 3.0))

func spawn_budgeted_enemies(points: int, bypass_level := false) -> void:
	if boss_round():
		return
	var pool := available_enemies(false, true, true) if bypass_level else altar_enemy_pool()
	while points >= 2:
		var affordable := pool.filter(func(o): return maxi(2,o.min_level) <= points and encounter_can_spawn(o.id, bypass_level))
		if affordable.is_empty(): break
		var pick: Dictionary = affordable.pick_random()
		points -= maxi(2,pick.min_level)
		spawn_enemy(pick.id, Vector3.INF, 0.0, 1.0, true, bypass_level, true)

func activate_purgatory(altar: PURGATORY, echoed := false, wished := false) -> void:
	if not in_level or not is_instance_valid(altar) or not geometry.altars.has(altar): return
	if not echoed and not altar.can_activate(): return
	var greed := echoed or altar.phase == PURGATORY.Phase.GREED
	if not echoed:
		previous_altar = &"Greed"
		altar.consume()
		nearby_altar = null
	$SoundEffects.play_cue(&"altar_activate")
	if greed:
		if wished:
			wish_charges -= 1
		altar_popup.text = apply_greed(wished)
	else:
		purgatory_blocked_through = level_number + 3
		altar_popup.text = "Purgatory delayed for three levels"
	altar_result_time = ALTAR_POPUP_SECONDS
	altar_popup.show()
	refresh_wrists()

func apply_greed(wished: bool) -> String:
	var enhanced := &"greed" in owned_delusions
	var enhanced_yield := enhanced and not enhanced_greed_used
	enhanced_greed_used = enhanced_greed_used or enhanced
	golden_multiplier = (golden_multiplier + (1.25 if enhanced_yield else 0.75)) * (2.0 if enhanced_yield else 1.5)
	if not wished:
		spawn_budgeted_enemies(floori(level_number * 1.5 * (1.75 if enhanced else 1.0)), enhanced)
	return PURGATORY.ENHANCED_GREED_MESSAGE if enhanced_yield else PURGATORY.GREED_MESSAGE

func altar_reward_reserves(offer: Dictionary) -> bool:
	return altar_curse_rewards.any(func(reward):
		return reward.id != &"" and (reward.id == offer.id or reward.id == offer.get("excludes_curse")))


func altar_curse_pool() -> Array[Dictionary]:
	# Check prerequisites against permanent state, then rule out active and queued conflicts.
	var live_pool := normal_pool()
	var live_ids := live_pool.map(func(offer): return offer.id)
	var permanent_pool := live_pool
	if not temporary_backup.is_empty():
		var live_state := {}
		for key in temporary_backup:
			live_state[key] = get(key)
			set(key, temporary_backup[key])
		permanent_pool = normal_pool()
		for key in live_state:
			set(key, live_state[key])
	return permanent_pool.filter(func(offer):
		return offer.id in live_ids and medal_curses.active_count(offer.id) == 0 and not altar_reward_reserves(offer) \
			and (&"hoarding" in owned_delusions or INTERMISSION_SHOP.enemy_requirements_met(offer, enemy_counts)))


func altar_accepts_wish(altar: CHANCE_ALTAR) -> bool:
	if altar is ECHO:
		return previous_altar in [&"Chance", &"Greed", &"Curses", &"Passage"]
	if altar is PURGATORY:
		return altar.phase == PURGATORY.Phase.GREED
	return altar is CHAOS or altar is PURIFICATION or altar is CURSES or altar is REROLL_ALTAR or altar is PASSAGE or altar is PERFECTION


func activate_perfection_altar(altar: PERFECTION, wished: bool) -> void:
	if wished:
		wish_charges -= 1
		perfection_discount_level = level_number + 1
		altar_popup.text = "Next intermission: Upgrade Shop · 10% off"
	else:
		perfection_skip_pending = true
		altar_popup.text = "Finish this level to skip to Level %d · 2 temporary curses · %d extra enemies" % [
			PERFECTION.next_upgrade_shop(level_number), perfection_uses * 2]
	altar.consume()
	nearby_altar = null
	$SoundEffects.play_cue(&"altar_activate")
	altar_result_time = ALTAR_POPUP_SECONDS
	altar_popup.show()
	refresh_wrists()


func apply_perfection_curses() -> void:
	perfection_curses_pending = false
	var names := PackedStringArray()
	for i in 2:
		var pool := altar_curse_pool()
		if pool.is_empty():
			break
		var offer: Dictionary = pool.pick_random()
		if &"overconfidence" in owned_delusions:
			convert_temporary_curse(offer.id)
			names.append(offer.title + " (permanent)")
		else:
			var reward := {"id": offer.id, "title": offer.title, "start_level": level_number,
				"end_level": level_number + temporary_curse_length(PERFECTION.CURSE_LEVELS), "yield_bonus": 0.0}
			altar_curse_rewards.append(reward)
			apply_curse(offer.id)
			names.append(altar_curse_notice(reward))
	append_altar_curse_notice(names)


func activate_reroll_altar(altar: REROLL_ALTAR, wished: bool) -> void:
	if wished or rerolls[&"curse"] >= REROLL_ALTAR.COST:
		if wished:
			wish_charges -= 1
		else:
			rerolls[&"curse"] -= REROLL_ALTAR.COST
		free_reroll_shops += 1
		if &"gambling" in owned_delusions:
			previous_altar = &"Reroll"
		altar.consume()
		nearby_altar = null
		$SoundEffects.play_cue(&"altar_activate")
		altar_popup.text = "Unlimited rerolls at your next Curse or Chaos shop"
	else:
		altar_popup.text = "Requires %d Curse rerolls" % REROLL_ALTAR.COST
	altar_result_time = ALTAR_POPUP_SECONDS
	altar_popup.show()
	refresh_wrists()


func activate_wishes_altar(altar: WISHES) -> void:
	var granted := 1 if wishes_activated else 3
	wish_charges += granted
	if &"gambling" in owned_delusions:
		previous_altar = &"Wishes"
	wishes_activated = true
	wishes_available_next_level = false
	wishes_blocked_through = level_number + WISHES.COOLDOWN
	altar.consume()
	nearby_altar = null
	$SoundEffects.play_cue(&"altar_activate")
	altar_popup.text = "Granted %d %s" % [granted, "Wish" if granted == 1 else "Wishes"]
	altar_result_time = ALTAR_POPUP_SECONDS
	altar_popup.show()
	refresh_wrists()


func activate_curse_altar(altar: CHANCE_ALTAR, wished: bool) -> void:
	var pool := altar_curse_pool()
	if pool.is_empty():
		altar_popup.text = "No eligible curses available"
	else:
		var ignorance := &"ignorance" in owned_delusions
		var duration := temporary_curse_length(CURSES.REWARD_LEVELS)
		var bonus := CURSES.YIELD_BONUS * (1.5 if ignorance else 1.0)
		var names := PackedStringArray()
		var yield_reward := {"id": &"", "title": "", "start_level": level_number,
			"end_level": level_number + CURSES.REWARD_LEVELS, "yield_bonus": bonus}
		altar_curse_rewards.append(yield_reward)
		if wished:
			wish_charges -= 1
			names.append("Wish prevented the curses")
		else:
			for i in (2 if ignorance else 1):
				if pool.is_empty():
					break
				var offer: Dictionary = pool.pick_random()
				pool.erase(offer)
				var excluded: StringName = offer.get("excludes_curse", &"")
				pool = pool.filter(func(item): return item.id != excluded)
				if &"overconfidence" in owned_delusions:
					save_permanent_curse_state()
					convert_temporary_curse(offer.id, true)
					golden_multiplier += 0.3
					names.append(offer.title + " (permanent)")
				else:
					save_permanent_curse_state()
					var reward := {"id": offer.id, "title": offer.title, "start_level": level_number,
						"end_level": level_number + duration, "yield_bonus": 0.0}
					altar_curse_rewards.append(reward)
					apply_live_curse(offer.id)
					names.append(altar_curse_notice(reward))
		golden_multiplier += bonus
		update_hoarding_yield()
		append_altar_curse_notice(names)
		previous_altar = &"Echo" if altar is ECHO else &"Curses"
		altar.consume()
		nearby_altar = null
		$SoundEffects.play_cue(&"altar_activate")
		altar_popup.text = "%s · +%s× Golden Gift yield for %d levels" % ["  •  ".join(names), str(bonus), CURSES.REWARD_LEVELS]
	altar_result_time = ALTAR_POPUP_SECONDS
	altar_popup.show()
	refresh_wrists()


func save_permanent_curse_state() -> void:
	if not temporary_backup.is_empty():
		return
	for key in NORMAL_STATE:
		var value = get(key)
		temporary_backup[key] = value.duplicate() if value is Dictionary else value


func altar_curse_notice(reward: Dictionary) -> String:
	var title: String = reward.title if reward.id != &"" else "+%s× Golden Gift yield" % str(reward.get("yield_bonus", CURSES.YIELD_BONUS))
	return "%s (%d)" % [title, reward.end_level - level_number]


func append_altar_curse_notice(names: PackedStringArray) -> void:
	if names.is_empty():
		return
	if not temporary_curse_bar.text.is_empty():
		temporary_curse_bar.text += "\n"
	temporary_curse_bar.text += "Altar   " + "  •  ".join(names)
	temporary_curse_bar.show()


func apply_altar_curse_rewards() -> void:
	var names := PackedStringArray()
	for reward in altar_curse_rewards:
		if level_number < reward.start_level or level_number >= reward.end_level:
			continue
		if reward.id != &"":
			apply_curse(reward.id)
		golden_multiplier += reward.get("yield_bonus", CURSES.YIELD_BONUS)
		names.append(altar_curse_notice(reward))
	append_altar_curse_notice(names)


func apply_live_curse(id: StringName) -> void:
	var old_savory := savory_since
	var old_mart_stacks: int = normal_stacks.get(&"bigger_marts", 0)
	apply_curse(id)
	sync_live_curse_state(old_savory)
	match id:
		&"nothing":
			temporary_enemies(mini(8, floori(level_number / 5.0)))
		&"jackpot":
			roll_chance("Jackpot", geometry.get_node("Spawn").global_position)
		&"random_spawn":
			if not geometry.pickups.is_empty():
				spawn_center = geometry.safe_gih_location()
				spawn_angle = randf() * TAU
				make_spawn_pad()
				place_player(spawn_center + Vector3.UP * 0.20)
		&"bigger_marts":
			if normal_stacks.get(&"bigger_marts", 0) > old_mart_stacks:
				spawn_enemy(&"mart")
		&"encore":
			if geometry.golden_phase and not geometry.beacon_open:
				begin_cadence_encore()
		&"red_marts":
			for mart in marts:
				if mart.water_kind == 0 or (mart.water_kind > 0 and greater_owned.has(&"hunger")):
					spawn_red_mart(spawn_point())


func clear_temporary_curses() -> void:
	var old_savory := savory_since
	for key in temporary_backup:
		var value = temporary_backup[key]
		set(key, value.duplicate() if value is Dictionary else value)
	medal_curses.active.clear()
	mania_active.clear()
	var remaining_rewards := PackedStringArray()
	altar_curse_rewards = altar_curse_rewards.filter(func(reward): return reward.get("yield_bonus", CURSES.YIELD_BONUS) > 0.0)
	for reward in altar_curse_rewards:
		reward.id = &""
		reward.title = ""
		if level_number < reward.end_level:
			remaining_rewards.append(altar_curse_notice(reward))
	temporary_curse_bar.text = ""
	temporary_curse_bar.hide()
	append_altar_curse_notice(remaining_rewards)
	sync_live_curse_state(old_savory)
	update_hoarding_yield()


func sync_live_curse_state(old_savory: int, preserve_generation := false) -> void:
	port.gravity_scale = burnout_gravity()
	golden_multiplier += savory_yield(savory_since) - savory_yield(old_savory)
	var fragile := normal_stacks.has(&"fragile_gihs")
	var lap := normal_stacks.has(&"lap_two")
	golden_multiplier += (0.75 if fragile else 0.0) + (0.25 if lap else 0.0) \
		- (0.75 if geometry.fragile_gihs else 0.0) - (0.25 if geometry.lap_two else 0.0)
	geometry.update_live_collapse_curses(fragile, lap)
	if not preserve_generation:
		geometry.set_live_scattered(normal_stacks.has(&"scattered_gihs"))
		geometry.update_live_trihs((1 << more_trihs) if level_number >= PROGRESSION.unlock(PROGRESSION.TRIPMINES) else 0, 1.0 + 0.3 * normal_stacks.get(&"bigger_trihs", 0))
		geometry.update_live_beacon_mirage(normal_stacks.has(&"beacon_mirage"))
	if infection:
		infection.bloodier_meat = normal_stacks.get(&"bloodier_meat", 0)
		infection.airborne_flesh = normal_stacks.has(&"airborne_flesh")
		infection.mass_infection = greater_owned.has(&"mass_infection")
	if traversal:
		traversal.update_mine_curses(normal_stacks.has(&"run"), normal_stacks.has(&"barotrauma"),
			normal_stacks.get(&"minefield", 0))
		traversal.seahorse = normal_stacks.has(&"seahorse")
	if husk:
		husk.spacing = 0.6 if husk_curses.has(&"closer_husk") else (1.6 if husk_curses.has(&"further_husk") else 1.2)
		husk.express = husk_curses.has(&"husk_express")
		husk.height_scale = 2.0 + PROGRESSION.milestones_reached(level_number, PROGRESSION.HUSKS) if husk_curses.has(&"taller_husk") else 1.0
	for bell in bells:
		bell.teleport_cooldown = BELL.ACTIVE_SECONDS * (0.75 if more_ringing else 1.0)
		bell.set_mighty_gong(mighty_gong)
	for mart in marts:
		if mart.water_kind != 0:
			continue
		mart.bigger_stacks = mart_size_stacks()
		mart.sprite.scale = Vector3.ONE * mart.size * mart.size_factor()
		mart.bubble.scale = mart.sprite.scale
	for baby in babies:
		if baby.big != normal_stacks.get(&"big_baby", 0):
			var old_factor := baby.size_factor()
			baby.big = normal_stacks.get(&"big_baby", 0)
			baby.sprite.pixel_size *= baby.size_factor() / old_factor
		baby.problem_child = normal_stacks.has(&"problem_child")
		baby.baby_steps = normal_stacks.get(&"baby_steps", 0)
	for enemy in telefraggers:
		enemy.ambush = normal_stacks.has(&"ambush")
		enemy.accurate = normal_stacks.has(&"accurate_telefragger")
	for enemy in guardians:
		enemy.shotgun = normal_stacks.has(&"shotgun")
		enemy.camouflage = normal_stacks.has(&"camouflage")
		if not enemy.camouflage:
			enemy.update_camouflage(0.0, enemy.CAMOUFLAGE_SECONDS)
	for enemy in sigils:
		enemy.set_beam_radius(SIGIL.BEAM_RADIUS if not normal_stacks.has(&"leo") else (2.5 if normal_stacks[&"leo"] >= 2 else 1.5))
		enemy.sagittarius = normal_stacks.has(&"sagittarius")
	for enemy in icbms:
		enemy.set_shrapnel_enabled(normal_stacks.has(&"incendiary_shrapnel"))
	if kolona:
		kolona.lost_embers = normal_stacks.has(&"lost_embers")
	for cadence in cadences:
		cadence.jumping_instruments = normal_stacks.has(&"jumping_instruments")
		cadence.alluring_arrangement = normal_stacks.has(&"alluring_arrangement")
		cadence.encore = normal_stacks.has(&"encore")
		if not cadence.alluring_arrangement:
			cadence.alluring_instrument = null
		if not cadence.encore:
			cadence.clear_encore()
	for springer in springers:
		springer.springloaded = normal_stacks.has(&"springloaded")
		springer.horse_skipping = normal_stacks.get(&"horse_skipping", 0)
		springer.resonating = normal_stacks.has(&"resonating_shockwaves")
		if traversal and traversal.seahorse:
			springer.mine_target_picker = traversal.reserve_seahorse_mine.bind(geometry.tile_survives)
			springer.release_mine = traversal.release_seahorse_mine
		else:
			springer.mine_target_picker = Callable()


func savory_yield(since: int) -> float:
	return 0.15 + 0.05 * floori((level_number - since) / 5.0) if since >= 0 else 0.0


func spawn_red_mart(at: Vector3) -> void:
	if boss_round():
		return
	var red := RED_MART.new()
	red.position = at
	geometry.add_child(red)
	geometry.beacon_opened.connect(red.open_beacon)
	red.set_meta(&"hunger_id", hunger_red_serial)
	hunger_red_serial += 1
	red_marts.append(red)


func minimum_purification_cost() -> int:
	var minimum := -1
	for curse: Dictionary in permanent_curses.values():
		var cost := PURIFICATION.price(curse, level_number + 1)
		minimum = cost if minimum < 0 else mini(minimum, cost)
	return minimum


func purification_offers() -> Array[Dictionary]:
	var offers: Array[Dictionary] = []
	for curse: Dictionary in permanent_curses.values():
		var offer := curse.duplicate()
		offer.cost = 0 if purification_wished else PURIFICATION.price(curse, level_number)
		offers.append(offer)
	return offers


func add_permanent_curse(id: StringName) -> void:
	if MODPACKS.excluded(id):
		return
	if id == &"":
		return
	if not permanent_curses.has(id):
		var offer := {"id": id, "title": String(id).capitalize()}
		for entry in normal_pool(true):
			if entry.id == id:
				offer = entry
				break
		permanent_curses[id] = offer
	var entry: Dictionary = permanent_curses[id]
	entry.stacks = int(entry.get("stacks", 0)) + 1
	apply_curse(id)


func accept_purification(id: StringName) -> void:
	if not purification_pending or not permanent_curses.has(id):
		return
	var cost := 0 if purification_wished else PURIFICATION.price(permanent_curses[id], level_number)
	if not infinite_gihconomy and golden_gihs < cost:
		return
	if not infinite_gihconomy:
		golden_gihs -= cost
	remove_permanent_curse(id)
	purification_pending = false
	$SoundEffects.play_cue(&"altar_activate")
	if is_instance_valid(intermission_shop):
		intermission_shop.set_balance(shop_balance())
	refresh_wrists()


func remove_permanent_curse(id: StringName) -> void:
	permanent_curses.erase(id)
	normal_stacks.erase(id)
	husk_curses.erase(id)
	odds_curse.erase(id)
	match id:
		&"savory_ring": savory_since = -1
		&"more_trihs": more_trihs = 0
		&"bigger_trihs": bigger_trihs = false
		&"more_ringing": more_ringing = false
		&"mighty_gong": mighty_gong = false
		&"concussion": concussion_curse = false
		&"jackpot": jackpot_curse = false
		&"lower_gravity": lower_gravity = false
		&"higher_gravity": higher_gravity = false


func activate_purification(altar: PURIFICATION, wished: bool) -> void:
	var minimum := minimum_purification_cost()
	if minimum < 0 or (not wished and not infinite_gihconomy and golden_gihs < minimum):
		altar_popup.text = "No permanent curses to purify" if minimum < 0 else "Purification requires at least %d Golden Gihs" % minimum
		altar_result_time = ALTAR_POPUP_SECONDS
		altar_popup.show()
		refresh_wrists()
		return
	var enemy_pool := available_enemies(true).filter(func(option):
		return enemy_counts[option.id] < PURIFICATION_HARD_CAPS.get(option.id, INF) \
			and encounter_can_spawn(option.id))
	if wished:
		wish_charges -= 1
	purification_pending = true
	purification_wished = wished
	purification_blocked_through = level_number + PURIFICATION.COOLDOWN_LEVELS
	clear_temporary_curses()
	altar.consume()
	nearby_altar = null
	altar_popup.text = "Temporary curses cleared · Purification next level"
	if not wished and not enemy_pool.is_empty():
		var enemy: Dictionary = enemy_pool.pick_random()
		record_enemy_selection(enemy.id)
		spawn_enemy(enemy.id)
		altar_popup.text += "\nAdded %s to the run" % enemy.title
	$SoundEffects.play_cue(&"altar_activate")
	altar_result_time = ALTAR_POPUP_SECONDS
	altar_popup.show()
	refresh_wrists()


func activate_echo(altar: ECHO, wished := false) -> void:
	if not in_level or not altar.can_activate() or not geometry.altars.has(altar): return
	var target := previous_altar
	if target == &"Curses":
		activate_curse_altar(altar, wished)
		return
	altar.consume()
	nearby_altar = null
	previous_altar = &"Echo"
	if target == &"Chance":
		roll_chance("Altar of Echo (Chance)", altar.global_position, altar.get_parent(), wished)
		return
	$SoundEffects.play_cue(&"altar_activate")
	match target:
		&"Greed":
			if wished:
				wish_charges -= 1
			altar_popup.text = apply_greed(wished)
		&"Passage": show_passage_result(altar.global_position, wished)
		&"Reroll", &"Wishes":
			altar_popup.text = gambling_altar_effect(target, altar.global_position, altar.get_parent(), &"")
		&"Echo": altar_popup.text = "Infinite Feedback Loop"
		&"Protection":
			grant_shield()
			altar_popup.text = "Altar of Echo (Protection) · +1 Shield"
		_: altar_popup.text = "No previous altar"
	altar_result_time = ALTAR_POPUP_SECONDS
	altar_popup.show()
	refresh_wrists()

func make_spawn_pad() -> void:
	spawn_pad = StaticBody3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.1,0.08,1.1)
	var collision := CollisionShape3D.new()
	collision.shape = box
	spawn_pad.add_child(collision)
	var visual := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = box.size
	visual.mesh = mesh
	spawn_pad.add_child(visual)
	geometry.add_child(spawn_pad)
	spawn_pad.global_position = spawn_center + Vector3.UP*0.16
	last_pose.clear()
	pad_idle = 0.0

func update_spawn_pad(delta: float) -> void:
	if not is_instance_valid(spawn_pad): return
	var pose := PackedVector3Array([head.global_position,hands[0].global_position,hands[1].global_position])
	if last_pose.is_empty() or pose[0].distance_to(last_pose[0]) > 0.025 or pose[1].distance_to(last_pose[1]) > 0.035 or pose[2].distance_to(last_pose[2]) > 0.035:
		last_pose = pose
		pad_idle = 0
	else:
		pad_idle += delta
	if pad_idle >= 30 or port.hands_on_floor():
		spawn_pad.queue_free()
		spawn_pad = null

func spawn_level_enemies() -> void :
	if boss_round():
		return
	var bell_count: int = enemy_counts[&"bell"]
	var mart_count: int = enemy_counts[&"mart"]
	var flesh_count: int = enemy_counts[&"flesh"]
	var tele_count: int = enemy_counts[&"telefragger"]
	var husk_count: int = enemy_counts[&"husk"]
	var void_baby_count: int = enemy_counts[&"void_baby"]
	var void_guardian_count: int = enemy_counts[&"void_guardian"]
	var void_icbm_selected: bool = enemy_counts[&"void_icbm"] > 0
	var guardian_count: int = enemy_counts[&"guardian"]
	var sigil_count: int = mini(enemy_counts[&"sigil"], SIGIL.STACK_CAP)
	var baby_count: int = enemy_counts[&"baby"]
	var icbm_count: int = enemy_counts[&"icbm"]
	var springer_count: int = enemy_counts[&"springer"]
	var cadence_count: int = enemy_counts[&"cadence"]
	var has_operator: bool = malfunction or enemy_counts[&"operator"] > 0
	var has_scrapmaw: bool = enemy_counts[&"scrapmaw"] > 0
	var has_kolona: bool = enemy_counts[&"kolona"] > 0
	# ??? is the post-cap remix of the roster; respect unlocks and class rules.
	var random_enemies := available_enemies(true).map(func(enemy): return enemy.id)
	if sigil_count >= SIGIL.STACK_CAP:
		random_enemies.erase(&"sigil")
	if cadence_count > 0:
		random_enemies.erase(&"cadence")
	if has_operator:
		random_enemies.erase(&"operator")
	if has_kolona or prisoner:
		random_enemies.erase(&"kolona")
	for i in enemy_counts[&"random"]:
		match random_enemies.pick_random():
			&"scrapmaw":
				has_scrapmaw = true
				random_enemies.erase(&"scrapmaw")
			&"bell": bell_count += 1
			&"mart": mart_count += 1
			&"telefragger": tele_count += 1
			&"flesh": flesh_count += 1
			&"husk": husk_count += 1
			&"springer": springer_count += 1
			&"icbm": icbm_count += 1
			&"baby": baby_count += 1
			&"guardian": guardian_count += 1
			&"sigil":
				sigil_count += 1
				if sigil_count >= SIGIL.STACK_CAP:
					random_enemies.erase(&"sigil")
			&"void_baby": void_baby_count += 1
			&"void_guardian": void_guardian_count += 1
			&"void_icbm":
				void_icbm_selected = true
				random_enemies.erase(&"void_icbm")
			&"cadence":
				cadence_count = 1
				random_enemies.erase(&"cadence")
			&"operator":
				has_operator = true
				random_enemies.erase(&"operator")
			&"kolona":
				has_kolona = true
				random_enemies.erase(&"kolona")
	if greater_owned.has(&"trap_card"):
		var counts := [bell_count,mart_count,flesh_count,tele_count,husk_count,springer_count,icbm_count,baby_count,guardian_count,void_baby_count,void_guardian_count]
		var eligible := []
		for i in counts.size():
			if counts[i] > 0: eligible.append(i)
		eligible.shuffle()
		for i in eligible.slice(0,3): counts[i] = floori(counts[i] * 1.5)
		bell_count = counts[0]
		mart_count = counts[1]
		flesh_count = counts[2]
		tele_count = counts[3]
		husk_count = counts[4]
		springer_count = counts[5]
		icbm_count = counts[6]
		baby_count = counts[7]
		guardian_count = counts[8]
		void_baby_count = counts[9]
		void_guardian_count = counts[10]
	for i in void_baby_count:
		spawn_enemy(&"void_baby")
	for i in void_guardian_count:
		spawn_enemy(&"void_guardian")
	if has_scrapmaw:
		spawn_enemy(&"scrapmaw", Vector3.ZERO)
	if void_icbm_selected:
		spawn_enemy(&"void_icbm", Vector3.ZERO)
	for i in guardian_count:
		spawn_enemy(&"guardian")
	for i in sigil_count:
		spawn_enemy(&"sigil")
	for i in baby_count:
		spawn_enemy(&"baby")
	for i in icbm_count:
		spawn_enemy(&"icbm", Vector3.ZERO)
	for i in springer_count:
		spawn_enemy(&"springer")
	for i in cadence_count:
		spawn_cadence()
	mart_count += normal_stacks.get(&"bigger_marts",0)
	for i in husk_count:
		spawn_enemy(&"husk", Vector3.ZERO)
	if has_operator:
		spawn_enemy(&"operator", Vector3.ZERO)
	if has_kolona:
		spawn_enemy(&"kolona", Vector3.ZERO)
	for i in flesh_count:
		spawn_enemy(&"flesh")
	for i in tele_count:
		spawn_enemy(&"telefragger")
	for i in bell_count:
		var stagger:= i * (BELL.ACTIVE_SECONDS * (0.75 if more_ringing else 1.0) + BELL.TELEGRAPH_SECONDS) / bell_count
		spawn_enemy(&"bell", Vector3.ZERO, stagger)
	for i in mart_count:
		spawn_enemy(&"mart")
	if greater_owned.has(&"water_planet"):
		for i in 3:
			spawn_water_mart(spawn_point(), 1 if randf() < 0.5 else -1)


	if normal_stacks.has(&"nothing"):
		temporary_enemies(mini(8,floori(level_number/5.0)))


func cache_cadence_locations() -> void:
	cadence_locations.clear()
	if not queued_events.has(&"instrument") and level_number < CADENCE.FIRST_LEVEL and &"hoarding" not in owned_delusions and &"greed" not in owned_delusions and enemy_counts[&"cadence"] <= 0 and debug_temporary_count(&"cadence") <= 0:
		return
	for gem in geometry.pickups:
		cadence_locations[gem.global_position] = gem.get_parent()
	for altar in geometry.altars:
		var body: StaticBody3D = altar.get_child(0)
		var visual := altar.chance_model as MeshInstance3D if is_instance_valid(altar.chance_model) else body.get_child(1) as MeshInstance3D
		var bounds: AABB = visual.global_transform * visual.get_aabb()
		cadence_locations[Vector3(bounds.get_center().x, bounds.end.y + 0.65, bounds.get_center().z)] = altar.get_parent()
	var blocked := {}
	for trih in geometry.trihs:
		var point: Vector3 = trih.global_position
		var first: Vector3i = geometry.pickup_cell(point - Vector3.ONE * 0.7)
		var last: Vector3i = geometry.pickup_cell(point + Vector3.ONE * 0.7)
		for x in range(first.x, last.x + 1):
			for y in range(first.y, last.y + 1):
				for z in range(first.z, last.z + 1):
					var key := Vector3i(x, y, z)
					if not blocked.has(key):
						blocked[key] = PackedVector3Array()
					blocked[key].append(point)
	var safe := {}
	for point: Vector3 in cadence_locations:
		var clear := true
		for hazard: Vector3 in blocked.get(geometry.pickup_cell(point), []):
			if point.distance_squared_to(hazard) < 0.7 ** 2:
				clear = false
				break
		if clear:
			safe[point] = cadence_locations[point]
	cadence_locations = safe


func spawn_cadence() -> void:
	if boss_round():
		return
	var cadence := CADENCE.new()
	cadence.home = geometry.get_node("Spawn").global_position - Vector3.UP * (2.15 + cadences.size() * 2.6)
	cadence.candidates = cadence_locations
	cadence.springers = springers
	cadence.joined_symphony = greater_owned.has(&"joined_symphony")
	cadence.bells = bells
	cadence.joined_collected.connect(spawn_joined_bell)
	cadence.jumping_instruments = normal_stacks.has(&"jumping_instruments")
	cadence.alluring_arrangement = normal_stacks.has(&"alluring_arrangement")
	cadence.encore = normal_stacks.has(&"encore")
	geometry.add_child(cadence)
	cadences.append(cadence)


func debug_spawn_instrument(target: Vector3) -> void:
	if boss_round():
		return
	if cadences.is_empty():
		spawn_cadence()
	var cadence: CADENCE = cadences.front()
	if not cadence.spawn_instrument(target, cadence.position_ten_seconds_ago(target)):
		var fallback := cadence.encore_backup_point(target, cadence.instruments.size())
		cadence.make_instrument(fallback.point, fallback.tile, false)


func begin_cadence_encore() -> void:
	for cadence in cadences:
		if cadence.encore:
			$SoundEffects.play_cue(&"encore_collapse")
			cadence.begin_encore(head.global_position - Vector3.UP * body_depth * 0.5)
			refresh_wrists()
			break


func encounter_can_spawn(kind: StringName, bypass_level := false) -> bool:
	if boss_round():
		return false
	match kind:
		&"scrapmaw": return level_number >= SCRAPMAW.FIRST_LEVEL and not is_instance_valid(scrapmaw)
		&"void_icbm": return not is_instance_valid(void_icbm)
		&"sigil": return (bypass_level or level_number >= SIGIL.FIRST_LEVEL) and sigils.size() < SIGIL.STACK_CAP
		&"cadence": return (bypass_level or level_number >= CADENCE.FIRST_LEVEL) and cadences.is_empty()
		&"operator": return not is_instance_valid(operator_encounter)
		&"kolona": return not is_instance_valid(kolona) and not prisoner
	return true


func spawn_enemy(kind: StringName, at := Vector3.INF, bell_delay:= 0.0, mart_body_scale := 1.0, progression_copies := true, bypass_level := false, temporary := false) -> void :
	if not encounter_can_spawn(kind, bypass_level):
		return
	# Explicit encounter positions (e.g. altar-centered waves) stay intact.
	var use_ring := at == Vector3.INF
	if use_ring and kind in [&"guardian", &"void_guardian", &"sigil", &"baby", &"void_baby", &"springer", &"flesh", &"telefragger", &"mart"]:
		at = spawn_point()
	if temporary and &"arrogance" in owned_delusions:
		temporary_enemy_counts[kind] = int(temporary_enemy_counts.get(kind, 0)) + 1
		if temporary_enemy_counts[kind] >= 2:
			temporary_enemy_counts[kind] -= 2
			record_enemy_selection(kind)
	match kind:
		&"scrapmaw":
			scrapmaw = SCRAPMAW.new()
			geometry.add_child(scrapmaw)
		&"guardian", &"void_guardian":
			var enemy := GUARDIAN.new()
			enemy.voidbound = kind == &"void_guardian"
			enemy.shotgun = normal_stacks.has(&"shotgun")
			enemy.camouflage = normal_stacks.has(&"camouflage")
			enemy.position = at
			geometry.add_child(enemy)
			if guardian_enraged:
				enemy.enrage()
			guardians.append(enemy)
		&"sigil":
			var enemy := SIGIL.new()
			enemy.position = at
			enemy.alternate_colors = alternate_colors
			enemy.beam_radius = SIGIL.BEAM_RADIUS if not normal_stacks.has(&"leo") else (2.5 if normal_stacks[&"leo"] >= 2 else 1.5)
			enemy.sagittarius = normal_stacks.has(&"sagittarius")
			enemy.heat_wave_fired.connect(launch_sigil_heat_wave)
			geometry.add_child(enemy)
			sigils.append(enemy)
		&"baby", &"void_baby":
			var enemy := BABY.new()
			enemy.voidbound = kind == &"void_baby"
			enemy.big = normal_stacks.get(&"big_baby", 0)
			enemy.problem_child = normal_stacks.has(&"problem_child")
			enemy.baby_steps = normal_stacks.get(&"baby_steps", 0)
			enemy.spawn_slot = babies.size()
			geometry.add_child(enemy)
			enemy.global_position = geometry.to_global(at)
			babies.append(enemy)
			if online.active():
				enemy.attack_rng = RandomNumberGenerator.new()
				enemy.attack_rng.seed = online.world_seed + enemy.spawn_slot
		&"void_icbm":
			void_icbm = VOID_ICBM.new()
			geometry.add_child(void_icbm)
		&"icbm":
			for i in 1 + (PROGRESSION.milestones_reached(level_number, PROGRESSION.ICBMS) if progression_copies else 0):
				var enemy := ICBM.new()
				enemy.shrapnel = normal_stacks.has(&"incendiary_shrapnel")
				geometry.add_child(enemy)
				icbms.append(enemy)
		&"springer":
			for i in 1 + (PROGRESSION.milestones_reached(level_number, PROGRESSION.SPRINGERS) if progression_copies else 0):
				spawn_springer(geometry.to_global(spawn_point() if use_ring and i > 0 else at), mart_body_scale)
		&"cadence":
			spawn_cadence()
		&"husk":
			var husk_milestones := PROGRESSION.milestones_reached(level_number, PROGRESSION.HUSKS)
			if husk == null:
				husk = HUSK.new()
				husk.base_height = calibrated_body_depth
				husk.spacing = 0.6 if husk_curses.has(&"closer_husk") else (1.6 if husk_curses.has(&"further_husk") else 1.2)
				husk.express = husk_curses.has(&"husk_express")
				var loop:= preload("res://husk/Husk_Loop.ogg") as AudioStreamOggVorbis
				if husk_curses.has(&"taller_husk"):
					husk.height_scale = 2.0 + husk_milestones
					loop = preload("res://husk/Taller_Husk_lvl50+.ogg") if level_number >= 50 else preload("res://husk/Taller_Husk_Loop.ogg")
				husk.loop_stream = loop.duplicate()
				husk.loop_stream.set("loop", true)
				geometry.add_child(husk)
			for i in 1 + (husk_milestones if progression_copies else 0):
				husk.add_husk()
		&"kolona":
			kolona = KOLONA.new()
			kolona.stacks = maxi(1, enemy_counts[&"kolona"])
			kolona.lost_embers = normal_stacks.has(&"lost_embers")
			geometry.add_child(kolona)
			attach_left_indicator(kolona, kolona.wrist)
			kolona.warning.connect($SoundEffects.play_cue.bind(&"kolona_warning"))
			kolona.counting_started.connect(on_kolona_counting)
			kolona.attack_started.connect(on_kolona_attack)
			kolona.cleared.connect(on_kolona_cleared)
			kolona.failed.connect(on_kolona_failed)
		&"operator":
			operator_encounter = OPERATOR.new()
			operator_encounter.voidbound = malfunction
			geometry.add_child(operator_encounter)
			attach_left_indicator(operator_encounter, operator_encounter.sprite)
			operator_encounter.appeared.connect(on_operator_appeared)
			operator_encounter.survived.connect(on_operator_survived)
			operator_encounter.failed.connect(on_operator_failed)
			operator_encounter.attack_warned.connect($SoundEffects.play_cue.bind(&"vbo_attacking"))
			operator_encounter.attack_survived.connect($SoundEffects.play_cue.bind(&"vbo_success"))
			operator_encounter.beat.connect(on_operator_beat)
		&"flesh":
			ensure_infection()
			var enemy:= FLESH.new()
			enemy.position = at
			geometry.add_child(enemy)
			flesh_enemies.append(enemy)
		&"telefragger":
			var enemy:= TELEFRAGGER.new()
			enemy.ambush = normal_stacks.has(&"ambush")
			enemy.accurate = normal_stacks.has(&"accurate_telefragger")
			enemy.position = at
			geometry.add_child(enemy)
			telefraggers.append(enemy)
		&"bell":
			var bell:= BELL.new()
			bell.debuff_duration_multiplier = debuff_duration_multiplier()
			if normal_stacks.has(&"random_spawn"):
				bell.first_location = geometry.to_global(spawn_point())
			bell.mighty_gong = mighty_gong
			bell.gong_shockwave.connect(apply_gong_shockwave.bind(bell))
			bell.teleport_cooldown = BELL.ACTIVE_SECONDS * (0.75 if more_ringing else 1.0)
			bell.phase_remaining = bell_delay
			geometry.add_child(bell)
			bell.overtuned_changed.connect(update_overtuned)
			bells.append(bell)
		&"mart":
			if greater_owned.has(&"water_planet"):
				spawn_water_mart(at, 1)
				spawn_water_mart(spawn_point() if use_ring else at + Vector3.RIGHT * 2.0, -1)
				if greater_owned.has(&"hunger") and normal_stacks.has(&"red_marts"):
					spawn_red_mart(spawn_point() if use_ring else at)
				return
			var mart:= MART.new()
			mart.bigger_stacks = mart_size_stacks()
			mart.position = at
			mart.speed_multiplier = mart_altar_speed * (2.0 if MODPACKS.extreme else 1.0)
			mart.body_scale = mart_body_scale
			mart.progression_growth = 0.5 * PROGRESSION.milestones_reached(level_number, PROGRESSION.MARTS)
			mart.size += mart.progression_growth
			geometry.add_child(mart)
			geometry.beacon_opened.connect(mart.open_beacon)
			if geometry.beacon_open:
				mart.open_beacon(geometry.get_node("Spawn").global_position)
			marts.append(mart)
			if online.active():
				online.ttb.register_mart(mart)
			if geometry.beacon_open and geometry.beacon_mirage and not geometry.beacon_marts.is_empty():
				replace_mart_with_beacons(mart, 1)
			if normal_stacks.has(&"red_marts"):
				spawn_red_mart(spawn_point() if use_ring else at)


func update_operator(delta: float) -> void :

	var positions:= PackedVector3Array([head.position, hands[0].position, hands[1].position])
	var pressed:= false
	for controller in hands:
		for button in OPERATOR_BUTTONS:
			pressed = pressed or controller.is_button_pressed(button)
		pressed = pressed or controller.get_float(&"trigger") > 0.1 or controller.get_float(&"grip") > 0.1
		pressed = pressed or controller.get_vector2(&"primary").length_squared() > 0.04
		pressed = pressed or controller.get_vector2(&"secondary").length_squared() > 0.04
	for i in hands.size():
		if not hand_visuals[i].visible:
			var previous := operator_encounter.previous_positions
			positions[i + 1] = previous[i + 1] if previous.size() == positions.size() else Vector3.ZERO
	operator_encounter.advance(delta, positions, pressed, true, not is_instance_valid(kolona) or not kolona.is_active(), panic_invulnerable())


func update_kolona(delta: float, ability_active: bool) -> void:
	var audio = $SoundEffects
	if prisoner:
		if kolona.is_active():
			kolona.hide_encounter()
			for cue in [&"kolona_warning", &"kolona_counting", &"kolona_attack", &"kolona_clear"]:
				audio.players[cue].stop()
		return
	var heavy: bool = infection and infection.severity >= 2
	for cue in [&"kolona_warning", &"kolona_counting", &"kolona_attack"]:
		audio.players[cue].stream_paused = heavy
	var operator_idle := not is_instance_valid(operator_encounter) or operator_encounter.tick == 0
	kolona.advance(delta, operator_idle, heavy, ability_active)


func on_kolona_counting() -> void:
	$SoundEffects.players[&"kolona_warning"].stop()
	$SoundEffects.play_cue(&"kolona_counting")


func on_kolona_cleared() -> void:
	$SoundEffects.players[&"kolona_counting"].stop()
	$SoundEffects.play_cue(&"kolona_clear")


func on_kolona_failed() -> void:
	if not panic_invulnerable():
		end_run(&"kolona_kill")


func on_kolona_attack() -> void:
	$SoundEffects.players[&"kolona_counting"].stop()
	$SoundEffects.play_cue(&"kolona_attack")


func on_operator_beat(number: int) -> void :
	if number % 4 == 1:
		$SoundEffects.play_cue(&"vbo_ticking")


func on_operator_appeared() -> void :
	if malfunction:
		$SoundEffects.play_cue(&"vbo_spawn")
		$SoundEffects.play_cue(&"vbo_ticking")
		return
	$SoundEffects.play_cue(&"operator_spawn")
	$SoundEffects.play_cue(&"operator_ticking")


func on_operator_survived() -> void :
	if malfunction:
		$SoundEffects.players[&"vbo_ticking"].stop()
		$SoundEffects.play_cue(&"vbo_cleared")
		return
	$SoundEffects.players[&"operator_spawn"].stop()
	$SoundEffects.players[&"operator_ticking"].stop()
	$SoundEffects.play_cue(&"operator_success")


func on_operator_failed() -> void :
	end_run(&"vbo_fail" if malfunction else &"operator_fail", false, true)


func ensure_infection() -> void :
	if infection == null:
		infection = INFECTION.new()
		infection.spherical_infection = modpack_enabled("vanilla+")
		infection.configure_level(level_number)
		infection.debuff_immune = pickup_debuff_immunity()
		infection.debuff_duration_multiplier = debuff_duration_multiplier()
		infection.bloodier_meat = normal_stacks.get(&"bloodier_meat", 0)
		infection.airborne_flesh = normal_stacks.has(&"airborne_flesh")
		infection.mass_infection = greater_owned.has(&"mass_infection")
		geometry.add_child(infection)


func altar_enemy_pool() -> Array[Dictionary]:
	var pool := available_enemies().filter(func(enemy): return encounter_can_spawn(enemy.id))
	if not pool.any(func(enemy): return enemy.id == &"springer"):
		for option in available_enemies(true):
			if option.id == &"springer":
				pool.append(option)
				break
	return pool


func chance_effects() -> Array[StringName]:
	var effects: Array[StringName] = [&"yield_50", &"yield_75", &"yield_minus", &"martpocalypse", &"shield", &"mart_and_springer", &"its_here"]
	if not flesh_enemies.is_empty():
		effects.append(&"flesh_begone")
	if level_number >= FLESH_MIN_LEVEL:
		effects.append(&"all_flesh")
	if not altar_enemy_pool().is_empty():
		effects.append(&"random_enemies")
	if traversal:
		if traversal.entries.values().has(&"jump_pad"):
			effects.append(&"less_jump_pads")
		if traversal.entries.values().has(&"seamine"):
			effects.append(&"more_seamines")
	if not odds_curse.has(&"tweaked_odds") and not geometry.trihs.is_empty():
		effects.append(&"no_trihs")
	return effects


func update_altar(delta: float, pressed: bool) -> void :
	shield_invincibility = maxf(0.0, shield_invincibility - delta)
	for i in 2:
		hand_shield_invincibility[i] = maxf(0.0, hand_shield_invincibility[i] - delta)
	var previous:= nearby_altar
	nearby_altar = null
	var best:= CHANCE_ALTAR.ACTIVATION_RADIUS ** 2
	for altar: CHANCE_ALTAR in geometry.altars:
		var distance:= head.global_position.distance_squared_to(altar.global_position + Vector3.UP * 0.6)
		if altar.can_activate() and distance <= best:
			best = distance
			nearby_altar = altar
	if pressed and nearby_altar:
		if online.active():
			if not online.rules.vote:
				online.propose(online.wire.local,geometry.altars.find(nearby_altar),head.global_position)
		else:
			commit_altar(nearby_altar)
	elif nearby_altar != previous:
		refresh_wrists()


func commit_altar(altar: CHANCE_ALTAR) -> void:
	if not altar.can_activate() or online.guest():
		return
	use_altar(altar)
	if altar.used:
		altars_used_this_level += 1
		if &"burnout" in owned_delusions:
			roll_burnout_effect(randi_range(0, BURNOUT_LABELS.size() - 1))


func use_altar(altar: CHANCE_ALTAR) -> void:
	var wished := wish_charges > 0 and altar_accepts_wish(altar)
	if altar is PERFECTION:
		activate_perfection_altar(altar, wished)
		return
	if altar is WISHES:
		activate_wishes_altar(altar)
		return
	if altar is REROLL_ALTAR:
		activate_reroll_altar(altar, wished)
		return
	if altar is CHAOS:
		activate_chaos(altar, wished)
		return
	if altar is PURIFICATION:
		activate_purification(altar, wished)
		return
	if altar is CURSES:
		activate_curse_altar(altar, wished)
		return
	if altar is DUALITY:
		activate_duality(altar)
		return
	if altar is PROTECTION:
		activate_protection(altar)
		return
	if altar is ECHO:
		activate_echo(altar, wished)
		return
	if altar is PASSAGE:
		altar.consume()
		nearby_altar = null
		previous_altar = &"Passage"
		$SoundEffects.play_cue(&"altar_activate")
		show_passage_result(altar.global_position, wished)
		altar_result_time = ALTAR_POPUP_SECONDS
		altar_popup.show()
		refresh_wrists()
		return
	if altar is PURGATORY:
		activate_purgatory(altar, false, wished)
		return
	altar.consume()
	nearby_altar = null
	if &"gambling" not in owned_delusions:
		previous_altar = &"Chance"
	roll_chance("Altar of Chance", altar.global_position, altar.get_parent(), wish_charges > 0)

func burnout_gravity() -> float:
	return maxf(0.05, 1.0 - (0.14 if lower_gravity else 0.0) + (0.2 if higher_gravity else 0.0)
		- 0.14 * burnout_effects[2] + 0.2 * burnout_effects[3])


func debuff_duration_multiplier() -> float:
	return 1.0 + 0.2 * burnout_effects[4]


func roll_burnout_effect(effect: int) -> void:
	burnout_effects[effect] += 1
	port.gravity_scale = burnout_gravity()
	for bell in bells:
		bell.debuff_duration_multiplier = debuff_duration_multiplier()
	if infection:
		infection.debuff_duration_multiplier = debuff_duration_multiplier()
	altar_popup.text += "\nBurnout · " + BURNOUT_LABELS[effect]
	altar_result_time = ALTAR_POPUP_SECONDS
	altar_popup.show()


func show_passage_result(altar_position: Vector3, wished := false) -> void:
	if wished:
		wish_charges -= 1
	else:
		guardian_enraged = true
		for guardian in guardians:
			guardian.enrage()
	var count: int = geometry.generate_passage(altar_position)
	altar_popup.text = "Altar of Passage · %d extra tiles" % count


func activate_duality(altar: DUALITY) -> void:
	var use_wish := wish_charges > 0 and not delusion_offers(true).is_empty()
	if not use_wish and delusion_offers(false).is_empty():
		altar_popup.text = "Delusion limit reached · Requires a Wish for Clarity" if owned_delusions.size() >= MAX_DELUSIONS else "Duality requires a Wish to open Clarity"
	else:
		if use_wish:
			wish_charges -= 1
		duality_pending = &"clarity" if use_wish else &"delusion"
		duality_activated_level = level_number
		altar.consume()
		nearby_altar = null
		# Keep the last echoable altar as Echo's target.
		$SoundEffects.play_cue(&"duality_altar_activate")
		altar_popup.text = "Next intermission: Clarity" if use_wish else "Next intermission: Delusion Shop"
	altar_result_time = ALTAR_POPUP_SECONDS
	altar_popup.show()
	refresh_wrists()


func protection_price() -> int:
	var cost := PROTECTION.price(level_start_golden_gihs, level_number)
	return floori(cost * 0.8) if &"dependance" in owned_delusions else cost


func activate_protection(altar: PROTECTION) -> void:
	var dependant := &"dependance" in owned_delusions
	if dependant and geometry.total * 5 < geometry.required_gihs:
		altar_popup.text = "Collect 20% of Gihs to activate Protection"
		altar_result_time = ALTAR_POPUP_SECONDS
		altar_popup.show()
		return
	var cost := protection_price()
	var reserved := minimum_purification_cost() if purification_pending and not purification_wished else 0
	if wish_charges > 0:
		wish_charges -= 1
		altar_popup.text = "Protection bubble opened · Used 1 Wish"
	elif infinite_gihconomy or golden_gihs >= cost + reserved:
		if not infinite_gihconomy:
			golden_gihs -= cost
		altar_popup.text = "Protection bubble opened · %d Golden Gihs" % cost
	else:
		altar_popup.text = "Protection requires %d Golden Gihs" % cost
		if reserved > 0:
			altar_popup.text += " · %d reserved for Purification" % reserved
		altar_result_time = ALTAR_POPUP_SECONDS
		altar_popup.show()
		refresh_wrists()
		return
	altar.void_shield = traversal_upgrades.has(&"drowned_aegis")
	altar.open_bubble(2.0 if dependant else 1.0, 3 if dependant else 1)
	previous_altar = &"Protection"
	nearby_altar = null
	$SoundEffects.play_cue(&"altar_activate")
	altar_result_time = ALTAR_POPUP_SECONDS
	altar_popup.show()
	refresh_wrists()


func activate_chaos(altar: CHAOS, wished := false) -> void:
	altar.consume()
	nearby_altar = null
	if wished:
		wish_charges -= 1
	chaos_pending = &"wish" if wished else &"chaos"
	# Keep the previous echoable altar as Echo's target.
	$SoundEffects.play_cue(&"chaos_altar_activate")
	altar_popup.text = "Next intermission: Chaos Shop" + (" · Free upgrade" if wished else "")
	altar_result_time = ALTAR_POPUP_SECONDS
	altar_popup.show()
	refresh_wrists()


func roll_chance(title: String, origin: Vector3, source_tile: Node3D = null, wished := false, rolls := 1) -> void :
	$SoundEffects.play_cue(&"altar_activate")
	var results := PackedStringArray()
	var effects: Array[StringName] = []
	for i in rolls:
		effects.append_array(pick_chance_effects())
	if wished and effects.any(func(effect): return effect in NEGATIVE_CHANCE_EFFECTS):
		wish_charges -= 1
	for effect in effects:
		var negative := effect in NEGATIVE_CHANCE_EFFECTS
		results.append("Wish negated the negative effect" if wished and negative else apply_chance_effect(effect, origin, source_tile))
	if source_tile != null and &"gambling" in owned_delusions:
		var last := previous_altar
		var options := gambling_altar_pool()
		var pick: StringName = options.pick_random()
		results.append(gambling_altar_effect(pick, origin, source_tile, last))
		previous_altar = pick if pick != &"Echo" else &"Echo"
	altar_popup.text = title + "\n" + "\n".join(results)
	altar_result_time = ALTAR_POPUP_SECONDS
	altar_popup.show()
	refresh_wrists()


func gambling_altar_pool() -> Array[StringName]:
	var pool: Array[StringName] = [&"Chance", &"Echo", &"Protection", &"Curses", &"Reroll", &"Wishes"]
	if geometry.total * 2 < geometry.required_gihs:
		pool.append(&"Greed")
	if &"vandalism" not in owned_delusions:
		pool.append(&"Passage")
	return pool


func gambling_altar_effect(kind: StringName, origin: Vector3, source: Node3D, echo_target: StringName, from_echo := false) -> String:
	match kind:
		&"Chance":
			var results := PackedStringArray()
			for effect in pick_chance_effects():
				results.append(apply_chance_effect(effect, origin, source))
			return "Chance · " + "  •  ".join(results)
		&"Echo":
			if echo_target in gambling_altar_pool() and echo_target != &"Echo":
				return "Echo · " + gambling_altar_effect(echo_target, origin, source, &"", true)
			return "Echo · No eligible previous altar"
		&"Greed":
			var wished := wish_charges > 0
			if wished:
				wish_charges -= 1
			return "Purgatory · " + apply_greed(wished)
		&"Passage":
			show_passage_result(origin, wish_charges > 0)
			return altar_popup.text
		&"Protection":
			if from_echo:
				grant_shield()
				return "Protection · +1 Shield"
			var protection := PROTECTION.new()
			source.add_child(protection)
			protection.global_position = origin
			geometry.altars.append(protection)
			activate_protection(protection)
			if not protection.used:
				geometry.altars.erase(protection)
				protection.queue_free()
			return altar_popup.text
		&"Curses":
			for altar: CHANCE_ALTAR in geometry.altars:
				if altar.global_position.is_equal_approx(origin) and altar.used:
					activate_curse_altar(altar, wish_charges > 0)
					return altar_popup.text
			return "Curses · No available source"
		&"Reroll":
			if rerolls[&"curse"] < REROLL_ALTAR.COST:
				return "Reroll · Requires %d Curse rerolls" % REROLL_ALTAR.COST
			if wish_charges > 0:
				wish_charges -= 1
			else:
				rerolls[&"curse"] -= REROLL_ALTAR.COST
			free_reroll_shops += 1
			return "Reroll · Unlimited rerolls at your next Curse or Chaos shop"
		&"Wishes":
			wish_charges += 1
			return "Wishes · +1 Wish"
	return "No previous altar"


func pick_chance_effects() -> Array[StringName]:
	var pool := chance_effects()
	if odds_curse.has(&"tweaked_odds"):
		var positive := pool.filter(func(effect): return effect not in NEGATIVE_CHANCE_EFFECTS)
		var negative := pool.filter(func(effect): return effect in NEGATIVE_CHANCE_EFFECTS)
		return [positive.pick_random(), negative.pick_random()]
	return [pool.pick_random()]


func apply_chance_effect(effect: StringName, origin: Vector3, source_tile: Node3D = null) -> String:
	var high := odds_curse.has(&"high_roller")
	var reduction := 0.25 if odds_curse.has(&"tweaked_odds") else 0.0
	match effect:
		&"less_jump_pads":
			var removed := traversal.remove_jump_pads(1.0 if high else randf_range(0.4, 0.6))
			return "Less Jump Pads · %d removed" % removed
		&"more_seamines":
			var added := traversal.add_seamines(randf_range(1.0, 1.2) if high else randf_range(0.4, 0.6))
			return "More Seamines · %d added" % added
		&"no_trihs":
			geometry.remove_all_trihs()
			return "No Trihs"
		&"yield_50", &"yield_75":
			var amount := (0.75 if high else 0.5) if effect == &"yield_50" else (1.25 if high else 0.75)
			amount -= reduction
			golden_multiplier += amount
			return "+%.2f× Gih Yield" % amount
		&"yield_minus":
			var penalty := 0.5 if high else 0.25
			golden_multiplier = maxf(0.0, golden_multiplier - penalty)
			return "−%.2f× Gih Yield" % penalty
		&"flesh_begone":
			var count := mini(flesh_enemies.size(), 2 if high else 1)
			for i in count:
				flesh_enemies.pop_back().queue_free()
			if infection:
				infection.cleanse_all_tiles()
			return "Flesh BEGONE · %d removed" % count
		&"all_flesh":
			ensure_infection()
			var tiles: Array = geometry.route_tiles.duplicate()
			tiles.erase(source_tile)
			tiles.sort_custom( func(a, b): return a.global_position.distance_squared_to(origin) < b.global_position.distance_squared_to(origin))
			if source_tile != null:
				tiles.push_front(source_tile)
			for i in ceili(tiles.size() * 0.5):
				infection.infect_tile(tiles[i], 1)
			var count := 4 if high else 1
			for i in count:
				var offset := Vector3.ZERO if i == 0 else Vector3.FORWARD.rotated(Vector3.UP, TAU * (i - 1) / 3.0) * 1.5
				spawn_enemy(&"flesh", geometry.to_local(origin) + Vector3.UP * 2.0 + offset, 0.0, 1.0, true, false, true)
			return "Oops, all Flesh!"
		&"martpocalypse":
			for i in 6:
				spawn_enemy(&"mart", Vector3.INF, 0.0, 2.0 if high else 1.0, true, false, true)
			return "Martpocalypse"
		&"random_enemies":
			var count := 4 if high else 2
			var spawned := 0
			for i in count:
				var pool:= altar_enemy_pool()
				if pool.is_empty():
					break
				spawn_enemy(pool.pick_random().id, Vector3.INF, 0.0, 1.0, true, false, true)
				spawned += 1
			return "%d Random Enemies" % spawned if spawned != 1 else "1 Random Enemy"
		&"shield":
			grant_shield()
			return "Extra Shield for You"
		&"its_here":
			for i in (3 if high else 1):
				spawn_enemy(&"springer", geometry.to_local(origin + Vector3.RIGHT * (i - 1) * 3.0), 0.0, 2.0, false, false, true)
			return "It's Here"
		&"mart_and_springer":
			springer_jump_speed = 2.75 if high else 1.75
			springer_idle_multiplier = 0.5
			for springer in springers:
				springer.jump_speed = springer_jump_speed
				springer.idle_multiplier = springer_idle_multiplier
			mart_altar_speed = 3.0 if high else 2.0
			for mart in marts:
				mart.speed_multiplier = mart_altar_speed * (2.0 if MODPACKS.extreme else 1.0)

			return "Mart and Springer"
	return ""


func update_shield_visuals() -> void:
	var split := traversal_upgrades.has(&"nano_fiber")
	for i in shield_shells.size():
		var shell := shield_shells[i]
		var count: int = hand_shields[i] if split else shields
		if spirit.active:
			count = int(spirit.shield)
		shell.visible = count > 0
		if count > 0:
			var color: Color = Color.WHITE if spirit.active else SHIELD_COLORS[mini(count, 5) - 1]
			var surface := shell.material_override as StandardMaterial3D
			surface.albedo_color = color
			surface.emission = color


func grant_shield() -> void:
	shields += 1
	for i in 2:
		hand_shields[i] += 1
	update_shield_visuals()


func shield_blocks_hit(hand := -1) -> bool:
	if spirit.active:
		if spirit.shield_grace > 0.0:
			return true
		if not spirit.shield:
			return false
		spirit.shield = false
		spirit.shield_grace = 0.5
		update_shield_visuals()
		$SoundEffects.play_cue(&"shield_break")
		return true
	if hand >= 0 and traversal_upgrades.has(&"nano_fiber"):
		if hand_shield_invincibility[hand] > 0.0:
			return true
		if hand_shields[hand] == 0:
			return false
		hand_shields[hand] -= 1
		hand_shield_invincibility[hand] = 0.5
		if hand_shields[hand] == 0 and traversal_upgrades.has(&"panic_necklace"):
			hand_shield_invincibility[hand] = 4.0
			activate_panic(hand)
	else:
		if shield_invincibility > 0.0:
			return true
		if shields == 0:
			return false
		shields -= 1
		shield_invincibility = 0.5
		if shields == 0 and traversal_upgrades.has(&"panic_necklace"):
			shield_invincibility = 4.0
			activate_panic(-1)
	update_shield_visuals()
	on_shield_break()
	return true


func on_shield_break() -> void:
	$SoundEffects.play_cue(&"shield_break")
	if traversal_upgrades.has(&"soul_tracers"):
		golden_multiplier += 0.3
		refresh_wrists()


func sphere_probe_hits(probes: PackedVector3Array, center: Vector3, radius: float) -> Dictionary:
	var contacts := {}
	for i in probes.size():
		if probes[i].distance_squared_to(center) <= radius ** 2:
			contacts[i] = Vector3.ZERO
	return contacts


func damage_is_lethal(contacts: Dictionary, parts: PackedInt32Array, cause: StringName = &"",
		use_shield := true, springer: SPRINGER = null) -> bool:
	if online.dead:
		return false
	var by_part := {}
	for probe in contacts:
		by_part[parts[probe]] = contacts[probe]
	for part in [-1, 0, 1]:
		if not by_part.has(part) or (part >= 0 and port.lost_hands[part]):
			continue
		if panic_invulnerable(part) or ((use_shield or spirit.active) and shield_blocks_hit(part)):
			continue
		if part < 0 or cause == &"" or not traversal_upgrades.has(&"high_pain_tolerance"):
			return true
		lose_hand(part, cause, by_part[part], springer)
	return false


func lose_hand(index: int, cause: StringName, direction: Vector3, springer: SPRINGER) -> void:
	if port.lost_hands[index]:
		return
	pain_haptics.hand_lost(index, cause, level_number)
	var hand := hand_visuals[index]
	if cause == &"scrapmaw":
		HAND_LOSS_FX.red_mist(geometry, hand.global_position)
	if cause in [&"springer", &"mart", &"baby", &"guardian"]:
		var effect := HAND_LOSS_FX.new()
		effect.cause = cause
		effect.mesh = hand.mesh
		effect.material_override = hand.material_override
		effect.velocity = direction.normalized() * 8.0
		var transform := hand.global_transform
		if cause == &"springer":
			var pos := transform.origin
			var query := PhysicsRayQueryParameters3D.create(pos + Vector3.UP * 0.25, pos - Vector3.UP * 5.0, 1, [springer.get_rid()])
			var tile := get_world_3d().direct_space_state.intersect_ray(query)
			if not tile.is_empty():
				transform.origin = tile.position + Vector3.UP * 0.016
		geometry.add_child(effect)
		if cause == &"springer":
			effect.global_position = transform.origin
		else:
			effect.global_transform = transform
			if cause == &"mart":
				effect.basis = Basis.IDENTITY
	port.lost_hands[index] = true
	port.tracked[index] = false
	var follower: CharacterBody3D = port.left_hand_follower if index == 0 else port.right_hand_follower
	follower.collision_mask = 0
	hand.hide()
	port.springer_anchors[index] = null
	clear_tria(index)
	if port.patch_hand == index:
		port.patch_hand = -1
	if is_instance_valid(grindrails) and grindrails.active_hand == index:
		grindrails.detach()
	if is_instance_valid(medal) and medal.holder == index:
		medal.release(rig.velocity)
		apply_jump_upgrades()


func make_intermission(lobby:= false, game_over:= false) -> void :
	if run_start_pending:
		make_run_start(game_over)
		return
	if not online.guest() and queued_events.has(&"pylons") and level_number < PYLON_MIN_LEVEL:
		progress_to_level(PYLON_MIN_LEVEL)
	if boss_level < 0 and pyloned_levels >= 5 and level_number > last_pyloned_level:
		boss_level = level_number
	medal_curses.expire(level_number)
	altar_curse_rewards = altar_curse_rewards.filter(func(reward): return level_number < reward.end_level)
	var stages:= intermission_stages()
	var celestial_visit := pyloned_levels > celestial_presented_pylons and level_number > last_pyloned_level
	if celestial_visit and stages.is_empty():
		stages.append({"kind": &"empty_intermission", "title": "Intermission", "pool": [{"id": &"continue", "title": "Continue"}]})
	progression_notices = skipped_progression_notices.duplicate()
	progression_notices.append_array(PROGRESSION.notices_at(level_number))
	skipped_progression_notices.clear()
	if stages.is_empty() and progression_notices.is_empty():
		medal_curses.pending = false
		settle_duality({})
		enter_level()
		return
	if game_over:
		$Music.play_game_over()
	elif lobby:
		$Music.play_lobby()
	else:
		$Music.play_intermission(level_number)
	geometry = Node3D.new()
	add_child(geometry)
	make_plate()
	if celestial_visit:
		celestial = CELESTIAL_PRESENTATION.new()
		# Keep the lower edge 2.5m above the plate at any Celestial sprite height.
		celestial.position = Vector3(0.0, 2.5 + CELESTIAL_PRESENTATION.HEIGHT * 0.5, -PLATE_HALF_SIZE + 0.5)
		geometry.add_child(celestial)
		celestial.setup(head)
		celestial.player_size = player_size
		if pyloned_levels == 1:
			celestial.begin_cutscene()
	if not progression_notices.is_empty():
		show_progression_notice()
	if stages.is_empty():
		finish_intermission({})
	else:
		intermission_shop = INTERMISSION_SHOP.new()
		geometry.add_child(intermission_shop)
		intermission_shop.upgrade_requested.connect(buy_upgrade)
		intermission_shop.rerolled.connect(spend_reroll)
		intermission_shop.free_reroll_shop_completed.connect(func(): free_reroll_shops -= 1)
		intermission_shop.option_picked.connect(play_shop_pick)
		intermission_shop.medal_curse_picked.connect(accept_medal_curse)
		intermission_shop.purification_picked.connect(accept_purification)
		intermission_shop.finished.connect(finish_intermission, CONNECT_DEFERRED)
		intermission_shop.setup(stages, shop_balance(), rerolls, desktop_preview, greater_owned.has(&"one_less_choice"), wrist_anchors[0])
	if desktop_preview:
		rig.position = Vector3.ZERO
		head.position = Vector3(0, 1.65, 3.0)
		head.rotation_degrees = Vector3(-18, 0, 0)
	else:
		place_player(Vector3.ZERO)
	refresh_wrists()


func restore_celestial_cutscene(offset: float, in_current_level: bool) -> void:
	if not is_instance_valid(celestial):
		celestial = CELESTIAL_PRESENTATION.new()
		add_child(celestial)
		celestial.setup(head)
		celestial.player_size = player_size
		celestial.begin_cutscene(CELESTIAL_PRESENTATION.FIRST_CUTSCENE, offset)
		if in_current_level and is_instance_valid(geometry):
			celestial.reparent(geometry, true)
			celestial.move_above_spawn(geometry.get_node("Spawn").global_position)
	else:
		celestial.resync(offset)


func show_progression_notice() -> void:
	var notice: Array = progression_notices.pop_front()
	altar_popup.text = notice[2]
	altar_popup.modulate = Color(notice[1])
	altar_popup.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	altar_popup.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	altar_popup.width = 1050.0
	progression_detail.text = notice[3]
	progression_detail.show()
	progression_time = ALTAR_POPUP_SECONDS


func clear_progression_notice() -> void:
	progression_time = 0.0
	progression_detail.hide()
	altar_popup.modulate = Color.WHITE
	altar_popup.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	altar_popup.autowrap_mode = TextServer.AUTOWRAP_OFF


func update_progression_notice(delta: float) -> void:
	if progression_time <= 0.0 or update_prompt.visible or death_black_remaining > 0.0:
		return
	progression_time -= delta
	if progression_time > 0.0:
		return
	if not progression_notices.is_empty():
		show_progression_notice()
		return
	clear_progression_notice()
	if intermission_waiting_for_notices != null:
		var selections: Dictionary = intermission_waiting_for_notices
		intermission_waiting_for_notices = null
		finish_intermission(selections)


func discard_geometry() -> void :
	spirit.reset(self)
	pain_haptics.leave_level(self)
	if is_instance_valid(debug_grid):
		debug_grid.close_group()
	if is_instance_valid(hunk):
		hunk.queue_free()
		hunk = null
	clear_oblivion()
	port.clear_spring_step_pickup()
	temporary_enemy_counts.clear()
	burnout_effects.fill(0)
	burnout_movement = 1.0
	port.ground_movement_multiplier = 1.0
	fire_status.reset()
	fire_hazards = null
	for key in temporary_backup:
		set(key,temporary_backup[key])
	temporary_backup.clear()
	mania_active.clear()
	hoarding_yield_applied = 0.0
	port.gravity_scale = burnout_gravity()
	temporary_curse_bar.hide()
	temporary_curse_bar.text = ""
	if is_instance_valid(medal):
		medal.clear_carry_shape()
	medal = null
	fields = null
	traversal = null
	grindrails = null
	guardians.clear()
	sigils.clear()
	scrapmaw = null
	guardian_enraged = false
	enhanced_greed_used = false
	babies.clear()
	void_icbm = null
	icbms.clear()
	springers.clear()
	springer_spots.clear()
	springer_jump_speed = 1.0
	springer_idle_multiplier = 1.0
	airborne_ability_used = false
	cadences.clear()
	cadence_locations.clear()
	for i in 2:
		clear_tria(i)
	seamine_bonk_pending = false
	port.bonked = false
	port.boost_bonk_window = 0.0
	boost_view_time = BOOST_VIEW_LENGTH
	boost_clear_time = BOOST_VIEW_PEAK
	insanity = null
	last_mirage = -1
	spawn_pad = null
	husk = null
	operator_encounter = null
	kolona = null
	for cue in [&"kolona_warning", &"kolona_counting", &"kolona_attack", &"kolona_clear"]:
		$SoundEffects.players[cue].stop()
	nearby_altar = null
	altar_result_time = 0.0
	progression_notices.clear()
	intermission_waiting_for_notices = null
	clear_progression_notice()
	golden_multiplier = base_golden_multiplier()
	mart_altar_speed = 1.0
	shields = 0
	hand_shields.fill(0)
	hand_shield_invincibility.fill(0.0)
	port.lost_hands.fill(false)
	update_shield_visuals()
	shield_invincibility = 0.0
	concussion_remaining = 0.0
	altars_used_this_level = 0
	star_mart = null
	star_mart_respawn = 0.0
	star_mart_buff = 0.0
	panic_remaining = 0.0
	body_panic_remaining = 0.0
	hand_panic_remaining.fill(0.0)
	confidence_remaining = 0.0
	red_marts.clear()
	voidbound_mart = null
	$Music.set_hunger_gain(1.0)
	hunger_player.reset()
	hunger_red_serial = 0
	hunger_removed_red.clear()
	hunger_removed_objects.clear()
	hunger_removed_rails.clear()
	port.hunger_acceleration = Vector3.ZERO
	marts.clear()
	water_gravity_remaining = 0.0
	water_gravity_multiplier = 1.0
	flesh_enemies.clear()
	infection = null
	sync_pickup_buffs()
	telefraggers.clear()
	bells.clear()
	joined_bells_spawned = 0
	overtuned_bells = 0
	hazard_overtuned_remaining = 0.0
	stop_bell_ring_flash()
	$SoundEffects.overtuned_loop.stop()
	$SoundEffects.players[&"overtuned_clear"].stop()
	if is_instance_valid(intermission_shop):
		intermission_shop.set_focus(-1)
	if is_instance_valid(geometry):
		geometry.hide()
		geometry.queue_free()
	geometry = null
	intermission_shop = null
	if is_instance_valid(celestial):
		celestial.queue_free()
	celestial = null


func spawn_medal(_beacon_position: Vector3) -> void:
	var spot = geometry.medal_spawn_position(MEDAL.RADIUS)
	if spot == null:
		return
	medal = MEDAL.new()
	medal.position = spot
	medal.rotation.x = PI / 2.0
	geometry.add_child(medal)
	# Do not treat buttons held when the Medal appears as new grab inputs.
	for i in hands.size():
		medal_buttons[i] = MEDAL.buttons(hands[i])
		previous_medal_hands[i] = hands[i].position


func medal_allows_grip_traversal() -> bool:
	return not is_instance_valid(medal) or medal.holder < 0


func update_medal_grab(delta: float) -> bool:
	if not is_instance_valid(medal):
		return false
	var was_holding := medal.holder >= 0
	var hovering := false
	for i in hands.size():
		var hand := hands[i]
		var current := MEDAL.buttons(hand) if hand.get_is_active() else 0
		var pressed := current & ~medal_buttons[i]
		if i == 0 and (prisoner or not booster_upgrades.has(&"shark_tail")):
			pressed = 0
		var pose := hand.get_pose()
		var tracked: bool = not port.lost_hands[i] and hand.get_is_active() and pose != null and pose.tracking_confidence != XRPose.XR_TRACKING_CONFIDENCE_NONE
		var touching := tracked and medal.touches_hand(hand_visuals[i].global_position, HAND_SIZE.x * player_size * 0.5)
		hovering = hovering or touching
		var tracked_motion := tracking_origin.global_basis * ((hand.position - previous_medal_hands[i]) / delta)
		medal_buttons[i] = current
		previous_medal_hands[i] = hand.position
		if medal.holder == i and (current & medal.grab_button) == 0:
			medal.release(rig.velocity + (tracked_motion if hand.get_is_active() else Vector3.ZERO))
		elif not was_holding and medal.holder == -1 and pressed != 0 and touching and not menu_panel.visible:
			var follower: CharacterBody3D = port.left_hand_follower if i == 0 else port.right_hand_follower
			medal.grab(i, pressed & -pressed, follower)
	if was_holding != (medal.holder >= 0) and &"perseverance" in owned_delusions:
		apply_jump_upgrades()
	if medal.holder >= 0:
		medal.align_carry_shape(hands[medal.holder].global_basis)
	return hovering or was_holding or medal.holder >= 0

func update_medal_delivery(player_entered: bool) -> void:
	if not is_instance_valid(medal):
		return
	var point := medal.global_position
	# Test the traveled segment so a fast throw cannot skip over the Beacon.
	if (player_entered and medal.holder >= 0) or geometry.beacon_crossed(medal.previous_position, point):
		golden_gihs += medal_curses.beacon_payout() * (2 if &"perseverance" in owned_delusions else 1)
		medal_curses.pending = true
		refresh_wrists()
	elif not geometry.is_below_void(medal.global_position):
		medal.previous_position = point
		return
	medal.clear_carry_shape()
	medal.queue_free()
	medal = null
	apply_jump_upgrades()


func convert_beacon_marts() -> void:
	if not normal_stacks.has(&"beacon_mart") or marts.is_empty():
		return
	if not geometry.beacon_mirage:
		replace_mart_with_beacons(marts.pick_random(), 1)
		return
	var sources := marts.duplicate()
	sources.shuffle()
	for mart in sources:
		replace_mart_with_beacons(mart, mart.merged_marts)
	if geometry.beacon_marts.size() == 1:
		var origin: Vector3 = geometry.beacon_marts[0].global_position
		add_beacon_mart(origin + Vector3.RIGHT * (beacon_mart_diameter() + 0.2))


func replace_mart_with_beacons(mart: MART, count: int) -> void:
	var spacing := beacon_mart_diameter() + 0.2
	for i in count:
		var offset := Vector3.ZERO
		if i > 0:
			offset = Vector3.RIGHT.rotated(Vector3.UP, i * TAU / count) * spacing
		add_beacon_mart(mart.global_position + offset)
	marts.erase(mart)
	$SoundEffects.stop_gameplay_audio(mart)
	mart.hide()
	mart.queue_free()


func beacon_mart_diameter() -> float:
	var bigger_bonus := 1.5 if normal_stacks.has(&"bigger_marts") else 0.0
	var water_bonus := 4.5 if greater_owned.has(&"water_planet") else 0.0
	return 3.0 + bigger_bonus + water_bonus


func add_beacon_mart(where: Vector3) -> void:
	if boss_round():
		return
	var moving_beacon := BEACON_MART.new()
	var index: int = geometry.beacon_marts.size()
	moving_beacon.bigger = normal_stacks.has(&"bigger_marts")
	moving_beacon.radius = beacon_mart_diameter() * 0.5
	if index > 0:
		moving_beacon.radar_name = BEACON_MART.misspelled_name()
		moving_beacon.return_offset = Vector3.RIGHT.rotated(Vector3.UP, index * 2.399963) * (moving_beacon.radius * 2.0 + 0.5)
	geometry.add_child(moving_beacon)
	moving_beacon.global_position = where
	moving_beacon.previous_position = where
	moving_beacon.reset_physics_interpolation()
	geometry.beacon_marts.append(moving_beacon)


func on_beacons_opened(real_position: Vector3) -> void:
	var encore := cadences.any(func(cadence: CADENCE): return cadence.encore)
	if geometry.beacon_marts.is_empty():
		var decoys := PackedVector3Array()
		for i in geometry.beacon_bases.size():
			if i != geometry.real_beacon:
				decoys.append(geometry.to_global(geometry.beacon_bases[i]))
		$SoundEffects.start_beacon(real_position, decoys, &"encore_beacon" if encore else &"beacon_spawn")
	else:
		$SoundEffects.play_cue(&"encore_beacon" if encore else &"beacon_mart_open")
	refresh_wrists()


func try_beacon(player_position: Vector3) -> void :
	if online.guest() or not in_level:
		return
	var player_entered: bool = geometry.beacon_contains(player_position)
	update_medal_delivery(player_entered)
	if not player_entered:
		return
	$SoundEffects.play_cue(&"beacon_enter" if geometry.beacon_marts.is_empty() else &"beacon_mart_enter")
	golden_gihs += paycheck_reward()
	advance_level()


func base_golden_multiplier() -> float:
	return float(INITIAL_GOLDEN_MULTIPLIER) + business_stacks * 0.25 + (0.5 if MODPACKS.casual else 0.0)


func paycheck_reward() -> int:
	var altar_bonus := 10 * altars_used_this_level * int(traversal_upgrades.get(&"altar_boons", 0))
	return (50 + altar_bonus) * paycheck_stacks


func award_casual_lives(destination: int) -> void:
	if not MODPACKS.casual:
		return
	var reached := floori(destination / 25.0)
	if reached > casual_life_milestones:
		hope_lives += reached - casual_life_milestones
		casual_life_milestones = reached


func advance_level() -> void :
	if online.guest():
		return
	var destination := level_number + 1
	if perfection_skip_pending:
		destination = PERFECTION.next_upgrade_shop(level_number)
		perfection_skip_pending = false
		perfection_curses_pending = true
		perfection_extra_enemies = perfection_uses * 2
		perfection_uses += 1
	if queued_events.has(&"pylons"):
		destination = maxi(destination, PYLON_MIN_LEVEL)
	progress_to_level(destination)
	return_to_intermission()


func progress_to_level(destination: int, queue_notices := true) -> void:
	for upcoming in range(level_number + 1, destination + 1):
		apply_assurance_milestone(upcoming)
		if upcoming % 5 == 0:
			rerolls[&"enemy"] += reroll_gain()
		if upcoming % 7 == 0:
			rerolls[&"curse"] += reroll_gain()
		var actual := generated_route_tile_count if upcoming == level_number + 1 else 0
		next_tile_budget = next_tile_count(next_tile_budget, upcoming, actual)
		if queue_notices and upcoming < destination:
			skipped_progression_notices.append_array(PROGRESSION.notices_at(upcoming))
	award_casual_lives(destination)
	if boss_level < 0 and pyloned_levels >= 5 and destination > last_pyloned_level:
		boss_level = destination
	level_number = destination


func scaled_route_budget() -> float:
	return next_tile_budget / (1.0 + 0.1 * stacked_upgrades.get(&"magnified_levels", 0))


func next_tile_count(previous: float, upcoming: int, actual_route_tiles := 0) -> float:
	if upcoming < TILE_GROWTH_TRANSITION_LEVEL:
		var extra := 3 if (first_level_tiles == 5 and upcoming <= 3) or (first_level_tiles == 6 and upcoming == 2) else 2
		return ceilf((previous + extra) * 11.0 / 10.0)
	if upcoming == TILE_GROWTH_TRANSITION_LEVEL:
		# Normal play has the exact size from level 19. A debug jump past it uses
		# the midpoint of its bonus-tile range and the standard junction budget.
		previous = actual_route_tiles if actual_route_tiles > 0 else (
			previous + floorf(previous * 0.2) + CHANCE_ALTAR.slots_for_level(upcoming - 1) + 2)
	elif actual_route_tiles > 0:
		# Carry the fractional remainder and account for any tiles added on a generation retry.
		previous += actual_route_tiles - roundi(previous)
	var original_growth := (previous + 2.0) * 1.1 - previous
	var weight := pow(TILE_GROWTH_RETENTION, upcoming - TILE_GROWTH_TRANSITION_LEVEL + 1)
	return previous + lerpf(MIN_ROUTE_TILE_GROWTH, maxf(MIN_ROUTE_TILE_GROWTH, original_growth), weight)


func check_void() -> bool:
	if not in_level or not geometry.is_below_void(head.global_position - Vector3.UP * body_depth):
		return false
	if void_shields > 0:
		void_shields -= 1
		on_shield_break()
		var destination := head.global_position
		destination.y = geometry.highest_tile_y() + 100.0
		if grindrails:
			grindrails.detach()
		rig.global_position += destination - head.global_position
		port.reset_motion()
		air_brake = AirBrake.IDLE
		previous_strafe_velocity = Vector2.INF
		if is_instance_valid(kolona):
			kolona.hide_encounter()
			kolona.queue_free()
			kolona = null
			for cue in [&"kolona_warning", &"kolona_counting", &"kolona_attack", &"kolona_clear"]:
				$SoundEffects.players[cue].stop()
		refresh_wrists()
	else:
		end_run(&"player_death")
	return true


func setup_death_black() -> void :
	death_quad = MeshInstance3D.new()
	death_quad.mesh = QuadMesh.new()
	var screen:= ShaderMaterial.new()
	screen.shader = preload("res://death_screen.gdshader")
	screen.set_shader_parameter("portrait", preload("res://icons/DeathPortrait.png"))
	screen.set_shader_parameter("operator_killing", OPERATOR.KILLING)
	screen.render_priority = 127
	death_quad.material_override = screen
	death_quad.extra_cull_margin = 4.0
	death_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	death_quad.position.z = -0.5
	head.add_child(death_quad)
	death_quad.hide()


func start_bell_death() -> void :
	bell_death_elapsed = 0.0
	start_death_audio(&"bell_death")
	stop_bell_ring_flash()
	apply_bell_visuals()
	rig.velocity.y += 2.0


func step_bell_death(delta: float) -> void :
	bell_death_elapsed += delta
	if bell_death_elapsed < BELL_RAGDOLL_SECONDS:
		rig.velocity += Vector3.DOWN * 9.8 * port.gravity_scale * player_size * delta
		port.player_collision.global_position = head.global_position - Vector3.UP * port.collider_center_depth
		rig.move_and_slide()
		for i in hand_visuals.size():
			var hand:= hand_visuals[i]
			var rest:= head.global_position - Vector3.UP * 0.36 + head.global_basis.x * (i * 2 - 1) * 0.22
			hand.global_position = hand.global_position.lerp(rest, 1.0 - exp(-10.0 * delta))
		return
	bell_death_elapsed = -1.0
	end_run(&"", true)


func end_run(death_cue: StringName, bell_death:= false, operator_flash:= false) -> void :
	if online.local_death():
		return
	pain_haptics.on_death(self)
	if is_instance_valid(debug_grid):
		debug_grid.close_group()
	if death_black_remaining > 0.0:
		return
	if is_instance_valid(oblivion):
		oblivion.hide_effects(self)
	if not bell_death:
		start_death_audio(death_cue)
	fire_status.set_active(false)
	menu_panel.hide()
	concussion_stars.hide()
	if is_instance_valid(kolona):
		kolona.hide_encounter()
	death_fade_duration = 0.25 if bell_death else 0.125
	operator_death = operator_flash
	var voidbound_death:= death_cue == &"vbo_fail"
	operator_transition_seconds = 1.5 if voidbound_death else OPERATOR_DEATH_SECONDS
	death_black_remaining = operator_transition_seconds + (death_fade_duration if photosensitivity_mode else 0.0) if operator_flash else $SoundEffects.play_death_quote() + DEATH_BLACK_SECONDS
	death_quad.material_override.set_shader_parameter("operator_killing", OPERATOR.VBO_KILLING if voidbound_death else OPERATOR.KILLING)
	death_quad.material_override.set_shader_parameter("operator_color", Color("#301934") if voidbound_death else Color(0.4, 0.0, 0.018).linear_to_srgb())
	death_quad.material_override.set_shader_parameter("operator_flash", float(operator_flash))
	death_fade_in_elapsed = 0.0
	death_fade_out_remaining = 0.0
	death_quad.material_override.set_shader_parameter("opacity", float(operator_flash and not photosensitivity_mode))
	death_quad.show()


func start_death_audio(cue: StringName) -> void :
	$Music.stop()
	$SoundEffects.stop_gameplay_audio($SoundEffects)
	if is_instance_valid(geometry):
		$SoundEffects.stop_gameplay_audio(geometry)
	if cue != &"":
		$SoundEffects.play_cue(cue)


func open_hope_intermission() -> void:
	in_level = false
	port.reset_motion()
	var had_shop: bool = level_selections.get(&"upgrade_shop_opened", false)
	level_selections.clear()
	level_selections[&"upgrade_shop_opened"] = had_shop
	discard_geometry()
	geometry = Node3D.new()
	add_child(geometry)
	make_plate()
	place_player(Vector3.ZERO)
	$Music.play_intermission(level_number)
	intermission_shop = INTERMISSION_SHOP.new()
	geometry.add_child(intermission_shop)
	intermission_shop.finished.connect(finish_hope_intermission, CONNECT_DEFERRED)
	var options := [{"id": &"use_life", "title": "Use Extra Life", "detail": "%d remaining" % hope_lives},
		{"id": &"end_early", "title": "End Run Early"}]
	var stages: Array[Dictionary] = [{"kind": &"hope", "title": "Rise from the Ashes", "pool": options}]
	intermission_shop.setup(stages, shop_balance(), {}, desktop_preview, false, wrist_anchors[0])
	refresh_wrists()


func finish_hope_intermission(selections: Dictionary) -> void:
	if selections.get(&"hope") == &"use_life":
		pain_haptics.retry_with_hope(self)
		hope_lives -= 1
		golden_gihs = floori(golden_gihs * 0.5)
		enter_level()
	else:
		reset_after_death()


func reset_after_death() -> void :
	run_start_pending = true
	active_modpacks.clear()
	MODPACKS.extreme = false
	MODPACKS.casual = false
	casual_life_milestones = 0
	pain_haptics.restart_run(self)
	if is_instance_valid(debug_grid):
		debug_grid.close_group(false)
	debug_edits.clear()
	debug_temporary_enemies.clear()
	queued_events.clear()
	boss_level = -1
	pyloned_levels = 0
	last_pyloned_level = -1
	celestial_presented_pylons = 0
	debug_temporary_curses.clear()
	medal_equipped = false
	medal_curses = MEDAL_CURSES.new()
	owned_delusions.clear()
	hope_lives = 0
	conceit_pending = false
	assurance_milestones = 0
	desire_curses_pending = 0
	overconfidence_conversions = 0
	duality_pending = &""
	duality_next_level = DUALITY.FIRST_LEVEL
	duality_activated_level = 0
	wish_charges = 0
	wishes_available_next_level = false
	wishes_activated = false
	wishes_blocked_through = 0
	free_reroll_shops = 0
	perfection_uses = 0
	perfection_skip_pending = false
	perfection_curses_pending = false
	perfection_extra_enemies = 0
	perfection_discount_level = 0
	skipped_progression_notices.clear()
	chaos_pending = &""
	forced_altar = ""
	previous_altar = &""
	purgatory_blocked_through = 0
	purification_blocked_through = 0
	purification_pending = false
	purification_wished = false
	permanent_curses.clear()
	temporary_backup.clear()
	altar_curse_rewards.clear()
	normal_stacks.clear()
	greater_owned.clear()
	barrier_stacks = 0
	shield_upgrade = false
	savory_since = -1
	husk_curses.clear()
	malfunction = false
	more_ringing = false
	mighty_gong = false
	concussion_curse = false
	odds_curse.clear()
	jackpot_curse = false
	more_trihs = 0
	bigger_trihs = false
	lower_gravity = false
	higher_gravity = false
	port.gravity_scale = 1.0
	level_number = 1
	for kind in enemy_counts:
		enemy_counts[kind] = 0
	first_level_tiles = randi_range(5, 7)
	next_tile_budget = float(first_level_tiles)
	generated_route_tile_count = 0
	paycheck_stacks = 1
	business_stacks = 0
	gift_magnet_stacks = 0
	stacked_upgrades.clear()
	gih_idol_pity.remaining = 100
	void_shields = 0
	traversal_upgrades.clear()
	fanny_pack_equipped = false
	movement_upgrade_stacks.clear()
	booster_upgrades.clear()
	sync_class_equipment()
	double_jump_purchase_level = -1
	cleanse_cooldown = 0.0
	apply_jump_upgrades()
	rerolls = {&"enemy": 2, &"curse": 3, &"greater": 0}
	golden_gihs = 0
	golden_multiplier = float(INITIAL_GOLDEN_MULTIPLIER)
	golden_remainder = 0.0
	return_to_intermission(true)


func return_to_intermission(game_over:= false) -> void :
	$SoundEffects.stop_beacon()
	in_level = false
	port.reset_motion()
	level_selections.clear()
	discard_geometry()
	make_intermission(false, game_over)


func reset_level_spawn() -> void :
	place_player(geometry.get_node("Spawn").position)


func place_player(destination: Vector3) -> void :
	port.interrupt_dive(true)
	port.diver.reset()
	check_spawn_hands = true
	spawn_surface_y = destination.y
	if grindrails:
		grindrails.detach()
	rig.global_position += destination + Vector3.UP * (body_depth + 0.002 * player_size) - head.global_position
	port.reset_motion()
	port.recharge_air_abilities()
	port.ground_jump_speed = 0.0
	port.ground_jump_up = 0.0
	air_brake = AirBrake.IDLE
	previous_strafe_velocity = Vector2.INF


func clear_spawn_hand_overlap() -> void:
	check_spawn_hands = false
	var space := get_world_3d().direct_space_state
	var lift := 0.0
	var clearance := (HAND_SIZE.length() * 0.5 + 0.005) * player_size
	for i in hands.size():
		var controller := hands[i]
		var pose := controller.get_pose()
		if not controller.get_is_active() or pose == null or not pose.has_tracking_data:
			continue
		var point: Vector3 = (port.left_hand if i == 0 else port.right_hand).global_position
		var top := Vector3(point.x, spawn_surface_y + 0.24 * player_size, point.z)
		if point.y >= top.y:
			continue
		var floor := space.intersect_ray(PhysicsRayQueryParameters3D.create(top, point - Vector3.UP * clearance, 1))
		if not floor.is_empty() and floor.normal.y > 0.5:
			lift = maxf(lift, floor.position.y + clearance - point.y)
	if lift > 0.0:
		rig.global_position.y += lift
		port.reset_motion()


func update_tracking(delta: float, medal_blocks_abilities: bool) -> void :
	var raised_hands:= 0
	for index in hands.size():
		var hand:= hands[index]
		var pose_data:= hand.get_pose()
		hand_visuals[index].visible = not port.lost_hands[index] and hand.get_is_active() and pose_data != null and pose_data.tracking_confidence != XRPose.XR_TRACKING_CONFIDENCE_NONE
		if hand.get_is_active() and pose_data != null and pose_data.has_tracking_data and hand.global_position.y > head.global_position.y:
			raised_hands += 1
	just_raised = not arms_up and raised_hands == hands.size()
	arms_up = raised_hands == hands.size()
	update_wing_momentum(delta, medal_blocks_abilities)


func update_wing_momentum(delta: float, medal_blocks_abilities: bool) -> void:
	wings_active = false
	if port.diver.active():
		air_brake = AirBrake.IDLE
		previous_strafe_velocity = Vector2.INF
		return
	# Both ordinary strafing and Grace Wings are disabled inside the bubble,
	# even during the one-second post-launch immunity.
	if in_level and is_instance_valid(voidbound_mart) and voidbound_mart.contains_gravity(head.global_position - Vector3.UP * body_depth * 0.5):
		air_brake = AirBrake.IDLE
		previous_strafe_velocity = Vector2.INF
		return
	var forced: bool = fire_status.active
	var controls_allowed: bool = not prisoner and not medal_blocks_abilities and (not port.bonked or port.helmet_equipped) and concussion_remaining <= 0.0
	if port.has_ground_contact() or (not forced and not controls_allowed):
		air_brake = AirBrake.IDLE
		previous_strafe_velocity = Vector2.INF
		return
	if forced:
		air_brake = AirBrake.IDLE
	elif arms_up:
		air_brake = AirBrake.BRAKING
	elif air_brake == AirBrake.BRAKING:
		air_brake = AirBrake.RECOVERING

	var stick_steering := wing_sticks_active(hands[0].get_vector2(&"primary"), hands[1].get_vector2(&"primary"))
	if not forced and air_brake == AirBrake.IDLE and not stick_steering:
		previous_strafe_velocity = Vector2.INF
		return
	wings_active = hunger_player.grace_available(booster_upgrades.has(&"grace_wings"), prisoner)
	var horizontal := Vector2(rig.velocity.x, rig.velocity.z)
	var look := -head.global_basis.z
	var facing := Vector2(look.x, look.z)
	var rate := GRACE_WINGS_ACCELERATION if wings_active else AIR_STRAFE_ACCELERATION
	horizontal = steer_horizontal_velocity(horizontal, facing, rate * delta * player_size, air_brake == AirBrake.BRAKING)
	if air_brake == AirBrake.RECOVERING and (is_zero_approx(air_strafe_speed_limit) or (
			not facing.is_zero_approx() and horizontal.is_equal_approx(facing.normalized() * air_strafe_speed_limit))):
		air_brake = AirBrake.IDLE
	rig.velocity.x = horizontal.x
	rig.velocity.z = horizontal.y


func steer_horizontal_velocity(velocity: Vector2, look: Vector2, max_change: float, braking := false) -> Vector2:
	# Keep the speed reference through a brake or turn. External impulses establish a new speed.
	if not previous_strafe_velocity.is_finite() or not velocity.is_equal_approx(previous_strafe_velocity):
		air_strafe_speed_limit = velocity.length()
	previous_strafe_velocity = velocity
	if braking:
		# Steering directly against the velocity ends at zero while the gesture is held.
		previous_strafe_velocity = velocity.move_toward(Vector2.ZERO, max_change)
	elif not look.is_zero_approx():
		var target := look.normalized() * air_strafe_speed_limit
		previous_strafe_velocity = velocity.move_toward(target, max_change).limit_length(air_strafe_speed_limit)
	return previous_strafe_velocity


func set_on_fire(enabled: bool) -> void:
	fire_status.set_active(enabled and not spirit.active and not pickup_debuff_immunity())


func ensure_fire_hazards() -> FIRE_HAZARDS:
	if not fire_hazards:
		fire_hazards = FIRE_HAZARDS.new()
		fire_hazards.exposed.connect(apply_fire_pool_effect)
		geometry.add_child(fire_hazards)
	return fire_hazards


func launch_sigil_heat_wave(origin: Vector3, target: Vector3) -> void:
	ensure_fire_hazards().launch_heat_wave(origin, geometry.closest_tile_center(target))


func apply_fire_pool_effect(effect: StringName, seconds: float) -> void:
	if pickup_debuff_immunity():
		return
	match effect:
		&"fire":
			fire_status.ignite(seconds * debuff_duration_multiplier())
		&"insanity":
			apply_insanity(seconds)
		&"flesh":
			ensure_infection()
			if infection.infect_player(1, seconds / 6.0):
				apply_jump_upgrades()
		&"concussion":
			apply_concussion(seconds)


func apply_insanity(seconds: float) -> void:
	if pickup_debuff_immunity():
		return
	if not insanity:
		insanity = INSANITY.new()
		geometry.add_child(insanity)
	insanity.trigger(seconds * debuff_duration_multiplier())


func wing_sticks_active(left: Vector2, right: Vector2) -> bool:
	return left.length_squared() >= 0.25 and right.length_squared() >= 0.25


func setup_traversal() -> void:
	traversal = TRAVERSAL.new()
	traversal.level_number = level_number
	traversal.run_mines = normal_stacks.has(&"run")
	traversal.barotrauma = normal_stacks.has(&"barotrauma")
	traversal.minefield_stacks = normal_stacks.get(&"minefield", 0)
	traversal.seahorse = normal_stacks.has(&"seahorse")
	traversal.spawn_center = spawn_center
	traversal.better = traversal_upgrades.has(&"better_jump_pads")
	traversal.larger_grapple_points = traversal_upgrades.has(&"larger_grapple_points")
	for kind in [&"grapple_point", &"tria_orb"]:
		if traversal_upgrades.has(kind):
			traversal.kinds.append(kind)
	traversal.tiles.assign(geometry.route_tiles)
	geometry.add_child(traversal)
	traversal.populate()
	if level_number >= PROGRESSION.GRINDRAILS:
		grindrails = GRINDRAILS.new()
		geometry.add_child(grindrails)
		grindrails.populate(level_number, geometry.get_node("Chunks"))


func step_grindrails(delta: float) -> bool:
	if not grindrails:
		return false
	for i in hands.size():
		var target: Node3D = port.left_hand if i == 0 else port.right_hand
		if grindrails.regrab_blocked[i] and (not hand_visuals[i].visible or not grindrails.is_near_rail(target.global_position)):
			grindrails.regrab_blocked[i] = false
	if grindrails.riding:
		var index: int = grindrails.active_hand
		var held: Node3D = port.left_hand if index == 0 else port.right_hand
		var can_ride: bool = hand_visuals[index].visible and medal_allows_grip_traversal() and not port.bonked
		var gripping := hands[index].get_float(&"grip") >= 0.65
		var released := grindrails.jump_gripped and not gripping
		if not can_ride or released or held.global_position.distance_to(grindrails.hand_anchor) > 0.24:
			if can_ride:
				grindrails.sample_hand_motion(tracking_origin.to_local(held.global_position), tracking_origin.global_basis, delta)
				if released:
					rig.velocity = grindrails.launch_velocity()
				elif grindrails.jump_gripped:
					rig.velocity += grindrails.release_impulse()
			grindrails.detach(released and can_ride)
			port.hand_release_time = 0.10
			return false
	grindrails.auto_grab_delay = maxf(0.0, grindrails.auto_grab_delay - delta)
	if not grindrails.riding and medal_allows_grip_traversal() and not port.bonked:
		for i in hands.size():
			var target: Node3D = port.left_hand if i == 0 else port.right_hand
			if not hand_visuals[i].visible or is_instance_valid(port.tria_anchors[i]) or is_instance_valid(port.springer_anchors[i]):
				continue
			# Check the edge before port.step consumes it as a possible air jump.
			var grab_pressed: bool = not port.grip_held[i] and hands[i].get_float(&"grip") >= 0.65
			if grindrails.try_grab(i, target.global_position, rig.velocity, grab_pressed):
				port.diver.ready = true
				port.is_moving = false
				port.patch_hand = -1
				port.charge_button = 0
				port.boost_elapsed = port.BOOST_WINDUP
				break
	if not grindrails.riding:
		return false
	var target: Node3D = port.left_hand if grindrails.active_hand == 0 else port.right_hand
	var hand := grindrails.active_hand
	port.grip_held[hand] = hands[hand].get_float(&"grip") >= 0.65
	grindrails.jump_gripped = grindrails.jump_gripped or port.grip_held[hand]
	port.quick_dropped = false
	port.boost_active_this_step = false
	port.boost_bonk_window = maxf(0.0, port.boost_bonk_window - delta)
	port.player_collision.global_position = head.global_position - Vector3.UP * port.collider_center_depth
	grindrails.sample_hand_motion(tracking_origin.to_local(target.global_position), tracking_origin.global_basis, delta)
	var rail_pull: Vector3 = port.hunger_acceleration
	if not rail_pull.is_zero_approx():
		grindrails.speed += rail_pull.dot(grindrails.riding.tangent(grindrails.distance)) * delta
		if absf(grindrails.speed) < 0.05:
			grindrails.speed = 0.05 if grindrails.speed >= 0.0 else -0.05
	grindrails.advance(delta, rig, target.global_position)
	port.left_hand_follower.global_position = port.left_hand.global_position
	port.right_hand_follower.global_position = port.right_hand.global_position
	if grindrails.riding:
		var follower: CharacterBody3D = port.left_hand_follower if grindrails.active_hand == 0 else port.right_hand_follower
		follower.global_position = grindrails.hand_anchor
	port.previous_position = rig.global_position
	port.hand_release_time = 0.10
	return true


func update_traversal(delta: float, probes: PackedVector3Array, waist: Vector3, parts: PackedInt32Array) -> bool:
	var boosted: bool = seamine_bonk_pending or port.boost_bonk_window > 0.0
	var guarded_probes := PackedByteArray()
	if boosted and has_local_panic():
		for part in parts:
			guarded_probes.append(int((body_panic_remaining if part < 0 else hand_panic_remaining[part]) > 0.0))
	var events := traversal.contact_step(delta, probes, boosted, port.player_collision, guarded_probes)
	if events.bonk:
		port.start_bonk(rig.velocity, parts[events.bonk_probe] if events.bonk_probe >= 0 else -1)
	for center: Vector3 in events.explosions:
		if resolve_seamine_explosion(center, waist):
			return true

	var hit_grapple_point: bool = &"grapple_point" in events.contacts
	var hit_jump_pad: bool = &"jump_pad" in events.contacts
	if hit_grapple_point or hit_jump_pad:
		port.recharge_air_abilities()
	if not port.bonked and (not is_instance_valid(medal) or medal.holder < 0) and (not infection or infection.severity < 2):
		if hit_grapple_point:
			launch_from_pad(12.0, 30.0)
		elif hit_jump_pad:
			launch_from_pad(8.0, 15.0)
	return false


func resolve_seamine_explosion(center: Vector3, waist: Vector3) -> bool:
	var offset := waist - center
	var distance := offset.length()
	var concussive := normal_stacks.has(&"concussive_blast")
	var outer: float = traversal.mine_knockback_radius()
	var lethal: float = outer if concussive and overtuned_bells > 0 else traversal.mine_death_radius()
	if distance <= lethal and not panic_invulnerable() and not (spirit.active and shield_blocks_hit()):
		end_run(&"seamine_explosion")
		return true
	$SoundEffects.play_seamine_explosion(center, geometry)
	if distance <= outer:
		rig.velocity = offset.normalized() * traversal.mine_knockback_speed(distance)
		port.hand_release_time = 0.10
		if concussive and body_panic_remaining <= 0.0:
			apply_concussion()
			apply_hazard_overtuning(BELL.OVERTUNED_SECONDS)
	return false


func launch_from_pad(height: float, steering_degrees: float) -> void:
	port.interrupt_dive(true)
	var velocity := rig.velocity
	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	var look := -head.global_basis.z
	look.y = 0.0
	if not horizontal.is_zero_approx() and not look.is_zero_approx():
		var turn := horizontal.signed_angle_to(look, Vector3.UP)
		var limit := deg_to_rad(steering_degrees)
		horizontal = horizontal.rotated(Vector3.UP, clampf(turn, -limit, limit))
	var launch_speed := sqrt(2.0 * 9.8 * port.gravity_scale * player_size * height)
	if normal_stacks.has(&"weaker_jump_pads"):
		launch_speed *= 0.6
	if port.pad_quick_drop:
		launch_speed *= 1.5
	port.pad_quick_drop = false
	rig.velocity = horizontal + Vector3.UP * launch_speed
	port.hand_release_time = 0.10


func clear_tria(index: int) -> void:
	port.tria_anchors[index] = null
	port.tria_center_pending[index] = false
	tria_regrab_blocked[index] = false


func update_tria_anchors(enabled: bool) -> void:
	for i in 2:
		var hand: Node3D = port.left_hand if i == 0 else port.right_hand
		var point := hand.global_position
		if not enabled or not hand_visuals[i].visible or (grindrails and grindrails.active_hand == i):
			clear_tria(i)
			continue
		var orb := traversal.tria_at(point)
		if is_instance_valid(port.tria_anchors[i]):
			var offset: Vector3 = point - port.tria_anchors[i].global_position
			if offset.y <= TRAVERSAL.TRIA_RADIUS and Vector2(offset.x, offset.z).length_squared() <= TRAVERSAL.TRIA_RADIUS ** 2:
				continue
			clear_tria(i)
			tria_regrab_blocked[i] = orb != null
		if not orb:
			tria_regrab_blocked[i] = false
		elif not tria_regrab_blocked[i]:
			port.tria_anchors[i] = orb
			port.tria_center_pending[i] = true
			port.recharge_air_abilities()


func cache_springer_spots(size_multiplier: float) -> Dictionary:
	var spots := {}
	var space := get_world_3d().direct_space_state
	var bounds: AABB = SPRINGER.MODEL.get_aabb()
	var fit := SPRINGER.MODEL_SCALE * size_multiplier
	var shape := BoxShape3D.new()
	shape.size = bounds.size * fit
	var clearance := PhysicsShapeQueryParameters3D.new()
	clearance.shape = shape
	clearance.collision_mask = 1
	for gem: Node3D in geometry.pickups + geometry.trihs.keys():
		var center: Vector3 = gem.get_parent().to_global(gem.get_meta(&"rest_position"))
		var ray := PhysicsRayQueryParameters3D.create(center + Vector3.UP * 0.03, center - Vector3.UP * 0.65, 1)
		var ground := space.intersect_ray(ray)
		if ground.is_empty() or ground.normal.y <= 0.5 or not gem.get_parent().is_ancestor_of(ground.collider):
			continue
		clearance.exclude = [ground.rid]
		clearance.transform.origin = ground.position + bounds.get_center() * fit + Vector3.UP * 0.02
		if space.intersect_shape(clearance, 1).is_empty():
			spots[ground.position] = gem.get_parent()
	return spots


func spawn_springer(near: Vector3, size_multiplier: float) -> void:
	if boss_round():
		return
	if not springer_spots.has(size_multiplier):
		springer_spots[size_multiplier] = cache_springer_spots(size_multiplier)
	var spots: Dictionary = springer_spots[size_multiplier]
	var viable := spots.keys().filter(func(point): return geometry.tile_survives(spots[point], 0.0))
	if viable.is_empty():
		return
	var occupied := {}
	for springer in springers:
		occupied[springer.global_position] = true
	var point: Vector3 = viable[0]
	for candidate: Vector3 in viable:
		var used := occupied.has(candidate)
		var current_used := occupied.has(point)
		if (current_used and not used) or (current_used == used and candidate.distance_squared_to(near) < point.distance_squared_to(near)):
			point = candidate
	var enemy := SPRINGER.new()
	enemy.body_scale = size_multiplier
	enemy.springloaded = normal_stacks.has(&"springloaded")
	enemy.horse_skipping = normal_stacks.get(&"horse_skipping", 0)
	enemy.jump_speed = springer_jump_speed
	enemy.idle_multiplier = springer_idle_multiplier
	enemy.spots = spots
	enemy.spot_points = spots.keys()
	enemy.tile_survives = geometry.tile_survives
	enemy.resonating = normal_stacks.has(&"resonating_shockwaves")
	enemy.trih_target_picker = pick_war_horse_target.bind(enemy)
	if traversal and traversal.seahorse:
		enemy.mine_target_picker = traversal.reserve_seahorse_mine.bind(geometry.tile_survives)
		enemy.release_mine = traversal.release_seahorse_mine
	geometry.add_child(enemy)
	enemy.global_position = point
	enemy.reset_physics_interpolation()
	springers.append(enemy)


# Prefer the closest live, unclaimed Tripmine with a safe Springer-sized landing.
func pick_war_horse_target(origin: Vector3, horizon: float, enemy: SPRINGER) -> Dictionary:
	if not traversal_upgrades.has(&"war_horse"):
		return {}
	var best := {}
	var nearest := WAR_HORSE_RANGE * WAR_HORSE_RANGE
	var reserved := {}
	for other in springers:
		if other != enemy and is_instance_valid(other.trih_target):
			reserved[other.trih_target] = true
	var space := get_world_3d().direct_space_state
	var bounds: AABB = SPRINGER.MODEL.get_aabb()
	var fit := SPRINGER.MODEL_SCALE * enemy.body_scale
	var shape := BoxShape3D.new()
	shape.size = bounds.size * fit
	var clearance := PhysicsShapeQueryParameters3D.new()
	clearance.shape = shape
	clearance.collision_mask = 1
	for mine: Node3D in geometry.trihs:
		if not is_instance_valid(mine) or mine.is_queued_for_deletion() or reserved.has(mine):
			continue
		var center := mine.global_position
		var distance := origin.distance_squared_to(center)
		if distance >= nearest:
			continue
		var tile := mine.get_parent() as Node3D
		if not geometry.tile_survives(tile, horizon):
			continue
		var ray := PhysicsRayQueryParameters3D.create(center + Vector3.UP * 0.03, center - Vector3.UP * 0.65, 1, [enemy.get_rid()])
		var ground := space.intersect_ray(ray)
		if ground.is_empty() or ground.normal.y <= 0.5 or not tile.is_ancestor_of(ground.collider):
			continue
		var point: Vector3 = ground.position
		if point.is_equal_approx(origin):
			continue
		clearance.exclude = [ground.rid, enemy.get_rid()]
		clearance.transform.origin = point + bounds.get_center() * fit + Vector3.UP * 0.02
		if not space.intersect_shape(clearance, 1).is_empty():
			continue
		nearest = distance
		best = {"mine": mine, "point": point, "tile": tile}
	return best


func replenish_propeller_hat() -> void:
	if prisoner or not traversal_upgrades.has(&"propeller_hat"):
		return
	port.air_jumps = port.max_air_jumps
	if selected_class == "Booster":
		port.boost_ready = true


func update_springers(delta: float, probes: PackedVector3Array, waist: Vector3, parts: PackedInt32Array) -> bool:
	var duration := 1.5 if level_number >= PROGRESSION.unlock(PROGRESSION.STRONGER_FLESH) else 1.0
	for springer in springers:
		var landed := springer.advance(delta)
		if landed:
			var trih: Node3D = springer.trih_target
			springer.trih_target = null
			if is_instance_valid(trih) and not trih.is_queued_for_deletion() and geometry.trihs.has(trih):
				geometry.remove_trih(trih)
				$SoundEffects.play_cue(&"trih_explosion")
			if traversal_upgrades.has(&"birthday_pony"):
				geometry.collect_on_tile(springer.landing_tile, springer.impact_contains)
			var mine: Node3D = springer.mine_target
			if is_instance_valid(mine) and traversal and traversal.entries.has(mine):
				var center := mine.global_position
				traversal.remove_object(mine)
				if resolve_seamine_explosion(center, waist):
					return true
				springer.begin_jump(false)
			elif springer.infected and infection:
				var tile := springer.landing_tile
				if is_instance_valid(tile) and infection.immune_until.get(tile, 0.0) <= infection.clock:
					infection.infect_tile(tile, 1)
			var contacts := {}
			for i in probes.size():
				if springer.impact_contains(probes[i]):
					contacts[i] = Vector3.ZERO
			if damage_is_lethal(contacts, parts, &"springer", true, springer):
				end_run(&"springer_kill")
				return true
		for wave in springer.advance_waves(delta, probes):
			replenish_propeller_hat()
			var takes_debuff := not has_local_panic() or debuff_contact_matches(probes, parts, SPRINGER.wave_contains.bind(wave))
			if springer.resonating and takes_debuff:
				apply_hazard_overtuning(15.0)
				if concussion_curse:
					apply_concussion(4.0)
			if takes_debuff and wave.infected and infection and infection.infect_player(1, duration):
				apply_jump_upgrades()
			var direction: Vector3 = waist - wave.point
			direction.y = 0.0
			if direction.is_zero_approx():
				direction = Vector3.FORWARD
			var speed := Vector2(rig.velocity.x, rig.velocity.z).length() if airborne_ability_used else 2.0 * float(wave.strength)
			rig.velocity = direction.normalized() * speed + Vector3.UP * (8.0 * float(wave.strength))
			port.hand_release_time = 0.10
	return false


# Voidbreaker must participate in both sides of this lock when introduced.
func scrapmaw_blocked() -> bool:
	if is_instance_valid(void_icbm) and void_icbm.phase != ICBM.Phase.WAIT:
		return true
	if is_instance_valid(fire_hazards) and not fire_hazards.heat_waves.is_empty():
		return true
	for sigil in sigils:
		if sigil.phase != SIGIL.Phase.IDLE:
			return true
	return false


func on_pylon_collapse() -> void:
	var natural := level_number >= 35 and level_number <= 49
	if not boss_round() and not online.guest() and (natural or level_events.has(&"pylons")):
		geometry.spawn_pylons()
		online.mark_world()


func advance_pylons(delta: float) -> void:
	if online.guest() or not is_instance_valid(geometry.pylons):
		return
	var players := PackedVector3Array()
	if not online.dead:
		players.append(head.global_position - Vector3.UP * body_depth * 0.5)
	if online.active():
		for id in online.rules.members:
			if id != online.wire.local and online.rules.members[id].alive and online.poses.has(id):
				players.append(online.waist(id))
	if geometry.pylons.advance(delta, players):
		geometry.tint_pylon_beacon()
		if last_pyloned_level != level_number:
			last_pyloned_level = level_number
			pyloned_levels += 1
		online.mark_world()


func update_level(delta: float) -> void :
	var trigger := event_delay > 0.0 and event_delay <= delta + 0.000001
	event_delay = 0.0 if trigger else maxf(0.0, event_delay - delta)
	advance_pylons(delta)
	if not boss_round() and trigger and level_events.has(&"maw_attack"):
		if not is_instance_valid(scrapmaw):
			scrapmaw = SCRAPMAW.new()
			geometry.add_child(scrapmaw)
			debug_maw_only = true
		scrapmaw.cooldown = 0.0
	if not boss_round() and (greater_owned.has(&"oblivion") or (event_delay == 0.0 and level_events.has(&"convergence"))):
		if not is_instance_valid(oblivion):
			oblivion = OBLIVION.new()
			add_child(oblivion)
			oblivion.setup(self)
		if trigger and level_events.has(&"convergence"):
			oblivion.remaining = 0.0
		if oblivion.advance(delta, self):
			return
		if not greater_owned.has(&"oblivion") and not oblivion.active:
			oblivion.remaining = INF
	advance_shield_buffs(delta)
	var fire_speed: float = 0.3 * burnout_effects[0] if fire_status.active else 0.0
	var flesh_slow: float = 0.1 * burnout_effects[1] if infection and infection.severity > 0 else 0.0
	var movement_scale := maxf(0.0, 1.0 + fire_speed - flesh_slow)
	if not is_equal_approx(burnout_movement, movement_scale):
		burnout_movement = movement_scale
		port.ground_movement_multiplier = movement_scale
		apply_jump_upgrades()
	if not online.guest():
		geometry.advance_collapse(delta)
	if greater_owned.has(&"hollow_tiles"):
		geometry.advance_hollow(delta, null)
	if not online.dead and check_void():
		return

	var feet := head.global_position - Vector3.UP * body_depth
	var waist := feet.lerp(head.global_position, 0.5)
	var body_probes := PackedVector3Array([head.global_position, waist, feet])
	var body_hurt_probes := SIZE_PROBES.body(body_probes,player_size,body_depth)
	var probes := body_hurt_probes.duplicate()
	var hand_probes := PackedVector3Array()
	var parts := PackedInt32Array()
	parts.resize(probes.size())
	parts.fill(-1)
	for i in hand_visuals.size():
		if hand_visuals[i].visible:
			var point := hand_visuals[i].global_position
			hand_probes.append(point)
			for sample in SIZE_PROBES.hand(point, player_size):
				probes.append(sample)
				parts.append(i)
	update_star_mart(delta, probes)
	for guardian in guardians:
		var contacts := {}
		guardian.advance(delta, waist, rig.velocity, probes, contacts)
		if damage_is_lethal(contacts, parts, &"guardian_beam" if guardian.voidbound else &"guardian") or damage_is_lethal(guardian.beam_contacts, parts, &"guardian_beam"):
			end_run(&"")
			return
	var hold_attacks := event_delay > 0.0 and level_events.has(&"maw_attack")
	if is_instance_valid(scrapmaw):
		scrapmaw.cross_beams = normal_stacks.has(&"cross_beams")
		scrapmaw.supersonic_lasers = normal_stacks.has(&"supersonic_lasers")
		scrapmaw.efficient_coolant = normal_stacks.has(&"efficient_coolant")
		scrapmaw.dimensional_beams = greater_owned.has(&"dimensional_beams")
		var hits := scrapmaw.advance(delta, waist, -head.global_basis.z, probes, parts, scrapmaw_blocked())
		if damage_is_lethal(hits, parts, &"scrapmaw"):
			end_run(&"scrapmaw_kill")
			return
		# Let running attacks finish, but prevent another from jumping the queue.
		hold_attacks = hold_attacks or scrapmaw.active() or scrapmaw.cooldown <= 0.0
		if debug_maw_only and not hold_attacks:
			scrapmaw.queue_free()
			scrapmaw = null
	for sigil in sigils:
		if hold_attacks and sigil.phase == SIGIL.Phase.IDLE:
			continue
		var contacts := {}
		sigil.advance(delta, waist, head.global_basis.x, probes, contacts)
		if damage_is_lethal(contacts, parts, &"sigil"):
			end_run(&"")
			return
	for baby in babies:
		var contacts := {}
		baby.tantrum_enabled = greater_owned.has(&"tantrum")
		if online.active() and baby.attack_rng:
			var index := babies.find(baby)
			online.ttb.step(index,delta,probes,contacts)
			online.check_contacts(str(index),baby,&"baby")
			if online.guest() or online.dead:
				continue
		else:
			baby.advance(delta, waist, probes, contacts, babies.size())
		if damage_is_lethal(contacts, parts, &"baby"):
			end_run(&"")
			return
	var lead := Vector3(rig.velocity.x, 0.0, rig.velocity.z) * ICBM.FALL_SECONDS if MODPACKS.extreme else Vector3.ZERO
	for enemy in icbms:
		if not enemy.advance(delta, feet + Vector3.UP * 0.04 + lead, normal_stacks.get(&"bigger_blast", 0)):
			continue
		var impact := enemy.target.global_position
		if greater_owned.has(&"hollow_tiles"):
			geometry.hollow_blast(impact, enemy.blast_radius * 2.0)
			enemy.remaining += randf_range(10.0, 15.0)
		var pool_hit: AudioStreamPlayer3D
		if normal_stacks.has(&"scorched_earth"):
			pool_hit = ensure_fire_hazards().add_fire_pool(impact, enemy.blast_radius, normal_stacks.has(&"magic_missile"))
		if enemy.shrapnel:
			ensure_fire_hazards().launch_shrapnel(impact + Vector3.UP * 0.5, enemy.shrapnel_directions)
		for point in body_hurt_probes:
			if not panic_invulnerable() and point.distance_squared_to(enemy.target.global_position) <= enemy.blast_radius ** 2:
				if spirit.active and shield_blocks_hit():
					break
				var voice := enemy.strike_audio
				var playback := voice.get_playback_position() if is_instance_valid(voice) else 0.0
				end_run(&"")
				if is_instance_valid(voice):
					voice.play(playback)
				if is_instance_valid(pool_hit):
					pool_hit.play()
				return
	if is_instance_valid(void_icbm) and (not hold_attacks or void_icbm.phase != ICBM.Phase.WAIT) and void_icbm.advance_pattern(delta, feet + Vector3.UP * 0.04,
			rig.velocity.length(), -head.global_basis.z, body_hurt_probes) and not panic_invulnerable() and not (spirit.active and shield_blocks_hit()):
		var voice := void_icbm.strike_audio
		end_run(&"")
		if is_instance_valid(voice):
			voice.play()
		return
	if update_springers(delta, probes, waist, parts):
		return
	var remaining_instruments: int = geometry.encore_remaining
	for cadence in cadences:
		var contacts := {}
		if cadence.advance(delta, waist, probes, contacts) and damage_is_lethal(contacts, parts):
			end_run(&"cadence_death")
			return
	if trigger and level_events.has(&"instrument"):
		debug_spawn_instrument(waist)
	if geometry.encore_remaining != remaining_instruments:
		refresh_wrists()
	if update_hunger(delta, waist, probes):
		return
	if traversal and update_traversal(delta, probes, waist, parts):
		return
	for altar in geometry.altars:
		if altar is PROTECTION and altar.step_bubble(delta, probes):
			for i in altar.shield_count:
				grant_shield()
			if altar.void_shield:
				void_shields += 1
				refresh_wrists()
	if husk:
		husk.destroyer_enabled = greater_owned.has(&"destroyer")
		var contacts := {}
		var husk_hit: bool = husk.advance(delta, head.global_position, hand_visuals[0].global_position, hand_visuals[1].global_position, probes, contacts)
		var force_hunk := trigger and level_events.has(&"hunk")
		if force_hunk and husk.timestamps.is_empty():
			husk.moving = true
			husk.advance(0.0, head.global_position, hand_visuals[0].global_position, hand_visuals[1].global_position, probes)
		if greater_owned.has(&"ouroboros") or force_hunk or is_instance_valid(hunk):
			if not is_instance_valid(hunk):
				hunk = HUNK.new()
				geometry.add_child(hunk)
				hunk.setup(self)
			hunk.advance(delta, self, husk, force_hunk)
			if not greater_owned.has(&"ouroboros"):
				hunk.next_spawn = INF
			if hunk.crushing:
				return
		if husk_hit and (not is_instance_valid(hunk) or hunk.immunity <= 0.0) and damage_is_lethal(contacts, parts):
			end_run(&"husk_death")
			return
	update_spawn_pad(delta)
	var force_wave := trigger and level_events.has(&"implosions")
	if not boss_round() and (force_wave or (fields != null and fields.visible) or (greater_owned.has(&"void_implosions") and geometry.required_gihs > 0 and geometry.total * 10 >= geometry.required_gihs * 9)):
		if fields == null:
			fields = VOID_FIELDS.new()
			fields.volatile = normal_stacks.get(&"volatile_implosions", 0)
			geometry.add_child(fields)
		if force_wave:
			fields.hide()
		var implosions: Array[Dictionary] = []
		fields.step(delta, head.global_position, probes, implosions)
		for hit in implosions:
			if hit.keys().all(func(probe): return parts[probe] >= 0 and port.lost_hands[parts[probe]]):
				continue
			if not spend_barrier() and damage_is_lethal(hit, parts, &"implosion", false):
				end_run(&"")
				return
	hand_probes.clear()
	var trih_parts := PackedInt32Array([-1, -1, -1])
	for i in hand_visuals.size():
		if hand_visuals[i].visible:
			hand_probes.append(hand_visuals[i].global_position)
			trih_parts.append(i)
	var defuse_chance := 0.2 * int(stacked_upgrades.get(&"defuse_kit", 0))
	for hit in geometry.trigger_trihs(body_probes, hand_probes, player_size):
		if hit.keys().all(func(probe): return trih_parts[probe] >= 0 and port.lost_hands[trih_parts[probe]]):
			continue
		if defuse_chance > 0.0 and randf() < defuse_chance:
			$SoundEffects.play_cue(&"trih_defuse")
			continue
		if not spend_barrier() and damage_is_lethal(hit, trih_parts, &"trih"):
			end_run(&"trih_explosion")
			return
		$SoundEffects.play_cue(&"trih_explosion")
	if infection:
		for enemy in flesh_enemies:
			enemy.global_position = enemy.global_position.move_toward(waist, 2.0 * delta)
		var old_rank:= infection.severity
		infection.advance(delta, level_number, flesh_enemies, vulnerable_debuff_probes(probes, parts), traversal, has_local_panic(), spirit.active, springers)
		if infection.severity != old_rank:
			apply_jump_upgrades()
	for enemy in telefraggers:
		enemy.advance(delta, waist, -head.global_basis.z, rig.velocity)
		if damage_is_lethal(enemy.contact_hits(probes), parts):
			end_run(&"player_death")
			return
	for red in red_marts:
		if is_instance_valid(voidbound_mart):
			break
		var contacts := {}
		if red.advance(delta, waist, probes, contacts) and damage_is_lethal(contacts, parts):
			end_run(&"")
			red.explosion.play()
			return
	if not marts.is_empty():
		update_marts(delta, waist)
		for mart in marts:
			if mart.water_kind != 0:
				var inside: bool = waist.distance_squared_to(mart.global_position) <= 81.0
				if inside and not mart.water_inside and water_gravity_remaining <= 0.0 and not pickup_debuff_immunity() and body_panic_remaining <= 0.0:
					water_gravity_multiplier = 1.4 if mart.water_kind > 0 else 0.6
					water_gravity_remaining = 15.0
				mart.water_inside = inside
				continue
			if online.active() and mart.has_meta("ttb"):
				online.check_contacts(mart.get_meta("ttb"),mart,&"mart")
				if online.guest() or online.dead:
					continue
			if damage_is_lethal(sphere_probe_hits(probes, mart.global_position, mart.radius()), parts, &"mart"):
				end_run(&"mart_death")
				return
	body_probes = PackedVector3Array([head.global_position, head.global_position - Vector3.UP * body_depth * 0.5, head.global_position - Vector3.UP * body_depth])
	body_hurt_probes = SIZE_PROBES.body(body_probes, player_size, body_depth)
	probes = body_hurt_probes.duplicate()
	parts.resize(probes.size())
	parts.fill(-1)
	hand_probes.clear()
	var pickup_parts := PackedInt32Array()
	for i in hand_visuals.size():
		if hand_visuals[i].visible:
			var point := hand_visuals[i].global_position
			hand_probes.append(point)
			pickup_parts.append(i)
			for sample in SIZE_PROBES.hand(point, player_size):
				probes.append(sample)
				parts.append(i)
	for bell in bells.duplicate():
		bell.advance(delta, feet, rig.velocity, - head.global_basis.z)
		if bell_death_elapsed >= 0.0:
			return
		var protects_contact := pickup_debuff_immunity()
		if has_local_panic():
			protects_contact = protects_contact or not debuff_contact_matches(probes, parts, bell.gift_bounds().grow(0.055 * player_size).has_point)
		var chained: bool = bell.is_joined()
		var contact: int = bell.player_contact(probes, overtuned_bells > 0, protects_contact)
		match contact:
			BELL.Contact.FATAL:
				var contacts := {}
				var bounds: AABB = bell.gift_bounds().grow(0.055 * player_size)
				for i in probes.size():
					if bounds.has_point(probes[i]):
						contacts[i] = Vector3.ZERO
				if damage_is_lethal(contacts, parts):
					start_bell_death()
					return
			BELL.Contact.RING:
				if not chained and not protects_contact:
					apply_concussion_from_bell()
				cleanse_bell_ring(waist)
				if not chained:
					flash_bell_ring()
				else:
					bell.unlock_joined_instrument()
					for cadence in cadences:
						if cadence.collect_joined_bell(bell):
							refresh_wrists()
							break
				var incoming_velocity: Vector3 = rig.velocity
				incoming_velocity.y = maxf(incoming_velocity.y, -25.0)
				port.reset_motion()
				rig.velocity = incoming_velocity + Vector3.UP * BELL.LAUNCH_SPEED
				replenish_propeller_hat()
				geometry.collect_in_bounds(bell.gift_bounds())
	if more_ringing:
		for bell in bells:
			if bell.enemy_contact(enemy_touches_bell(bell)):
				if infection:
					infection.cleanse(bell.global_position + Vector3.UP * bell.sprite_height(), traversal, springers)
				if not bell.is_joined():
					flash_bell_ring()
				geometry.collect_in_bounds(bell.gift_bounds())
	const BONUS_SCALE := 1.0 / 3.57
	var bonus_range := specialty_magnet_range() + (2.0 if star_mart_buff > 0.0 else 0.0)
	if panic_remaining > 0.0 or confidence_remaining > 0.0:
		bonus_range += 2.0
	var hand_pickup_bonus := PackedFloat32Array()
	for part in pickup_parts:
		hand_pickup_bonus.append(2.0 * BONUS_SCALE if hand_panic_remaining[part] > 0.0 else 0.0)
	var spirit_range := spirit.pickup_bonus(self)
	if not online.guest() and not online.dead:
		geometry.collect_near(body_probes, hand_probes, port.diver.collection_multiplier(collection_radius) if selected_class == "Diver" else collection_radius, delta, 0.0 if prisoner else 0.5 * gift_magnet_stacks * BONUS_SCALE,
		bonus_range * BONUS_SCALE + spirit_range, hand_pickup_bonus, 2.0 * BONUS_SCALE if body_panic_remaining > 0.0 else 0.0, port.spring_step_reach, spirit_range, player_size)
	apply_bell_visuals()
	if not geometry.beacon_marts.is_empty():
		var edges: Dictionary = geometry.beacon_mart_edges()
		var home: Vector3 = geometry.get_node("Spawn").global_position
		for moving_beacon in geometry.beacon_marts:
			moving_beacon.advance(delta, waist, edges, home)
	if geometry.beacon_mirage:
		var touched: int = geometry.mirage_touched(vulnerable_debuff_probes(probes, parts))
		if touched >= 0 and touched != last_mirage:
			apply_insanity(INSANITY.DURATION)
		last_mirage = touched
	if insanity:
		insanity.advance(delta, feet, -head.global_basis.z)
	if fire_hazards:
		fire_hazards.advance(delta, waist if not spirit.active and body_panic_remaining <= 0.0 else Vector3.INF,
			vulnerable_debuff_probes(probes, parts), photosensitivity_mode, spirit.active)
	if not online.dead:
		try_beacon(waist)


func cleanse_bell_ring(center: Vector3) -> void:
	if infection:
		infection.cleanse(center, traversal, springers)
		if infection.clear_player():
			apply_jump_upgrades()


func apply_gong_shockwave(origin: Vector3, bell: Node3D) -> void :
	if bell.is_joined():
		return
	var center := head.global_position - Vector3.UP * (body_depth * 0.5)
	var offset := center - origin
	if offset.length_squared() > BELL.GONG_RADIUS * BELL.GONG_RADIUS:
		if infection:
			infection.cleanse(origin, traversal, springers)
		return
	match bell.apply_ring_status(false, overtuned_bells > 0, pickup_debuff_immunity() or body_panic_remaining > 0.0):
		BELL.Contact.FATAL:
			if not shield_blocks_hit():
				start_bell_death()
		BELL.Contact.RING:
			cleanse_bell_ring(center)
			if body_panic_remaining <= 0.0:
				apply_concussion_from_bell()
			flash_bell_ring()
			var grounded: bool = port.has_ground_contact()
			var direction:= (offset + Vector3.UP if grounded else offset).normalized()
			var incoming:= rig.velocity
			port.reset_motion()
			rig.velocity = incoming + direction * BELL.GONG_PUSH_SPEED
			replenish_propeller_hat()
			port.hand_release_time = 0.12


func enemy_touches_bell(bell: Node3D) -> bool:
	if not bell.active:
		return false
	var bounds: AABB = bell.gift_bounds()
	for enemy in flesh_enemies:
		var nearest:= enemy.global_position.clamp(bounds.position, bounds.end)
		if nearest.distance_squared_to(enemy.global_position) <= FLESH.RADIUS ** 2:
			return true
	for enemy in telefraggers:
		var nearest:= enemy.global_position.clamp(bounds.position, bounds.end)
		if enemy.global_position.distance_squared_to(nearest) <= TELEFRAGGER.RADIUS ** 2:
			return true
	for mart in marts:
		var point:= mart.global_position
		var nearest:= point.clamp(bounds.position, bounds.end)
		if point.distance_squared_to(nearest) <= mart.radius() * mart.radius():
			return true
	for other in bells:
		if other != bell and other.active and bounds.intersects(other.gift_bounds()):
			return true
	return false


func specialty_magnet_range() -> float:
	if prisoner:
		return 0.0
	if traversal_upgrades.has(&"aggro_magnet"):
		return minf(1.0, 0.1 * targeting_enemy_count())
	if traversal_upgrades.has(&"debuff_magnet"):
		var count := int(fire_status.active) + int(concussion_remaining > 0.0) + int(overtuned_bells > 0)
		count += int(port.bonked) + int(infection != null and infection.severity > 0)
		count += int(insanity != null and insanity.remaining > 0.0) + int(water_gravity_remaining > 0.0)
		return 0.25 * pow(2.0, count - 1) if count > 0 else 0.0
	return 0.0


func targeting_enemy_count() -> int:
	var count := marts.size() + flesh_enemies.size() + telefraggers.size()
	count += int(is_instance_valid(scrapmaw) and scrapmaw.active())
	for mart in red_marts:
		count += int(mart.phase != RED_MART.Phase.RESPAWN)
	for guardian in guardians:
		count += int(guardian.dash_left > 0.0 or guardian.shots_pending > 0)
	for sigil in sigils:
		count += int(sigil.phase != SIGIL.Phase.IDLE)
	for baby in babies:
		count += int(baby.phase != BABY.Phase.IDLE)
	for missile in icbms:
		count += int(missile.phase != ICBM.Phase.WAIT)
	if is_instance_valid(void_icbm):
		count += int(void_icbm.phase != ICBM.Phase.WAIT)
	for cadence in cadences:
		count += int(cadence.enraged)
	for bell in bells:
		count += int(bell.teleport_pending)
	if is_instance_valid(husk):
		for body in husk.bodies:
			count += int(body.visible)
	return count


func spawn_star_mart() -> void:
	if boss_round():
		return
	star_mart = STAR_MART.new()
	star_mart.choose_destination(geometry)
	star_mart.position = geometry.to_local(star_mart.destination)
	geometry.add_child(star_mart)
	star_mart.choose_destination(geometry)


func update_star_mart(delta: float, probes: PackedVector3Array) -> void:
	if star_mart_buff > 0.0:
		star_mart_buff = maxf(0.0, star_mart_buff - delta)
		if star_mart_buff == 0.0:
			sync_pickup_buffs()
	if not is_instance_valid(star_mart):
		if star_mart_respawn > 0.0:
			star_mart_respawn = maxf(0.0, star_mart_respawn - delta)
			if star_mart_respawn == 0.0:
				spawn_star_mart()
		return
	star_mart.wander(delta, geometry)
	if sphere_probe_hits(probes, star_mart.global_position, star_mart.radius()).is_empty():
		return
	star_mart.queue_free()
	star_mart = null
	star_mart_respawn = STAR_MART.RESPAWN_SECONDS
	star_mart_buff = STAR_MART.BUFF_SECONDS
	clear_pickup_debuffs()
	sync_pickup_buffs()


func pickup_debuff_immunity() -> bool:
	return star_mart_buff > 0.0 or panic_remaining > 0.0 or confidence_remaining > 0.0


func has_local_panic() -> bool:
	return body_panic_remaining > 0.0 or hand_panic_remaining[0] > 0.0 or hand_panic_remaining[1] > 0.0


func vulnerable_debuff_probes(probes: PackedVector3Array, parts: PackedInt32Array) -> PackedVector3Array:
	if not has_local_panic():
		return probes
	var vulnerable := PackedVector3Array()
	for i in probes.size():
		var part := parts[i]
		if (body_panic_remaining if part < 0 else hand_panic_remaining[part]) <= 0.0:
			vulnerable.append(probes[i])
	return vulnerable


func debuff_contact_matches(probes: PackedVector3Array, parts: PackedInt32Array, touches: Callable) -> bool:
	for point in vulnerable_debuff_probes(probes, parts):
		if touches.call(point):
			return true
	return false


func panic_invulnerable(part := -1) -> bool:
	var local: float = body_panic_remaining if part < 0 else hand_panic_remaining[part]
	return maxf(panic_remaining, local) > SHIELD_BUFF_SECONDS - 4.0


func activate_panic(part: int) -> void:
	if not traversal_upgrades.has(&"nano_fiber"):
		panic_remaining = SHIELD_BUFF_SECONDS
		clear_pickup_debuffs()
	elif part < 0:
		body_panic_remaining = SHIELD_BUFF_SECONDS
	else:
		hand_panic_remaining[part] = SHIELD_BUFF_SECONDS
	sync_pickup_buffs()


func activate_confidence() -> void:
	if traversal_upgrades.has(&"fleeting_fate"):
		confidence_remaining = SHIELD_BUFF_SECONDS
		clear_pickup_debuffs()
		sync_pickup_buffs()


func advance_shield_buffs(delta: float) -> void:
	if not has_local_panic() and panic_remaining <= 0.0 and confidence_remaining <= 0.0:
		return
	var previous := [panic_remaining, body_panic_remaining, confidence_remaining] + hand_panic_remaining
	panic_remaining = maxf(0.0, panic_remaining - delta)
	body_panic_remaining = maxf(0.0, body_panic_remaining - delta)
	confidence_remaining = maxf(0.0, confidence_remaining - delta)
	for i in hand_panic_remaining.size():
		hand_panic_remaining[i] = maxf(0.0, hand_panic_remaining[i] - delta)
	var current := [panic_remaining, body_panic_remaining, confidence_remaining] + hand_panic_remaining
	for i in current.size():
		if current[i] == 0.0 and previous[i] > 0.0:
			sync_pickup_buffs()
			break


func sync_pickup_buffs() -> void:
	port.debuff_immune = pickup_debuff_immunity()
	port.body_bonk_immune = body_panic_remaining > 0.0
	for i in hand_panic_remaining.size():
		port.hand_panic[i] = hand_panic_remaining[i] > 0.0
	if infection:
		infection.debuff_immune = pickup_debuff_immunity()
	apply_jump_upgrades()


func clear_pickup_debuffs() -> void:
	water_gravity_remaining = 0.0
	water_gravity_multiplier = 1.0
	port.bonked = false
	fire_status.reset()
	if infection:
		infection.clear_player()
	if is_instance_valid(insanity):
		insanity.clear_appearance()
		insanity.queue_free()
		insanity = null
	concussion_remaining = 0.0
	if hazard_overtuned_remaining > 0.0:
		hazard_overtuned_remaining = 0.0
		update_overtuned(false)
	for bell in bells:
		bell.clear_overtuned()


func create_voidbound_mart(at: Vector3, initial_size: float, bigger: bool) -> void:
	voidbound_mart = VOID_MART.new()
	voidbound_mart.size = initial_size
	voidbound_mart.bigger = bigger
	geometry.add_child(voidbound_mart)
	voidbound_mart.global_position = at


func consume_hunger_mart(mart: MART) -> void:
	if online.active() and mart.has_meta("ttb"):
		online.ttb.remove_mart(mart.get_meta("ttb"))
	else:
		marts.erase(mart)
		mart.hide()
		mart.queue_free()


func consume_hunger_red(red: RED_MART) -> void:
	hunger_removed_red.append(int(red.get_meta(&"hunger_id")))
	red_marts.erase(red)
	red.hide()
	red.queue_free()


func consume_hunger_object(object: Node3D) -> void:
	hunger_removed_objects.append(int(object.get_meta(&"hunger_id")))
	for i in 2:
		if port.tria_anchors[i] == object:
			clear_tria(i)
	traversal.remove_object(object)


func update_hunger(delta: float, waist: Vector3, probes: PackedVector3Array) -> bool:
	if not is_instance_valid(voidbound_mart):
		if online.guest() or not greater_owned.has(&"hunger") or boss_round():
			return false
		for blue in marts.duplicate():
			# Ordinary Blue and Water Planet Blue are both eligible; Pink is not.
			if blue.water_kind < 0:
				continue
			for red in red_marts.duplicate():
				if red.phase == RED_MART.Phase.RESPAWN:
					continue
				if blue.global_position.distance_to(red.global_position) > blue.radius() + 0.85 * red.growth:
					continue
				var bigger: bool = normal_stacks.has(&"bigger_marts")
				create_voidbound_mart(blue.global_position.lerp(red.global_position, 0.5), blue.hunger_size() + red.growth, bigger)
				consume_hunger_mart(blue)
				consume_hunger_red(red)
				break
			if is_instance_valid(voidbound_mart):
				break
	if not is_instance_valid(voidbound_mart):
		return false
	var vbm := voidbound_mart
	if not online.guest():
		var target := waist
		if online.active():
			var nearest := INF
			for id in online.rules.eligible():
				var point: Vector3 = online.waist(id)
				var dist := point.distance_squared_to(vbm.global_position)
				if dist < nearest:
					nearest = dist
					target = point
		vbm.advance(delta, target)
		for blue in marts.duplicate():
			if vbm.touches(blue.global_position, blue.radius()):
				vbm.grow(blue.hunger_size())
				consume_hunger_mart(blue)
		for red in red_marts.duplicate():
			red.advance_hunger(delta, vbm.global_position)
			if red.phase != RED_MART.Phase.RESPAWN and vbm.touches(red.global_position, 0.85 * red.growth):
				vbm.grow(red.growth)
				consume_hunger_red(red)
		if traversal:
			for object in traversal.entries.keys():
				if vbm.touches(object.global_position, traversal.object_size(traversal.entries[object]) * 0.5):
					vbm.grow(0.1)
					consume_hunger_object(object)
		if grindrails:
			for rail in grindrails.rails.duplicate():
				if grindrails.overlaps_sphere(rail, vbm.global_position, vbm.radius()):
					vbm.grow(0.1)
					hunger_removed_rails.append(rail.serial)
					grindrails.consume_rail(rail)
		var eaten: int = geometry.advance_hunger_pickups(vbm.global_position, vbm.radius(), delta)
		if eaten > 0:
			vbm.grow(eaten * HUNGER_PICKUP.GROWTH_PER_PICKUP)
			refresh_wrists()
			if online.active():
				online.mark_world()
	else:
		# Guests predict visual movement; only the host consumes and pays out.
		geometry.advance_hunger_pickups(vbm.global_position, vbm.radius(), delta, false)
	if not online.dead and not hunger_player.immune():
		for point in probes:
			if not vbm.touches(point):
				continue
			if not hunger_player.grace_available(booster_upgrades.has(&"grace_wings"), prisoner):
				end_run(&"mart_death")
				return true
			var launch := hunger_player.slingshot(rig.velocity)
			# Release traversal anchors so the launch is not immediately cancelled
			# by a rail or an attached hand. Do not teleport or recharge abilities.
			if grindrails and grindrails.riding:
				grindrails.detach()
			for i in 2:
				clear_tria(i)
			port.reset_motion()
			port.hand_release_time = 0.10
			port.hunger_acceleration = Vector3.ZERO
			rig.velocity = launch
			wings_active = false
			air_brake = AirBrake.IDLE
			previous_strafe_velocity = Vector2.INF
			break
	return false


func hunger_snapshot(include_pickups := false) -> Dictionary:
	if not is_instance_valid(voidbound_mart):
		return {}
	var state := {pos=voidbound_mart.global_position, size=voidbound_mart.size, elapsed=voidbound_mart.elapsed, bigger=voidbound_mart.bigger,
		red=hunger_removed_red, objects=hunger_removed_objects, rails=hunger_removed_rails}
	if include_pickups:
		state.pickups = geometry.hunger_pickup_snapshot()
	return state


func sync_hunger(state: Dictionary) -> void:
	if state.is_empty() or not in_level or not is_instance_valid(geometry):
		return
	if not is_instance_valid(voidbound_mart):
		create_voidbound_mart(state.pos, state.size, state.bigger)
	voidbound_mart.global_position = state.pos
	voidbound_mart.size = state.size
	voidbound_mart.elapsed = state.elapsed
	voidbound_mart.refresh()
	if state.has("pickups"):
		geometry.sync_hunger_pickups(state.pickups)
	for red in red_marts.duplicate():
		if red.get_meta(&"hunger_id") in state.red:
			consume_hunger_red(red)
	if traversal:
		for object in traversal.entries.keys():
			if object.get_meta(&"hunger_id") in state.objects:
				consume_hunger_object(object)
	if grindrails:
		for rail in grindrails.rails.duplicate():
			if rail.serial in state.rails:
				grindrails.consume_rail(rail)
	hunger_removed_red.assign(state.red)
	hunger_removed_objects.assign(state.objects)
	hunger_removed_rails.assign(state.rails)


func update_marts(delta: float, target: Vector3) -> void:
	if is_instance_valid(voidbound_mart):
		for mart in marts:
			if online.active() and mart.has_meta("ttb"):
				online.ttb.mart_step(mart, delta)
			elif not online.guest():
				mart.advance(delta, voidbound_mart.global_position, false, false, false)
		return
	for mart in marts:
		if online.active() and mart.has_meta("ttb"):
			online.ttb.mart_step(mart,delta)
		else:
			mart.advance(delta, target, rig.is_on_floor(), arms_up, just_raised)
	if online.guest():
		return
	for i in range(marts.size() - 1, -1, -1):
		var current:= marts[i]
		for j in range(i):
			var other:= marts[j]
			if current.water_kind != 0 or other.water_kind != 0:
				continue
			if current.global_position.distance_to(other.global_position) > current.radius() + other.radius():
				continue
			var winner:= current if current.size > other.size else other
			var loser:= other if winner == current else current
			if winner.size >= winner.max_size():
				continue
			winner.grow(loser)
			if online.active() and loser.has_meta("ttb"):
				online.ttb.remove_mart(loser.get_meta("ttb"))
				break
			marts.erase(loser)
			loser.hide()
			loser.queue_free()
			break

func attach_left_indicator(encounter: Node, indicator: Node3D) -> void:
	indicator.reparent(wrist_anchors[0], false)
	indicator.position = Vector3.UP * 0.1
	encounter.tree_exiting.connect(indicator.queue_free, CONNECT_ONE_SHOT)


func update_wrist_frames() -> void:
	# Inherit translation from the collision-resolved hand, even after a late
	# movement step. Only the reading plane follows the headset.
	var facing := head.global_basis.orthonormalized()
	for anchor in wrist_anchors:
		anchor.global_basis = facing.scaled(Vector3.ONE * player_size)


func update_movement_bars() -> void:
	var capacity: int = port.max_air_jumps
	var vertical: bool = not spirit.vertical
	var outward := Vector3.LEFT if vertical else Vector3.DOWN
	var orientation := Basis(Vector3.BACK, PI * 0.5 if vertical else 0.0)
	# Keep the same total width, including the gaps, as one stamina bar.
	if capacity != jump_bar_count:
		jump_bar_count = capacity
		while jump_bars.size() < capacity:
			jump_bars.append(spirit.panel(jump_strip, preload("res://spirit/stamina.gdshader"), Vector2(0.16, 0.016)))
		var gap := 0.004
		var width := (0.16 - gap * (capacity - 1)) / maxi(1, capacity)
		for i in jump_bars.size():
			var segment := jump_bars[i]
			segment.visible = i < capacity
			if segment.visible:
				segment.scale.x = width / 0.16
				segment.position.x = (i - (capacity - 1) * 0.5) * (width + gap)
	jump_strip.visible = capacity > 0 and hand_visuals[1].visible
	if jump_strip.visible:
		jump_strip.transform = Transform3D(orientation, outward * 0.105)
		for i in capacity:
			jump_bars[i].material_override.set_shader_parameter("charge", 1.0 if i < port.air_jumps else 0.0)

	flight_bar.visible = port.flight_capacity > 0.0 and hand_visuals[1].visible
	if not flight_bar.visible:
		return
	flight_bar.transform = Transform3D(orientation.scaled(Vector3.ONE * 0.8), outward * 0.13)
	# Use both slots as the scale even when only one wing is equipped.
	var full_time := FLIGHT_SECONDS_PER_WING * FLIGHT_UPGRADES.size()
	var remaining := clampf(port.flight_remaining, 0.0, port.flight_capacity)
	flight_bar.material_override.set_shader_parameter("charge", remaining / full_time)


func update_gih_wrist() -> void:
	var to_wrist := gih_wrist.global_position - head.global_position
	var forward := -head.global_basis.z.normalized()
	gih_wrist.visible = hand_visuals[1].visible and to_wrist.length_squared() < 1.21 and forward.dot(to_wrist.normalized()) > 0.92


func on_gihs_changed(_total: int) -> void :
	if not geometry.hunger_silent_collection:
		$SoundEffects.play_cue(&"gih")
	refresh_wrists()


func add_golden_gihs(amount: int) -> void :
	$SoundEffects.play_cue(&"golden_gih")
	credit_golden_gihs(amount)


func credit_golden_gihs(amount: float) -> void:
	golden_remainder += amount * golden_multiplier
	var earned:= floori(golden_remainder)
	golden_remainder -= earned
	golden_gihs += earned
	refresh_wrists()


func spend_golden_gihs(cost: int) -> bool:
	if in_level or cost < 0 or (not infinite_gihconomy and cost > golden_gihs):
		return false
	if not infinite_gihconomy:
		golden_gihs -= cost
	refresh_wrists()
	return true


func shop_balance() -> int:
	return -1 if infinite_gihconomy else golden_gihs


func refresh_wrists() -> void :
	var readout:= "Golden Gihs  %s\nMultiplier  %s×" % ["∞" if infinite_gihconomy else str(golden_gihs), str(golden_multiplier)]
	if in_level:
		if geometry.lap_two and geometry.golden_phase and not geometry.beacon_open:
			var unlock_count := ceili(geometry.golden_required * 0.4)
			readout = "Lap 2  %d/%d Golden Gihs\n" % [geometry.golden_gihs_picked_up, unlock_count] + readout
		else:
			readout = "Gihs  %d/%d\n" % [geometry.total, geometry.required_gihs] + readout
	if in_level and geometry.encore_remaining > 0:
		readout = "Encore  %d/%d Instruments\n" % [CADENCE.ENCORE_INSTRUMENTS - geometry.encore_remaining, CADENCE.ENCORE_INSTRUMENTS] + readout
	if nearby_altar and nearby_altar.can_activate():
		var title: String = nearby_altar.target_label(previous_altar) if nearby_altar is ECHO else nearby_altar.wrist_name()
		if nearby_altar is DUALITY and wish_charges > 0 and not delusion_offers(true).is_empty():
			title += " · 1 Wish for Clarity"
		if nearby_altar is PROTECTION:
			title += " · " + ("1 Wish" if wish_charges > 0 else "%d Golden Gihs" % protection_price())
		if nearby_altar is REROLL_ALTAR:
			title += " · " + ("1 Wish" if wish_charges > 0 else "%d Curse rerolls" % REROLL_ALTAR.COST)
		elif wish_charges > 0 and altar_accepts_wish(nearby_altar):
			title += " · Uses 1 Wish"
		readout += "\n" + title + " · X to activate"
	if wish_charges > 0:
		readout += "\nWishes  %d" % wish_charges
	if void_shields > 0:
		readout += "\nVoid Shields  %d" % void_shields
	gih_wrist.text = readout


func on_air_jump_used(charges_before: int) -> void :
	if prisoner:
		return
	airborne_ability_used = true
	if (charges_before == 1 or (port.bonked and port.propeller_hat_equipped)) and booster_upgrades.has(&"pocket_bell"):
		flash_bell_ring(0.25)


func flash_bell_ring(strength:= 1.0) -> void :
	if strength < bell_ring_strength:
		return
	stop_bell_ring_flash()
	bell_ring_strength = strength
	bell_ring_fade = create_tween()
	if photosensitivity_mode:
		bell_ring_fade.tween_interval(0.8)
	bell_ring_fade.tween_property(self, "bell_ring_strength", 0.0, 0.2 if photosensitivity_mode else 0.75)


func stop_bell_ring_flash() -> void :
	if bell_ring_fade:
		bell_ring_fade.kill()
	bell_ring_strength = 0.0


func overtuned_whitening(remaining: float) -> float:
	if remaining <= 2.0:
		return 0.1 * clampf(remaining / 2.0, 0.0, 1.0)
	return lerpf(0.1, 0.2, clampf((remaining - 2.0) / 18.0, 0.0, 1.0))


func apply_bell_visuals() -> void :
	var remaining := hazard_overtuned_remaining
	for bell in bells:
		remaining = maxf(remaining, bell.overtuned_remaining)
	geometry.apply_bell_visuals(0.0 if photosensitivity_mode else bell_ring_strength, overtuned_whitening(remaining))


func setup_concussion_stars() -> void :
	concussion_material = ShaderMaterial.new()
	concussion_material.shader = preload("res://concussion_stars.gdshader")
	concussion_material.render_priority = 115
	concussion_stars = MeshInstance3D.new()
	concussion_stars.mesh = QuadMesh.new()
	concussion_stars.material_override = concussion_material
	concussion_stars.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	concussion_stars.extra_cull_margin = 4.0
	concussion_stars.position.z = -1.0
	head.add_child(concussion_stars)
	concussion_stars.hide()


func apply_concussion_from_bell() -> void :
	if concussion_curse:
		apply_concussion()


func apply_concussion(duration := CONCUSSION_SECONDS) -> void:
	if concussion_remaining > 0.0 or pickup_debuff_immunity():
		return
	concussion_material.set_shader_parameter("left_count", randi_range(2, 5))
	concussion_duration = duration * debuff_duration_multiplier()
	concussion_remaining = concussion_duration
	port.patch_hand = -1


func apply_hazard_overtuning(duration: float) -> void:
	if overtuned_bells > 0 or pickup_debuff_immunity():
		return
	hazard_overtuned_remaining = duration * debuff_duration_multiplier()
	update_overtuned(true)


func _process(delta: float) -> void :
	var music_gain := 1.0
	if in_level and not level_starting and death_black_remaining <= 0.0 and is_instance_valid(voidbound_mart):
		music_gain = HUNGER_PICKUP.music_gain(head.global_position.distance_to(voidbound_mart.global_position), voidbound_mart.gravity_radius())
	$Music.set_hunger_gain(music_gain)
	update_wrist_frames()
	update_gih_wrist()
	update_movement_bars()
	if is_instance_valid(celestial):
		celestial.player_size = player_size
		celestial.set_process(not online.frozen)
	if online.frozen:
		return
	fire_status.advance(delta, rig.is_on_floor(), photosensitivity_mode)
	player_sky.global_position = head.global_position
	if is_instance_valid(radar):
		radar.visible = in_level and death_black_remaining <= 0.0 and bell_death_elapsed < 0.0
		if radar.visible and not level_starting:
			radar.advance(delta, self)
	if is_instance_valid(kolona):
		var fleshed: bool = infection and infection.severity > 0
		kolona.present(head, fleshed)
	if is_instance_valid(operator_encounter):
		operator_encounter.place_sprite(Engine.get_process_frames())
	altar_result_time = maxf(0.0, altar_result_time - delta)
	update_progression_notice(delta)
	if not online.guest() and intermission_waiting_for_notices != null and progression_time <= 0.0:
		var queued_selections: Dictionary = intermission_waiting_for_notices
		intermission_waiting_for_notices = null
		finish_intermission(queued_selections)
	var notice_visible := progression_time > 0.0 and not update_prompt.visible
	# Progression notices can continue without blocking the Celestial cutscene.
	altar_popup.position.y = (0.23 if is_instance_valid(celestial) and celestial.running else -0.23) * player_size
	altar_popup.visible = (altar_result_time > 0.0 or notice_visible) and bell_death_elapsed < 0.0 and death_black_remaining <= 0.0
	if hazard_overtuned_remaining > 0.0:
		hazard_overtuned_remaining = maxf(0.0, hazard_overtuned_remaining - delta)
		if hazard_overtuned_remaining == 0.0:
			update_overtuned(false)
	concussion_remaining = maxf(0.0, concussion_remaining - delta)
	concussion_stars.visible = concussion_remaining > 0.0 and bell_death_elapsed < 0.0 and death_black_remaining <= 0.0
	if concussion_stars.visible:
		var elapsed := concussion_duration - concussion_remaining
		concussion_material.set_shader_parameter("phase", elapsed * 2.2)
		concussion_material.set_shader_parameter("stereo", get_viewport().use_xr)
	var target:= 0.0
	if infection:
		match infection.severity:
			1: target = 0.1
			2: target = 0.15
	if target != redwash_target:
		redwash_start = redwash
		redwash_target = target
		redwash_elapsed = 0.0
	redwash_elapsed = minf(0.2, redwash_elapsed + delta)
	redwash = lerpf(redwash_start, redwash_target, redwash_elapsed / 0.2)
	view_effect.intensity = Vector3(0.0 if photosensitivity_mode else bell_ring_strength, redwash, bell_ring_strength if photosensitivity_mode else 0.0)
	view_effect.yellowwash = 0.15 if fields and fields.inside else 0.0
	view_effect.grayscale = is_instance_valid(insanity) and insanity.remaining > 0.0
	view_effect.contrast = 0.25 if panic_remaining > 0.0 or confidence_remaining > 0.0 or has_local_panic() else 0.0
	update_boost_view(delta)
	view_effect.enabled = death_black_remaining <= 0.0 and (not is_zero_approx(view_effect.xr_fov_delta) or view_effect.speed_lines > 0.0 or bell_ring_strength > 0.0 or redwash > 0.0 or view_effect.yellowwash > 0.0 or view_effect.grayscale or view_effect.contrast > 0.0)


func start_boost_view() -> void:
	boost_view_time = 0.0
	boost_lines_hidden = false
	boost_clear_time = BOOST_VIEW_PEAK


func boost_view_strength() -> float:
	if boost_view_time < BOOST_VIEW_PEAK:
		return smoothstep(0.0, BOOST_VIEW_PEAK, boost_view_time)
	return 1.0 - smoothstep(BOOST_VIEW_PEAK, BOOST_VIEW_LENGTH, boost_view_time)


func fade_boost_view() -> void:
	boost_clear_fov = boost_view_strength()
	boost_clear_lines = 0.0 if boost_lines_hidden else boost_clear_fov
	boost_clear_time = 0.0
	boost_view_time = BOOST_VIEW_LENGTH


func update_boost_view(delta: float) -> void:
	boost_view_time = minf(BOOST_VIEW_LENGTH, boost_view_time + delta)
	var fov_strength := boost_view_strength()
	var lines := 0.0 if boost_lines_hidden else fov_strength
	if boost_clear_time < BOOST_VIEW_PEAK:
		boost_clear_time = minf(BOOST_VIEW_PEAK, boost_clear_time + delta)
		var fade := 1.0 - smoothstep(0.0, BOOST_VIEW_PEAK, boost_clear_time)
		fov_strength = boost_clear_fov * fade
		lines = boost_clear_lines * fade
	if not in_level or death_black_remaining > 0.0 or bell_death_elapsed >= 0.0:
		fov_strength = 0.0
		lines = 0.0
	var stereo := get_viewport().use_xr
	var fov_delta := BOOST_FOV_DELTA * fov_strength
	head.fov = normal_head_fov + (0.0 if stereo else fov_delta)
	view_effect.speed_lines = lines
	view_effect.xr_fov_delta = fov_delta if stereo else 0.0


func update_overtuned(enabled: bool) -> void :
	overtuned_bells += 1 if enabled else -1
	if enabled and overtuned_bells == 1:
		$SoundEffects.players[&"overtuned_clear"].stop()
		$SoundEffects.overtuned_loop.play()
	elif not enabled and overtuned_bells == 0:
		$SoundEffects.overtuned_loop.stop()
		$SoundEffects.play_cue(&"overtuned_clear")


const OBLIVION := preload("res://oblivion/convergence.gd")
var oblivion: OBLIVION
var player_sky: MeshInstance3D


func make_environment() -> void :
	var world:= WorldEnvironment.new()
	world.environment = Environment.new()
	world.compositor = Compositor.new()
	world.compositor.compositor_effects = [view_effect]
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color("#091322")
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color("#c8deef")
	world.environment.ambient_light_energy = 0.75
	add_child(world)

	player_sky = MeshInstance3D.new()
	player_sky.mesh = preload("res://models/environment/skybox.obj")
	player_sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	player_sky.ignore_occlusion_culling = true
	var sky_material := ShaderMaterial.new()
	sky_material.shader = preload("res://models/environment/player_sky.gdshader")
	sky_material.render_priority = -100
	player_sky.material_override = sky_material
	add_child(player_sky)
	player_sky.global_position = head.global_position

	var sun:= DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -25, 0)
	sun.light_energy = 0.8
	add_child(sun)


func make_plate() -> void :
	var floor_material:= material(Color("#31495e"))
	var grid_material:= material(Color("#4b657a"))
	var edge_material:= material(Color("#d29b59"))
	var floor_size:= Vector3(2 * PLATE_HALF_SIZE, 0.2, 2 * PLATE_HALF_SIZE)
	var floor_center:= Vector3(0, -0.1, 0)
	box(floor_size, floor_center, floor_material)
	var floor_body:= StaticBody3D.new()
	floor_body.position = floor_center
	var collision:= CollisionShape3D.new()
	var shape:= BoxShape3D.new()
	shape.size = floor_size
	collision.shape = shape
	floor_body.add_child(collision)
	geometry.add_child(floor_body)
	for line in range(-9, 10):
		box(Vector3(0.018, 0.004, 20), Vector3(line, 0.002, 0), grid_material)
		box(Vector3(20, 0.004, 0.018), Vector3(0, 0.002, line), grid_material)
	for side in [-9.95, 9.95]:
		box(Vector3(0.1, 0.008, 20), Vector3(side, 0.004, 0), edge_material)
		box(Vector3(20, 0.008, 0.1), Vector3(0, 0.004, side), edge_material)


func material(color: Color) -> StandardMaterial3D:
	var surface:= StandardMaterial3D.new()
	surface.albedo_color = color
	surface.roughness = 0.9
	return surface


func box(size: Vector3, center: Vector3, surface: StandardMaterial3D) -> void :
	var mesh:= BoxMesh.new()
	mesh.size = size
	var instance:= MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = surface
	instance.position = center
	geometry.add_child(instance)


func clear_oblivion() -> void:
	if is_instance_valid(oblivion):
		oblivion.hide_effects(self)
		oblivion.queue_free()
		oblivion = null


func spawn_joined_bell() -> void:
	if boss_round():
		return
	if joined_bells_spawned >= 8:
		return
	joined_bells_spawned += 1
	spawn_enemy(&"bell", Vector3.ZERO, 0.0, 1.0, false, false, true)


func spawn_water_mart(at: Vector3, kind: int) -> void:
	if boss_round():
		return
	var mart := MART.new()
	mart.water_kind = kind
	mart.position = at
	geometry.add_child(mart)
	marts.append(mart)
	if online.active():
		online.ttb.register_mart(mart)


# Debug edits are run-local and applied before generating the next level.
# This avoids deleting a live Cadence's instruments, collapsing geometry,
# or invalidating traversal anchors in the middle of a physics update.
func debug_queue_edit(category: StringName, id: StringName, delta: int, force := false) -> void:
	if category in [&"upgrade", &"greater"] and delta > 0 and not MODPACKS.allows(id, selected_modpacks if run_start_pending else active_modpacks):
		return
	if category == &"event":
		if delta > 0:
			queued_events[id] = true
		else:
			queued_events.erase(id)
		return
	var count := debug_display_count(category, id)
	if id == &"scrapmaw" and delta > 0 and (level_number < SCRAPMAW.FIRST_LEVEL or count + debug_temporary_count(id) >= 1):
		return
	if delta < 0 and count <= 0:
		return
	if delta > 0 and not force and count >= debug_stack_cap(category, id):
		return
	debug_edits.append({"category": category, "id": id, "delta": delta, "force": force})


func debug_display_count(category: StringName, id: StringName) -> int:
	if category == &"event":
		return int(queued_events.has(id))
	var count := owned_count(category, id)
	for edit in debug_edits:
		if edit.category == category and edit.id == id:
			count = maxi(0, count + int(edit.delta))
	return count


func owned_count(category: StringName, id: StringName) -> int:
	match category:
		&"enemy": return int(enemy_counts.get(id, 0))
		&"curse": return int(permanent_curses.get(id, {}).get("stacks", 0))
		&"greater": return int(malfunction if id == &"malfunction" else greater_owned.has(id))
		&"delusion": return int(owned_delusions.has(id))
		&"upgrade":
			if STACKED_UPGRADES.has(id):
				return int(stacked_upgrades.get(id, 0))
			if TRAVERSAL_UPGRADES.has(id):
				return int(traversal_upgrades.get(id, 0))
			if BOOSTER_UPGRADES.has(id):
				return int(booster_upgrades.has(id))
			if MOVEMENT_UPGRADES.has(id):
				return int(movement_upgrade_stacks.get(id, 0))
			match id:
				&"paycheck": return paycheck_stacks
				&"business": return business_stacks
				&"gift_magnet": return gift_magnet_stacks
				&"shield": return int(shield_upgrade)
				&"barrier": return barrier_stacks
				&"medal": return int(medal_equipped)
				&"fanny_pack": return int(fanny_pack_equipped)
	return 0


func debug_temporary_count(id: StringName) -> int:
	var count := 0
	for entry in debug_temporary_enemies:
		if entry.id == id and level_number < int(entry.end_level):
			count += 1
	return count


func debug_add_temporary_enemy(id: StringName, duration: int) -> void:
	if id == &"scrapmaw" and (level_number < SCRAPMAW.FIRST_LEVEL or debug_display_count(&"enemy", id) + debug_temporary_count(id) >= 1 or is_instance_valid(scrapmaw)):
		return
	if duration <= 0 or not enemy_counts.has(id):
		return
	debug_temporary_enemies.append({"id": id, "start_level": level_number, "end_level": level_number + duration})
	if in_level and not level_starting and death_black_remaining <= 0.0 and is_instance_valid(geometry):
		debug_spawn_one(id)


func debug_spawn_one(id: StringName) -> void:
	if id == &"random":
		var choices := available_enemies(true, true, true).filter(func(offer): return encounter_can_spawn(offer.id, true))
		if choices.is_empty():
			return
		id = choices.pick_random().id
	if not encounter_can_spawn(id, true):
		return
	if id == &"cadence" and cadence_locations.is_empty():
		cache_cadence_locations()
	spawn_enemy(id, Vector3.INF, 0.0, 1.0, false, true, false)


func debug_spawn_temporary_enemies() -> void:
	debug_temporary_enemies = debug_temporary_enemies.filter(func(entry): return level_number < int(entry.end_level))
	for entry in debug_temporary_enemies:
		if level_number >= int(entry.start_level):
			debug_spawn_one(entry.id)


func debug_apply_edits() -> void:
	for edit in debug_edits:
		var id: StringName = edit.id
		var delta: int = edit.delta
		match edit.category:
			&"enemy":
				if enemy_counts.has(id):
					enemy_counts[id] = maxi(0, int(enemy_counts[id]) + delta)
					if (id == &"scrapmaw" or not edit.get("force", false)) and delta > 0:
						enemy_counts[id] = mini(debug_stack_cap(&"enemy", id), enemy_counts[id])
			&"curse":
				debug_edit_curse(id, delta, edit.get("force", false))
			&"greater":
				debug_edit_greater(id, delta)
			&"delusion":
				debug_edit_delusion(id, delta)
			&"upgrade":
				debug_edit_upgrade(id, delta, edit.get("force", false))
	debug_edits.clear()
	golden_multiplier = base_golden_multiplier()
	apply_jump_upgrades()


func debug_edit_curse(id: StringName, delta: int, force := false) -> void:
	if MODPACKS.excluded(id):
		return
	var old := int(permanent_curses.get(id, {}).get("stacks", 0))
	if delta > 0:
		if not force and old >= debug_stack_cap(&"curse", id):
			return
		if force:
			var offer: Dictionary = permanent_curses.get(id, {"id": id, "title": String(id).capitalize()})
			offer.stacks = old + 1
			permanent_curses[id] = offer
			debug_apply_curse_stack(id)
			return
		# Debug selection bypasses the shop's level/ownership availability.
		# Keep mutually exclusive normal curse mechanics consistent.
		if id == &"fragile_gihs" or id == &"lap_two":
			remove_permanent_curse(&"lap_two" if id == &"fragile_gihs" else &"fragile_gihs")
			normal_stacks[id] = 1
			permanent_curses[id] = {"id": id, "title": String(id).capitalize(), "stacks": 1}
		else:
			add_permanent_curse(id)
	else:
		if old <= 0:
			return
		var remaining := old - 1
		var offer: Dictionary = permanent_curses[id].duplicate()
		remove_permanent_curse(id)
		if remaining > 0:
			offer.stacks = remaining
			permanent_curses[id] = offer
			for i in remaining:
				debug_apply_curse_stack(id)


func debug_edit_greater(id: StringName, delta: int) -> void:
	if id == &"hunger" and delta > 0:
		apply_greater(id)
		return
	if id == &"malfunction":
		malfunction = delta > 0
		return
	if delta > 0 and not greater_owned.has(id):
		if id == &"water_planet":
			greater_owned.erase(&"mart_slide")
			normal_stacks.erase(&"mart_slide")
		greater_owned[id] = true
		if id == &"trap_card":
			enemy_counts[&"random"] += 3
	elif delta < 0 and greater_owned.has(id):
		greater_owned.erase(id)
		if id == &"trap_card":
			enemy_counts[&"random"] = maxi(0, enemy_counts[&"random"] - 3)


func debug_edit_delusion(id: StringName, delta: int) -> void:
	if not DELUSIONS.has(id):
		return
	if delta > 0 and id not in owned_delusions:
		owned_delusions.append(id)
		match id:
			&"hope": hope_lives += 1
			&"conceit", &"arrogance":
				grant_stackable_upgrade_bonus()
				conceit_pending = id == &"conceit"
			&"assurance":
				rerolls[&"enemy"] += 4
				rerolls[&"curse"] += 4
				rerolls[&"greater"] += 1
				apply_assurance_milestone(level_number)
			&"overconfidence": convert_existing_temporary_curses()
			&"desire":
				var choices := desire_upgrades()
				if not choices.is_empty():
					var chosen: Dictionary = choices.pick_random()
					grant_upgrade(chosen.id)
					desire_curses_pending = desire_curse_count(chosen.id)
	elif delta < 0 and id in owned_delusions:
		owned_delusions.erase(id)
		match id:
			&"hope": hope_lives = maxi(0, hope_lives - 1)
			&"conceit": conceit_pending = false
			&"overconfidence": overconfidence_conversions = 0
			&"desire": desire_curses_pending = 0


func debug_edit_upgrade(id: StringName, delta: int, force := false) -> void:
	if delta > 0 and not MODPACKS.allows(id, active_modpacks):
		return
	var count := owned_count(&"upgrade", id)
	if delta > 0 and force:
		if STACKED_UPGRADES.has(id):
			stacked_upgrades[id] = count + 1
			return
		if MOVEMENT_UPGRADES.has(id):
			movement_upgrade_stacks[id] = count + 1
			return
		match id:
			&"paycheck":
				paycheck_stacks += 1
				return
			&"business":
				business_stacks += 1
				return
			&"gift_magnet":
				gift_magnet_stacks += 1
				return
			&"barrier":
				barrier_stacks += 1
				return
	if delta > 0:
		if STACKED_UPGRADES.has(id):
			grant_upgrade(id)
		elif TRAVERSAL_UPGRADES.has(id):
			if count < upgrade_limit(id, 1):
				if id == &"war_horse":
					traversal_upgrades[id] = true
				else:
					grant_upgrade(id)
		elif BOOSTER_UPGRADES.has(id):
			if count == 0:
				grant_upgrade(id)
		elif MOVEMENT_UPGRADES.has(id):
			if count < upgrade_limit(id, MOVEMENT_UPGRADES[id].cap):
				grant_upgrade(id)
		elif id == &"barrier":
			barrier_stacks = mini(upgrade_limit(id, 2), barrier_stacks + 1)
		elif id == &"paycheck":
			paycheck_stacks = mini(5, paycheck_stacks + 1)
		elif id == &"business":
			business_stacks = mini(upgrade_limit(id, 2), business_stacks + 1)
		elif id == &"gift_magnet":
			gift_magnet_stacks = mini(upgrade_limit(id, 3), gift_magnet_stacks + 1)
		elif count == 0:
			grant_upgrade(id)
		return
	if count <= 0:
		return
	if STACKED_UPGRADES.has(id):
		if count == 1:
			stacked_upgrades.erase(id)
		else:
			stacked_upgrades[id] = count - 1
	elif id == &"altar_boons" and count > 1:
		traversal_upgrades[id] = count - 1
	elif TRAVERSAL_UPGRADES.has(id):
		traversal_upgrades.erase(id)
		sync_class_equipment()
	elif BOOSTER_UPGRADES.has(id):
		booster_upgrades.erase(id)
		if id == &"double_jump":
			double_jump_purchase_level = -1
		sync_class_equipment()
	elif MOVEMENT_UPGRADES.has(id):
		if count == 1:
			movement_upgrade_stacks.erase(id)
		else:
			movement_upgrade_stacks[id] = count - 1
	else:
		match id:
			&"paycheck": paycheck_stacks = maxi(0, paycheck_stacks - 1)
			&"business": business_stacks = maxi(0, business_stacks - 1)
			&"gift_magnet": gift_magnet_stacks = maxi(0, gift_magnet_stacks - 1)
			&"barrier": barrier_stacks = maxi(0, barrier_stacks - 1)
			&"shield": shield_upgrade = false
			&"medal": medal_equipped = false
			&"fanny_pack": fanny_pack_equipped = false


func debug_temporary_curse_count(id: StringName) -> int:
	var count := 0
	for entry in debug_temporary_curses:
		if entry.id == id and level_number < int(entry.end_level):
			count += 1
	return count


func debug_add_temporary_curse(id: StringName, duration: int) -> void:
	if MODPACKS.excluded(id):
		return
	if duration <= 0:
		return
	var start := level_number
	debug_temporary_curses.append({"id": id, "start_level": start, "end_level": start + duration})
	if in_level and not level_starting and death_black_remaining <= 0.0 and is_instance_valid(geometry):
		save_permanent_curse_state()
		var old_savory := savory_since
		var previous_marts: int = normal_stacks.get(&"bigger_marts", 0)
		debug_apply_curse_stack(id)
		sync_live_curse_state(old_savory, true)
		if id == &"bigger_marts" and normal_stacks.get(id, 0) > previous_marts:
			spawn_enemy(&"mart")
		elif id == &"red_marts":
			for mart in marts:
				if mart.water_kind == 0 or (mart.water_kind > 0 and greater_owned.has(&"hunger")):
					spawn_red_mart(spawn_point())
		elif id == &"nothing":
			temporary_enemies(mini(8, floori(level_number / 5.0)))
		elif id == &"encore" and geometry.golden_phase and not geometry.beacon_open:
			begin_cadence_encore()
		update_hoarding_yield()
		append_altar_curse_notice(PackedStringArray(["Debug %s (%d)" % [String(id).capitalize(), duration]]))


func debug_apply_temporary_curses() -> void:
	debug_temporary_curses = debug_temporary_curses.filter(func(entry): return level_number < int(entry.end_level))
	var names := PackedStringArray()
	for entry in debug_temporary_curses:
		if level_number < int(entry.start_level):
			continue
		save_permanent_curse_state()
		var id: StringName = entry.id
		debug_apply_curse_stack(id)
		names.append("%s (%d)" % [String(id).capitalize(), int(entry.end_level) - level_number])
	if not names.is_empty():
		if not temporary_curse_bar.text.is_empty():
			temporary_curse_bar.text += "\n"
		temporary_curse_bar.text += "Debug   " + "  •  ".join(names)
		temporary_curse_bar.show()

# Bypass acquisition caps, not the semantics of inherently boolean effects.
func debug_apply_curse_stack(id: StringName) -> void:
	if MODPACKS.excluded(id):
		return
	var old: int = normal_stacks.get(id, 0)
	var old_trihs := more_trihs
	apply_curse(id)
	if id in [&"fragile_gihs", &"lap_two"]:
		normal_stacks.erase(&"lap_two" if id == &"fragile_gihs" else &"fragile_gihs")
	if id == &"more_trihs":
		more_trihs = old_trihs + 1
	normal_stacks[id] = old + 1


func debug_stack_cap(category: StringName, id: StringName) -> int:
	match category:
		&"enemy":
			if id == &"random":
				return RANDOM_ENEMY_CAP
			for row in available_enemies(true, true, true):
				if row.id == id:
					return int(row.cap)
			if id == &"void_guardian":
				return 3
			if id in [&"operator", &"cadence", &"void_icbm", &"kolona", &"scrapmaw"]:
				return 1
			return 2
		&"curse":
			if id == &"bigger_marts":
				return 2 if &"hoarding" in owned_delusions else 2147483647
			if id == &"more_trihs":
				return 2
			return curse_stack_cap(id, 2 if id in [&"bigger_blast", &"minefield"] else 1)
		&"upgrade":
			if STACKED_UPGRADES.has(id):
				return upgrade_limit(id, STACKED_UPGRADES[id].prices.size())
			if MOVEMENT_UPGRADES.has(id):
				return upgrade_limit(id, MOVEMENT_UPGRADES[id].cap)
			match id:
				&"paycheck": return 5
				&"business": return upgrade_limit(id, 2)
				&"barrier": return upgrade_limit(id, 2)
				&"altar_boons": return upgrade_limit(id, 1)
				&"gift_magnet": return upgrade_limit(id, 3)
	return 1


func update_tactile_warning(delta: float) -> void:
	if not is_instance_valid(tactile_warning_label):
		return
	if not menu_panel.visible or (is_instance_valid(debug_grid) and debug_grid.active()):
		tactile_warning_selected = false
		tactile_warning_label.hide()
	if tactile_warning_remaining > 0.0:
		tactile_warning_remaining = maxf(0.0, tactile_warning_remaining - delta * (1.0 if tactile_warning_selected else 1.5))
		if tactile_warning_remaining == 0.0 and not tactile_warning_selected and menu_panel.visible:
			refresh_menu()
	elif not tactile_warning_selected:
		tactile_warning_label.hide()


func make_run_start(game_over: bool) -> void:
	if game_over:
		$Music.play_game_over()
	else:
		$Music.play_lobby()
	geometry = Node3D.new()
	add_child(geometry)
	make_plate()
	intermission_shop = INTERMISSION_SHOP.new()
	geometry.add_child(intermission_shop)
	intermission_shop.finished.connect(begin_new_run, CONNECT_DEFERRED)
	var stages: Array[Dictionary] = [{"kind": &"begin_game", "title": "Ready?", "pool": [{"id": &"begin_game", "title": "Begin Game"}]}]
	intermission_shop.setup(stages, shop_balance(), {}, desktop_preview, false, wrist_anchors[0])
	intermission_shop.setup_modpacks(MODPACKS.PACKS, selected_modpacks)
	intermission_shop.modpack_toggled.connect(toggle_run_modpack)
	if desktop_preview:
		rig.position = Vector3.ZERO
		head.position = Vector3(0, 1.65, 3.0)
		head.rotation_degrees = Vector3(-18, 0, 0)
	else:
		place_player(Vector3.ZERO)
	refresh_wrists()


func toggle_run_modpack(id: String) -> void:
	if online.guest():
		return
	if not run_start_pending:
		return
	var key := MODPACKS.normalize(id)
	if not MODPACKS.PACKS.has(key):
		return
	selected_modpacks[key] = not bool(selected_modpacks.get(key, false))
	if selected_modpacks[key] and key in ["casual mode", "extreme difficulty"]:
		selected_modpacks["extreme difficulty" if key == "casual mode" else "casual mode"] = false
	if is_instance_valid(intermission_shop):
		intermission_shop.refresh_modpacks(selected_modpacks)


func begin_new_run(_selections: Dictionary) -> void:
	if online.guest():
		return
	if not run_start_pending:
		return
	classes_open = false
	active_modpacks = selected_modpacks.duplicate()
	MODPACKS.extreme = modpack_enabled("extreme difficulty")
	MODPACKS.casual = modpack_enabled("casual mode") and not MODPACKS.extreme
	if MODPACKS.casual:
		grant_upgrade(&"grace_wings")
		grant_upgrade(&"miniature_hourglass")
		hope_lives = 1
	if MODPACKS.extreme:
		rerolls[&"enemy"] = 4
		rerolls[&"curse"] = 5
	run_start_pending = false
	discard_geometry()
	make_intermission(true)


func modpack_enabled(name: String) -> bool:
	return bool(active_modpacks.get(MODPACKS.normalize(name), false))




