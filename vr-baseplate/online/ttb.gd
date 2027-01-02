extends RefCounted

const BABY := preload("res://baby/enemy.gd")
const FIELDS := ["phase","remaining","duration","spawn_slot","completed_attacks","plans","start","finish","feinting","dash_index","transitioning","tantrum_remaining","tantrum_enabled","big","problem_child","baby_steps","voidbound"]
var net
var clocks := {}
var rendered := {}
var boundaries := {}
var received_at := {}

func reset() -> void:
	mart_serial = 0
	mart_nodes.clear()
	clocks.clear()
	rendered.clear()
	boundaries.clear()
	received_at.clear()

func capture(b) -> Dictionary:
	var s := {pos=b.global_position,rotation=b.quaternion,rng=b.attack_rng.state,stamp=Time.get_ticks_msec()}
	for k in FIELDS:
		s[k] = b.get(k)
	s.plans = b.plans.duplicate(true)
	return s

func restore(b, s: Dictionary, snap: bool) -> void:
	var redraw: bool = snap or b.phase != s.phase or b.start != s.start or b.finish != s.finish or b.dash_index != s.dash_index
	for k in FIELDS:
		b.set(k,s[k])
	b.quaternion = s.rotation
	b.attack_rng.state = s.rng
	if snap:
		b.global_position = s.pos
	if redraw:
		for m in b.markers:
			if is_instance_valid(m):
				m.queue_free()
		b.markers.clear()
		var lines: Array = s.plans.duplicate()
		if s.phase in [1,2]:
			lines.append({start=s.start,finish=s.finish,feint=s.phase==2})
		for i in lines.size():
			var marker := MeshInstance3D.new()
			b.add_child(marker)
			marker.top_level = true
			b.markers.append(marker)
			if s.phase == 3 and i < s.dash_index:
				marker.hide()
				continue
			b.start = lines[i].start
			b.replace_trajectory(lines[i].finish,b.feint_material if lines[i].feint else b.line_material)
		b.start = s.start
		b.finish = s.finish
		b.set_art([BABY.IDLE,BABY.LOCK,BABY.FEINT,BABY.DASH][s.phase],[8,15,7,13][s.phase])

func render(delta: float) -> void:
	for key in net.rules.assignments:
		var a: Dictionary = net.rules.assignments[key]
		if key.begins_with("mart/"):
			var m = mart_nodes.get(key)
			if is_instance_valid(m) and a.owner != net.wire.local:
				m.global_position = m.global_position.lerp(a.state.pos,1.-exp(-40.*delta))
			continue
		var b = node(key)
		if not b or a.owner == net.wire.local:
			continue
		var s: Dictionary = a.state
		var point: Vector3 = s.pos
		if s.phase == 3:
			var line: Dictionary = s.plans[s.dash_index]
			var age := (Time.get_ticks_msec()-int(received_at.get(key,0)))*0.001
			point = line.start.lerp(line.finish,BABY.dash_progress(1.-(s.remaining-minf(age,0.1))/s.duration))
		b.global_position = b.global_position.lerp(point,1.-exp(-40.*delta))

func node(key: String):
	var idx := key.to_int()
	if idx < 0 or idx >= net.game.babies.size() or str(idx) != key:
		return null
	return net.game.babies[idx]

func publish(key: String, reliable: bool) -> void:
	var a: Dictionary = net.rules.assignments[key]
	var packet := {op="actor",round=net.round_id,key=key,lease=a}
	if net.wire.is_host():
		net.wire.broadcast(packet,reliable)
	else:
		net.wire.send(net.wire.host_id,packet,reliable)

func receive(id: String, msg: Dictionary) -> void:
	if not msg.get("key") is String or not msg.get("lease") is Dictionary:
		return
	var key: String = msg.key
	if key.begins_with("mart/"):
		mart_receive(id,key,msg.lease)
		return
	var b = node(key)
	if not b:
		return
	var a: Dictionary = msg.lease
	var old: Dictionary = net.rules.assignments.get(key,{})
	if not a.get("state") is Dictionary or not a.get("epoch") is int or not a.get("seq") is int:
		return
	var s: Dictionary = a.state
	if not valid(s):
		return
	var snap: bool = not old or a.epoch > old.epoch
	if net.wire.is_host():
		if not old or old.owner != id or old.epoch != a.epoch or old.seq >= a.seq:
			return
		var elapsed := clampf((Time.get_ticks_msec()-int(received_at.get(key,0)))*0.001,0.05,1.)
		if old.state.pos.distance_to(s.pos) > elapsed*180.+4.:
			return
		for name in ["big","baby_steps","voidbound","problem_child","spawn_slot","tantrum_enabled"]:
			if s[name] != old.state[name]:
				return
		var event: bool = old.state.phase != s.phase or old.state.dash_index != s.dash_index or old.state.start != s.start
		if not net.rules.accept(key,id,a.epoch,a.seq,s):
			return
		publish(key,event)
	elif id == net.wire.host_id:
		if not snap and (old.epoch != a.epoch or old.seq >= a.seq or old.owner == net.wire.local):
			return
		net.rules.assignments[key] = a
	else:
		return
	received_at[key] = Time.get_ticks_msec()
	restore(b,s,snap)

func valid(s: Dictionary) -> bool:
	for k in FIELDS:
		if not s.has(k):
			return false
	for k in ["pos","start","finish"]:
		if not s.get(k) is Vector3 or not s[k].is_finite() or s[k].length()>100000.:
			return false
	if not s.get("rotation") is Quaternion or not s.rotation.is_normalized() or not s.get("rng") is int:
		return false
	if not s.plans is Array or not s.plans.is_typed() or s.plans.get_typed_builtin() != TYPE_DICTIONARY:
		return false
	if not s.phase is int or s.phase < 0 or s.phase > 3 or not s.plans is Array or s.plans.size()>32 or not s.dash_index is int:
		return false
	if s.phase == 3 and (s.dash_index<0 or s.dash_index>=s.plans.size()):
		return false
	for line in s.plans:
		if not line is Dictionary or not line.get("start") is Vector3 or not line.get("finish") is Vector3 or not line.get("feint") is bool or not line.start.is_finite() or not line.finish.is_finite() or line.start.distance_to(line.finish)>200.:
			return false
	return s.remaining is float and s.duration is float and s.remaining >= 0. and s.remaining <= s.duration and s.duration > 0. and s.duration < 120. and s.completed_attacks is int and s.tantrum_remaining is float and s.feinting is bool and s.transitioning is bool

func step(index: int, delta: float, probes: PackedVector3Array, contacts: Dictionary) -> void:
	var key := str(index)
	var b = node(key)
	var rules = net.rules
	var uid: String = net.wire.local
	var a: Dictionary = rules.assignments.get(key,{})
	var now := Time.get_ticks_msec()
	if net.wire.is_host():
		var boundary: bool = b.phase == 0 and b.remaining <= delta and boundaries.get(key,-1) != b.completed_attacks
		if not a or boundary or not rules.members.has(a.owner) or (a.owner != uid and not rules.members[a.owner].alive):
			var target: String = a.get("target",uid)
			if boundary or not rules.members.has(target):
				var nearest := INF
				for player in rules.eligible():
					var distance: float = net.waist(player).distance_squared_to(b.global_position)
					if distance < nearest:
						target = player
						nearest = distance
			if boundary:
				boundaries[key] = b.completed_attacks
			if a and a.owner != uid:
				b.global_position = a.state.pos
			a = rules.assign(key,target,false,capture(b))
			if not boundary and b.phase == 0:
				a.owner = uid
			received_at[key] = now
			publish(key,true)
	if not a:
		return
	var prior: Vector3 = rendered.get(key,b.global_position)
	if a.owner == uid:
		var old_phase: int = b.phase
		var old_index: int = b.dash_index
		var old_start: Vector3 = b.start
		# Remote owners stop on entering idle. Only the host advances the idle clock.
		if b.phase != 0 or net.wire.is_host() or boundaries.get(key,-1) != a.epoch:
			if b.phase == 0 and not net.wire.is_host():
				boundaries[key] = a.epoch
				delta = maxf(b.remaining,delta)
			b.advance(delta,net.waist(a.target),PackedVector3Array(),{},net.game.babies.size())
			var event: bool = old_phase != b.phase or old_index != b.dash_index or old_start != b.start
			clocks[key] = clocks.get(key,0.) + delta
			if event or clocks[key] >= 1./30.:
				clocks[key] = fmod(clocks[key],1./30.)
				a.seq += 1
				a.state = capture(b)
				publish(key,event)
	elif net.wire.is_host() and b.phase == 0 and b.completed_attacks > boundaries.get(key,-1):
		a = rules.assign(key,a.target,a.personal,capture(b))
		a.owner = uid
		publish(key,true)
	if not a.personal or uid == a.target:
		b.touches(prior,b.global_position,probes,contacts)
	rendered[key] = b.global_position

# Continuous chasers have no idle. Re-evaluate at two-second steering
# boundaries, never in a dance. Merge resolution stays on the host.
var mart_serial := 0
var mart_nodes := {}

func register_mart(m) -> void:
	var key := "mart/"+str(mart_serial)
	mart_serial += 1
	mart_nodes[key] = m
	m.set_meta("ttb",key)

func mart_state(m) -> Dictionary:
	return {pos=m.global_position,velocity=m.velocity,size=m.size,merged=m.merged_marts,dancing=m.dancing,speed=m.speed_multiplier,water=m.water_kind}

func mart_receive(id: String,key: String,a: Dictionary) -> void:
	var m = mart_nodes.get(key)
	if not is_instance_valid(m) or not a.get("state") is Dictionary or not a.get("epoch") is int or not a.get("seq") is int:
		return
	var old: Dictionary = net.rules.assignments.get(key,{})
	var s: Dictionary = a.state
	if not s.get("pos") is Vector3 or not s.pos.is_finite() or not s.get("velocity") is Vector3 or not s.velocity.is_finite() or not s.get("dancing") is bool:
		return
	var snap: bool = not old or a.epoch > old.epoch
	if net.wire.is_host():
		if not old or old.owner != id or a.epoch != old.epoch or a.seq <= old.seq:
			return
		var limit: float = maxf(3.,(1.+m.merged_marts)*m.speed_multiplier)
		var elapsed := clampf((Time.get_ticks_msec()-int(received_at.get(key,0)))*0.001,0.05,1.)
		if s.velocity.length()>limit or old.state.pos.distance_to(s.pos)>limit*elapsed+0.4:
			return
		var event: bool = s.dancing != old.state.dancing
		var canonical := mart_state(m)
		canonical.pos = s.pos
		canonical.velocity = s.velocity
		canonical.dancing = s.dancing
		if not net.rules.accept(key,id,a.epoch,a.seq,canonical):
			return
		publish(key,event)
	elif id == net.wire.host_id:
		if not snap and (old.epoch!=a.epoch or old.seq>=a.seq or old.owner==net.wire.local):
			return
		net.rules.assignments[key] = a
		m.size = s.size
		m.merged_marts = s.merged
		m.speed_multiplier = s.speed
		if m.water_kind == 0:
			m.sprite.scale = Vector3.ONE*m.size*m.size_factor()
			m.bubble.scale = m.sprite.scale
			m.bubble.visible = m.size >= 6.
	else:
		return
	received_at[key] = Time.get_ticks_msec()
	if snap:
		m.global_position = s.pos
	m.velocity = s.velocity
	if m.dancing != s.dancing:
		m.dancing = s.dancing
		m.update_loop()

func mart_step(m,delta: float) -> void:
	var key: String = m.get_meta("ttb")
	var a: Dictionary = net.rules.assignments.get(key,{})
	var now := Time.get_ticks_msec()
	if is_instance_valid(net.game.voidbound_mart):
		if net.wire.is_host():
			if not a or a.owner != net.wire.local:
				if a:
					m.global_position = a.state.pos
				a = net.rules.assign(key, net.wire.local, false, mart_state(m))
				a.owner = net.wire.local
				publish(key, true)
			m.advance(delta, net.game.voidbound_mart.global_position, false, false, false)
			clocks[key] = clocks.get(key, 0.0) + delta
			if clocks[key] >= 1.0 / 30.0:
				clocks[key] = fmod(clocks[key], 1.0 / 30.0)
				a.seq += 1
				a.state = mart_state(m)
				publish(key, false)
		return
	if net.wire.is_host():
		var due: bool = now >= boundaries.get(key,0) and not m.dancing
		if not a or not net.rules.members.has(a.owner) or not net.rules.members[a.owner].alive or due or m.merged_marts != a.state.merged or m.speed_multiplier != a.state.speed:
			var target: String = a.get("target",net.wire.local)
			if due or target not in net.rules.eligible():
				var nearest := INF
				for id in net.rules.eligible():
					var distance: float = net.waist(id).distance_squared_to(m.global_position)
					if distance < nearest:
						nearest = distance
						target = id
			if a and a.owner != net.wire.local:
				m.global_position = a.state.pos
			a = net.rules.assign(key,target,false,mart_state(m))
			boundaries[key] = now+2000
			received_at[key] = now
			publish(key,true)
	if not a or a.owner != net.wire.local:
		return
	var p: Dictionary = net.poses.get(a.target,{})
	var local: bool = a.target == net.wire.local
	var old_dance: bool = m.dancing
	m.advance(delta,net.waist(a.target),net.game.rig.is_on_floor() if local else p.get("floor",false),net.game.arms_up if local else p.get("arms",false),net.game.just_raised if local else p.get("raised",false))
	clocks[key] = clocks.get(key,0.)+delta
	if clocks[key]>=1./30. or old_dance != m.dancing:
		clocks[key] = fmod(clocks[key],1./30.)
		a.seq += 1
		a.state = mart_state(m)
		publish(key,old_dance != m.dancing)

func remove_mart(key: String) -> void:
	var m = mart_nodes.get(key)
	if is_instance_valid(m):
		net.game.marts.erase(m)
		m.hide()
		m.queue_free()
	mart_nodes.erase(key)
	net.rules.assignments.erase(key)
	if net.wire.is_host():
		net.wire.broadcast({op="merge",round=net.round_id,key=key})

