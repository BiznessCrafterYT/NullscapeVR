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
unzip -p "$templates" templates/android_source.zip > "$dest/android_source.zip"
unzip -p "$templates" templates/android_debug.apk > "$dest/android_debug.apk"
unzip -p "$templates" templates/linux_release.arm64 > "$dest/linux_release.arm64"
ln -s "$RUNNER_TEMP/Godot_v$version-stable_linux.x86_64" "$RUNNER_TEMP/godot"
echo "$RUNNER_TEMP" >> "$GITHUB_PATH"
sdk="$RUNNER_TEMP/nullscape-android-sdk"
mkdir -p "$sdk/build-tools" "$sdk/platforms"
mkdir -p "$work/android-tools"
curl -fsSL --retry 3 https://dl.google.com/android/repository/build-tools_r36_linux.zip -o build-tools.zip
curl -fsSL --retry 3 https://dl.google.com/android/repository/platform-36_r02.zip -o platform.zip
curl -fsSL --retry 3 https://dl.google.com/android/repository/platform-tools-latest-linux.zip -o platform-tools.zip
unzip -q build-tools.zip -d "$work/android-tools"
mv "$work/android-tools/android-16" "$sdk/build-tools/36.0.0"
unzip -q platform.zip -d "$sdk/platforms"
unzip -q platform-tools.zip -d "$sdk"
printf 'ANDROID_SDK_ROOT=%s\n' "$sdk" >> "$GITHUB_ENV"
java_home="$(dirname "$(dirname "$(readlink -f "$(command -v java)")")")"
printf '[gd_resource type="EditorSettings" format=3]\n\n[resource]\nexport/android/android_sdk_path = "%s"\nexport/android/java_sdk_path = "%s"\n' "$sdk" "$java_home" > "$HOME/.config/godot/editor_settings-4.7.tres"
