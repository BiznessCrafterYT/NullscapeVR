#!/usr/bin/env bash
# Never overwrite the executable or pack of the running game.
set -euo pipefail
umask 077
archive="$1"
size="$2"
digest="$3"
version="$4"
here="$(dirname -- "$(realpath -- "$0")")"
cd "$here/.."
[[ -w . && ! -L active && -f NullscapeVR.sh ]] || exit 10
exec 9>.install-lock
flock -n 9 || exit 11
current="$(cat active)"
[[ "$here" == "$PWD/$current" ]] || exit 11
case "$current" in
    slot-a) next=slot-b ;;
    slot-b) next=slot-a ;;
    *) exit 11 ;;
esac
[[ "$digest" =~ ^sha256:[0-9a-f]{64}$ && "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || exit 12
[[ "$(stat -c %s -- "$archive")" == "$size" ]] || exit 12
actual="$(sha256sum < "$archive")"
[[ "${actual%% *}" == "${digest#sha256:}" ]] || exit 12
[[ "$(printf '%s\n' "$(cat "$current/VERSION")" "$version-frame" | sort -V -u | tail -1)" == "$version-frame" &&
   "$(cat "$current/VERSION")" != "$version-frame" ]] || exit 13
stage="$(mktemp -d "$PWD/.install.XXXXXXXX")"
trap 'rm -rf -- "$stage"' EXIT
tar --no-same-owner -xzf "$archive" -C "$stage" NullscapeVR-SteamFrame-arm64/slot-a
app="$stage/NullscapeVR-SteamFrame-arm64/slot-a"
(
    cd "$app"
    [[ "$(cat VERSION)" == "$version-frame" ]] || exit 13
    for f in NullscapeVR.arm64 NullscapeVR.pck install-update.sh; do
        [[ -f "$f" && -s "$f" && ! -L "$f" ]] || exit 12
    done
    [[ "$(od -An -tx1 -N6 NullscapeVR.arm64 | tr -d ' ')" == 7f454c460201 ]] || exit 12
    [[ "$(od -An -tx1 -j18 -N2 NullscapeVR.arm64 | tr -d ' ')" == b700 ]] || exit 12
    sha256sum --check --strict SHA256SUMS || exit 12
    chmod u+x NullscapeVR.arm64 install-update.sh
)
# Only retire a previous installation we recognize.
if [[ -e "$next" || -L "$next" ]]; then
    [[ ! -L "$next" && -f "$next/install-update.sh" && -f "$next/VERSION" ]] || exit 10
    mv -T "$next" "$stage/retired"
fi
mv -T "$app" "$next"
printf '%s\n' "$next" > "$stage/active"
mv -Tf "$stage/active" active
