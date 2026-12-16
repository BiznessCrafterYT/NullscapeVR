"""Stage EOSG 3.0.0 in a disposable CI checkout only."""
import hashlib
import io
import json
import os
from pathlib import Path
import re
import tempfile
import shutil
import urllib.request
import zipfile

SOURCE = Path("vr-baseplate")
ADDON = "addons/epic-online-services-godot"
SHA = "0b7a2819676b1a3db5fe3e3be19a30dafaf7379d"
ASSETS = {
    "linux": "dd27d379e4c098701da100def979637f38e80de23c74e061a45309a3481dd4fa",
    "android": "3a366b8e4fc1cf22e40f2b63df01a3fc592fb3de64fe29db4dc3aac6ae565ee8",
}


def install(root, platform, digest):
    url = ("https://github.com/3ddelano/epic-online-services-godot/releases/download/"
           f"3.0.0/epic-online-services-godot-{platform}-{SHA}.zip")
    data = urllib.request.urlopen(url, timeout=120).read()
    if hashlib.sha256(data).hexdigest() != digest:
        raise ValueError("EOSG digest mismatch")
    with zipfile.ZipFile(io.BytesIO(data)) as archive:
        prefix = "epic-online-services-godot/addons/epic-online-services-godot/"
        for entry in archive.namelist():
            if entry.endswith("/") or not entry.startswith(prefix):
                continue
            relative = entry[len(prefix):]
            if platform == "android" and not relative.startswith("bin/android/"):
                continue
            path = root / ADDON / relative
            path.parent.mkdir(exist_ok=True, parents=True)
            path.write_bytes(archive.read(entry))


def main():
    if not os.getenv("EOS_CONFIG"):
        print("No EOS config. Building Solo + local multiplayer.")
        return
    if not os.getenv("RUNNER_TEMP"):
        raise ValueError("Use a disposable build checkout")
    config = json.loads(os.environ["EOS_CONFIG"])
    keys = ["product_id", "sandbox_id", "deployment_id", "client_id", "client_secret"]
    for key in keys:
        value = config.get(key)
        if not isinstance(value, str) or not value.strip():
            raise ValueError(f"Missing EOS field {key}")
        value = value.strip()
        if key == "client_secret":
            if set(value) <= {"*", "•"}:
                raise ValueError("EOS client_secret contains the masked display text")
            if not re.fullmatch(r"[a-zA-Z0-9_.~+/=-]{16,256}", value):
                raise ValueError("Invalid EOS client_secret format, check the Epic copy button")
        elif not re.fullmatch(r"[a-zA-Z0-9_.~-]+", value):
            raise ValueError(f"Invalid EOS field {key}")
        config[key] = value
    # Only these generated files overlay the clean, versioned sources.
    root = Path(tempfile.mkdtemp(prefix="nullscape-eos-", dir=os.environ["RUNNER_TEMP"]))
    (root / "online").mkdir()
    for filename in ["project.godot", "export_presets.cfg", "quest-manifest.xml"]:
        shutil.copyfile(SOURCE / filename, root / filename)
    for platform, digest in ASSETS.items():
        install(root, platform, digest)
    plugin = (root / ADDON / "plugin.gd").read_text()
    with (root / "project.godot").open("a") as project:
        print("\n[autoload]", file=project)
        for name, path in re.findall(r'add_autoload_singleton\("([^"]+)", "([^"]+)"\)', plugin):
            print(f'{name}="*{path}"', file=project)
        print("\n[eosg]", file=project)
        for k in keys:
            print(f"credentials/{k}={json.dumps(config[k])}", file=project)
    (root / "online/eos_bridge.gd").write_text(Path("scripts/eos_bridge.gd.in").read_text())
    # The SDK's JNI bootstrap and dependencies require a Gradle template.
    presets = root / "export_presets.cfg"
    presets.write_text(presets.read_text().replace("use_gradle_build=false", "use_gradle_build=true"))
    manifest = root / "quest-manifest.xml"
    manifest.write_text(manifest.read_text().replace("<uses-sdk", """
    <uses-permission android:name="android.permission.ACCESS_NETWORK_STATE" />
    <uses-permission android:name="android.permission.ACCESS_WIFI_STATE" />
    <uses-sdk""").replace("<receiver", """<meta-data android:name="org.godotengine.plugin.v2.EOSG"
            android:value="com.godot.game.EOSGAndroidPlugin" />
        <receiver"""))


    if "org.godotengine.plugin.v2.EOSG" not in manifest.read_text() or "use_gradle_build=true" not in presets.read_text():
        raise ValueError("Quest EOS bootstrap missing")
    with open(os.environ["GITHUB_ENV"], "a") as env:
        print(f"NULLSCAPE_EOS_OVERLAY={root}", file=env)


if __name__ == "__main__":
    main()
