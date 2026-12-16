extends Node

const ARCHIVE := "NullscapeVR-SteamFrame-arm64.tar.gz"
const PREFIX := "https://github.com/BiznessCrafterYT/NullscapeVR/releases/download/"
const MAX_BYTES := 2 * 1024 * 1024 * 1024
const RESTART := 42

var state := "idle"
var message := ""
var expected_size := 0
var digest := ""
var version := ""
var started := 0
var archive := ""
var request: HTTPRequest
var worker := Thread.new()


func updateStatus() -> String:
	return state


func updateMessage() -> String:
	return message


func dismissResult() -> void:
	state = "idle"


func fail(reason: String) -> void:
	if not archive.is_empty():
		DirAccess.remove_absolute(archive)
	message = reason
	state = "error"


func startUpdate(url: String, size: String, checksum: String) -> void:
	if state not in ["idle", "error"]:
		return
	version = url.get_slice("/", 7).trim_prefix("v")
	expected_size = size.to_int()
	digest = checksum.to_lower()
	if not RegEx.create_from_string("^[0-9]+[.][0-9]+[.][0-9]+$").search(version) \
			or url != PREFIX + "v" + version + "/" + ARCHIVE \
			or expected_size <= 0 or expected_size > MAX_BYTES \
			or not RegEx.create_from_string("^sha256:[0-9a-f]{64}$").search(digest):
		fail("Missing or invalid Steam Frame release information.")
		return
	archive = ProjectSettings.globalize_path("user://frame-%d.part" % OS.get_process_id())
	request = HTTPRequest.new()
	add_child(request)
	request.use_threads = true
	request.accept_gzip = false
	request.download_file = archive
	request.body_size_limit = expected_size
	request.timeout = 1800
	request.request_completed.connect(downloaded, CONNECT_ONE_SHOT)
	started = Time.get_ticks_msec()
	state = "downloading"
	if request.request(url, ["User-Agent: NullscapeVR"]) != OK:
		request.queue_free()
		fail("Could not start the Steam Frame download.")


func downloadProgress() -> String:
	var received := request.get_downloaded_bytes()
	var rate := received * 1000.0 / maxf(1.0, Time.get_ticks_msec() - started)
	var eta := "Estimating…" if rate <= 0 else "%ds left" % ceili((expected_size - received) / rate)
	return "%d%% · %.1f / %.1f MB · %s" % [100.0 * received / expected_size,
		received / 1e6, expected_size / 1e6, eta]


func downloaded(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	request.queue_free()
	if result != HTTPRequest.RESULT_SUCCESS or code != 200 or FileAccess.get_size(archive) != expected_size:
		fail("Download interrupted. Check your connection and free space.")
		return
	state = "ready"


func installVerified() -> void:
	if state != "ready":
		return
	state = "verifying"
	var helper := OS.get_executable_path().get_base_dir().path_join("install-update.sh")
	var args := PackedStringArray([helper, archive, str(expected_size), digest, version])
	if worker.start(OS.execute.bind("/bin/bash", args)) != OK:
		fail("Could not start the installer.")


func _process(_delta: float) -> void:
	if state != "verifying" or worker.is_alive():
		return
	var result: int = worker.wait_to_finish()
	match result:
		0:
			DirAccess.remove_absolute(archive)
			state = "installed"
			get_tree().quit(RESTART)
		10: fail("Keep the complete Steam Frame folder in a writable location.")
		11: fail("Another update is active. Restart from NullscapeVR.sh.")
		12: fail("The download failed integrity checks. Your current build is unchanged.")
		13: fail("The packaged version does not match the newer release.")
		_: fail("Install failed. Check free space and folder permissions.")


func _exit_tree() -> void:
	if worker.is_started():
		worker.wait_to_finish()
	if not archive.is_empty():
		DirAccess.remove_absolute(archive)
