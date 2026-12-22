extends Node3D

signal finished

const AURA := preload("res://celestial/aura.gd")
const DISPLAY := preload("res://celestial/dialogue_display.gd")
const SPRITE := preload("res://celestial/Intermission.webp")
const START := preload("res://celestial/Dialogue_Start.ogg")
const IDLE := preload("res://celestial/Dialogue_Idle.ogg")
const END := preload("res://celestial/Dialogue_End.ogg")
const TALKS := [
	preload("res://celestial/Celestial_Talk_1.ogg"),
	preload("res://celestial/Celestial_Talk_2.ogg"),
	preload("res://celestial/Celestial_Talk_3.ogg"),
	preload("res://celestial/Celestial_Talk_4.ogg"),
	preload("res://celestial/Celestial_Talk_5.ogg"),
	preload("res://celestial/Celestial_Talk_6.ogg"),
	preload("res://celestial/Celestial_Talk_7.ogg"),
	preload("res://celestial/Celestial_Talk_8.ogg")
]
const FIRST_CUTSCENE := [
	["...", 0.5, 6],
	["... YOU.", 2.5, 0],
	["WERE YOU THE ONES TO WAKE ME?", 6.5, 7],
	["HOW...", 2.5, 8],
	["ARROGANT.", 4.5, 2],
	["WHAT IS IT THAT YOU SEEK?", 5.5, 6],
	["I HOLD NO ANSWERS FOR YOU, I DO NOT POSSESS AN ESCAPE.", 9.5, 7],
	["IF YOU CAME LOOKING FOR A SAVIOR...", 5.5, 7],
	["HEED MY WORDS.", 4.5, 7],
	["DO NOT PERSIST.", 4.5, 6]
]
const HEIGHT := 10.0
const FADE := 0.05
const DEPARTURE_SECONDS := 0.5
var camera: Camera3D
var visual: Node3D
var sprite: Sprite3D
var aura: Node3D
var display: Node3D
var cue: AudioStreamPlayer
var talk: AudioStreamPlayer
var elapsed := 0.0
var line_index := -1
var soundtrack_state := -1
var running := false
var cutscene := false
var lines: Array = []
var duration := 0.0
var total_duration := 0.0
var player_size := 1.0

func setup(view: Camera3D, texture: Texture2D = SPRITE) -> void:
	camera = view
	visual = Node3D.new()
	add_child(visual)
	sprite = Sprite3D.new()
	sprite.shaded = false
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.render_priority = 0
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visual.add_child(sprite)
	set_sprite(texture)
	display = DISPLAY.new()
	add_child(display)
	display.top_level = true
	display.setup()
	cue = AudioStreamPlayer.new()
	add_child(cue)
	talk = AudioStreamPlayer.new()
	add_child(talk)

func set_sprite(texture: Texture2D) -> void:
	var image := texture.get_image()
	var rect := image.get_used_rect()
	if rect.size.y == 0:
		rect = Rect2i(Vector2i.ZERO,image.get_size())
	var atlas := AtlasTexture.new()
	atlas.atlas = texture
	atlas.region = Rect2(rect)
	sprite.texture = atlas
	sprite.pixel_size = HEIGHT / rect.size.y
	if is_instance_valid(aura):
		visual.remove_child(aura)
		aura.queue_free()
	aura = AURA.new()
	visual.add_child(aura)
	aura.setup(image,rect,HEIGHT)

func begin_cutscene(transcript: Array = FIRST_CUTSCENE, offset := 0.0) -> void:
	begin(transcript,true,offset)

func telegraph(message: String, seconds: float) -> void:
	begin([[message,seconds,randi_range(1,TALKS.size())]],false,0.0)

func begin(transcript: Array, is_cutscene: bool, offset: float) -> void:
	lines = transcript.duplicate(true)
	duration = 0.0
	for line in lines:
		duration += float(line[1])
	cutscene = is_cutscene
	total_duration = duration + (END.get_length() if cutscene else 0.0)
	elapsed = clampf(offset,0.0,total_duration)
	line_index = -1
	soundtrack_state = -1
	cue.stop()
	talk.stop()
	running = elapsed < total_duration
	update_visual()
	if running:
		update_dialogue()
	else:
		display.hide()

func resync(offset: float) -> void:
	if absf(offset-elapsed) > 0.7 and not lines.is_empty():
		begin(lines,cutscene,offset)

func play_cue(stream: AudioStream, offset: float, looping := false) -> void:
	var copy := stream.duplicate() as AudioStreamOggVorbis
	copy.loop = looping
	cue.stream = copy
	cue.play(fposmod(offset,copy.get_length()) if looping else clampf(offset,0.0,copy.get_length()))

func update_dialogue() -> void:
	if cutscene:
		var state := 2 if elapsed >= duration else (0 if elapsed < START.get_length() else 1)
		if soundtrack_state != state:
			soundtrack_state = state
			match state:
				0: play_cue(START,elapsed)
				1: play_cue(IDLE,elapsed-START.get_length(),true)
				2: play_cue(END,elapsed-duration)
	if elapsed >= duration:
		talk.stop()
		display.hide()
		return
	var start := 0.0
	for i in lines.size():
		var line: Array = lines[i]
		var stop := start + float(line[1])
		if elapsed < stop:
			if i != line_index:
				line_index = i
				display.show_line(str(line[0]))
				talk.stop()
				var clip := int(line[2])
				if clip > 0:
					talk.stream = TALKS[clip-1]
					if elapsed-start < talk.stream.get_length():
						talk.play(elapsed-start)
			display.set_alpha(clampf(minf(elapsed-start,stop-elapsed)/FADE,0.0,1.0))
			return
		start = stop

func move_above_spawn(normal_spawn: Vector3) -> void:
	global_position = normal_spawn + Vector3.UP * 20.0

func update_visual() -> void:
	if not is_instance_valid(camera):
		return
	var progress := clampf((elapsed - duration) / DEPARTURE_SECONDS, 0.0, 1.0) if cutscene else 0.0
	visual.visible = progress < 1.0
	var facing := camera.global_basis.orthonormalized()
	if progress > 0.0:
		# The ordinary billboard discards local rotation; use its camera-facing
		# basis during departure and rotate only the sprite; the aura stays upright.
		sprite.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		sprite.rotation.z = -PI * progress
		visual.global_basis = facing.scaled(Vector3.ONE * maxf(1.0 - progress, 0.0001))
	else:
		sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sprite.rotation.z = 0.0
		visual.global_basis = facing

func _process(delta: float) -> void:
	if not is_instance_valid(camera):
		return
	display.global_transform = camera.global_transform * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * player_size),Vector3(0,-0.30,-1.15)*player_size)
	if running:
		elapsed = minf(elapsed+delta,total_duration)
	update_visual()
	if visual.visible:
		aura.advance(delta)
	if not running:
		return
	update_dialogue()
	if elapsed >= total_duration:
		running = false
		cue.stop()
		talk.stop()
		display.hide()
		finished.emit()


