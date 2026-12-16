#!/usr/bin/env bash
set -euo pipefail
archive="$(realpath "$1")"
version="$2"
size="$(stat -c %s "$archive")"
digest="sha256:$(sha256sum < "$archive" | cut -d' ' -f1)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
tar -xzf "$archive" -C "$work"
cd "$work/NullscapeVR-SteamFrame-arm64"
test -x NullscapeVR.sh
test -x slot-a/NullscapeVR.arm64
test "$(cat slot-a/VERSION)" = "$version-frame"
install() { bash slot-a/install-update.sh "$archive" "$size" "$1" "$2"; }
# Same or older versions and corrupt downloads must leave the active slot intact.
if install "$digest" "$version"; then exit 1; else test "$?" = 13; fi
echo 0.0.0-frame >slot-a/VERSION
if install "sha256:$(printf '%064d' 0)" "$version"; then exit 1; else test "$?" = 12; fi
test "$(cat active)" = slot-a
install "$digest" "$version"
test "$(cat active)" = slot-b
test -x slot-b/NullscapeVR.arm64
test "$(cat slot-b/VERSION)" = "$version-frame"
test "$(cat slot-a/VERSION)" = 0.0.0-frame
# Simulate the game's restart request on a non-ARM runner.
printf '#!/bin/bash\necho slot-a > active\nexit 42\n' >slot-b/NullscapeVR.arm64
printf '#!/bin/bash\necho "$1" > restarted\n' >slot-a/NullscapeVR.arm64
./NullscapeVR.sh keep-arguments
test "$(cat restarted)" = keep-arguments
