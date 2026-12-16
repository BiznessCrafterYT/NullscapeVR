# VR Baseplate

A Godot 4.7.2 OpenXR prototype for Meta Quest with tracked Touch controllers.

Lower either controller until its colored hand touches the grid. Sweep your
hand backward to move forward, or sweep sideways to move in the opposite
direction. Lift your hand to coast briefly. No buttons are required. The
intermission baseplate is 20 by 20 meters and uses the same arm locomotion
as the levels. Falling off it puts you back in the center.

Use a clear play space and set the headset's floor height before testing.
Stand upright when launching in VR. The first tracked standing height sets
the capsule just above the floor. The colored hands use the port's spherical
collision followers. The Quest rig uses KinexDev's player_container scene and
player.gd at commit a8dc777eadbd06fd86d688eb99a9b2c676d82b13, based on
Another Axiom's GorillaLocomotion. Both MIT notices are in gorilla/.
Godot 4.7.2 supplies Jolt. The game steps the upstream solver once per physics
tick and clears its hand and velocity history on teleport.
Hold both hands above your head to halve horizontal momentum each second.
Open project.godot in Godot for a desktop scene preview.

## Build and sideload

Install the matching Godot export templates, Android SDK Platform 36,
Build-Tools 36.0.0, and Android SDK Platform-Tools. The Bash script uses
Java with keytool, curl, zip, unzip, and sha256sum. Set the JDK and Android SDK locations in Godot's Editor Settings
under Export → Android. Set ANDROID_SDK_ROOT to the same SDK directory.
The build script exports the Godot game, adds the official Khronos OpenXR
loader and Quest manifest, then aligns, signs, and verifies the ARM64 debug
APK. Every release uses the filename `NullscapeVR-Quest.apk`. Increment the version code
in the Quest manifest and Godot export preset for each release. Keep the
package ID and debug signing key so the APK updates the installed app.
Set VR_DEBUG_KEYSTORE to the existing dedicated debug keystore.

Run this from the project folder with Bash.

```sh
./build-apk.sh
adb install -r ../NullscapeVR-Quest.apk
```

Use a Quest with developer mode enabled for sideloading. Open VR Baseplate
from Unknown Sources.

## Intermission and levels

During intermission, touch or step on a floor button. The desktop preview
has matching clickable buttons. Enemy drafts occur on level 1 and even levels.
Enemy picks stack for the run, with up to four Bells and four Marts. Enemy
rerolls start at two and gain one on each multiple of five. Regular curses
appear on even levels, with three initial rerolls and one more on each
multiple of seven. Greater Curses replace regular curses when scheduled.
They appear on levels 10, 20, 25, 30, and every fifth level after that, without
rerolls. Upgrade shops appear on levels ending in 0, 3, 5, or 8 and take
Golden Gihs. Free shop rerolls draw from the remaining offers in the rotation.
The level starts when selections are complete. Levels without selections skip intermission.

Level 1 rolls five to seven route tiles and at least 45 Gihs. Only a seven-tile
opening can include a tile without Gihs. Later levels add two tiles before
multiplying by 1.1 and rounding up. A five-tile opening adds three instead
for levels 2 and 3, and a six-tile opening adds three for level 2 only.
Later layouts give Gihs to 70–90% of route tiles, rounded inward.

Chunks are 22.5 feet wide and deep and 7.5 feet tall. Route connections
are 13.5 feet wide. Pickup trails have three times the original count, spaced along each
route. The gap has a compact group centered on the landing line. Wallhop
is twice as tall as in v0.7.0. In addition to straight paths, L bends, jumps, and wall climbs,
the generator can place short and long ramps in both directions, a hallway
with extra Gihs on its roof. Push down and back on the floor to launch
across gaps. Plant a hand against a wall and
pull down to climb.

Collect every regular Gih to open the yellow Beacon on the raised spawn
platform. The Beacon is 4 × 100 × 4 feet, with its base on the platform.
Tracked hands pull nearby Gihs off-center. The collection_radius multiplier
starts at 1.0, giving a pull radius of 1.1 times the Gih cube edge.
The pull fades in between 1.5 times that radius and its edge.
Opening it respawns all Gihs in place as Golden Gihs. Collect any you want,
then enter the Beacon to return to intermission. Crossing 20 chunks
(150 feet) below the bottom of the lowest generated geometry ends the
run, plays the death cue, and returns you to intermission with Level 1 queued. This clears Gih
progress and the Golden Gih balance and restores the multiplier to 1×.

Both wrists show regular Gih progress in the level and the Golden Gih
balance and multiplier throughout the run. The multiplier starts at 1×.
Golden Gihs carry across levels within a run. Intermission systems can call
`spend_golden_gihs(cost)` to debit the shared balance.

## Music

The six intermission themes advance every three upcoming levels. Theme 6
starts at Level 16 and stays in rotation by itself. Level music draws from
three shuffled playlists for Levels 1–15, 16–30, and 31 onward. Each
selected track loops until the next intermission or level begins.

## Bell

Bell appears 1.25 horizontal chunks ahead in the player's direction of travel,
or facing direction when stationary. Black smoke marks the
destination for 1.25 seconds. Bell is then active for 13.35 seconds.

Touching an active Bell rings it, collects gifts touching its hitbox, and
adds seven vertical chunks per second to the player's current upward velocity.
The hidden tuning count falls by one every ten seconds. The third ring
makes the player overtuned for twenty seconds. Touching Bell again during
that window ends the run. The overtuned loop and clear cue play for the
player even if Bell moves away.
