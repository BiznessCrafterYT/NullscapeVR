extends RefCounted
## Independent state for Diver's committed movement.
enum State { FREE, AIR, SLIDE, BONK }
var state := State.FREE
var ready := true
var heading := Vector3.ZERO
var speed := 0.0
var gravity := 9.8
var landing_age := INF
var range_bonus := 0.0
var range_clock := 0.0
var hourglass := false

func active() -> bool:
	return state != State.FREE

func diving() -> bool:
	return state == State.AIR or state == State.SLIDE

func reset() -> void:
	state = State.FREE
	ready = true
	range_bonus = 0.0
	range_clock = 0.0
	hourglass = false
	landing_age = INF

func finish() -> void:
	state = State.FREE
	range_clock = 0.0
	landing_age = INF

func start(current: Vector3, powered: bool, thew: bool, has_hourglass: bool, effective_gravity: float, facing := Vector3.ZERO) -> Vector3:
	var horizontal := Vector3(current.x, 0.0, current.z)
	if not ready or state == State.BONK or horizontal.is_zero_approx():
		return current
	var flat_facing := Vector3(facing.x, 0.0, facing.z)
	heading = horizontal.normalized() if powered or flat_facing.is_zero_approx() else flat_facing.normalized()
	speed = 5.0 if not powered else 1.5 * (current.length() if thew else horizontal.length()) + 2.5
	gravity = effective_gravity
	state = State.AIR
	ready = false
	landing_age = INF
	range_bonus = 1.5
	range_clock = 0.0
	hourglass = has_hourglass and (powered or thew)
	return heading * speed + Vector3.UP * 2.0

func advance_bonus(delta: float) -> void:
	if range_bonus <= 0.0:
		return
	range_clock += delta
	var interval := 3.0 if diving() else 0.25
	while range_clock + 0.000001 >= interval and range_bonus > 0.0:
		range_clock = maxf(0.0, range_clock - interval)
		range_bonus = maxf(0.0, range_bonus - 0.5)

func collection_multiplier(base: float) -> float:
	return (base + range_bonus) * (1.25 if hourglass and range_bonus > 0.0 else 1.0)

func land() -> void:
	ready = true
	if state == State.AIR:
		state = State.SLIDE
		landing_age = 0.0
	elif state == State.BONK:
		finish()

func cancel(current: Vector3, predicted_landing: bool) -> Vector3:
	var result := Vector3(current.x, maxf(current.y, 0.0), current.z) + heading + Vector3.UP
	if landing_age <= 0.1 or predicted_landing:
		result *= 1.15
	finish()
	return result

func shark_launch(current: Vector3) -> Vector3:
	var result := Vector3.UP * Vector2(current.x, current.z).length()
	finish()
	return result

func slide(delta: float, normal: Vector3, drag: float) -> Vector3:
	# A direction projected onto the floor gains the downhill component of gravity.
	var tangent := heading.slide(normal).normalized()
	if tangent.is_zero_approx():
		tangent = heading
	speed = maxf(0.0, speed + Vector3.DOWN.dot(tangent) * gravity * delta - speed * drag * 0.25 * delta)
	if speed <= 0.02:
		speed = 0.0
		finish()
	return tangent * speed

func bonk(incoming: Vector3, helmet: bool, opposite_facing: Vector3) -> Vector3:
	state = State.BONK
	range_clock = 0.0
	landing_age = INF
	var horizontal := Vector3(incoming.x, 0.0, incoming.z)
	speed = horizontal.length() * 0.5
	heading = -horizontal.normalized()
	if helmet and not opposite_facing.is_zero_approx():
		heading = opposite_facing.normalized()
	return heading * speed + Vector3.UP * (absf(incoming.y) + 3.0 if helmet else incoming.y)
