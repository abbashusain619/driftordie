# DriftOrDie v1.0

Portrait mobile neon arcade survival game built with **Godot 4** (`Mobile` renderer). Outrun escalating waves of homing missiles, drift around infinite procedural hazard pillars, bait missiles into crashing into each other or obstacles for combo multipliers, and grab Shield, EMP, and Boost pickups.

## Controls

- **Mobile (selectable in Main Menu & Settings):**
  - **Touch Left / Right:** Hold the left or right side of the screen to drift-steer.
  - **360° Analog Stick:** Drag the bottom-center neon stick toward your desired heading.
- **Desktop Preview:**
  - `A` / `D` or `Left` / `Right` arrows to steer
  - `Esc` or `P` to pause / resume
  - Mouse click/drag emulates touch input (`pointing/emulate_touch_from_mouse=true`)

## Architecture

- **`autoload/`**
  - `game_events.gd`: Global typed signal bus connecting gameplay, effects, audio, and UI.
  - `save_manager.gd`: Offline-first `user://save_data.cfg` persistence for high scores, best time, kill stats, and settings.
  - `audio_manager.gd`: Procedural 16-bit mono `AudioStreamWAV` synth SFX pool + mobile haptics.
- **`assets/shaders/`**
  - `neon_grid.gdshader`: Infinite anti-aliased scrolling neon grid with phase color shift and vignette.
- **`scripts/player/` & `scripts/components/`**
  - `player.gd`: Framerate-independent drift physics, slip-based trails, and shield/boost/invulnerability handling.
  - `player_visuals.gd`: Procedural neon drift coupe, headlights, boost flame/arc, and pulsing hexagonal shield rendering.
  - `game_camera.gd`: Velocity look-ahead camera with trauma-based screen shake.
  - `analog_stick.gd`: Multi-touch-safe 360° thumbstick anchored cleanly for portrait aspect ratios.
- **`scripts/missiles/`**
  - `missile.gd` (`BaseMissile`): Centered-pivot missile base with `_physics_process` steering, obstacle/player/missile collisions, safe fuel-out coasting, and EMP detonation.
  - `missile_v1.tscn`, `missile_v_2.tscn`, `missile_speed_demon.tscn`: Data-driven inherited scenes.
  - `missile_swerver.gd`, `missile_mini.gd` + `swarm_manager.gd`, `missile_barrage.gd` + `barrage_manager.gd`: Specialized behaviors including laser-telegraphed barrage patterns.
- **`scripts/managers/` & `scripts/world/`**
  - `obstacle_manager.gd` + `obstacle.gd`: Deterministic chunk-streamed infinite hazard pillars with safe origin radius and collision flashes.
  - `pickup_manager.gd` + `pickup.gd`: Shield, EMP, and Boost pickups spawned in obstacle-clear lanes.
  - `game_director.gd`: 5-phase escalation spawner with viewport-aware off-screen spawn distances.
  - `world.gd`, `score_tracker.gd`, `effects_spawner.gd`: In-place state machine (`MENU`, `PLAYING`, `PAUSED`, `GAME_OVER`), scoring/combo tracking, and effect spawning (no scene reload races).
- **`scripts/effects/` & `scripts/ui/`**
  - `drift_trail.gd`, `explosion.gd`, `emp_ring.gd`, `floating_text.gd`: Self-cleaning procedural visual effects.
  - `ui_theme_helper.gd`, `touch_steer_overlay.gd`, `offscreen_indicators.gd`, `hud.gd`, `main_menu.gd`, `pause_menu.gd`, `game_over.gd`, `settings_panel.gd`: Portrait neon UI overlays.

## Physics Layers

| Layer | Bit | Name |
| --- | --- | --- |
| 1 | `1` | `player` |
| 2 | `2` | `missiles` |
| 3 | `4` | `obstacles` |
| 4 | `8` | `pickups` |

## Opening & Exporting for Mobile

1. Open the folder in **Godot 4.7** (or open and re-save in a stable Godot 4.x release if exporting with official stable templates — note `project.godot` keeps `config/features=PackedStringArray("4.7", "Mobile")`).
2. Press **Play** to test in the 450×800 portrait preview window (logical viewport `540×960`, `canvas_items` + `expand`).
3. To export for **Android**:
   - Install Android Export Templates in Godot (`Editor -> Manage Export Templates`).
   - Add an Android preset in `Project -> Export`, confirm **Portrait** orientation and package identifier, configure your debug/release keystore, and export APK/AAB.
4. To export for **iOS**:
   - Export from macOS with Xcode installed, confirm **Portrait** orientation, and configure signing in Xcode.

> Note: `export_presets.cfg` and `/android/` are ignored by `.gitignore` so local signing credentials and build artifacts are never committed.
