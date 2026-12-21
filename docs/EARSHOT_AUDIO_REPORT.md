# Battle Arena Draw — Earshot Audio Report

- **Generator:** Leonxlnx/earshot `1.0.0` (MIT license, CPU-only code synthesis)
- **Isolated Python env:** `e:/rakesh/earshot_venv` (outside Godot project)
- **Total generated files:** `80` optimized OGG + `80` WAV masters (44.1 kHz, 16-bit PCM in `e:/rakesh/earshot_masters/`)
- **Total OGG size:** `2042.2 KB` (`1.99 MB`)
- **Audio buses:** `Master`, `Music`, `UI`, `Combat` (`default_bus_layout.tres`)
- **Normalization:** One-shots trimmed (`-42 dB` gate) and normalized to `-1.0 dBFS`; loops/music normalized to `-2.85 dBFS`
- **Existing CC0 assets:** `assets/audio/sfx/` kept intact as fallback (never overwritten)

## Test Results
- Godot 4.8 `--import`: **PASS** (`80/80` OGG files imported cleanly, `IMPORT_RC=0`)
- Static validation (`verify_project.py`): **PASS** (`182` `res://` refs, `0` errors, `0` warnings)
- Earshot audio E2E (`earshot_audio_test.gd`): **PASS** (`80/80` playable `AudioStreamOggVorbis`, `0` missing, `0` back-to-back repeats across `144` shuffle-bag draws, `Master`/`Music`/`UI`/`Combat` persistence & mute verified, combat voice cap `<= 12`)
- Sandbox regression (`sandbox_test.gd`): **PASS** (`0` failures)
- Signed Android APK (`build/BattleArenaDraw.apk`): **PASS** (`34.05 MB`, `APK_BUILD_RC=0`)

## Generated Sounds & Formats

| File (OGG) | Earshot Design | Event | Duration | Peak dBFS | OGG KB | Loop |
|---|---|---|---:|---:|---:|:---:|
| `ui/btn_click_0.ogg` | `ui_pop/blip` | `ui_click` | 0.08s | -1.00 | 4.2 | no |
| `ui/btn_click_1.ogg` | `tock/wood` | `ui_click` | 0.13s | -1.00 | 4.5 | no |
| `ui/btn_click_2.ogg` | `pop/soft` | `ui_click` | 0.19s | -1.00 | 5.0 | no |
| `ui/menu_heavy_0.ogg` | `thump/book` | `ui_confirm` | 0.12s | -1.00 | 4.1 | no |
| `ui/menu_heavy_1.ogg` | `thump/door` | `ui_confirm` | 0.20s | -1.00 | 4.5 | no |
| `ui/start_battle_whoosh_0.ogg` | `whoosh/fast` | `battle_start` | 0.23s | -1.00 | 5.2 | no |
| `ui/start_battle_whoosh_1.ogg` | `whoosh/deep` | `battle_start` | 0.94s | -1.00 | 11.2 | no |
| `ui/back_0.ogg` | `pop/soft` | `ui_back` | 0.19s | -1.00 | 5.0 | no |
| `ui/back_1.ogg` | `book/close` | `ui_back` | 0.29s | -1.00 | 5.9 | no |
| `ui/popup_open_0.ogg` | `open/drawer` | `ui_popup_open` | 0.58s | -1.00 | 8.7 | no |
| `ui/popup_close_0.ogg` | `close/drawer` | `ui_popup_close` | 0.63s | -1.00 | 8.9 | no |
| `ui/unit_select_0.ogg` | `pop/pluck` | `ui_unit_select` | 0.18s | -1.00 | 4.9 | no |
| `ui/unit_select_1.ogg` | `ui_pop/boop` | `ui_unit_select` | 0.19s | -1.00 | 5.1 | no |
| `ui/error_0.ogg` | `error/knock` | `ui_error` | 0.52s | -1.00 | 7.9 | no |
| `rewards/unit_unlock_0.ogg` | `purchase/chime` | `reward_unlock` | 1.21s | -1.00 | 13.3 | no |
| `rewards/coin_collect_0.ogg` | `coin/bright` | `reward_coin` | 0.61s | -1.00 | 8.1 | no |
| `rewards/coin_collect_1.ogg` | `coin/soft` | `reward_coin` | 2.30s | -1.00 | 20.2 | no |
| `rewards/coins_handful_0.ogg` | `coins/handful` | `reward_coins_big` | 0.59s | -1.00 | 10.6 | no |
| `rewards/achievement_0.ogg` | `level_up/fanfare` | `reward_achievement` | 1.94s | -1.00 | 18.8 | no |
| `combat/sword/sword_swing_0.ogg` | `sword/swing` | `sword_swing` | 0.28s | -1.00 | 5.8 | no |
| `combat/sword/sword_swing_1.ogg` | `sword/swing` | `sword_swing` | 0.46s | -1.00 | 7.1 | no |
| `combat/sword/sword_swing_2.ogg` | `sword/swing` | `sword_swing` | 0.45s | -1.00 | 7.1 | no |
| `combat/sword/sword_clash_0.ogg` | `hit/metal` | `melee_hit` | 0.76s | -1.00 | 9.9 | no |
| `combat/sword/sword_clash_1.ogg` | `hit/metal` | `melee_hit` | 0.77s | -1.00 | 10.1 | no |
| `combat/sword/sword_clash_2.ogg` | `hit/metal` | `melee_hit` | 0.77s | -1.00 | 10.0 | no |
| `combat/sword/heavy_sword_hit_0.ogg` | `sword/cut` | `heavy_hit` | 0.64s | -1.00 | 8.7 | no |
| `combat/sword/heavy_sword_hit_1.ogg` | `hit/metal` | `heavy_hit` | 0.86s | -1.00 | 10.7 | no |
| `combat/sword/spear_thrust_0.ogg` | `swing/blade` | `spear_thrust` | 0.28s | -1.00 | 5.7 | no |
| `combat/sword/spear_thrust_1.ogg` | `whoosh/blade` | `spear_thrust` | 0.39s | -1.00 | 6.3 | no |
| `combat/arrows/arrow_release_0.ogg` | `bow/shot` | `bow_shot` | 0.20s | -1.00 | 5.4 | no |
| `combat/arrows/arrow_release_1.ogg` | `bow/shot` | `bow_shot` | 0.20s | -1.00 | 5.4 | no |
| `combat/arrows/arrow_release_2.ogg` | `bow/shot` | `bow_shot` | 0.21s | -1.00 | 5.6 | no |
| `combat/arrows/arrow_fly_0.ogg` | `whoosh/pass` | `arrow_fly` | 1.28s | -1.00 | 13.8 | no |
| `combat/arrows/arrow_fly_1.ogg` | `swish/blade` | `arrow_fly` | 0.30s | -1.00 | 5.8 | no |
| `combat/arrows/arrow_hit_armor_0.ogg` | `arrow/hit` | `arrow_hit` | 0.18s | -1.00 | 5.1 | no |
| `combat/arrows/arrow_hit_armor_1.ogg` | `arrow/hit` | `arrow_hit` | 0.17s | -1.00 | 5.0 | no |
| `combat/shields/shield_block_0.ogg` | `shield/block` | `shield_block` | 0.58s | -1.00 | 8.1 | no |
| `combat/shields/shield_block_1.ogg` | `shield/block` | `shield_block` | 0.49s | -1.00 | 7.8 | no |
| `combat/shields/shield_block_2.ogg` | `shield/block` | `shield_block` | 0.47s | -1.00 | 7.3 | no |
| `combat/shields/shield_break_0.ogg` | `break/crate` | `shield_break` | 0.56s | -1.00 | 9.2 | no |
| `combat/shields/shield_break_1.ogg` | `break/rock` | `shield_break` | 0.61s | -1.00 | 9.9 | no |
| `combat/impacts/hammer_hit_0.ogg` | `swing/heavy` | `heavy_swing` | 0.33s | -1.00 | 6.1 | no |
| `combat/impacts/hammer_hit_1.ogg` | `hit/drop` | `heavy_hit` | 0.24s | -1.00 | 5.6 | no |
| `combat/impacts/ground_impact_0.ogg` | `boom/deep` | `ground_impact` | 0.33s | -1.00 | 5.4 | no |
| `combat/impacts/ground_impact_1.ogg` | `kick/deep` | `ground_impact` | 1.84s | -1.00 | 18.1 | no |
| `combat/impacts/critical_hit_0.ogg` | `hit/crit` | `critical_hit` | 0.57s | -1.00 | 7.9 | no |
| `combat/impacts/critical_hit_1.ogg` | `hit/crit` | `critical_hit` | 0.57s | -1.00 | 7.9 | no |
| `combat/impacts/magic_attack_0.ogg` | `magic/cast` | `magic_attack` | 1.15s | -1.00 | 12.9 | no |
| `combat/impacts/magic_attack_1.ogg` | `sparkle/burst` | `magic_attack` | 0.64s | -1.00 | 9.1 | no |
| `combat/explosions/explosion_0.ogg` | `explosion/small` | `explosion` | 0.46s | -1.00 | 7.6 | no |
| `combat/explosions/explosion_1.ogg` | `explosion/near` | `explosion` | 1.01s | -1.00 | 11.9 | no |
| `combat/explosions/explosion_2.ogg` | `explosion/distant` | `explosion_far` | 2.13s | -1.00 | 18.9 | no |
| `soldiers/footsteps/footstep_light_0.ogg` | `step/lawn` | `footstep_light` | 0.71s | -1.00 | 9.1 | no |
| `soldiers/footsteps/footstep_light_1.ogg` | `step/leaves` | `footstep_light` | 0.76s | -1.00 | 9.9 | no |
| `soldiers/footsteps/footstep_light_2.ogg` | `step/lawn` | `footstep_light` | 0.71s | -1.00 | 9.1 | no |
| `soldiers/footsteps/footstep_heavy_0.ogg` | `step/mud` | `footstep_heavy` | 0.67s | -1.00 | 9.3 | no |
| `soldiers/footsteps/footstep_heavy_1.ogg` | `step/floorboard` | `footstep_heavy` | 0.49s | -1.00 | 7.5 | no |
| `soldiers/footsteps/infantry_march_0.ogg` | `tom/floor` | `march_step` | 1.01s | -1.00 | 11.5 | no |
| `soldiers/attack/battle_shout_0.ogg` | `braam/swell` | `battle_command` | 4.06s | -1.00 | 22.4 | no |
| `soldiers/attack/battle_shout_1.ogg` | `braam/brass` | `battle_command` | 1.17s | -1.00 | 11.9 | no |
| `soldiers/damage/soldier_damage_0.ogg` | `hit/punch` | `soldier_damage` | 0.34s | -1.00 | 6.0 | no |
| `soldiers/damage/soldier_damage_1.ogg` | `hit/punch` | `soldier_damage` | 0.34s | -1.00 | 6.0 | no |
| `soldiers/damage/soldier_damage_2.ogg` | `hit/slap` | `soldier_damage` | 0.15s | -1.00 | 4.7 | no |
| `soldiers/death/soldier_defeat_0.ogg` | `hit/drop` | `defeat` | 0.23s | -1.00 | 5.4 | no |
| `soldiers/death/soldier_defeat_1.ogg` | `thump/door` | `defeat` | 0.16s | -1.00 | 4.5 | no |
| `soldiers/death/soldier_defeat_2.ogg` | `hit/wood` | `defeat` | 0.18s | -1.00 | 5.0 | no |
| `environment/victory_cheer_0.ogg` | `crowd/cheer` | `victory_cheer` | 2.91s | -1.00 | 30.6 | no |
| `environment/defeat_crowd_0.ogg` | `crowd/boo` | `defeat_crowd` | 2.40s | -1.00 | 23.4 | no |
| `environment/battle_horn_0.ogg` | `braam/brass` | `battle_horn` | 1.76s | -1.00 | 16.1 | no |
| `environment/chest_open_0.ogg` | `chest/open` | `chest_open` | 1.14s | -1.00 | 12.8 | no |
| `ambience/battlefield_ambience_0.ogg` | `wind/open` | `amb_battlefield` | 10.00s | -2.85 | 142.2 | yes |
| `ambience/wind_loop_0.ogg` | `wind/trees` | `amb_wind` | 10.00s | -2.85 | 142.1 | yes |
| `ambience/castle_ambience_0.ogg` | `wind/mountain` | `amb_castle` | 10.00s | -2.85 | 143.5 | yes |
| `ambience/campfire_0.ogg` | `fire/camp` | `amb_campfire` | 10.00s | -2.85 | 190.7 | yes |
| `ambience/distant_battle_0.ogg` | `explosion/distant` | `amb_distant_battle` | 2.45s | -2.85 | 36.4 | yes |
| `music/main_menu_music_0.ogg` | `bed/playful` | `music_menu` | 16.00s | -2.85 | 230.0 | yes |
| `music/campaign_music_0.ogg` | `bed/warm` | `music_campaign` | 17.14s | -2.85 | 248.9 | yes |
| `music/victory_music_0.ogg` | `win/fanfare` | `victory` | 2.54s | -1.00 | 39.6 | no |
| `music/defeat_music_0.ogg` | `lose/descend` | `loss` | 3.07s | -1.00 | 45.4 | no |
| `music/battle_music_0.ogg` | `composite:kick/deep+tom/floor+tom/mid+rim/click+note/harp` | `music_battle` | 12.00s | -2.85 | 180.9 | yes |
