# NullscapeVR multiplayer preview

The same Godot project and protocol run on Quest and Steam Frame. Solo is the default. No login or lobby is started on launch.

## Local play

Before Begin Game, turn around. Use the left stick and right A. Choose **Host Wi-Fi** on one headset and **Find Wi-Fi** on the others. Select the room on the same trusted local network. Client isolation or blocked UDP broadcasts can prevent discovery. Ports 42872 and 42873 are local only. Do not expose them to the internet. Local play uses ENet, with no authentication service. Play with trusted peers.

The host sets **Host Altars** before starting. Otherwise, with three or more living players, tap X for Yes or hold X for 1.5 seconds for No. The right wrist shows the counts. With Host Altars enabled only the host's ballot counts. The host alone operates the shared shop. The lobby menu remains behind the pre-game spawn.

## Enabling EOS

The default release without configuration supports Solo and LAN. For online builds:

1. In the [Epic Developer Portal](https://dev.epicgames.com/portal/), create a product, sandbox, and deployment shared by both platforms. Create a client for an untrusted game with only the necessary Connect, Lobbies and P2P permissions. Enable Device ID login and make sure both testers have access to this deployment. Confirm SDK redistribution terms before publishing.
2. In the repository Actions secrets, set **NULLSCAPE_EOS_CONFIG** to a JSON object with string fields `product_id`, `sandbox_id`, `deployment_id`, `client_id` and `client_secret`. Use only a game-client credential intended for distribution. The SDK must receive these values on-device, so they can be recovered from an exported game. Never supply a trusted server credential, developer account token or signing key. Do not add these values to the repository.
3. Run the existing Quest and Steam Frame release workflow. It stages digest-pinned [EOSG 3.0.0](https://github.com/3ddelano/epic-online-services-godot/releases/tag/3.0.0) in the disposable runner, configures autoloads, includes the Linux ARM64 SDK in the Steam slot and uses the Android AAR and Gradle for Quest. The existing updater, installer, package identity and signing path remain in use. Avoid running the staging script in a checkout you intend to commit.
4. Test **Host public** and **Find public**, then **Host code room** and **Enter code**. Change each digit with left/right and confirm with A. Code rooms are unlisted in normal searches and check a code proof during handshake. They use an advertised EOS bucket derived from the code, so they do not provide invite-only EOS membership. Device IDs are per installation. No manual IP or router configuration is part of the EOS flow.
5. Verify a real Quest and Steam Frame pair across different networks. Repeat with restrictive NAT, loss of the current host, and interrupted Internet. Verify package installation, same-certificate update, and controller feedback before treating the EOS build as production-ready.

## Implementation boundaries

The transport associates input with its connection and checks protocol version on every packet. The host applies pickups from peer poses using the game's Gih collision logic. It replicates checkpoints and the stage, economy, level seed, tile warnings, selected equipment, votes and enemy leases. Head and hand poses and continuous enemy updates are sent separately from physics. Pose and lease sanity checks are limited. This is not cheat-proof.

Baby and Voidbound Baby transfer at idle completion. Mart and Water Planet chasers use two-second steering boundaries outside dance, with host-side merges. The host checks Baby and Mart contacts against peer probes and sends sequenced hits to the affected device for shield and hand responses. Other enemy types still use local behavior, with some host position corrections. Client-specific attacks, projectiles, late joins, dynamic spawns, player damage, individual statuses, all Altar side effects, and checkpoint recovery for those systems are incomplete. Spectating and reviving are partial. Migration shows a temporary intermission and retains the current level in memory. It cannot restore a run after every participant leaves. The performance ranking uses rolling FPS and engine timings with a two-second low threshold and four-second recovery. Lobby-owner promotion and connection recovery require live EOS tests.

## Test

Use Godot 4.7.2 from the repository root.

~~~sh
godot --headless --xr-mode off --path vr-baseplate --import
timeout 45 godot --headless --xr-mode off --path vr-baseplate -s ../scripts/tests/multiplayer.gd
timeout 45 godot --headless --xr-mode off --path vr-baseplate -s ../scripts/tests/migration.gd
timeout 45 godot --headless --xr-mode off --path vr-baseplate -s ../scripts/tests/migration.gd -- --vote
~~~

Check the log for assertion or script errors as well as exit status. The test runs three local ENet peers in one headless process. It does not exercise real controllers, internet relay, or ARM hardware.
