extends Label3D

var net
var cursor := 0
var held := false
var stick := false
var digits := ""
var digit := 0
var entering := false
const OPTIONS := ["Host public","Random Server","Server Catalog","Host code room","Enter code","Host Wi-Fi","Find Wi-Fi"]

const LOBBY_POSITION := Vector3(0, 0.75, 1.9)
const ROW_HEIGHT := 0.082
var board := Node3D.new()
var credits: Node3D
var heading: Label3D
var rows: Array[Label3D] = []
var center := 2.0
var target := 2.0
var scrolling: Tween
var count := 0
var last_choices: Array = []
var last_cursor := -1

func make_label(y: float) -> Label3D:
	var label := Label3D.new()
	label.position.y = y
	label.font_size = font_size
	label.pixel_size = pixel_size * 0.8
	label.outline_size = 0
	label.modulate = Color("#152138")
	board.add_child(label)
	return label

func fit_label(label: Label3D, value: String) -> void:
	if label.text == value:
		return
	label.text = value
	var width := 0.0
	for line in value.split("\n"):
		width = maxf(width, ThemeDB.fallback_font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
	label.pixel_size = minf(pixel_size * 0.8, 1.68 / maxf(width, 1.0))

func render_choices(choices: Array) -> void:
	if last_cursor == cursor and last_choices == choices:
		return
	last_choices = choices.duplicate()
	last_cursor = cursor
	var next := (choices.size() - 1) * 0.5
	if choices.size() > 5:
		next = clampf(clampf(target, cursor - 2, cursor + 2), 2, choices.size() - 3)
	if count != choices.size() or absf(next - target) > 2.0:
		# Snap when switching pages or wrapping between ends of a long list.
		if scrolling:
			scrolling.kill()
		center = next
		target = next
	elif next != target:
		target = next
		if scrolling:
			scrolling.kill()
		scrolling = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		scrolling.tween_method(layout_rows, center, target, 0.25)
	count = choices.size()
	while rows.size() < count:
		rows.append(make_label(0))
	for i in count:
		fit_label(rows[i], ("▶  " if cursor == i else "") + choices[i])
		rows[i].modulate = Color("#0055AD") if i == cursor else Color("#152138")
	layout_rows(center)

func layout_rows(at: float) -> void:
	center = at
	for i in rows.size():
		var distance := i - center
		var factor := clampf(1.5 - absf(distance) * 0.25, 0.0, 1.0)
		rows[i].visible = i < count and factor > 0.001
		if rows[i].visible:
			rows[i].position.y = -distance * ROW_HEIGHT
			rows[i].scale = Vector3.ONE * factor

func setup(session) -> void:
	net = session
	position = LOBBY_POSITION
	rotation.y = PI
	font_size = 40
	pixel_size = 0.0018
	outline_size = 9
	modulate = Color("#b3f5ff")

	add_child(board)
	var pillar := MeshInstance3D.new()
	var block := BoxMesh.new()
	block.size = Vector3(1.84, 1.5, 0.24)
	var white := StandardMaterial3D.new()
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	white.albedo_color = Color.WHITE
	block.material = white
	pillar.mesh = block
	pillar.position = Vector3(0, 0, -0.13)
	board.add_child(pillar)
	# Local -Z is behind this menu (which faces the lobby spawn).
	credits = preload("res://online/credits.gd").new()
	credits.position = Vector3(0, -0.15, -1.05)
	board.add_child(credits)
	heading = make_label(0.56)
	fit_label(make_label(-0.53), "Left stick · select     A · confirm")

func notice(message: String) -> void:
	board.hide()
	text = message
	show()
	global_position = net.game.head.global_position-net.game.head.global_basis.z*1.5
	look_at(net.game.head.global_position,Vector3.UP,true)

func _process(_delta: float) -> void:
	if not net:
		return
	if net.frozen:
		return
	visible = net.game.run_start_pending
	if not visible:
		return
	board.show()
	text = ""
	position = LOBBY_POSITION
	rotation = Vector3(0,PI,0)
	var w = net.wire
	var choices := OPTIONS.duplicate()
	if net.active():
		choices = ["Leave lobby"]
		if w.is_host():
			if w.lobby:
				choices.push_front("Lock Server" if w.room_code.is_empty() else "Unlock Server")
			choices.push_front("Host Altars · "+("On" if net.rules.host_altars else "Off"))
	elif entering:
		choices = ["Digit  "+str(digit),"Backspace","Cancel"]
	else:
		for room in w.rooms:
			choices.append("Join "+room.name)
	cursor = clampi(cursor,0,choices.size()-1)
	var facing: bool = -net.game.head.global_basis.z.z > 0.55 and not net.game.menu_panel.visible and not net.game.update_prompt.visible
	var axis: Vector2 = net.game.hands[0].get_vector2(&"primary") if facing else Vector2.ZERO
	var pressed: bool = net.game.hands[1].is_button_pressed(&"ax_button")
	if not stick and axis.length() > 0.65:
		if entering and absf(axis.x)>0.6:
			digit = posmod(digit+int(signf(axis.x)),10)
		else:
			cursor = posmod(cursor-int(signf(axis.y)),choices.size())
	stick = axis.length()>0.35
	var title: String = "MULTIPLAYER   ·   "+w.status
	if net.active():
		title += "\n%s   ·   %d players" % ["★ Host" if w.is_host() else "Waiting for host",net.rules.members.size()]
		if w.lobby:
			title += "   ·   Unlocked" if w.room_code.is_empty() else "   ·   Locked   ·   Code "+w.room_code
	if entering:
		title += "\nCode  "+digits+"   ◀ ▶ change digit"
	fit_label(heading, title)
	render_choices(choices)
	if facing and pressed and not held and not w.busy:
		choose(cursor)
		cursor = 0
	held = pressed

func choose(i: int) -> void:
	var w = net.wire
	if net.active():
		if w.is_host() and i == 0:
			net.rules.host_altars = not net.rules.host_altars
			net.dirty = true
		elif w.is_host() and w.lobby and i == 1:
			w.toggle_lock()
		else:
			w.leave()
			net.game.intermission_shop.read_only = false
		return
	if entering:
		if i == 0:
			digits += str(digit)
			if digits.length()==8:
				entering = false
				w.online("search",digits)
		elif i == 1:
			digits = digits.left(-1)
		else:
			entering = false
		return
	match i:
		0: w.online("create")
		1: w.online("random")
		2: w.online("search")
		3: w.online("create",w.new_code())
		4:
			entering = true
			digits = ""
		5: w.start_lan()
		6: w.scan_lan()
		_:
			var room = w.rooms[i-OPTIONS.size()]
			if room.has("ip"):
				w.start_lan(room.ip)
			else:
				w.online("join",room.code,room.room)

