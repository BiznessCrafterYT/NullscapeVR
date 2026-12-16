extends Label3D

const RELEASES_URL := "https://api.github.com/repos/BiznessCrafterYT/NullscapeVR/releases/latest"
const DOWNLOAD_PREFIX := "https://github.com/BiznessCrafterYT/NullscapeVR/releases/download/"
const FRAME := preload("res://frame_updater.gd")
const APK_NAME := "NullscapeVR-Quest.apk"
const PROMPT := "Looks like there's another new build, Player. I guess we should get it."

var download_url := ""
var proceed_selected := true
var release_size := ""
var release_digest := ""
var updater: Object
var settings_save_failed := false


func _ready() -> void:
	font_size = 48
	pixel_size = 0.0011
	outline_size = 12
	no_depth_test = true
	render_priority = 121
	position = Vector3(0.0, 0.03, -1.1)
	hide()
	if OS.has_feature("steam_frame"):
		var frame := FRAME.new()
		add_child(frame)
		updater = frame
	elif Engine.has_singleton("QuestUpdater"):
		updater = Engine.get_singleton("QuestUpdater")


func check(current_version: String) -> void:
	var request := HTTPRequest.new()
	request.timeout = 8.0
	request.body_size_limit = 512 * 1024
	add_child(request)
	request.request_completed.connect(
		func(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
			request.queue_free()
			if result == HTTPRequest.RESULT_SUCCESS and code == 200:
				var release: Variant = JSON.parse_string(body.get_string_from_utf8())
				download_url = find_update(release, current_version, OS.has_feature("steam_frame"))
				if not download_url.is_empty():
					for asset in release.assets:
						if asset is Dictionary and asset.get("browser_download_url") == download_url:
							release_size = str(int(asset.get("size", 0)))
							release_digest = str(asset.get("digest", ""))
							break
				refresh_prompt(),
		CONNECT_ONE_SHOT
	)
	if request.request(RELEASES_URL, ["Accept: application/vnd.github+json", "User-Agent: NullscapeVR"]) != OK:
		request.queue_free()


static func find_update(release: Variant, current_version: String, frame := false) -> String:
	if not release is Dictionary or release.get("draft", false) or release.get("prerelease", false):
		return ""
	var tag: Variant = release.get("tag_name")
	if not tag is String:
		return ""
	var version := RegEx.create_from_string("^v?([0-9]{1,9})[.]([0-9]{1,9})[.]([0-9]{1,9})$")
	var newest := version.search(tag)
	var current := version.search(current_version.trim_suffix("-frame") if frame else current_version)
	if newest == null or current == null:
		return ""
	var newer := false
	for part in range(1, 4):
		var difference := newest.get_string(part).to_int() - current.get_string(part).to_int()
		if difference != 0:
			newer = difference > 0
			break
	var assets: Variant = release.get("assets")
	if not newer or not assets is Array:
		return ""
	var filename := FRAME.ARCHIVE if frame else APK_NAME
	var expected_url: String = DOWNLOAD_PREFIX + tag + "/" + filename
	for asset in assets:
		if asset is Dictionary and asset.get("name") == filename and asset.get("browser_download_url") == expected_url:
			return expected_url
	return ""


func has_update_prompt() -> bool:
	return not download_url.is_empty() or (updater != null and updater.updateStatus() != "idle")


func handle_choice(stick: Vector2, confirm: bool, save_settings: Callable) -> void:
	var state: String = updater.updateStatus() if updater != null else "idle"
	match state:
		"downloading":
			text = "Downloading NullscapeVR…\n" + updater.downloadProgress()
			return
		"verifying":
			text = "Verifying the download…"
			return
		"ready":
			if settings_save_failed and not confirm:
				text = "Couldn’t save player settings. Free up space and press A to retry."
				return
			settings_save_failed = save_settings.call() != OK
			if not settings_save_failed:
				updater.installVerified()
			return
		"authorization":
			text = "Allow NullscapeVR to install apps in headset settings.\nReturn to the game to continue."
			return
		"installing":
			text = "Installing NullscapeVR…"
			return
		"confirmation":
			text = "Select Update in the headset’s installer.\nPress A to bring the installer back."
			if confirm:
				updater.openConfirmation()
			return
		"installed":
			text = "Update installed.\nIf the game stays closed, reopen it from your app library."
			return
	if download_url.is_empty():
		return
	if absf(stick.x) >= 0.55:
		proceed_selected = stick.x < 0.0
	refresh_prompt()
	if state == "error":
		text = updater.updateMessage() + "\n\n" + choice_text("Retry")
	elif state == "unsupported":
		text = updater.updateMessage() + "\n\n" + choice_text("Open manual download")
	if not confirm:
		return
	if not proceed_selected:
		download_url = ""
		if updater != null:
			updater.dismissResult()
		hide()
		return
	if updater != null and state != "unsupported":
		updater.startUpdate(download_url, release_size, release_digest)
		return
	if OS.shell_open(download_url) != OK:
		text += "\nCouldn't open the download. Press A to retry."
		return
	download_url = ""
	if updater != null:
		updater.dismissResult()
	hide()


func choice_text(action: String) -> String:
	var choices := "› %s        Do not" % action if proceed_selected else "%s        › Do not" % action
	return choices + "\n\nLeft stick to select · A to confirm"


func refresh_prompt() -> void:
	var line_break := PROMPT.find(" I guess")
	text = PROMPT.insert(line_break + 1, "\n") + "\n\n" + choice_text("Proceed")
