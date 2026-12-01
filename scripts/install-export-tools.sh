#!/usr/bin/env bash
set -euo pipefail
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
cd "$work"
version=4.7.2
base="https://github.com/godotengine/godot-builds/releases/download/$version-stable"
editor="Godot_v$version-stable_linux.x86_64.zip"
templates="Godot_v$version-stable_export_templates.tpz"
curl -fLS --retry 3 "$base/$editor" -o "$editor"
curl -fLS --retry 3 "$base/$templates" -o "$templates"
echo "cadd3204e728a35d3f13adb7fd0d7902636b79f6b95c40c265eb73b6c35329e4  $editor" | sha256sum -c
echo "f298490b8d44d934be425a5a65a51bf15f422428b229a06a6e11d9ffea248011  $templates" | sha256sum -c
dest="$HOME/.local/share/godot/export_templates/$version.stable"
mkdir -p "$dest" "$HOME/.config/godot" "$RUNNER_TEMP"
unzip -q "$editor" -d "$RUNNER_TEMP"
unzip -p "$templates" templates/android_debug.apk > "$dest/android_debug.apk"
ln -s "$RUNNER_TEMP/Godot_v$version-stable_linux.x86_64" "$RUNNER_TEMP/godot"
echo "$RUNNER_TEMP" >> "$GITHUB_PATH"
sdkmanager 'platform-tools' 'platforms;android-36' 'build-tools;36.0.0'
printf '[gd_resource type="EditorSettings" format=3]\n\n[resource]\nexport/android/android_sdk_path = "%s"\nexport/android/java_sdk_path = "%s"\n' "${ANDROID_SDK_ROOT:-$ANDROID_HOME}" "$JAVA_HOME" > "$HOME/.config/godot/editor_settings-4.7.tres"
