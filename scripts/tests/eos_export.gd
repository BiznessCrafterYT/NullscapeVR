extends SceneTree

# Exercise the online menu's runtime dependencies without contacting Epic.
func _initialize() -> void:
	verify.call_deferred()

func verify() -> void:
	for service in ["HPlatform", "HAuth", "HLobbies", "HP2P"]:
		if not root.has_node(service):
			push_error("Missing EOS autoload " + service)
			quit(1)
			return
	if not ClassDB.class_exists("EOSGMultiplayerPeer"):
		push_error("Missing EOS multiplayer extension")
		quit(1)
		return
	for field in ["product_id", "sandbox_id", "deployment_id", "client_id", "client_secret"]:
		if str(ProjectSettings.get_setting("eosg/credentials/" + field, "")).is_empty():
			push_error("Missing EOS setting " + field)
			quit(1)
			return
	for path in ["res://online/eos_bridge.gd", "res://online/transport.gd"]:
		var script := load(path) as Script
		if not script or not script.can_instantiate():
			push_error("Invalid EOS script " + path)
			quit(1)
			return
	print("EOS offline preflight passed")
	quit(0)
