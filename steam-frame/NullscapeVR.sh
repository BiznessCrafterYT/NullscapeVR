#!/usr/bin/env bash
# A stable Steam shortcut. Keep this entry point alive across game restarts.
set -euo pipefail
cd -- "$(dirname -- "$(realpath -- "$0")")"
while true; do
    slot="$(cat active)"
    [[ "$slot" == slot-a || "$slot" == slot-b ]] || exit 1
    result=0
    "$PWD/$slot/NullscapeVR.arm64" "$@" || result=$?
    if [[ $result != 42 || "$(cat active)" == "$slot" ]]; then
        exit "$result"
    fi
done
