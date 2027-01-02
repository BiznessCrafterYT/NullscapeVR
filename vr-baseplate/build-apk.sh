#!/usr/bin/env bash
set -euo pipefail

project_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
output="$(realpath -m "${1:-$project_dir/../NullscapeVR-Quest.apk}")"
godot_bin="${GODOT_BIN:-godot}"
sdk="${ANDROID_SDK_ROOT:-${ANDROID_HOME:-$HOME/Android/Sdk}}"
build_tools="$sdk/build-tools/36.0.0"
debug_key="${VR_DEBUG_KEYSTORE:-${XDG_DATA_HOME:-$HOME/.local/share}/godot/keystores/debug.keystore}"
loader_version=1.1.53
loader_digest=8495a9cb5f792d53effbee25825557227dee2192f15455fbd2214037d0d3b97c
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT

scripts_dir="$project_dir/../scripts"
if [[ -n "${NULLSCAPE_EOS_OVERLAY:-}" ]]; then
    mkdir "$stage/game"
    tar -C "$project_dir" --exclude=.godot --exclude=android/build -cf - . | tar -C "$stage/game" -xf -
    project_dir="$stage/game"
    cp -a "$NULLSCAPE_EOS_OVERLAY/." "$project_dir/"
    test -s "$project_dir/online/eos_bridge.gd"
fi

if [[ ! -f "$debug_key" ]]; then
    echo "Existing NullscapeVR signing key required (VR_DEBUG_KEYSTORE)." >&2
    exit 1
fi

if [[ -n "${OPENXR_LOADER_AAR:-}" ]]; then
    cp "$OPENXR_LOADER_AAR" "$stage/openxr.aar"
else
    loader_artifact="openxr_loader_for_android"
    loader_path="org/khronos/openxr/$loader_artifact/$loader_version/$loader_artifact-$loader_version.aar"
    if ! curl --fail --silent --show-error --location \
        "https://repo.maven.apache.org/maven2/$loader_path" --output "$stage/openxr.aar"; then
        curl --fail --silent --show-error --location \
            "https://maven-central.storage-download.googleapis.com/maven2/$loader_path" \
            --output "$stage/openxr.aar"
    fi
fi

# Compile against the same Godot library version as the export template.
godot_version=4.7.2.stable
godot_aar_digest=8791eecfe7c96a4de2d188a0bccfe9b83b92589a5a6825847473416a990e8629
if [[ -n "${GODOT_ANDROID_AAR:-}" ]]; then
    cp "$GODOT_ANDROID_AAR" "$stage/godot.aar"
else
    godot_aar_path="org/godotengine/godot/$godot_version/godot-$godot_version.aar"
    if ! curl -fsSL "https://repo.maven.apache.org/maven2/$godot_aar_path" -o "$stage/godot.aar"; then
        curl -fsSL --retry 3 "https://maven-central.storage-download.googleapis.com/maven2/$godot_aar_path" \
            -o "$stage/godot.aar"
    fi
fi
printf '%s  %s\n' "$godot_aar_digest" "$stage/godot.aar" | sha256sum -c -
unzip -p "$stage/godot.aar" classes.jar > "$stage/godot.jar"
android_jar="$sdk/platforms/android-36/android.jar"
mkdir -p "$stage/updater-classes" "$stage/updater-dex"
javac --release 8 -classpath "$android_jar:$stage/godot.jar" \
    -d "$stage/updater-classes" "$project_dir/android-updater/QuestUpdater.java"
jar cf "$stage/updater.jar" -C "$stage/updater-classes" .
"$build_tools/d8" --min-api 29 --lib "$android_jar" --classpath "$stage/godot.jar" \
    --output "$stage/updater-dex" "$stage/updater.jar"

# Godot can occasionally abort on headless editor shutdown after importing.
# Retry only process crashes, reusing the imported resources. A real import
# failure or repeated crash is still fatal; all export/signing checks remain.
for attempt in 1 2 3; do
    if "$godot_bin" --headless --xr-mode off --path "$project_dir" --import; then
        break
    else
        status=$?
        if [[ "$status" != 134 && "$status" != 139 ]] || [[ "$attempt" == 3 ]]; then
            exit "$status"
        fi
        echo "Godot import crashed (exit $status); retrying with imported cache."
    fi
done
"$godot_bin" --headless --xr-mode off --path "$project_dir" --quit-after 8
if [[ -f "$project_dir/online/eos_bridge.gd" ]]; then
    timeout 45 "$godot_bin" --headless --xr-mode off --path "$project_dir" -s "$scripts_dir/tests/eos_export.gd"
    bash "$scripts_dir/eos-android.sh" "$project_dir"
fi
"$godot_bin" --headless --xr-mode off --path "$project_dir" --export-debug Quest "$stage/game.apk"
if [[ -f "$project_dir/online/eos_bridge.gd" ]]; then
    unzip -Z1 "$stage/game.apk" > "$stage/entries"
    grep -Fqx lib/arm64-v8a/libEOSSDK.so "$stage/entries"
    grep -Fq lib/arm64-v8a/libeosg.android "$stage/entries"
fi

"$build_tools/aapt2" link -I "$sdk/platforms/android-36/android.jar" \
    --manifest "$project_dir/quest-manifest.xml" -o "$stage/manifest.apk"

(
    cd "$stage"
    printf '%s  openxr.aar\n' "$loader_digest" | sha256sum -c -
    mkdir -p lib/arm64-v8a META-INF
    unzip -p manifest.apk AndroidManifest.xml > AndroidManifest.xml
    unzip -p openxr.aar jni/arm64-v8a/libopenxr_loader.so > lib/arm64-v8a/libopenxr_loader.so
    unzip -p openxr.aar META-INF/LICENSE > META-INF/LICENSE-OPENXR.txt
    python3 - <<'PYZIP'
from re import fullmatch
from shutil import copyfileobj
from zipfile import ZipFile, ZIP_STORED
from pathlib import Path

replacements = (
    "AndroidManifest.xml",
    "lib/arm64-v8a/libopenxr_loader.so",
    "META-INF/LICENSE-OPENXR.txt",
)
with ZipFile("game.apk") as original, ZipFile("quest.apk", "w") as quest:
    for entry in original.infolist():
        if entry.filename in replacements:
            continue
        with original.open(entry) as source, quest.open(entry, "w") as destination:
            copyfileobj(source, destination, 1024 * 1024)
    dex_count = 1
    for name in original.namelist():
        dex = fullmatch(r"classes([0-9]+)\.dex", name)
        if dex:
            dex_count = max(dex_count, int(dex[1]))
    quest.write("updater-dex/classes.dex", f"classes{dex_count + 1}.dex", compress_type=ZIP_STORED)
    for path in replacements:
        quest.write(Path(path), path, compress_type=ZIP_STORED)
PYZIP
)

"$build_tools/zipalign" -P 16 -f 4 "$stage/quest.apk" "$stage/aligned.apk"
"$build_tools/apksigner" sign --ks "$debug_key" --ks-key-alias androiddebugkey \
    --ks-pass pass:android --key-pass pass:android --v2-signing-enabled true --v4-signing-enabled false \
    --out "$stage/signed.apk" "$stage/aligned.apk"
fingerprint="$("$build_tools/apksigner" verify --print-certs "$stage/signed.apk" | awk '/^Signer #1 certificate SHA-256 digest:/ { print $NF }')"
[[ "$fingerprint" == 1c8b08dbbde536c066961b2e2f31e65a9d0996d66464dacaddedd3fbf7c2901c ]] || {
    echo "Signing certificate differs from existing releases." >&2
    exit 1
}
"$build_tools/zipalign" -c -P 16 4 "$stage/signed.apk"
mkdir -p "$(dirname "$output")"
mv "$stage/signed.apk" "$output"

