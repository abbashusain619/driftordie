# DriftOrDie v1.0

Portrait mobile **80s–90s top-down pixel arcade** survival game built with **Godot 4** (`Mobile` renderer, nearest-neighbor filtering). Outrun escalating waves of homing missiles across 3 Earth pixel arenas (**Desert** free starter, **Tarmac** and **Ice Flats** coin-unlockable), drift past themed hazards, bait missiles into crashing into each other or obstacles for combo multipliers and bonus coin drops, grab Shield, Zap Bomb (EMP), and Turbo pickups, unlock 10 distinct cars in the Garage, and buy coin packs or Remove Ads in the Shop.

## Controls

- **Mobile (selectable on Home Screen & Options):**
  - **Touch Sides:** Hold the left or right side of the screen to drift-steer.
  - **Analog Stick:** Drag the bottom-center 8-way arcade ball-top stick toward your desired heading.
- **Desktop Preview:**
  - `A` / `D` or `Left` / `Right` arrows to steer
  - `Esc` or `P` to pause / resume
  - Mouse click/drag emulates touch input (`pointing/emulate_touch_from_mouse=true`)

## Visual & Audio Style

- **Palette:** Warm desert ochre sand (`#c8a165`), dark espresso ink outlines & shadows (`#1b1412`), arcade cream (`#f5e9cc`), cherry red (`#d93829`), gold (`#f2c929`), orange (`#e86a17`), forest green (`#3e8948`), and cobalt blue (`#2f6ea6`).
- **Procedural Pixel Art:** Handcrafted ASCII pixel-matrix sprites cached as `ImageTexture`s in `scripts/utilities/pixel_sprites.gd` (rockets, pickups, coins), `scripts/utilities/car_sprites.gd` + `car_sprites_pro.gd` (10 cars), `scripts/utilities/obstacle_sprites.gd` + `obstacle_themes.gd` (5 arena-themed obstacle props across Desert, Tarmac, and Ice), and `scripts/utilities/shop_sprites.gd` (shop & buy icons), plus a bitmap pixel-art `DRIFT OR DIE` marquee banner in `scripts/ui/retro_logo.gd`.
- **Raw Coin-Op UI:** Sharp `0px` corners, `3px` solid pixel borders, hard offset drop shadows, custom pixel arcade font (`assets/fonts/drift_arcade.ttf`), 8-way arcade joystick, and crisp square indicators.
- **Chiptune SFX:** Quantized 8-bit square/pulse, triangle bass, and LFSR-style noise bursts synthesized at startup in `autoload/audio_manager.gd`.

## Architecture

- **`autoload/`**
  - `game_events.gd`: Global typed signal bus connecting gameplay, effects, audio, and UI.
  - `save_manager.gd`: Offline-first `user://save_data.cfg` persistence for hi-scores, best time, kill stats, selected arena, Remove Ads status, and options (SFX toggle, controls, shake, rumble).
  - `audio_manager.gd`: 8-bit chiptune `AudioStreamWAV` pool + mobile rumble + ad-playback mute hook.
  - `ad_manager.gd`: Rewarded (`2x COINS`, `1x REVIVE`, `FREE +50 COINS`) + capped interstitial (every 4 runs / 90s cooldown, skipped on short runs, after rewarded ads, or when `ads_removed` is purchased) wrapper with Google test ad unit IDs, desktop mock overlay, and Poing Studios AdMob v5.1.0 wiring (`scripts/services/poing_admob_adapter.gd`). Keep `USE_TEST_AD_UNITS = true` until final store release.
  - `billing_manager.gd`: Google Play Billing wrapper (`remove_ads`, `coins_500`, `coins_1500`, `coins_4000`, `restore_purchases()`) with safe debug-only mock mode and strict release guard when `GodotGooglePlayBilling` is not yet linked.
- **`assets/shaders/`**
  - `retro_ground.gdshader`: World-locked `4px` virtual-pixel ground shader with `arena_mode` supporting **Desert** (`0`), **Tarmac** (`1`), and **Ice Flats** (`2`) plus late-wave tint shifting.
- **`scripts/utilities/`**
  - `pixel_sprites.gd` + `shop_sprites.gd`: Cached nearest-neighbor pixel-art sprite bank (missiles, pickups, 4-frame spinning gold coins, shop icons).
  - `arena_catalog.gd`: Metadata and trail/dust/shadow palettes for `DESERT`, `TARMAC`, and `ICE FLATS`.
  - `car_catalog.gd` + `car_sprites.gd` + `car_sprites_pro.gd`: 10 unlockable 16-bit `32×18` top-down pixel-art cars (`RALLY COUPE`, `DUNE BUGGY`, `MUSCLE V8`, `ARMORED RIG`, `F1 INTERCEPTOR`, `DRIFT KING`, `INTERCEPTOR PD`, `CRUSHER 4X4`, `APEX GT`, `HYPER PROTOTYPE`) with distinct stats, perks, and prices (`0` to `12,000`).
  - `obstacle_sprites.gd` + `obstacle_themes.gd`: 5 consistent-scale (`3×`) arena-themed obstacle props with identical circle/rect collision specs across all 3 arenas.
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
  - `ui_theme_helper.gd`, `retro_logo.gd`, `touch_steer_overlay.gd`, `offscreen_indicators.gd`, `hud.gd`, `main_menu.gd`, `garage_panel.gd`, `garage_preview.gd`, `shop_panel.gd`, `revive_prompt.gd`, `mock_ad_overlay.gd`, `pause_menu.gd`, `game_over.gd`, `settings_panel.gd`.

## Physics Layers

| Layer | Bit | Name |
| --- | --- | --- |
| 1 | `1` | `player` |
| 2 | `2` | `missiles` |
| 3 | `4` | `obstacles` |
| 4 | `8` | `pickups` |

## Opening & Exporting for Mobile

1. Open the folder in **Godot 4.8** (`config/features=PackedStringArray("4.8", "Mobile")`).
2. Run the headless verification test suite anytime with:
   `godot --headless --path . --script res://tests/run_tests.gd`
3. Press **Play** to test in the 450×800 portrait preview window (logical viewport `540×960`, `canvas_items` + `expand`).
4. To export for **Android**: install Android Export Templates, review `Project -> Export` presets (**Android** APK with compressed native libs and **Android Play Store AAB** with `export_format=1`), confirm **Portrait** orientation, `VIBRATE` permission, adaptive icons (`assets/icons/`), R8 optimization (`admob/general/android/enable_r8_optimization=true`), and exclude filters for unused `addons/admob` samples/docs/assets, then configure your release keystore before shipping (`USE_TEST_AD_UNITS = false`).
5. To export for **iOS**: export from macOS with Xcode installed, confirm **Portrait** orientation, configure live iOS AdMob IDs, and set up signing in Xcode.

> Note: `export_presets.cfg`, `/android/`, `/build/`, `*.apk`, `*.aab`, `/export_templates/`, and keystores are ignored by `.gitignore` so local signing credentials and build artifacts are never committed.
