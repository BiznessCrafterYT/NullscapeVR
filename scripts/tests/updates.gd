extends SceneTree

const Prompt := preload("res://update_check.gd")
const Frame := preload("res://frame_updater.gd")

func _initialize() -> void:
	var release := {"tag_name": "v0.18.180", "assets": []}
	for filename in [Prompt.APK_NAME, Frame.ARCHIVE]:
		var url: String = Prompt.DOWNLOAD_PREFIX + release.tag_name + "/" + filename
		release.assets.append({"name": filename, "browser_download_url": url})
	assert(Prompt.find_update(release, "0.18.179") == release.assets[0].browser_download_url)
	assert(Prompt.find_update(release, "0.18.179-frame", true) == release.assets[1].browser_download_url)
	assert(Prompt.find_update(release, "0.18.180-frame", true).is_empty())
	assert(Prompt.find_update(release, "0.19.0-frame", true).is_empty())
	release.prerelease = true
	assert(Prompt.find_update(release, "0.18.179-frame", true).is_empty())
	release.prerelease = false
	release.assets.pop_back()
	assert(Prompt.find_update(release, "0.18.179-frame", true).is_empty())
	var updater := Frame.new()
	updater.startUpdate(release.assets[0].browser_download_url, "100", "sha256:" + "0".repeat(64))
	assert(updater.updateStatus() == "error")
	updater.free()
	print("Update selection checks passed")
	quit()
