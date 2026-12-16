# NullscapeVR for Steam Frame

Experimental native Linux ARM64 build for SteamOS with Vulkan and OpenXR.

## Install once

Download `NullscapeVR-SteamFrame-arm64.tar.gz` from [the latest release](https://github.com/BiznessCrafterYT/NullscapeVR/releases/latest).
Extract the full archive to a new writable directory on the headset, preserving permissions.
If upgrading from 0.18.179-frame, keep the old folder separate. The game uses the same player settings.

Add **NullscapeVR.sh** as a non-Steam game or set the SteamOS Devkit Client start command to
`./NullscapeVR.sh`. Set the working directory to the extracted folder, leave Proton off and
launch with SteamVR OpenXR active. Raise both hands above your headset to calibrate.
If necessary, run `chmod +x NullscapeVR.sh slot-a/NullscapeVR.arm64` from the extracted folder.

## Updating

On startup use the left stick to select Proceed or Do not, then press A.
Keep the headset awake. Allow space for the download and a second unpacked copy.
After checking the GitHub archive size, SHA-256 digest, version, architecture and packaged
file checksums, the launcher switches builds and reopens the game. Use the launcher for
every start. Launching a binary inside a slot directly bypasses automatic restart.
Updates use standard Linux tools including Bash, GNU tar, gzip, flock and coreutils.

For rollback, close the game, check which slot is listed in the file `active`, then
replace its contents with the other slot name (`slot-a` or `slot-b`) if that slot contains
a previous installation. To check a slot, run `sha256sum -c SHA256SUMS` inside it.
Do not store personal files inside slots. Updates replace the inactive slot.

## Building from source

Install Godot 4.7.2 with its Linux ARM64 release template, GNU tar, sed, coreutils and binutils.
Run `bash scripts/build-steam-frame.sh 0.18.180` using your source version.
GitHub Actions publishes this archive alongside the signed APK under the same stable release.
