# NullscapeVR development

- An update request includes modifying the Godot project, validating the change, committing it, and pushing or merging it to main.
- Every game update on main builds Quest and native Steam Frame together. Verify the workflow and both assets on the same stable GitHub release before reporting success. Keep the names `NullscapeVR.apk` and `NullscapeVR-SteamFrame-arm64.tar.gz` and preserve the Steam Frame launcher and slot layout.
- Keep the Android package ID `com.biz.vrbaseplate` and the existing signing certificate. Keep signing material in GitHub Actions secrets.
- Keep the updater pointed at this repository's latest stable GitHub Release. Use the packaged project version for comparisons.
- Report any blocked push, build, or release separately from completed local changes.
