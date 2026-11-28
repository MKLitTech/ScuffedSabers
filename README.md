# Scuffed Sabers for Meta Quest (Godot version)

*(plz dont sue beat saber)*

This is the real Quest app version of Scuffed Sabers. It is built with the Godot game engine and OpenXR, so it opens like any other Quest app and drops you straight into the main menu. No browser, no extra button to press. You play with the Quest's own controllers.

The original version (phones as headset and controllers, plus a PC or Quest browser mode) is a separate project made of web pages. This one is the native rewrite, and it is an early alpha.

> Not affiliated with or endorsed by Beat Saber or Beat Games. This is a fan project and uses none of their assets.

**Built with AI.** Most of the code was written with Claude Sonnet 5.5 (Medium) from Anthropic, through a long conversation where I described what I wanted, tested it, and asked for changes.

## Table of contents

- [Where this stands](#where-this-stands)
- [What works](#what-works)
- [Get the APK](#get-the-apk)
- [Install it on your Quest](#install-it-on-your-quest)
- [How to play](#how-to-play)
- [Adding your own songs](#adding-your-own-songs)
- [Building it on your own computer](#building-it-on-your-own-computer)
- [Tests](#tests)
- [If the build fails](#if-the-build-fails)
- [What is not done yet](#what-is-not-done-yet)
- [Project layout](#project-layout)
- [Using my code](#using-my-code)
- [A note for Beat Saber and Beat Games](#a-note-for-beat-saber-and-beat-games)

## Where this stands

The game logic, menus, scoring, arrows, modes and the demo song are tested inside the Godot engine with simulated controllers (about 55 automated checks, including a full play-through of the demo song). What has **not** been tested yet is the APK build itself and the game on a real headset. So treat the first build as a test build, and expect a round or two of fixes.

## What works

- Opens straight into VR on the main menu
- Floating menu you point at with a controller and click with the trigger
- Block height slider with a preview, saved between sessions
- Four difficulties: Easy, Normal, Hard, Expert
- Blocks with arrows, cut in the direction the arrow points (about 60 degrees of leeway). Wrong color or wrong direction is a bad cut
- Health bar, score, combo, multiplier and accuracy on a scoreboard above the track
- Three toggles: loop the song until you lose, no fail, and no arrows
- A lightshow that reacts to the music
- Vibration when you hit a block, and the game pauses itself if you open the system menu
- Solo mode if only one controller is awake
- Demo song **The Unknown**, made by MKLitTech, with its own map for every difficulty
- Quest 1, 2, Pro, 3 and 3S (the Quest 1 gets lighter lighting)

## Get the APK

You do not need to install anything on your computer. GitHub builds it for you:

1. Put this folder in a GitHub repository (the folder with `project.godot` at the top).
2. Open the **Actions** tab, pick **Build Quest APK**, and press **Run workflow**.
3. Wait about 10 to 20 minutes. When it finishes, open the run and download **scuffed-sabers-quest-apk** from the Artifacts list. Unzip it to get `scuffed-sabers.apk`.

The first run is the one most likely to need a fix. See [If the build fails](#if-the-build-fails).

## Install it on your Quest

1. Turn on Developer Mode: in the Meta Horizon phone app go to Menu, Devices, your headset, Headset Settings, Developer Mode. Restart the headset afterwards.
2. Install SideQuest on your computer from [sidequestvr.com](https://sidequestvr.com/setup-howto).
3. Plug the headset in with a USB-C cable and tap **Allow** (tick "Always allow") for USB debugging inside the headset.
4. Drag `scuffed-sabers.apk` onto the SideQuest window.
5. In the headset open the App Library, use the filter at the top right, choose **Unknown Sources**, and open **Scuffed Sabers**.

If you installed the earlier web-wrapper APK, this one is a separate app (a different package name), so they can sit side by side.

## How to play

| Action | How |
|---|---|
| Click in menus | Point the saber at a button and pull the trigger |
| Hit a block | Swing through it with the matching color (red is left, blue is right), in the direction of the arrow |
| Pause or resume | Press A, B, X or Y |
| Recenter | Hold a grip button for 1 second. It also recenters when a song starts, so stand where you want to play |

The flow is START, set your block height, then pick a difficulty and a song. The MODES button on the song list has the three toggles. Health starts at 60% and hits fill it back up. At zero the song ends.

## Adding your own songs

On-headset song adding (picking a file from the headset's storage and building the map there) is not in this version yet. For now it takes a few steps:

1. On a computer, make the map with the web version of Scuffed Sabers: open its `/songs` page and drop in your song. It saves two files, `<name>.json` (the map) and the audio.
2. The headset can play **mp3** and **ogg**. If your audio is something else (m4a, wav, flac), convert it to **ogg** first, and open the `.json` file and change the `"ext"` value to `"ogg"` (or `"mp3"`). Ogg is best because it has no start delay, so the blocks stay lined up with the music.
3. Copy the `.json` and the audio file into this folder on the headset (SideQuest's file manager or `adb push` will do it):

   `Android/data/com.mklittech.scuffedsabers.vr/files/songs/`

4. Open the song list in the game and your song is there.

## Building it on your own computer

If you would rather not use GitHub:

1. Install **Godot 4.6.3** (the standard version, not the .NET one) from [godotengine.org](https://godotengine.org/download/archive/4.6.3-stable/).
2. In Godot: Editor, Manage Export Templates, Download and Install.
3. Install **Android Studio** (it brings the Android SDK) and **JDK 17**. In the SDK Manager install Build-Tools 36.1.0, Platform 36 and NDK 29.0.14206865.
4. In Godot: Editor Settings, Export, Android: set the Android SDK path and the Java SDK path, and point the debug keystore at one (Android Studio can make one, or use `keytool`).
5. Open this project. Then Project, Install Android Build Template.
6. Project, Export, pick **Meta Quest**, and press **Export Project**. Or plug the headset in and use the one-click deploy button at the top of the editor.

The Quest plugin (Godot OpenXR Vendors 5.2.0) is already included in `addons/`.

## Tests

`run_tests.sh` runs the automated checks (needs Godot 4.6.3 available as `godot`). They cover the game rules, that every script compiles, and a full headless play-through: menus through the pointer, the demo song, hits, bad cuts, pause, failing, no fail, loop, no arrows and solo mode.

## If the build fails

The Android part of the build is the least tested piece, because it needs Google's tools. If the Actions run goes red, open the failed step and look at the last lines. The usual suspects:

- **A version mismatch in the Android SDK or NDK.** The workflow uses the versions Godot 4.6.3 asks for (build tools 36.1.0, Android 36, NDK 29.0.14206865). If Godot complains about a different version, change it in `.github/workflows/build-quest.yml`.
- **The Quest settings in the export preset.** In Godot, open Project, Export, **Meta Quest**, and check that Use Gradle Build is on, XR Mode is OpenXR, and the Meta plugin and Quest support options are ticked. Save, and commit the new `export_presets.cfg`.
- **A Gradle error.** Copy the error text. It usually names exactly what is missing.

## What is not done yet

- Picking songs from the headset's files, and building their maps on the headset (a native file picker and a map builder are the next big pieces)
- Phone controllers and the PC / big screen modes (those stay in the web version)
- Hand tracking (controllers only)
- Anything beyond the demo song being bundled

## Project layout

| Path | What it is |
|---|---|
| `scripts/chart.gd` | Game rules: arrows, hit tests, scoring, difficulty settings |
| `scripts/game.gd` | One play session: blocks, timing with the music, judging, health, loop |
| `scripts/main.gd` | Sets up VR and connects the menu to the game |
| `scripts/menu.gd` | The floating menu (normal Godot UI shown on a panel, driven by the pointer) |
| `scripts/hands.gd` | Controllers: tracking, sabers, buttons, vibration |
| `scripts/blocks.gd` | The rounded blocks and their arrows |
| `scripts/hud.gd`, `scripts/lights.gd` | Scoreboard and lightshow |
| `scripts/library.gd`, `scripts/settings.gd` | Finding songs, saved choices |
| `songs/` | The bundled demo song (audio plus its map in a `.songmap` file) |
| `addons/godotopenxrvendors/` | The Meta Quest plugin |
| `tests/` | Automated tests |

## Using my code

I'm fine with anyone using, copying or changing this code, as long as you credit me (MKLitTech). Keep the credit and the license with it. It is under the MIT license, which says the same thing in legal words. The Godot OpenXR Vendors plugin in `addons/` is not mine and keeps its own licenses (see the LICENSE files inside it, including Meta's for its loader).

## A note for Beat Saber and Beat Games

Scuffed Sabers is a small, free fan project made for fun and for learning. It is not affiliated with Beat Saber or Beat Games, and it doesn't use any of their code, music, art or other assets.

If you own Beat Saber, or speak for the people who do, and you want this project taken down, just contact me at **mklittechbusiness@outlook.com** and I will happily take it down. No hard feelings.
