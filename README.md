# Breakfall • Port Meridian

**[Play Breakfall in your browser](https://greysonmarker.github.io/Breakfall/)** · Click inside the game to capture the mouse. Press Esc to pause and click to resume. Use a keyboard and mouse or trackpad.


An original third-person destruction sandbox. This is an early playable prototype for the M4 MacBook Air with 16 GB of unified memory. All buildings, the hero, sound effects, and the city are generated locally. No network connection is needed to play.

## Launch

Import project.godot in Godot 4.7.2 standard and press F5. The macOS export preset targets Metal and uses an ad hoc signature. The standalone build has no Apple notarization. If macOS blocks it, the Godot project is the alternative.

## First flight

Start in the air. Aim at the building ahead and press E to carve out a small section. Hold W and Shift to accelerate through a wall. Rise above a roof and press X to slam down. Take out the bottom floor from several angles to bring down the tower. Reset with R.

| Input | Action |
|---|---|
| Mouse / trackpad | Look and aim |
| WASD | Move |
| Shift | Sprint or boost in flight |
| F | Switch between ground movement and flight |
| Space / C | Ascend / descend in flight |
| E / primary click | Focused impact |
| Q / secondary click | Heavy impact |
| X | Dive slam |
| B | Run the 16-second benchmark on a fresh district |
| R | Reset the district |
| Esc | Pause or resume and release or recapture the pointer |
| Command + Q | Quit the standalone app |

## Measuring the Mac

Press R, then B. The camera tracks three building collapses. The first two seconds are warm-up. Average frame rate measures throughput, while the 99th-percentile frame time reveals slow frames. Lower frame times are better. Compare the same window size after a cold start and after 15 minutes of play. A 60 FPS frame takes about 16.7 ms. The game caps its frame rate at 60 and adjusts 3D render scale under load. These are targets, not measured performance on Apple silicon.

## Scope

Six playable towers contain 360 structural sections. The distant skyline is scenery. Columns carry vertical loads and a floor can extend one bay beyond support. Detached sections fall on simplified trajectories, then split into rigid pieces. The last 320 pieces on Mac or 160 in the browser simulate collisions and can sleep. Static fragments remain until reset. Building damage lasts for the session. No save file, enemies, or missions yet.

## Checks

Run these from the project folder with Godot on the command path.

    godot --headless -- --test
    godot --headless --fixed-fps 60 -- --controls
    godot --headless --fixed-fps 60 -- --stress

The last check advances the scripted benchmark at a synthetic fixed step. Ignore the printed frame rate in that mode. Run B in the rendered game to measure hardware.

## License notices

The Godot Engine is distributed under the MIT license. See GODOT-LICENSE.txt and https://godotengine.org/license/ for engine and third-party credits.
