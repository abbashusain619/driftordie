# DriftOrDie v1.0

Portrait mobile **80s–90s top-down pixel arcade** survival game built with **Godot 4** (`Mobile` renderer, nearest-neighbor filtering). Outrun escalating waves of homing missiles across an endless sunlit desert salt-flat, drift past red-rock boulders and oil drums, bait missiles into crashing into each other or obstacles for combo multipliers and bonus coin drops, grab Shield, Zap Bomb (EMP), and Turbo pickups, and unlock 5 distinct cars in the Garage.

## Controls

- **Mobile (selectable on Title Screen & Options):**
  - **Touch Sides:** Hold the left or right side of the screen to drift-steer.
  - **Analog Stick:** Drag the bottom-center 8-way arcade ball-top stick toward your desired heading.
- **Desktop Preview:**
  - `A` / `D` or `Left` / `Right` arrows to steer
  - `Esc` or `P` to pause / resume
  - Mouse click/drag emulates touch input (`pointing/emulate_touch_from_mouse=true`)

## Visual & Audio Style

- **Palette:** Warm desert ochre sand (`#c8a165`), dark espresso ink outlines & shadows (`#1b1412`), arcade cream (`#f5e9cc`), cherry red (`#d93829`), gold (`#f2c929`), orange (`#e86a17`), forest green (`#3e8948`), and cobalt blue (`#2f6ea6`).
- **Procedural Pixel Art:** Handcrafted ASCII pixel-matrix sprites cached as `ImageTexture`s in `scripts/utilities/pixel_sprites.gd` (rally car, rockets, desert boulders, oil drums, pickups) plus a bitmap pixel-art `DRIFT OR DIE` marquee banner in `scripts/ui/retro_logo.gd`.
- **Raw Coin-Op UI:** Sharp `0px` corners, `3px` solid pixel borders, hard offset drop shadows, monospace bold labels, 8-way arcade joystick, and crisp square indicators.
- **Chiptune SFX:** Quantized 8-bit square/pulse, triangle bass, and LFSR-style noise bursts synthesized at startup in `autoload/audio_manager.gd`.

## Architecture

- **`autoload/`**
  - `game_events.gd`: Global typed signal bus connecting gameplay, effects, audio, and UI.
  - `save_manager.gd`: Offline-first `user://save_data.cfg` persistence for hi-scores, best time, kill stats, and options.
  - `audio_manager.gd`: 8-bit chiptune `AudioStreamWAV` pool + mobile rumble + ad-playback mute hook.
  - `ad_manager.gd`: Rewarded (`2x COINS`, `1x REVIVE`) + capped interstitial (every 3 runs / 90s cooldown, skipped on short runs or after rewarded ads) wrapper with Google test ad unit IDs, desktop mock overlay, and Poing Studios AdMob v5.1.0 wiring (`scripts/services/poing_admob_adapter.gd`). Keep `USE_TEST_AD_UNITS = true` until final store release.
- **`assets/shaders/`**
  - `retro_ground.gdshader`: World-locked `4px` virtual-pixel desert dirt-track ground with dithered sand, pebbles, scrub tufts, and late-wave dusk shift.
- **`scripts/utilities/`**
  - `pixel_sprites.gd`: Cached nearest-neighbor pixel-art sprite bank (missiles, pickups, 4-frame spinning gold coins).
  - `car_catalog.gd` + `car_sprites.gd`: 5 unlockable 16-bit `32×18` top-down pixel-art cars (`RALLY COUPE`, `DUNE BUGGY`, `MUSCLE V8`, `ARMORED RIG` starting shielded, `F1 INTERCEPTOR`) with distinct stats and prices.
  - `obstacle_sprites.gd`: 5 consistent-scale (`3×`) top-down desert obstacle props with per-prop circle/rect collision specs.
- **`scripts/player/` & `scripts/components/`**
  - `player.gd`: Framerate-independent drift physics, slip-based tire tracks, and shield/turbo/invulnerability handling.
  - `player_visuals.gd`: Nearest-neighbor rally car sprite, hard world drop shadow, stepped pixel boost flame, and rotating arcade shield brackets.
  - `game_camera.gd`: Velocity look-ahead camera with trauma-based screen shake.
  - `analog_stick.gd`: Multi-touch-safe 8-way arcade ball-top joystick anchored cleanly for portrait aspect ratios.
- **`scripts/missiles/`**
  - `missile.gd` (`BaseMissile`): Centered-pivot rocket sprite with `_physics_process` steering, obstacle/player/missile collisions, safe fuel-out coasting, and EMP detonation.
  - `missile_v1.tscn`, `missile_v_2.tscn`, `missile_speed_demon.tscn`: Data-driven inherited scenes.
  - `missile_swerver.gd`, `missile_mini.gd` + `swarm_manager.gd`, `missile_barrage.gd` + `barrage_manager.gd`: Specialized behaviors including blinking dashed red/cream danger stripes.
- **`scripts/managers/` & `scripts/world/`**
  - `obstacle_manager.gd` + `obstacle.gd`: Deterministic chunk-streamed desert props (red-rock mesas, roadblocks, rusted car wrecks, cacti, oil barrels) with matching circle/rect hitboxes that flash cream on missile impact and kill both player and missiles.
  - `pickup_manager.gd` + `pickup.gd`: Shield, Zap Bomb (EMP), and Turbo pickups spawned in obstacle-clear lanes.
  - `coin_manager.gd` + `coin.gd`: Spinning pixel gold coins spawned in drift arcs across clear lanes plus scattered bonus drops from missile collisions (`3` coins) and obstacle-bait kills (`2` coins), with short-range magnetic pickup pull.
  - `game_director.gd`: 5-wave escalation spawner (`WAVE 1`–`WAVE 4`, `MAX HEAT`) with viewport-aware off-screen spawns.
  - `world.gd`, `ui_router.gd`, `combat_feedback.gd`, `score_tracker.gd`, `effects_spawner.gd`: In-place state machine (`MENU`, `PLAYING`, `PAUSED`, `REVIVING`, `GAME_OVER`), modal routing, combat/collectible feedback, scoring/combo/coin tracking, and effect spawning.
- **`scripts/effects/` & `scripts/ui/`**
  - `drift_trail.gd`, `explosion.gd`, `emp_ring.gd`, `floating_text.gd`: Box-cap tire tracks, multi-puff ink-outlined arcade explosions, stepped blast rings, and shadowed score popups.
  - `ui_theme_helper.gd`, `retro_logo.gd`, `touch_steer_overlay.gd`, `offscreen_indicators.gd`, `hud.gd`, `main_menu.gd`, `garage_panel.gd`, `garage_preview.gd`, `revive_prompt.gd`, `mock_ad_overlay.gd`, `pause_menu.gd`, `game_over.gd`, `settings_panel.gd`.

## Physics Layers

| Layer | Bit | Name |
| --- | --- | --- |
| 1 | `1` | `player` |
| 2 | `2` | `missiles` |
| 3 | `4` | `obstacles` |
| 4 | `8` | `pickups` |

## Opening & Exporting for Mobile

1. Open the folder in **Godot 4.7** (or open and re-save in a stable Godot 4.x release before exporting with official mobile templates — note `project.godot` keeps `config/features=PackedStringArray("4.7", "Mobile")`).
2. Press **Play** to test in the 450×800 portrait preview window (logical viewport `540×960`, `canvas_items` + `expand`).
3. To export for **Android**: install Android Export Templates, add an Android preset in `Project -> Export`, confirm **Portrait** orientation and package identifier, enable the **`VIBRATE`** permission (required for rumble haptics on Android), configure your keystore, and export APK/AAB.
4. To export for **iOS**: export from macOS with Xcode installed, confirm **Portrait** orientation, and configure signing in Xcode.

> Note: `export_presets.cfg` and `/android/` are ignored by `.gitignore` so local signing credentials and build artifacts are never committed.
