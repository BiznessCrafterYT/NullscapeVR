# Quest release setup

The repository starts with the v0.18.29 source baseline and Android version code 124.
GitHub Actions builds the next version after a project push to main. It serializes
release jobs and allocates the next patch number from the latest published release.
The same version is embedded in the APK's Android manifest and in the Godot
project settings used by the updater.

## One-time setup

1. Connect GitHub to a Codex environment and select only BiznessCrafterYT/NullscapeVR.
   Use that repo-backed environment for future updates. Merge the resulting
   changes to main if the environment opens a pull request.
2. For the initial bulk source push, use GitHub CLI on a trusted machine.
   Authenticate with `gh auth login --web --git-protocol https --scopes workflow`
   and run `gh auth setup-git`. The setup bundle contains a commit based on
   the repository's existing main branch. From a fresh clone:
   
   ```bash
   git fetch /absolute/path/NullscapeVR-release-setup.bundle main:refs/heads/release-setup
   git switch main
   git merge --ff-only release-setup
   git push origin main
   ```
   
   If main advanced, inspect the new commits and rebase release-setup on
   origin/main before merging. Avoid force-pushing.
3. Provision the existing NullscapeVR signing keystore via the repository's
   Actions secret named `NULLSCAPE_KEYSTORE_B64`. From a trusted terminal
   with the original keystore and authenticated GitHub CLI:
   
   ```bash
   base64 < /secure/path/to/original/debug.keystore | gh secret set NULLSCAPE_KEYSTORE_B64 --repo BiznessCrafterYT/NullscapeVR
   ```
   
   Use the original key. The build rejects a different certificate. Keep the
   key outside the working tree and out of chat, logs, commits, and release downloads.
4. If the first workflow was started before the secret was added, run
   **Build and publish Quest and Steam Frame** again from the Actions tab on main.
   Verify that the release is public and contains `NullscapeVR-Quest.apk` and `NullscapeVR-Steam.tar.gz`.

## Updaters

Quest verifies the APK and opens the Android installer. Steam Frame checks the archive and
switches slots through the launcher. Each selects its platform file from the latest stable release.
Version 0.18.181 also carries the previous filenames for migration. Older clients that miss
this release can install the current platform package manually.
