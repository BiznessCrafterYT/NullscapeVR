extends Label3D

const RELEASES_URL := "https://api.github.com/repos/BiznessCrafterYT/NullscapeVR/releases/latest"
const DOWNLOAD_PREFIX := "https://github.com/BiznessCrafterYT/NullscapeVR/releases/download/"
const APK_NAME := "NullscapeVR.apk"
const PROMPT := "Looks like there's another new build, Player. I guess we should get it."

var download_url := ""
var proceed_selected := true


func _ready() -> void:
	font_size = 48
	pixel_size = 0.0011
	outline_size = 12
	no_depth_test = true
	render_priority = 121
	position = Vector3(0.0, 0.03, -1.1)
	hide()


func check(current_version: String) -> void:
	var request := HTTPRequest.new()
	request.timeout = 8.0
	request.body_size_limit = 512 * 1024
	add_child(request)
	request.request_completed.connect(
		func(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
			request.queue_free()
			if result == HTTPRequest.RESULT_SUCCESS and code == 200:
				download_url = find_update(JSON.parse_string(body.get_string_from_utf8()), current_version)
				refresh_prompt(),
		CONNECT_ONE_SHOT
	)
	if request.request(RELEASES_URL, ["Accept: application/vnd.github+json", "User-Agent: NullscapeVR"]) != OK:
		request.queue_free()


static func find_update(release: Variant, current_version: String) -> String:
	if not release is Dictionary or release.get("draft", false) or release.get("prerelease", false):
		return ""
	var tag: Variant = release.get("tag_name")
	if not tag is String:
		return ""
	var version := RegEx.create_from_string("^v?([0-9]{1,9})[.]([0-9]{1,9})[.]([0-9]{1,9})$")
	var newest := version.search(tag)
	var current := version.search(current_version)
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
	var expected_url: String = DOWNLOAD_PREFIX + tag + "/" + APK_NAME
	for asset in assets:
		if asset is Dictionary and asset.get("name") == APK_NAME and asset.get("browser_download_url") == expected_url:
			return expected_url
	return ""


func handle_choice(stick: Vector2, confirm: bool) -> void:
	if absf(stick.x) >= 0.55:
		proceed_selected = stick.x < 0.0
	refresh_prompt()
	if not confirm:
		return
	if proceed_selected and OS.shell_open(download_url) != OK:
		text += "\nCouldn't open the download. Press A to retry."
		return
	download_url = ""
	hide()


func refresh_prompt() -> void:
	var line_break := PROMPT.find(" I guess")
	var choices := "› Proceed        Do not" if proceed_selected else "Proceed        › Do not"
	text = PROMPT.insert(line_break + 1, "\n") + "\n\n" + choices + "\n\nLeft stick to select · A to confirm"
