extends Label3D

var net
var cursor := 0
var held := false
var stick := false
var digits := ""
var digit := 0
var entering := false
var private_code := ""

func setup(session) -> void:
	net = session
	position = Vector3(0,1.55,1.9)
	rotation.y = PI
	font_size = 40
	pixel_size = 0.0018
	outline_size = 9
	modulate = Color("#b3f5ff")

func notice(message: String) -> void:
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
	position = Vector3(0,1.55,1.9)
	rotation = Vector3(0,PI,0)
	var w = net.wire
	var choices := ["Host public","Find public","Host code room","Enter code","Host Wi-Fi","Find Wi-Fi"]
	if net.active():
		choices = ["Leave lobby"]
		if w.is_host():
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
	text = "MULTIPLAYER   ·   "+w.status
	if net.active():
		text += "\n%s   ·   %d players" % ["★ Host" if w.is_host() else "Waiting for host",net.rules.members.size()]
		if private_code:
			text += "   ·   "+private_code
	if entering:
		text += "\nCode  "+digits+"   ◀ ▶ change digit"
	for i in range(maxi(0,cursor-5),mini(choices.size(),maxi(7,cursor+2))):
		text += "\n"+("▶  " if cursor == i else "    ")+choices[i]
	text += "\nLeft stick · select     A · confirm"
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
		else:
			w.leave()
			net.game.intermission_shop.read_only = false
			private_code = ""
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
	private_code = ""
	match i:
		0: w.online("create")
		1: w.online("search")
		2:
			private_code = "%08d" % (Crypto.new().generate_random_bytes(4).decode_u32(0)%100000000)
			w.online("create",private_code)
		3:
			entering = true
			digits = ""
		4: w.start_lan()
		5: w.scan_lan()
		_:
			var room = w.rooms[i-6]
			if room.has("ip"):
				w.start_lan(room.ip)
			else:
				private_code = room.code
				w.online("join",room.code,room.room)
