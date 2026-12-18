extends Node

# One wire format over EOS P2P and local ENet. Never deserialize Objects or use RPC.
signal received(sender: String, packet: Dictionary)
signal departed(id: String)
signal changed
signal lost
const RULES := preload("res://online/authority.gd")
const PORT := 42872
const BUCKET := "NullscapeVR-%d" % RULES.VERSION
var peer: MultiplayerPeer
var lobby
var routes := {}
var local := ""
var host_id := ""
var status := "Solo · offline"
var busy := false
var rooms := []
var discovery: PacketPeerUDP
var announce := 0.
var lan_id := ""
var pending := {}
var room_code := ""
var initialized := false
var port_number := PORT
var addresses := {}
var tickets := {}
var ticket := ""
var expected := {}
var migrating := false
var generation := 0

func is_host() -> bool:
	return local != "" and local == host_id

func send(id: String, packet: Dictionary, reliable := true) -> void:
	if not peer or not routes.has(id) or peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return
	packet.v = RULES.VERSION
	var data := var_to_bytes(packet)
	if data.size() > 1024:
		var packed := data.compress(FileAccess.COMPRESSION_FASTLZ)
		if packed.size()+5 < data.size():
			var header := PackedByteArray([255,0,0,0,0])
			header.encode_u32(1,data.size())
			data = header+packed
	peer.set_target_peer(routes[id])
	peer.transfer_mode = MultiplayerPeer.TRANSFER_MODE_RELIABLE if reliable else MultiplayerPeer.TRANSFER_MODE_UNRELIABLE
	peer.put_packet(data)

func broadcast(packet: Dictionary, reliable := true) -> void:
	for id in routes:
		send(id, packet, reliable)

func close_wire() -> void:
	if peer:
		peer.close()
	peer = null
	routes.clear()
	pending.clear()

func leave() -> void:
	generation += 1
	migrating = false
	addresses.clear()
	tickets.clear()
	expected.clear()
	ticket = ""
	room_code = ""
	close_wire()
	if discovery:
		discovery.close()
		discovery = null
	var old = lobby
	lobby = null
	if old and old.is_valid():
		old.leave_async()
	host_id = ""
	local = ""
	rooms.clear()
	busy = false
	status = "Solo · offline"
	changed.emit()

func bind_peer(p: MultiplayerPeer) -> void:
	peer = p
	p.peer_connected.connect(connected)
	p.peer_disconnected.connect(disconnected)
	status = "Hosting" if is_host() else "Joining…"
	changed.emit()

func connected(id: int) -> void:
	if lobby:
		var uid: String = peer.call("get_peer_user_id",id)
		if uid.is_empty() or not lobby.get_member_by_product_user_id(uid) or (not is_host() and uid != host_id):
			peer.disconnect_peer(id)
			return
		pending[id] = uid
	else:
		pending[id] = str(id) if is_host() else host_id
	if not is_host() and id == 1:
		routes[host_id] = 1
		send(host_id,{op="hello",ticket=ticket,proof=proof(local)})

static func new_code() -> String:
	return "%08d" % (Crypto.new().generate_random_bytes(4).decode_u32(0) % 100000000)

static func bucket_for(code: String) -> String:
	return BUCKET if code.is_empty() else BUCKET + "-" + code.sha256_text().left(32)

func toggle_lock() -> void:
	if busy or not lobby or not is_host():
		return
	var current = lobby
	var token := generation
	var old_bucket: String = current.bucket_id
	var next_code := new_code() if room_code.is_empty() else ""
	busy = true
	status = "Updating server…"
	current.bucket_id = bucket_for(next_code)
	var saved: bool = await current.update_async()
	if token != generation or lobby != current:
		return
	busy = false
	if not is_host():
		return
	if not saved:
		current.bucket_id = old_bucket
		status = "Access update failed"
		return
	room_code = next_code
	rooms.clear()
	status = "Hosting"
	# Only admitted peers get the new code, including a future host.
	broadcast({op="access",code=room_code})

func accepts_proof(uid: String, value: Variant) -> bool:
	return lobby.bucket_id == bucket_for(room_code) and value == proof(uid)

func proof(uid: String) -> String:
	return (room_code + ":" + lobby.lobby_id + ":" + uid).sha256_text() if lobby and room_code else ""

func disconnected(id: int) -> void:
	pending.erase(id)
	var key = routes.find_key(id)
	if key != null:
		routes.erase(key)
		addresses.erase(key)
		tickets.erase(key)
		departed.emit(key)
	if id == 1 and not is_host():
		status = "Connection lost"
		lost.emit()

func _process(delta: float) -> void:
	if discovery:
		discover(delta)
	if not peer:
		return
	peer.poll()
	if not peer:
		return
	if peer.get_connection_status() == MultiplayerPeer.CONNECTION_DISCONNECTED:
		close_wire()
		lost.emit()
		return
	for i in mini(512,peer.get_available_packet_count()):
		if not peer:
			break
		var id := peer.get_packet_peer()
		var data := peer.get_packet()
		if not pending.has(id) or data.size() > 524288:
			continue
		if data.size() > 5 and data[0] == 255:
			var n := data.decode_u32(1)
			if n < 1 or n > 524288:
				continue
			data = data.slice(5).decompress(n,FileAccess.COMPRESSION_FASTLZ)
			if data.size() != n:
				continue
		var msg = bytes_to_var(data)
		if not msg is Dictionary or msg.get("v") != RULES.VERSION:
			peer.disconnect_peer(id)
			continue
		var uid: String = pending[id]
		if msg.get("op") == "hello" and is_host() and not routes.values().has(id):
			if lobby and not accepts_proof(uid,msg.get("proof")):
				peer.disconnect_peer(id)
				var member = lobby.get_member_by_product_user_id(uid)
				if member:
					member.kick_member_async()
				continue
			if not lobby:
				var provided = msg.get("ticket","")
				if not provided is String:
					continue
				var restored = expected.find_key(provided.sha256_text())
				if restored != null and not routes.has(restored):
					uid = restored
					expected.erase(restored)
				elif migrating:
					peer.disconnect_peer(id)
					continue
				if routes.has(uid) or uid == local:
					peer.disconnect_peer(id)
					continue
				pending[id] = uid
				addresses[uid] = peer.get_peer(id).get_remote_address()
				tickets[uid] = Crypto.new().generate_random_bytes(24).hex_encode()
			routes[uid] = id
			send(uid,{op="welcome",ticket=tickets.get(uid,""),code=room_code})
			changed.emit()
		elif routes.get(uid) != id:
			continue
		elif lobby and msg.get("op") == "access" and uid == host_id:
			room_code = msg.code
		elif msg.get("op") == "welcome" and uid == host_id:
			room_code = msg.get("code",room_code)
			ticket = msg.get("ticket","")
			status = "Connected"
			changed.emit()
		else:
			received.emit(uid,msg)

func start_lan(address := "", port := PORT) -> bool:
	leave()
	var p := ENetMultiplayerPeer.new()
	port_number = port
	var hosting := address == ""
	var err := p.create_server(port,19) if hosting else p.create_client(address,port)
	if err != OK:
		status = error_string(err)
		return false
	local = str(p.get_unique_id())
	host_id = "1"
	lan_id = Crypto.new().generate_random_bytes(3).hex_encode()
	if hosting and port == PORT:
		discovery = PacketPeerUDP.new()
		discovery.set_broadcast_enabled(true)
		discovery.set_dest_address("255.255.255.255",PORT+1)
	bind_peer(p)
	return true

func scan_lan() -> void:
	leave()
	discovery = PacketPeerUDP.new()
	if discovery.bind(PORT+1,"0.0.0.0") != OK:
		status = "LAN discovery unavailable"
		discovery = null
	else:
		status = "Searching local Wi-Fi…"

func discover(delta: float) -> void:
	if is_host():
		announce -= delta
		if announce <= 0.:
			announce = 1.
			discovery.put_packet((BUCKET+" "+lan_id).to_utf8_buffer())
		return
	for i in mini(24,discovery.get_available_packet_count()):
		var parts := discovery.get_packet().get_string_from_utf8().split(" ")
		if parts.size() == 2 and parts[0] == BUCKET and parts[1].length() == 6 and parts[1].is_valid_hex_number():
			var ip := discovery.get_packet_ip()
			rooms = rooms.filter(func(r): return r.get("ip") != ip)
			rooms.append({name="Wi-Fi "+parts[1],ip=ip,seen=Time.get_ticks_msec()})
	rooms = rooms.filter(func(r): return Time.get_ticks_msec()-r.seen < 3500).slice(0,20)

func join_room(service, room, bucket: String, token: int):
	if not room or room.bucket_id != bucket or room.available_slots <= 0:
		return null
	var joined = await service.join_async(room)
	# Search results can become stale between selection and EOS admission.
	if joined and (token != generation or joined.bucket_id != bucket):
		await joined.leave_async()
		return null
	return joined

func search_rooms(service, code: String, random_join: bool, token: int):
	var bucket := bucket_for(code)
	var found = await service.search_by_bucket_id_async(bucket)
	if token != generation:
		return null
	if found == null:
		status = "Server search failed"
		return null
	var candidates := []
	for entry in found:
		if entry.bucket_id == bucket and entry.available_slots > 0:
			candidates.append(entry)
	if not random_join:
		for entry in candidates:
			rooms.append({name="Lobby "+entry.lobby_id.right(6),room=entry,code=code})
		status = "Found %d servers" % rooms.size() if code.is_empty() else ("Select server below" if rooms else "Code unavailable")
		return null
	candidates.shuffle()
	for entry in candidates:
		status = "Joining random server…"
		var joined = await join_room(service,entry,BUCKET,token)
		if joined or token != generation:
			return joined
	status = "No open servers available"
	return null

func online(action: String, code := "", room = null) -> void:
	if busy or peer:
		return
	var platform = get_node_or_null("/root/HPlatform")
	if not platform or not ClassDB.class_exists("EOSGMultiplayerPeer"):
		status = "EOS unavailable in this build · Wi-Fi available"
		return
	leave()
	var token := generation
	busy = true
	status = "Contacting Epic…"
	var auth = get_node("/root/HAuth")
	var service = get_node("/root/HLobbies")
	var bridge = load("res://online/eos_bridge.gd")
	if not initialized and not await bridge.initialize():
		status = "Epic initialization failed"
		busy = false
		return
	initialized = true
	if auth.product_user_id.is_empty() and not await auth.login_anonymous_async("Nullscaper"):
		status = "Epic sign-in failed"
		busy = false
		return
	if token != generation:
		return
	var bucket := bucket_for(code)
	var result
	if action == "create":
		result = await bridge.create(bucket)
	elif action == "join":
		result = await join_room(service,room,bucket,token)
	else:
		result = await search_rooms(service,code,action == "random",token)
	if token != generation:
		if result:
			result.leave_async()
		return
	busy = false
	if not result:
		if action in ["create","join"]:
			status = "Server unavailable"
		return
	lobby = result
	room_code = code
	local = auth.product_user_id
	lobby.lobby_owner_changed.connect(reconnect)
	lobby.kicked_from_lobby.connect(func():
		if lobby == result:
			leave())
	reconnect()

func reconnect() -> void:
	if not lobby:
		return
	close_wire()
	host_id = lobby.owner_product_user_id
	var p = ClassDB.instantiate("EOSGMultiplayerPeer")
	var socket: String = "NS"+lobby.lobby_id.sha256_text().left(20)
	var err: int = p.create_server(socket) if is_host() else p.create_client(socket,host_id)
	if err != OK:
		status = "P2P connection failed"
		lost.emit()
		return
	bind_peer(p)

# Only the hash of each connection ticket is backed up. Reconnecting ENet IDs
# are not identities and never grant authority over a previous player's state.
func recover_lan(next: String, ip: String, hashes: Dictionary) -> void:
	close_wire()
	host_id = next
	migrating = true
	expected = hashes.duplicate()
	expected.erase(next)
	var p := ENetMultiplayerPeer.new()
	var err := p.create_server(port_number,19) if is_host() else p.create_client(ip,port_number)
	if err != OK:
		lost.emit()
		return
	bind_peer(p)
