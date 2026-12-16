#!/usr/bin/env bash
# Requires Godot 4.7.2 and its official Linux ARM64 release template.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
version="${1:?Pass the source release version, e.g. 0.18.179}"
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || exit 2
editor="${GODOT_BIN:-godot}"
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
name=NullscapeVR-SteamFrame-arm64
out="$stage/$name"
mkdir -p "$out" "$stage/game" "$root/dist"
# Stage separately so generating this build never changes Quest version fields.
tar -C "$root/vr-baseplate" --exclude=.godot --exclude=android-updater -cf - . | tar -C "$stage/game" -xf -
sed -i -e 's/^config\/name=.*/config\/name="NullscapeVR"/' \
  -e "s/^config\\/version=.*/config\\/version=\\\"$version-frame\\\"/" "$stage/game/project.godot"
"$editor" --headless --xr-mode off --path "$stage/game" --import
"$editor" --headless --xr-mode off --path "$stage/game" --export-release "Steam Frame" "$out/NullscapeVR.arm64"
chmod +x "$out/NullscapeVR.arm64"
LC_ALL=C readelf -h "$out/NullscapeVR.arm64" | grep -E 'Machine: +AArch64'
test -s "$out/NullscapeVR.pck"
cp "$root"/vr-baseplate/gorilla/LICENSE-*.txt "$out/"
cp "$root/steam-frame/README.md" "$out/"
echo "$version-frame" > "$out/VERSION"
(cd "$out" && sha256sum NullscapeVR.arm64 NullscapeVR.pck > SHA256SUMS)
(cd "$stage" && tar -czf "$name.tar.gz" "$name")
mv "$stage/$name.tar.gz" "$root/dist/"
