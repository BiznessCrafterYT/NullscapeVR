"""Stamp the project, export preset, and Android manifest in the build checkout."""
import re
import sys
from pathlib import Path

project = Path(__file__).resolve().parents[1] / "vr-baseplate"
manifest = project / "quest-manifest.xml"
base = manifest.read_text()
current = re.search(r'android:versionName="(\d+)\.(\d+)\.(\d+)"', base)
latest = re.fullmatch(r"v(\d+)\.(\d+)\.(\d+)", sys.argv[1])
if not current or not latest or current.groups()[:2] != latest.groups()[:2]:
    sys.exit("Latest release must match the version series in quest-manifest.xml.")
major, minor, patch = map(int, current.groups())
next_patch = max(patch, int(latest[3])) + 1
version = f"{major}.{minor}.{next_patch}"
code = int(re.search(r'android:versionCode="(\d+)"', base)[1]) + next_patch - patch
changes = {
    "quest-manifest.xml": {
        r'android:versionCode="\d+"': f'android:versionCode="{code}"',
        r'android:versionName="[^"]+"': f'android:versionName="{version}"',
    },
    "export_presets.cfg": {r"^version/code=\d+$": f"version/code={code}", r'^version/name="[^"]+"$': f'version/name="{version}"'},
    "project.godot": {r'^config/version="[^"]+"$': f'config/version="{version}"'},
}
for filename, replacements in changes.items():
    path = project / filename
    content = path.read_text()
    for pattern, replacement in replacements.items():
        content, count = re.subn(pattern, replacement, content, flags=re.M)
        if count != 1:
            sys.exit(f"Unexpected version field in {filename}: {pattern}")
    path.write_text(content)

print(f"tag=v{version}\nversion={version}\ncode={code}")
