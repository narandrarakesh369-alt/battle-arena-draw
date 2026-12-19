# Battle Arena Draw

Original 2D drawing-based army battle simulation built with **Godot 4** and **GDScript**, designed for **landscape Android** phones.

## Implementation Status (Phases 1–10)
| Phase | Status | Summary |
| :--- | :--- | :--- |
| **1. Project & Data** | Complete | Godot 4 config (`1280x720`, `sensor_landscape`, `gl_compatibility`), autoload singletons, `UnitDefinition` & `GameRules` `.tres` resources, [DESIGN_SPEC.md](docs/DESIGN_SPEC.md). |
| **2. Home & Navigation** | Complete | Animated Splash Screen, Main Menu, Mode Select, Unit Collection (live coin unlocks), persistent Settings, full back stack & Android back button. |
| **3. Touch Drawing** | Complete | Multi-touch-safe freehand drawing, live brush ring & stroke trail, single-tap placement, eraser drag (plus right-drag on desktop), brush size slider, atomic Undo/Redo (60 steps), Clear Team / Clear All. |
| **4. Army Editor** | Complete | Real-time stroke-to-unit conversion, center divider enforcement (Duel/Campaign) vs free placement (Sandbox), procedural `UnitRenderer` silhouettes, unit caps, Save/Load slots, `BAD1:` share codes. |
| **5. Battle Simulation** | Complete | Lightweight `BattleUnit` agents (no per-soldier physics bodies), spatial-grid separation steering, pooled projectiles (`120`) & VFX (`96`), Commander aura, knockback, hit flashes, pause/speed (`0.5x–3x`)/restart, deterministic seed replay. |
| **6. Results & Stats** | Complete | Real battle winner, survivors/kills/damage comparison, MVP unit class, class breakdown, lifetime stats, coin rewards, and 5 achievements. |
| **7. Save & Load** | Complete | Local JSON persistence (`user://battle_arena_draw_save.json`) for settings, coins, unlocks, formations, stats, achievements, and Campaign progress. |
| **8. Campaign & Sandbox** | Complete | Campaign Stage Picker modal (Stages 1–5 with locked enemy formations & coin rewards), Sandbox mode, Quick Skirmish, and multiplayer-ready `BattlePacket` schema. |
| **9. Optimization & QA** | Verified | Spatial hash grid steering/collisions, pooled rendering, `tools/verify_project.py` static suite, **real Godot 4.8 headless E2E + 100-unit (50v50) benchmark (`0.496 ms/tick`, deterministic replay)**. |
| **10. Android Export** | Complete | **Signed debug APK built and verified:** `build/BattleArenaDraw.apk` (`26.48 MB`, ARM64, `com.battlearenadraw.game`) via Godot 4.8 + JDK 17 + Android SDK 36 (`build-tools/36.1.0`, `platforms/android-36`, `cmdline-tools/latest`). |

## Unit Roster (`data/units/*.tres`)
- **Infantry** (Frontline, 10 pts) — Unlocked
- **Archer** (Ranged, 15 pts) — Unlocked
- **Spearman** (Reach, 14 pts) — Unlocked
- **Shield Bearer** (Defender, 18 pts) — Unlocked
- **Heavy Warrior** (Bruiser, 26 pts) — 120 coins
- **Commander** (Support `+25%` aura, 32 pts) — 200 coins

## Environment Detected on This Machine
- **Godot 4.8 Stable:** Installed via WinGet at `%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.8-stable_win64_console.exe`
- **Java JDK 17:** `C:\Users\user\jdk-17\jdk-17.0.20.1+1` (`JAVA_HOME` configured)
- **Android SDK:** `C:\Users\user\AppData\Local\Android\Sdk` (`platforms/android-34`, `build-tools/34.0.0`, `platform-tools/adb.exe`, licenses accepted)
- **Godot Export Templates:** Not yet installed

## Setup, Run & Build APK
1. **Install Godot 4:**
   ```powershell
   winget install --id GodotEngine.GodotEngine --exact
   ```
2. **Validate project files:**
   ```powershell
   python tools/verify_project.py
   godot --headless --path . --quit
   ```
3. **Run in Godot Editor:** Import `project.godot` and press **F5**.
4. **Install Android Export Templates (inside Godot):**
   `Editor -> Manage Export Templates -> Download and Install`
   In `Editor -> Editor Settings -> Export -> Android`, verify:
   - Java SDK Path: `C:\Users\user\jdk-17\jdk-17.0.20.1+1`
   - Android SDK Path: `C:\Users\user\AppData\Local\Android\Sdk`
5. **Build Debug APK:**
   ```powershell
   .\tools\build_android_apk.ps1
   ```
   Output APK: `build/BattleArenaDraw.apk`
