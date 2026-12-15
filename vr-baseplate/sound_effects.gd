extends Node3D

const BEACON_AMBIENCE:= preload("res://sfx/BeaconAmbience.ogg")
const CUES:= {
	&"scrapmaw_kill": preload("res://scrapmaw/Scrapmaw_Kill.ogg"),
	&"beacon_mart_open": preload("res://mart/beacon/Beacon_Imp_Open.ogg"),
	&"beacon_mart_enter": preload("res://mart/beacon/Beacon_imp_enter.ogg"),
	&"booster_boost": preload("res://sfx/BoosterBoost.mp3"),
	&"springer_kill": preload("res://springer/Springer_-_JumpKill_Layer.ogg"),
	&"seamine_explosion": preload("res://sfx/Seamine_-_Explode_1.ogg"),
	&"cadence_death": preload("res://cadence/Cadence_ChaseImpact.ogg"),
	&"husk_death": preload("res://husk/Husk_Kill.ogg"), 
	&"vbo_fail": preload("res://operator/voidbound/Voidbound_Operator_Fail.ogg"), 
	&"vbo_cleared": preload("res://operator/voidbound/Voidbound_Operator_Cleared.ogg"), 
	&"vbo_success": preload("res://operator/voidbound/Voidbound_Operator_Success.ogg"), 
	&"vbo_attacking": preload("res://operator/voidbound/Voidbound_Operator_Attacking.ogg"), 
	&"vbo_ticking": preload("res://operator/voidbound/Voidbound_Operator_Ticking.ogg"), 
	&"vbo_spawn": preload("res://operator/voidbound/Voidbound_Operator_Spawn.ogg"), 
	&"kolona_warning": preload("res://kolona/Kolona_Warning.ogg"),
	&"kolona_counting": preload("res://kolona/Kolona_Counting.ogg"),
	&"kolona_attack": preload("res://kolona/Kolona_Attack.ogg"),
	&"kolona_clear": preload("res://kolona/Kolona_Clear.ogg"),
	&"kolona_kill": preload("res://kolona/Kolona_Kill.ogg"),
	&"operator_fail": preload("res://operator/Operator_Fail.ogg"), 
	&"operator_success": preload("res://operator/Operator_Success.ogg"), 
	&"operator_ticking": preload("res://operator/Operator_Ticking.ogg"), 
	&"operator_spawn": preload("res://operator/Operator_Spawn.ogg"), 
	&"trih_explosion": preload("res://sfx/TripmineExplosion.ogg"), 
	&"trih_defuse": preload("res://sfx/Defuse_Tripmine.ogg"),
	&"shield_break": preload("res://sfx/Shield_Break.ogg"),
	&"chaos_altar_activate": preload("res://sfx/ChaosAltar_Active.ogg"),
	&"duality_altar_activate": preload("res://sfx/Duality_altar_activation.ogg"),
	&"altar_activate": preload("res://sfx/AltarActivate.ogg"), 
	&"pick_enemy": preload("res://sfx/Pick-enemy.ogg"), 
	&"pick_curse": preload("res://sfx/Pick-Curse.ogg"), 
	&"pick_greater": preload("res://sfx/Pick-greatercurse.ogg"), 
	&"pick_upgrade": preload("res://sfx/Pick-upgrade.ogg"), 
	&"pick_delusion": preload("res://sfx/Pick-delusion.ogg"), 
	&"level_start": preload("res://sfx/SFX - Level Start v2.mp3"), 
	&"overtuned_clear": preload("res://bell/Overtuned_Clear.ogg"), 
	&"mart_death": preload("res://mart/MartKill.mp3"), 
	&"bell_death": preload("res://bell/Player_Bell_Death.ogg"), 
	&"player_death": preload("res://sfx/Player_Death.ogg"), 
	&"gih": preload("res://sfx/GiftCollect.ogg"), 
	&"golden_gih": preload("res://sfx/GoldGiftCollect.ogg"), 
	&"all_gold": preload("res://sfx/AllGoldGifts.ogg"), 
	&"encore_collapse": preload("res://cadence/EncoreCollapseStart.wav"),
	&"encore_beacon": preload("res://cadence/EncoreBeaconOpened.wav"),
	&"beacon_spawn": preload("res://sfx/BeaconSpawn.ogg"), 
	&"beacon_enter": preload("res://sfx/BeaconEnter.ogg"), 
}

const DEATH_QUOTE_COUNT:= 14
var death_quote:= AudioStreamPlayer.new()
var last_death_quote:= 0

var players: Dictionary[StringName, AudioStreamPlayer] = {}
var overtuned_loop:= AudioStreamPlayer.new()
var ambience:= AudioStreamPlayer3D.new()
var mirage_ambience: Array[AudioStreamPlayer3D] = []


func _ready() -> void :
	add_child(death_quote)
	for cue: StringName in CUES:
		var player:= AudioStreamPlayer.new()
		player.stream = CUES[cue]
		player.volume_db = -8.0
		add_child(player)
		players[cue] = player

	players[&"overtuned_clear"].volume_db = 7.0
	var tuning_stream:= preload("res://bell/Overtuned.ogg").duplicate() as AudioStreamOggVorbis
	tuning_stream.loop = true
	overtuned_loop.stream = tuning_stream
	overtuned_loop.volume_db = 4.0 + linear_to_db(1.5)
	add_child(overtuned_loop)

	var loop:= BEACON_AMBIENCE.duplicate() as AudioStreamOggVorbis
	loop.loop = true
	ambience.stream = loop
	ambience.volume_db = -14.0
	ambience.unit_size = 2.5
	ambience.max_distance = 24.0
	add_child(ambience)


func play_cue(cue: StringName) -> void :
	if cue in [&"gih", &"golden_gih"]:
		var pickup:= AudioStreamPlayer.new()
		pickup.stream = players[cue].stream
		pickup.volume_db = players[cue].volume_db
		pickup.set_meta(&"pickup_cue", true)
		add_child(pickup)
		pickup.finished.connect(pickup.queue_free)
		pickup.play()
	else:
		players[cue].play()


func play_seamine_explosion(position: Vector3, level: Node3D) -> void:
	var voice := AudioStreamPlayer3D.new()
	voice.stream = CUES[&"seamine_explosion"]
	voice.unit_size = 12.0
	voice.max_distance = 48.0
	voice.volume_db = -8.0
	level.add_child(voice)
	voice.global_position = position
	voice.finished.connect(voice.queue_free)
	voice.play()


func stop_gameplay_audio(branch: Node) -> void :
	for child in branch.get_children():
		if child is AudioStreamPlayer or child is AudioStreamPlayer3D:
			child.stop()
			if child.has_meta(&"pickup_cue"):
				child.queue_free()
		else:
			stop_gameplay_audio(child)


func play_death_quote() -> float:
	var quote:= randi_range(1, DEATH_QUOTE_COUNT - 1) if last_death_quote != 0 else randi_range(1, DEATH_QUOTE_COUNT)
	if last_death_quote != 0 and quote >= last_death_quote:
		quote += 1
	var clip:= load("res://sfx/death_quotes/Domasp%d.ogg" % quote) as AudioStreamOggVorbis
	if clip == null:
		return 0.0
	last_death_quote = quote
	clip.loop = false
	death_quote.stream = clip
	death_quote.play()
	return clip.get_length()


func start_beacon(world_position: Vector3, decoys := PackedVector3Array(), cue := &"beacon_spawn") -> void:
	play_cue(cue)
	ambience.global_position = world_position
	ambience.play()
	for position in decoys:
		var player := ambience.duplicate() as AudioStreamPlayer3D
		add_child(player)
		player.global_position = position
		player.play()
		mirage_ambience.append(player)


func stop_beacon() -> void :
	ambience.stop()
	for player in mirage_ambience:
		player.stop()
		player.queue_free()
	mirage_ambience.clear()
