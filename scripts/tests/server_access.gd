extends SceneTree

const Wire := preload("res://online/transport.gd")
const LobbyPanel := preload("res://online/panel.gd")

class Room:
	var bucket_id := Wire.BUCKET
	var lobby_id := "server123456"
	var available_slots := 4
	var fail := false
	var left := false
	func update_async():
		return not fail
	func leave_async():
		left = true

class Service:
	var results := []
	var attempts := []
	var fail_first := false
	var stale := false
	func search_by_bucket_id_async(_bucket):
		return results
	func join_async(room):
		attempts.append(room)
		if fail_first and attempts.size()==1:
			return null
		if stale:
			room.bucket_id = Wire.bucket_for("01234567")
		return room

class Network:
	var wire := Wire.new()
	func active():
		return wire.local != ""

func _initialize():
	call_deferred("run")

func run():
	var net := Network.new()
	var w := net.wire
	assert(w.new_code().length()==8)
	var panel := LobbyPanel.new()
	panel.setup(net)
	var service := Service.new()
	var public := Room.new()
	var locked := Room.new()
	locked.bucket_id = Wire.bucket_for("01234567")
	var full := Room.new()
	full.available_slots = 0
	var other := Room.new()
	service.results = [full,locked,public,other]
	await w.search_rooms(service,"",false,0)
	assert(w.rooms.size()==2 and w.rooms[0].room==public and w.rooms[1].room==other)
	w.rooms.clear()
	await w.search_rooms(service,"01234567",false,0)
	assert(w.rooms.size()==1 and w.rooms[0].room==locked)
	w.rooms.clear()
	service.fail_first = true
	var joined = await w.search_rooms(service,"",true,0)
	assert(joined in [public,other] and service.attempts.size()==2)
	assert(service.attempts[0]!=joined and service.attempts[0] in [public,other])
	service.results = [full,locked]
	assert(await w.search_rooms(service,"",true,0)==null)
	assert(service.attempts.size()==2 and w.rooms.is_empty())
	service.stale = true
	assert(await w.join_room(service,other,Wire.BUCKET,0)==null and other.left)
	w.local = "host"
	w.host_id = "host"
	w.lobby = public
	w.routes["client"] = 2
	panel.choose(1)
	assert(w.room_code.length()==8 and w.room_code.is_valid_int())
	assert(public.bucket_id==Wire.bucket_for(w.room_code))
	assert(not w.accepts_proof("new",""))
	assert(w.accepts_proof("new",w.proof("new")))
	var code := w.room_code
	public.fail = true
	await w.toggle_lock()
	assert(w.room_code==code and public.bucket_id==Wire.bucket_for(code) and not w.busy)
	public.fail = false
	w.local = "guest"
	await w.toggle_lock()
	assert(w.room_code==code)
	w.local = "host"
	panel.choose(1)
	assert(public.bucket_id==Wire.BUCKET and w.room_code.is_empty())
	assert(w.accepts_proof("new","") and w.routes.has("client"))
	panel.free()
	w.free()
	print("Server access checks passed")
	quit()
