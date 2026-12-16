extends RefCounted

const VERSION := 2
const VOTE_SECONDS := 12.0
var host := ""
var members := {}
var assignments := {}
var vote := {}
var cooldown := 0.0
var serial := 0
var host_altars := false
var vote_seconds := VOTE_SECONDS
var activated := {}

func join(id: String) -> void:
	if not members.has(id):
		members[id] = {alive=true, fps=0., capacity=0., low=0., good=0., ready=false, sync=0, stability=1.}

func eligible() -> Array:
	return members.keys().filter(func(id): return members[id].alive)

func sample(id: String, fps: float, refresh: float, cpu: float, physics: float, elapsed: float) -> void:
	if not members.has(id) or not is_finite(fps+refresh+cpu+physics):
		return
	var m: Dictionary = members[id]
	var rate := clampf(refresh, 60., 240.)
	var weight := 1.0 - exp(-elapsed/1.5) if m.fps > 0 else 1.
	m.fps = lerpf(m.fps, clampf(fps, 1., 240.), weight)
	var spare := clampf(1. - (cpu + physics) * rate, 0., 1.)
	m.capacity = lerpf(m.capacity, 0.7 * spare + 0.3 * minf(m.fps/rate, 1.), weight)
	m.low = m.low + elapsed if m.fps < 60. or m.capacity < 0.16 else 0.
	m.good = m.good + elapsed if m.fps > 61. and m.capacity >= 0.25 else 0.
	if m.low >= 2.:
		m.ready = false
	elif m.good >= 4.:
		m.ready = true

func best(target: String, skip := "") -> String:
	var pool := eligible()
	if pool.is_empty():
		return host
	var healthy := pool.filter(func(p): return members[p].ready and members[p].fps > 60.)
	if target in healthy:
		return target
	if healthy:
		pool = healthy
	pool.sort()
	var winner: String = pool.front()
	var highest := -1.
	for p in pool:
		var count := 0
		for key in assignments:
			if key != skip and assignments[key].owner == p:
				count += 1
		var score: float = (0.1 + members[p].capacity)/(1.+count)
		if score > highest:
			winner = p
			highest = score
	return winner

func successor() -> String:
	var score := -1.
	var winner := ""
	var ids := members.keys()
	ids.sort()
	for id in ids:
		if id == host:
			continue
		var m: Dictionary = members[id]
		var rank: float = m.sync + 0.6*m.capacity + 0.4*m.stability
		if rank > score:
			score = rank
			winner = id
	return winner

# Called by the host only at a boundary, or immediately after loss of the simulator.
func assign(key: String, target: String, client_only: bool, state: Dictionary) -> Dictionary:
	var epoch := int(assignments.get(key, {}).get("epoch", 0))+1
	assignments[key] = {owner=best(target,key), target=target, personal=client_only, epoch=epoch, seq=0, state=state}
	return assignments[key]

func accept(key: String, sender: String, epoch: int, seq: int, state: Dictionary) -> bool:
	var a: Dictionary = assignments.get(key,{})
	if not a or a.owner != sender or a.epoch != epoch or seq <= a.seq:
		return false
	if not state.get("pos") is Vector3 or not state.pos.is_finite() or state.pos.length() > 100000.:
		return false
	a.seq = seq
	a.state = state
	return true

func propose(sender: String, index: int, title: String) -> bool:
	if vote or cooldown > 0. or sender not in eligible() or activated.has(index):
		return false
	serial += 1
	vote = {id=serial, index=index, title=title, remaining=vote_seconds, ballots={sender:true}, direct=eligible().size() <= 2 and not host_altars}
	return true

func cast(sender: String, id: int, yes: bool) -> void:
	if vote and id == vote.id and sender in eligible():
		vote.ballots[sender] = yes

func counts() -> Vector2i:
	var result := Vector2i.ZERO
	for id in eligible():
		if vote and vote.ballots.has(id) and (not host_altars or id == host):
			if vote.ballots[id]:
				result.x += 1
			else:
				result.y += 1
	return result

func tick(delta: float, available: bool) -> int:
	cooldown = maxf(0.,cooldown-delta)
	if not vote:
		return -1
	vote.remaining -= delta
	if not available or vote.remaining <= 0.:
		vote = {}
		cooldown = 3.
	elif vote.direct or (counts().x >= 1 if host_altars else counts().x * 2 > eligible().size()):
		var index: int = vote.index
		activated[index] = true
		vote = {}
		return index
	return -1
