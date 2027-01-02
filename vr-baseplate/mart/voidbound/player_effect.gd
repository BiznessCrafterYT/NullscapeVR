extends RefCounted

const IMMUNITY_SECONDS := 1.0
var immunity_remaining := 0.0
var grace_eaten := false

func reset() -> void:
	immunity_remaining = 0.0
	grace_eaten = false

func advance(delta: float) -> void:
	immunity_remaining = maxf(0.0, immunity_remaining - delta)

func immune() -> bool:
	return immunity_remaining > 0.0

func grace_available(owns_grace: bool, prisoner: bool) -> bool:
	return owns_grace and not prisoner and not grace_eaten

func slingshot(incoming: Vector3) -> Vector3:
	grace_eaten = true
	immunity_remaining = IMMUNITY_SECONDS
	# Preserve the entire incoming 3D direction and double its magnitude.
	return incoming * 2.0
