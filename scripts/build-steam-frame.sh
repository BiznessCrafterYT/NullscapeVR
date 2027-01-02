#!/usr/bin/env bash
# Requires Godot 4.7.2 and its official Linux ARM64 release template.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
version="${1:?Pass the source release version, e.g. 0.18.179}"
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || exit 2
editor="${GODOT_BIN:-godot}"
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
# Existing installers extract this exact directory. Only the archive name changes.
name=NullscapeVR-SteamFrame-arm64
archive=NullscapeVR-Steam.tar.gz
bundle="$stage/$name"
out="$bundle/slot-a"
mkdir -p "$out" "$stage/game" "$root/dist"
# Stage separately so generating this build never changes Quest version fields.
tar -C "$root/vr-baseplate" --exclude=.godot --exclude=android-updater -cf - . | tar -C "$stage/game" -xf -
if [[ -n "${NULLSCAPE_EOS_OVERLAY:-}" ]]; then
    cp -a "$NULLSCAPE_EOS_OVERLAY/." "$stage/game/"
    test -s "$stage/game/online/eos_bridge.gd"
fi
sed -i -e 's/^config\/name=.*/config\/name="NullscapeVR"/' \
  -e "s/^config\\/version=.*/config\\/version=\\\"$version-frame\\\"/" "$stage/game/project.godot"
"$editor" --headless --xr-mode off --path "$stage/game" --import
# Reuse the imported staging tree for regression tests instead of importing
# the entire un-staged project a second time.
for test in updates credits ice_motion hunger diver; do
    timeout 45 "$editor" --headless --xr-mode off --path "$stage/game" -s "$root/scripts/tests/$test.gd"
done
if [[ -n "${NULLSCAPE_EOS_OVERLAY:-}" ]]; then
    timeout 45 "$editor" --headless --xr-mode off --path "$stage/game" -s "$root/scripts/tests/eos_export.gd"
fi
"$editor" --headless --xr-mode off --path "$stage/game" --export-release "Steam Frame" "$out/NullscapeVR.arm64"
chmod +x "$out/NullscapeVR.arm64"
LC_ALL=C readelf -h "$out/NullscapeVR.arm64" | grep -E 'Machine: +AArch64'
test -s "$out/NullscapeVR.pck"
cp "$root"/vr-baseplate/gorilla/LICENSE-*.txt "$out/"
cp "$root/steam-frame/"{README.md,NullscapeVR.sh} "$bundle/"
cp "$root/steam-frame/install-update.sh" "$out/"
chmod +x "$bundle/NullscapeVR.sh" "$out/install-update.sh"
echo slot-a > "$bundle/active"
echo "$version-frame" > "$out/VERSION"
(cd "$out"
 shopt -s nullglob
 if [[ -f "$stage/game/online/eos_bridge.gd" ]]; then
   test -s libEOSSDK-LinuxArm64-Shipping.so
   test -s libeosg.linux.template_release.arm64.so
 fi
 sha256sum NullscapeVR.arm64 NullscapeVR.pck install-update.sh *.so > SHA256SUMS)
(cd "$stage" && tar -czf "$archive" "$name")
mv "$stage/$archive" "$root/dist/"

