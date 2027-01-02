extends AudioStreamPlayer

const MUSIC_DIR := "res://music/"
# Inclusive level ranges. A maximum of zero means the track has no upper limit.
const LEVEL_TRACKS := {
	"void_explorer.ogg": Vector2i(1, 7),
	"mart.ogg": Vector2i(1, 7),
	"kenophobia.mp3": Vector2i(1, 5),
	"domasps_gift.mp3": Vector2i(1, 7),
	"paradox_trip.ogg": Vector2i(1, 9),
	"dimension.mp3": Vector2i(1, 9),
	"telefragged.ogg": Vector2i(3, 9),
	"baby_face.ogg": Vector2i(5, 15),
	"a_delightful_new_death.mp3": Vector2i(5, 15),
	"self_destruct.mp3": Vector2i(5, 15),
	"line_of_fire.ogg": Vector2i(10, 19),
	"tutorial.ogg": Vector2i(10, 19),
	"fearofshadow.ogg": Vector2i(10, 19),
	"conga_line.mp3": Vector2i(10, 24),
	"inescapable.ogg": Vector2i(20, 29),
	"conviction_feat_spirit_garden.ogg": Vector2i(20, 39),
	"determination.ogg": Vector2i(20, 39),
	"former_gardens.mp3": Vector2i(20, 39),
	"death_defiance.mp3": Vector2i(20, 39),
	"void_breaker.mp3": Vector2i(20, 39),
	"this_world_will_collapse.ogg": Vector2i(30, 49),
	"imperial_enigma.mp3": Vector2i(30, 49),
	"temporal_tenacity.mp3": Vector2i(30, 0),
	"decay_true.mp3": Vector2i(40, 0),
}
const LOBBY_TRACKS := ["nullscape.ogg", "your_new_prison.mp3"]
var last_level_track := ""
@onready var unducked_volume_db := volume_db

func set_hunger_gain(gain: float) -> void:
	volume_db = unducked_volume_db + linear_to_db(clampf(gain, 0.2, 1.0))


func play_lobby() -> void:
	last_level_track = ""
	play_track(LOBBY_TRACKS.pick_random())


func play_game_over() -> void:
	last_level_track = ""
	play_track("subspace_sequence.mp3", false)


func intermission_track(level: int) -> String:
	if level <= 14:
		return "intermission_1.ogg"
	if level <= 20:
		return "fearbeforefailure.ogg"
	if level <= 30:
		return "unforeseen_unforgiving.mp3"
	if level <= 39:
		return "choir_of_the_bells.mp3"
	# The Volume 3 intermission tracks are absent from the supplied audio.
	return "intermission_5.ogg" if level <= 49 else "intermission_6.ogg"


func play_intermission(level: int) -> void:
	play_track(intermission_track(level))


func eligible_level_tracks(level: int) -> Array[String]:
	var eligible: Array[String] = []
	for filename: String in LEVEL_TRACKS:
		var levels: Vector2i = LEVEL_TRACKS[filename]
		if level >= levels.x and (levels.y == 0 or level <= levels.y):
			eligible.append(filename)
	return eligible


func play_level(level: int) -> void:
	var eligible := eligible_level_tracks(level)
	if eligible.size() > 1:
		eligible.erase(last_level_track)
	last_level_track = eligible.pick_random()
	play_track(last_level_track)


func play_track(filename: String, loop := true) -> void:
	set_hunger_gain(1.0)
	var next_track := load(MUSIC_DIR + filename) as AudioStream
	if next_track == null:
		push_error("Could not load music track: " + filename)
		return
	stop()
	if next_track is AudioStreamOggVorbis or next_track is AudioStreamMP3:
		next_track.loop = loop
	stream = next_track
	play()

