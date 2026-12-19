# Tearwell for Android (Godot)

This repository holds two Godot projects for **Tearwell**:

| Folder | What it is |
| --- | --- |
| top level (`project.godot`, `main.tscn`, `main.gd`, `addons/`, `android-plugin/`) | The Android app that wraps the original web game. The GitHub build makes this APK. It works now. |
| `godot_project/` | The **full Godot remake** written in GDScript: heroes, dungeons, combat, enemies, bosses, saves. First playable version. See `godot_project/README.md`. |

## Start a new APK build of the wrapper app (no PC needed)

1. Open the repository on GitHub.
2. Tap **Actions**.
3. Tap **Build Android APK** on the left.
4. Tap **Run workflow** on the right. Keep branch **main**. Tap the green
   **Run workflow** button.
5. Wait about 10 minutes. Open the finished run (green tick).
6. Scroll to **Artifacts** and tap **Tearwell-debug-apk** to download it.
7. Unzip the download. Inside is `Tearwell-debug.apk`.

The build also starts by itself on every push to `main`.

To install: copy the APK to your phone, tap it, and allow "Install unknown
apps" when Android asks. The debug APK is large (about 165 MB). A release build
is much smaller (ask an AI assistant to add a release job with your own signing
key, kept as GitHub secrets; never commit the key).

## The wrapper app: what it adds to the web page

- **Offline.** No internet needed.
- **No browser.** No address bar, no tabs. Full screen, locked to landscape,
  screen stays awake.
- **No Base44 extras.** Demo banner, analytics, consent and tracking scripts
  are removed.
- **Sound** can start when the game wants it.
- **Vibration** works (VIBRATE permission added).
- **Back button:** pauses/resumes during a run; closes the app on menus. You
  do not lose a run by touching Back.
- **Saves** stay in the app's private storage.
- **New app icon** (a tear falling into a golden well).

## How the wrapper build works

Two things are made fresh on each build, so the repository stays small:

- `tools/prepare_game.py` downloads the game HTML from the web page
  (`/api/game-download`), removes the Base44 scripts, meta tags and favicon,
  adds small phone styles, and writes `game/tearwell_game.html`. The game code
  is not changed.
- `tools/make_icons.sh` turns the vector icons in `art-src/` into the PNG icons.

Then GitHub builds the APK. If the web page moves, change `SOURCE_URL` in
`tools/prepare_game.py`. When a new game version is online, start a new build.

## Tested and not tested (wrapper)

Tested: the debug APK builds and is signed; it contains the game file, the
WebView plugin, the icon, the VIBRATE permission and the landscape setting;
the game scripts are byte-identical to the original download.

Not tested: running the APK on a real phone. Check sound, saves and the Back
button on your device.

## The Godot remake (`godot_project/`)

A real remake in GDScript: title screen, hero select, 8 heroes with the
original stats, 3 floors with their themes, procedural rooms, 8 enemy types,
3 bosses, melee and bow combat, dash, pickups, doors, portals, unlocks and a
save file. All drawn in code, no image files.

Get the remake APK: **Actions** -> **Build Remake APK** -> **Run workflow**,
then download **Tearwell-remake-debug-apk** from the finished run. The app is
named "Tearwell Remake" on the phone. The build runs by itself on every push
that changes `godot_project/`.

What is not in the remake yet: relics and item synergies, sound and music,
shops and special rooms, more boss attacks, and detailed hero sprites.
Details are in `godot_project/README.md`.

Tests: `godot --headless --path godot_project -s res://tests/smoke.gd`
(42 checks) and `... -s res://tests/draw_check.gd`.

## Project layout

| Path | What it is |
| --- | --- |
| `project.godot` | Wrapper app settings |
| `main.tscn`, `main.gd` | Wrapper loading screen; opens the game view |
| `addons/tearwell_bridge/` | Godot addon + prebuilt Android plugin |
| `android-plugin/` | Source of the plugin (`TearwellBridge.java`) |
| `art-src/*.svg` | App icon source |
| `tools/` | Game download script and icon script |
| `export_presets.cfg` | Android export settings for the wrapper |
| `.github/workflows/android.yml` | Cloud APK build (wrapper) |
| `.github/workflows/remake-android.yml` | Cloud APK build (remake) |
| `godot_project/` | The full Godot remake (own `project.godot`, scripts, tests) |
| `godot_project/export_presets.cfg` | Remake Android export settings |

## Changing details

- **App name:** `project.godot` -> `application/config/name`, and
  `export_presets.cfg` -> `package/name`.
- **App ID:** `export_presets.cfg` -> `package/unique_name`. Change it before
  publishing anywhere.
- **Version:** `version/name` and `version/code` in `export_presets.cfg`.

## Rebuilding the Android plugin

Only needed if you edit `TearwellBridge.java`. Needs JDK 17 and Android SDK 35:

```sh
cd android-plugin
gradle wrapper --gradle-version 8.11.1   # first time only
./gradlew :plugin:assemble
```

New AAR files are copied into `addons/tearwell_bridge/bin/`.

## Credits

- Game: Tearwell (yours).
- Shell: Godot Engine 4.5.2 (MIT licence).
- Plugin: written for this project, no third-party Android plugin.
