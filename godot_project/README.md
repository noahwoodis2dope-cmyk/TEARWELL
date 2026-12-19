# Tearwell - Godot remake

This folder is a new, separate Godot 4.5 project: a real remake of Tearwell
written in GDScript, not a web view wrapper. Every screen and every pixel is
drawn by Godot code. It uses no image files and no internet.

The older wrapper project sits at the top of the repository and still builds
the "web game in a Godot app" APK. This folder is the remake.

## What works now (first playable version)

- **Title screen, hero select, end screen.** All drawn in code.
- **8 heroes** from the web game: Mange, The Apostate, Marrow, Vesper,
  Gravewright, The Toothed, The Penitent, Hollow Saint. Same life, damage,
  speed, reach and weapon style as the original.
- **Hero unlocks:** Vesper at floor 2, Gravewright at 50 total kills,
  The Toothed at floor 3, The Penitent for winning a room near death,
  Hollow Saint for reaching floor 3 without picking up hearts.
- **3 floors** with the original names and colour themes:
  The Ossuary, The Drowned Vaults, The Cathedral of Teeth.
- **Procedural dungeon** of 10-13 rooms per floor: fight rooms, a rest room
  (heals 30%), a treasure room (relic: +20 max life), and a boss room.
- **8 enemy types** with the original stats: cultist, bones, hound, knight,
  acolyte (ranged), bowman (ranged), bloat, shade. Enemies get stronger
  each floor.
- **3 bosses**, one per floor: The Regent, The Mother, The Cardinal.
  They chase you and fire rings of bullets.
- **Combat:** melee arc swings for blade heroes, arrows for bow heroes,
  auto-aim to the nearest enemy, critical hits, knockback, dash with
  brief invulnerability, damage numbers, hit flashes, blood particles.
- **Drops:** Monster Ivory (currency) and hearts (heal 18). Pickups fly to you.
- **Doors** open when a room is cleared. The boss room opens a portal down.
- **Save file** (`user://tearwell_remake.json`): unlocked heroes, best floor,
  total kills, ivory, wins and the last hero picked.
- **Controls:** keyboard WASD/arrows, Space attack, Shift dash, Esc pause.
  Phone: left side of the screen is a move stick, buttons for ATK and DASH,
  small pause button top right.

## Not done yet (next steps)

- Relics and item synergies (the web game has many items: Whetstone, Ox Heart,
  Crow Feather and more).
- The skill/upgrade system and Monster Ivory spending between runs.
- Sound and music (the web game makes chiptune sounds with WebAudio).
- More room types: shop, altar, cursed rooms, secret rooms, events.
- Chests, the mimic, thief, and the other enemy and boss attacks.
- Hero visuals: the remake draws simple pixel figures; the web game has
  detailed animated sprites and poses.
- A test on a real phone.

## Get the remake APK from GitHub (no PC needed)

1. Open the repository on GitHub.
2. Tap **Actions**.
3. Tap **Build Remake APK** on the left.
4. Tap **Run workflow** on the right. Keep branch **main**. Tap the green
   **Run workflow** button.
5. Wait about 3 minutes. Open the finished run (green tick).
6. Scroll to **Artifacts** and tap **Tearwell-remake-debug-apk** to download it.
7. Unzip the download. Inside is `Tearwell-remake-debug.apk`.

The app is named **Tearwell Remake** on the phone, so it can sit next to the
old wrapper app. The build also starts by itself on every push that changes
something in `godot_project/`.

To install: copy the APK to your phone, tap it, and allow "Install unknown
apps" when Android asks. The debug APK is about 55 MB.

## Run and test it

Open `godot_project/project.godot` in Godot 4.5, or from a terminal:

```sh
godot --path godot_project                         # play in the editor window
godot --headless --path godot_project -s res://tests/smoke.gd       # 42 checks, plays a full run
godot --headless --path godot_project -s res://tests/draw_check.gd  # runs every screen and room
```

## Files

| Path | What it is |
| --- | --- |
| `project.godot` | Project settings (1280x720, landscape, GL Compatibility) |
| `main.tscn`, `scripts/main.gd` | App flow: title, hero select, end screen, save updates |
| `scripts/data.gd` | Heroes, enemies, floors, themes (numbers from the web game) |
| `scripts/world.gd` | Dungeon map generator |
| `scripts/game.gd` | One run: state, room flow, spawning, input, HUD state |
| `scripts/combat.gd` | Combat rules: attacks, dashing, enemy AI, bullets, pickups |
| `scripts/draw_world.gd` | Draws floor tiles, walls, doors, portal |
| `scripts/draw_actors.gd` | Draws hero, enemies, bullets, pickups, effects, HUD, pause |
| `scripts/save_data.gd` | Save file load/save |
| `tests/smoke.gd` | Headless test of a full run |
| `tests/draw_check.gd` | Headless test that runs the draw code in every screen |
| `icon.svg` | App icon (vector) |
| `export_presets.cfg` | Android export settings (app id `com.tearwell.remake`, name "Tearwell Remake") |

## How it was checked

- `tests/smoke.gd` passes 42 of 42 checks (repeated runs with random dungeons):
  combat, pickups, doors, rest and treasure rooms, all three bosses, portals,
  win and loss, unlocking, save file round trip, ranged combat.
- `tests/draw_check.gd` runs the real draw code for the title screen, hero
  select, every room type, the boss fight, the pause screen and the end
  screen with no script errors.

The Android build was tested on a Linux machine with Godot 4.5.2: it made a
55 MB debug APK, signed it, and the APK has the app id `com.tearwell.remake`,
the name "Tearwell Remake", the icon, and arm64-v8a and armeabi-v7a code.
The same steps run in the GitHub workflow `.github/workflows/remake-android.yml`.

Not checked: how it looks and feels on a real phone (no screen here). The APK
was not installed on a phone or emulator, and sound is not built yet.
