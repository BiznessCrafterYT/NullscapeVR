# NullscapeVR for Steam Frame

Experimental native Linux ARM64 build. Requires Vulkan and a working OpenXR runtime.
This package is for standalone use on Steam Frame. It has no APK updater.

1. Extract the archive on the headset, keeping the whole folder together.
2. Add the executable `NullscapeVR.arm64` as a non-Steam game in Steam, or deploy the extracted folder using the SteamOS Devkit Client with `./NullscapeVR.arm64` as the start command.
3. Use the extracted folder as the working directory. Leave Proton compatibility off.
4. Launch with the SteamVR OpenXR runtime active. Raise both hands above your headset to calibrate.

If the executable permission was lost during transfer, run `chmod +x NullscapeVR.arm64` in the extracted directory.
To verify the files, run `sha256sum -c SHA256SUMS` there.
If a desktop preview appears, OpenXR did not initialize. Check the runtime and launch environment.
Controller mappings and performance still need testing on Steam Frame.

## Building from source

Install Godot 4.7.2 with the Linux ARM64 export template, GNU tar, sed, coreutils and binutils.
Run `bash scripts/build-steam-frame.sh 0.18.179` from the repository root, using your source version.
The package is written to `dist/NullscapeVR-SteamFrame-arm64.tar.gz`.
