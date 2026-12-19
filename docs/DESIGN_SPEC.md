# Battle Arena Draw — Design Specification (v0.1)

Original 2D drawing-based army battle simulation for landscape Android phones, built with **Godot 4** and **GDScript**. No proprietary source code or copyrighted art is copied.

## 1. Observable Reference Mechanics (`neal.fun/battle-draw`)

The following interaction rules were observed directly from the publicly accessible web experience at `https://neal.fun/battle-draw/` (769×806 viewport):

- **Visual Presentation:** Bright light background canvas (`#fff`) with high-contrast faction indicators and a floating bottom toolbar.
- **Top Utility Bar:** Floating circular action buttons for **Erase**, **Clear**, **Pause / Play**, and **Sound**. When paused, a `PAUSED` badge appears.
- **Unit Brush Toolbar:** Bottom-center rounded toolbar with category tabs (`Army`, `Animals`, `Mythical`, `Terrain`) and selectable unit brush icons.
- **Team Battle Mode:** Toggling `Team battle` ON splits the canvas vertically down the center with a dashed line and displays `Red team` (left) and `Blue team` (right) indicators.
- **Brush Feedback:** A thin circular brush outline ring appears while pressing and dragging (tinted red on the left half and blue on the right half in Team Battle mode).
- **Stroke Spawning:** Units spawn continuously in real time along the pointer path during drag (~15–20 px spacing with small positional scatter/jitter).
- **Pre-Battle Hold & Start:** In Team Battle mode, placed units hold formation and do not attack until the central **START** button is pressed. Once started, units advance across the divider and combat begins; defeated units fade/mark as defeated and the live unit counter decrements.
- **Not Present in Reference UI:** No explicit brush size slider, no undo/redo buttons, no battle speed multiplier, no formation save/load, and no post-battle statistics screen.

## 2. Battle Arena Draw — Original Rules & Improvements (MVP v1)

### Configurable Drawing-to-Army Rules (`data/default_game_rules.tres`)
| Rule | Default Value | Description |
| :--- | :--- | :--- |
| `base_spawn_spacing` | `34.0 px` | Distance along a stroke before emitting the next batch of units. |
| `min_brush_size` / `max_brush_size` | `16.0` / `96.0 px` | Controls stroke ring width and formation row thickness. |
| `default_brush_size` | `36.0 px` | Initial brush radius. |
| `brush_spread_ratio` | `0.42` | Lateral scatter ratio perpendicular to stroke direction. |
| `max_units_per_dab` | `3` | Maximum parallel units spawned per spacing step at max brush size. |
| `tap_places_single_unit` | `true` | Single tap spawns 1 unit at the touch point. |
| `default_max_units_per_team` | `50` | Initial 60 FPS Android target (`100` total active units). |
| `hard_max_total_units` | `120` | Safety cap before profiling higher limits on hardware. |
| `enforce_side_divider_in_duel` | `true` | Red draws left half, Blue draws right half in Custom Duel; relaxed in Sandbox. |

### Unit Archetypes (`data/units/*.tres`)
| Unit | Role | HP | DMG | Range | Cooldown | Speed | Armor | Points | Unlock |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :--- |
| **Infantry** | Frontline | 100 | 14 | 34 | 0.85s | 115 | 1 | 10 | Default |
| **Archer** | Ranged | 62 | 13 | 245 | 1.15s | 108 | 0 | 15 | Default |
| **Spearman** | Reach | 88 | 18 | 56 | 1.00s | 112 | 1 | 14 | Default |
| **Shield Bearer** | Defender | 185 | 9 | 32 | 1.15s | 86 | 5 | 18 | Default |
| **Heavy Warrior** | Bruiser | 225 | 30 | 42 | 1.45s | 78 | 4 | 26 | 120 Coins |
| **Commander** | Support (+25% Aura) | 165 | 20 | 40 | 0.95s | 104 | 3 | 32 | 200 Coins |

### Screens & Navigation Flow
```
Splash Screen ──▶ Main Menu ──┬──▶ Mode Select ──┬──▶ Army Editor ──▶ Battle Arena ──▶ Results
                              │                  └──▶ Quick Skirmish ──┘
                              ├──▶ Quick Draw Editor (Army Editor)
                              ├──▶ Unit Collection
                              ├──▶ Settings
                              └──▶ Last Results
```

### Architecture Principles
- **Data-driven units & rules:** `.tres` resources loaded via `UnitCatalog` and `GameState`.
- **Lightweight battle engine (Phase 5):** Custom separation steering + target selection + pooled projectiles & effects (no heavy RigidBody2D per soldier).
- **Local persistence (`SaveManager`):** `user://battle_arena_draw_save.json` stores settings, coins, unlocks, formations, statistics, and achievements.
- **Future multiplayer readiness:** Draft armies (`unit_id`, `team`, `position`) and deterministic `battle_seed` are already isolated in `GameState` to support replay recording and future network sync.
