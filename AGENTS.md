# NullscapeVR development

- An update request includes modifying the Godot project, validating the change, committing it, and pushing or merging it to main.
- The Quest release workflow builds on main and publishes the single `NullscapeVR.apk`. Check the workflow result and verify the exact release asset before reporting success.
- Keep the Android package ID `com.biz.vrbaseplate` and the existing signing certificate. Keep signing material in GitHub Actions secrets.
- Keep the updater pointed at this repository's latest stable GitHub Release. Use the packaged project version for comparisons.
- Report any blocked push, build, or release separately from completed local changes.
