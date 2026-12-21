#!/usr/bin/env python3
"""Batch-generates the Battle Arena Draw cartoon-medieval audio library using
Earshot 1.0.0 (MIT license, CPU-only procedural/learned code synthesis).

Outputs:
  - Master WAVs (44.1 kHz 16-bit PCM, trimmed & normalized): e:/rakesh/earshot_masters/<rel>.wav
  - Optimized Android OGGs (via ffmpeg):                     e:/rakesh/game/assets/audio/<rel>.ogg
  - Full manifest & QA metrics:                              e:/rakesh/game/assets/audio/EARSHOT_MANIFEST.json

Does NOT overwrite existing files in assets/audio/sfx/.
"""

import json
import math
import pathlib
import subprocess
import sys
import tempfile
import time

import numpy as np
import soundfile as sf
from earshot.make import make

GAME_AUDIO_ROOT = pathlib.Path(r"e:\rakesh\game\assets\audio")
MASTER_ROOT = pathlib.Path(r"e:\rakesh\earshot_masters")
TARGET_SR = 44100
PEAK_TARGET = 0.891  # -1.0 dBFS anti-clip ceiling


# (relative_path_no_ext, earshot_sound_id, seed, dur_or_None, loop, is_music_or_ambience, event_tag, extra_axes)
SPECS: list[tuple] = [
    # --- UI SOUNDS ---
    ("ui/btn_click_0", "ui_pop/blip", 101, None, False, False, "ui_click", {"bright": 0.1}),
    ("ui/btn_click_1", "tock/wood", 102, None, False, False, "ui_click", {"bright": 0.05}),
    ("ui/btn_click_2", "pop/soft", 103, None, False, False, "ui_click", {"bright": 0.0}),
    ("ui/menu_heavy_0", "thump/book", 104, None, False, False, "ui_confirm", {"size": 0.15}),
    ("ui/menu_heavy_1", "thump/door", 105, None, False, False, "ui_confirm", {"size": 0.05}),
    ("ui/start_battle_whoosh_0", "whoosh/fast", 106, None, False, False, "battle_start", {"energy": 0.35}),
    ("ui/start_battle_whoosh_1", "whoosh/deep", 107, 0.9, False, False, "battle_start", {"energy": 0.3}),
    ("ui/back_0", "pop/soft", 108, None, False, False, "ui_back", {"bright": -0.25}),
    ("ui/back_1", "book/close", 109, None, False, False, "ui_back", {"bright": -0.15}),
    ("ui/popup_open_0", "open/drawer", 110, None, False, False, "ui_popup_open", {}),
    ("ui/popup_close_0", "close/drawer", 111, None, False, False, "ui_popup_close", {}),
    ("ui/unit_select_0", "pop/pluck", 112, None, False, False, "ui_unit_select", {"bright": 0.2}),
    ("ui/unit_select_1", "ui_pop/boop", 113, None, False, False, "ui_unit_select", {"bright": 0.1}),
    ("ui/error_0", "error/knock", 114, None, False, False, "ui_error", {}),

    # --- REWARDS ---
    ("rewards/unit_unlock_0", "purchase/chime", 201, None, False, False, "reward_unlock", {}),
    ("rewards/coin_collect_0", "coin/bright", 202, None, False, False, "reward_coin", {}),
    ("rewards/coin_collect_1", "coin/soft", 203, None, False, False, "reward_coin", {}),
    ("rewards/coins_handful_0", "coins/handful", 204, None, False, False, "reward_coins_big", {}),
    ("rewards/achievement_0", "level_up/fanfare", 205, None, False, False, "reward_achievement", {}),

    # --- COMBAT: SWORD & SPEAR ---
    ("combat/sword/sword_swing_0", "sword/swing", 301, None, False, False, "sword_swing", {}),
    ("combat/sword/sword_swing_1", "sword/swing", 302, None, False, False, "sword_swing", {"bright": 0.2}),
    ("combat/sword/sword_swing_2", "sword/swing", 303, None, False, False, "sword_swing", {"bright": -0.15}),
    ("combat/sword/sword_clash_0", "hit/metal", 304, None, False, False, "melee_hit", {}),
    ("combat/sword/sword_clash_1", "hit/metal", 305, None, False, False, "melee_hit", {"bright": 0.25}),
    ("combat/sword/sword_clash_2", "hit/metal", 306, None, False, False, "melee_hit", {"bright": -0.2}),
    ("combat/sword/heavy_sword_hit_0", "sword/cut", 307, None, False, False, "heavy_hit", {}),
    ("combat/sword/heavy_sword_hit_1", "hit/metal", 308, None, False, False, "heavy_hit", {"size": 0.35, "bright": -0.3}),
    ("combat/sword/spear_thrust_0", "swing/blade", 309, None, False, False, "spear_thrust", {"bright": 0.15}),
    ("combat/sword/spear_thrust_1", "whoosh/blade", 310, None, False, False, "spear_thrust", {"bright": -0.1}),

    # --- COMBAT: ARROWS ---
    ("combat/arrows/arrow_release_0", "bow/shot", 401, None, False, False, "bow_shot", {}),
    ("combat/arrows/arrow_release_1", "bow/shot", 402, None, False, False, "bow_shot", {"bright": 0.2}),
    ("combat/arrows/arrow_release_2", "bow/shot", 403, None, False, False, "bow_shot", {"bright": -0.15}),
    ("combat/arrows/arrow_fly_0", "whoosh/pass", 404, 0.45, False, False, "arrow_fly", {"size": -0.35}),
    ("combat/arrows/arrow_fly_1", "swish/blade", 405, None, False, False, "arrow_fly", {"bright": 0.2}),
    ("combat/arrows/arrow_hit_armor_0", "arrow/hit", 406, None, False, False, "arrow_hit", {}),
    ("combat/arrows/arrow_hit_armor_1", "arrow/hit", 407, None, False, False, "arrow_hit", {"hard": 0.3}),

    # --- COMBAT: SHIELDS ---
    ("combat/shields/shield_block_0", "shield/block", 501, None, False, False, "shield_block", {}),
    ("combat/shields/shield_block_1", "shield/block", 502, None, False, False, "shield_block", {"bright": 0.2}),
    ("combat/shields/shield_block_2", "shield/block", 503, None, False, False, "shield_block", {"bright": -0.2}),
    ("combat/shields/shield_break_0", "break/crate", 504, None, False, False, "shield_break", {}),
    ("combat/shields/shield_break_1", "break/rock", 505, None, False, False, "shield_break", {"size": -0.2}),

    # --- COMBAT: IMPACTS & MAGIC ---
    ("combat/impacts/hammer_hit_0", "swing/heavy", 601, None, False, False, "heavy_swing", {}),
    ("combat/impacts/hammer_hit_1", "hit/drop", 602, None, False, False, "heavy_hit", {"size": 0.3}),
    ("combat/impacts/ground_impact_0", "boom/deep", 603, None, False, False, "ground_impact", {}),
    ("combat/impacts/ground_impact_1", "kick/deep", 604, None, False, False, "ground_impact", {}),
    ("combat/impacts/critical_hit_0", "hit/crit", 605, None, False, False, "critical_hit", {}),
    ("combat/impacts/critical_hit_1", "hit/crit", 606, None, False, False, "critical_hit", {"bright": 0.2}),
    ("combat/impacts/magic_attack_0", "magic/cast", 607, None, False, False, "magic_attack", {}),
    ("combat/impacts/magic_attack_1", "sparkle/burst", 608, None, False, False, "magic_attack", {}),

    # --- COMBAT: EXPLOSIONS ---
    ("combat/explosions/explosion_0", "explosion/small", 701, None, False, False, "explosion", {}),
    ("combat/explosions/explosion_1", "explosion/near", 702, None, False, False, "explosion", {"size": -0.2}),
    ("combat/explosions/explosion_2", "explosion/distant", 703, 1.4, False, False, "explosion_far", {}),

    # --- SOLDIERS ---
    ("soldiers/footsteps/footstep_light_0", "step/lawn", 801, None, False, False, "footstep_light", {}),
    ("soldiers/footsteps/footstep_light_1", "step/leaves", 802, None, False, False, "footstep_light", {}),
    ("soldiers/footsteps/footstep_light_2", "step/lawn", 803, None, False, False, "footstep_light", {"hard": 0.2}),
    ("soldiers/footsteps/footstep_heavy_0", "step/mud", 804, None, False, False, "footstep_heavy", {}),
    ("soldiers/footsteps/footstep_heavy_1", "step/floorboard", 805, None, False, False, "footstep_heavy", {"bright": -0.25}),
    ("soldiers/footsteps/infantry_march_0", "tom/floor", 806, None, False, False, "march_step", {"size": 0.1}),
    ("soldiers/attack/battle_shout_0", "braam/swell", 811, 1.4, False, False, "battle_command", {"size": -0.15}),
    ("soldiers/attack/battle_shout_1", "braam/brass", 812, 1.2, False, False, "battle_command", {"size": -0.2}),
    ("soldiers/damage/soldier_damage_0", "hit/punch", 821, None, False, False, "soldier_damage", {}),
    ("soldiers/damage/soldier_damage_1", "hit/punch", 822, None, False, False, "soldier_damage", {"bright": -0.2}),
    ("soldiers/damage/soldier_damage_2", "hit/slap", 823, None, False, False, "soldier_damage", {"size": 0.2}),
    ("soldiers/death/soldier_defeat_0", "hit/drop", 831, None, False, False, "defeat", {}),
    ("soldiers/death/soldier_defeat_1", "thump/door", 832, None, False, False, "defeat", {"bright": -0.25}),
    ("soldiers/death/soldier_defeat_2", "hit/wood", 833, None, False, False, "defeat", {"bright": -0.2}),

    # --- ENVIRONMENT ---
    ("environment/victory_cheer_0", "crowd/cheer", 901, 2.8, False, False, "victory_cheer", {}),
    ("environment/defeat_crowd_0", "crowd/boo", 902, 2.2, False, False, "defeat_crowd", {}),
    ("environment/battle_horn_0", "braam/brass", 903, 1.8, False, False, "battle_horn", {}),
    ("environment/chest_open_0", "chest/open", 904, None, False, False, "chest_open", {}),

    # --- AMBIENCE (seamless loops, trimmed to compact mobile duration) ---
    ("ambience/battlefield_ambience_0", "wind/open", 1001, 10.0, True, True, "amb_battlefield", {}),
    ("ambience/wind_loop_0", "wind/trees", 1002, 10.0, True, True, "amb_wind", {}),
    ("ambience/castle_ambience_0", "wind/mountain", 1003, 10.0, True, True, "amb_castle", {}),
    ("ambience/campfire_0", "fire/camp", 1004, 10.0, True, True, "amb_campfire", {}),
    ("ambience/distant_battle_0", "explosion/distant", 1005, 6.0, True, True, "amb_distant_battle", {}),

    # --- MUSIC (Earshot built-in loops & fanfares) ---
    ("music/main_menu_music_0", "bed/playful", 1101, 16.0, True, True, "music_menu", {}),
    ("music/campaign_music_0", "bed/warm", 1102, 16.0, True, True, "music_campaign", {}),
    ("music/victory_music_0", "win/fanfare", 1103, None, False, True, "victory", {}),
    ("music/defeat_music_0", "lose/descend", 1104, None, False, True, "loss", {}),
]


def trim_and_normalize(data: np.ndarray, is_loop: bool) -> tuple[np.ndarray, float, float]:
    """Trims unwanted silence on one-shots, limits/normalizes peak to -1 dBFS,
    and returns (processed_audio, peak_dbfs, rms_dbfs)."""
    if data.ndim == 2:
        mono_env = np.max(np.abs(data), axis=1)
    else:
        mono_env = np.abs(data)

    peak_raw = float(np.max(mono_env))
    if peak_raw < 1e-6:
        return data, -96.0, -96.0

    if not is_loop:
        thresh = max(1e-4, peak_raw * 0.008)  # ~ -42 dB relative to peak
        idx = np.where(mono_env > thresh)[0]
        if len(idx) > 0:
            pad_in = int(0.006 * TARGET_SR)
            pad_out = int(0.035 * TARGET_SR)
            s0 = max(0, int(idx[0]) - pad_in)
            s1 = min(len(data), int(idx[-1]) + pad_out)
            data = data[s0:s1]

    # Gentle anti-click micro-fades for one-shots
    if not is_loop and len(data) > 200:
        fi = min(120, len(data) // 16)
        fo = min(400, len(data) // 8)
        fade_in = np.linspace(0.0, 1.0, fi, dtype=np.float32)
        fade_out = np.linspace(1.0, 0.0, fo, dtype=np.float32)
        if data.ndim == 2:
            data[:fi] *= fade_in[:, None]
            data[-fo:] *= fade_out[:, None]
        else:
            data[:fi] *= fade_in
            data[-fo:] *= fade_out

    peak = float(np.max(np.abs(data)))
    target = PEAK_TARGET if not is_loop else 0.72  # keep music/ambience comfortable
    if peak > 1e-6:
        data = data * (target / peak)

    peak_after = float(np.max(np.abs(data)))
    rms_after = float(np.sqrt(np.mean(data ** 2)))
    peak_db = 20.0 * math.log10(max(1e-6, peak_after))
    rms_db = 20.0 * math.log10(max(1e-6, rms_after))
    return data.astype(np.float32), round(peak_db, 2), round(rms_db, 2)


def encode_ogg(wav_path: pathlib.Path, ogg_path: pathlib.Path, is_loop: bool) -> None:
    ogg_path.parent.mkdir(parents=True, exist_ok=True)
    cmd = [
        "ffmpeg", "-y", "-loglevel", "error",
        "-i", str(wav_path),
        "-c:a", "libvorbis",
        "-q:a", "4" if is_loop else "3",
        "-ac", "2" if is_loop else "1",
        "-ar", str(TARGET_SR),
        str(ogg_path),
    ]
    subprocess.run(cmd, check=True)


def build_battle_music_from_earshot(tmp_dir: pathlib.Path) -> dict:
    """Synthesizes an original 12-second looping medieval war-march track exclusively
    from Earshot-rendered drum and harp/dulcimer one-shots."""
    rel = "music/battle_music_0"
    master_wav = MASTER_ROOT / f"{rel}.wav"
    out_ogg = GAME_AUDIO_ROOT / f"{rel}.ogg"
    master_wav.parent.mkdir(parents=True, exist_ok=True)

    # Render instrument one-shots using Earshot
    def render_part(name: str, sid: str, seed: int, pitch: str | None = None) -> np.ndarray:
        p = tmp_dir / f"{name}.wav"
        kwargs = {"sound": sid, "out": str(p), "seed": seed, "sr": TARGET_SR, "bits": 16, "mono": True}
        if pitch is not None:
            kwargs["pitch"] = pitch
        make(**kwargs)
        d, _ = sf.read(str(p), dtype="float32")
        if d.ndim == 2:
            d = d.mean(axis=1)
        return d

    kick = render_part("bkick", "kick/deep", 1201)
    tom = render_part("btom", "tom/floor", 1202)
    tom_hi = render_part("btom_hi", "tom/mid", 1203)
    rim = render_part("brim", "rim/click", 1204)
    harp_d = render_part("hd", "note/harp", 1205, pitch="D3")
    harp_a = render_part("ha", "note/harp", 1206, pitch="A3")
    harp_f = render_part("hf", "note/harp", 1207, pitch="F3")
    harp_g = render_part("hg", "note/harp", 1208, pitch="G3")
    harp_c = render_part("hc", "note/harp", 1209, pitch="C4")
    harp_e = render_part("he", "note/harp", 1210, pitch="E4")

    bpm = 120.0
    beat = 60.0 / bpm
    total_beats = 24  # 12.0s exact seamless loop at 120 BPM
    total_samples = int(total_beats * beat * TARGET_SR)
    buf = np.zeros(total_samples, dtype=np.float32)

    def mix(sample: np.ndarray, beat_pos: float, gain: float) -> None:
        start = int(beat_pos * beat * TARGET_SR)
        n = len(sample)
        end = min(total_samples, start + n)
        if end > start:
            buf[start:end] += sample[: end - start] * gain
        # Wrap tail gently for seamless looping
        overflow = (start + n) - total_samples
        if overflow > 0:
            ov = min(overflow, total_samples)
            buf[:ov] += sample[end - start : end - start + ov] * gain

    # Energetic cartoon-medieval battle percussion + heroic D-minor harp ostinato
    for b in range(total_beats):
        if b % 4 == 0:
            mix(kick, b, 0.52)
            mix(tom, b + 0.5, 0.30)
        elif b % 4 == 2:
            mix(tom, b, 0.44)
            mix(rim, b + 0.5, 0.25)
        else:
            mix(tom_hi, b, 0.26)
            mix(rim, b, 0.20)
        if b % 2 == 1:
            mix(kick, b + 0.75, 0.20)

    melody = [
        (0, harp_d, 0.48), (1.5, harp_a, 0.38), (2, harp_f, 0.40), (3, harp_g, 0.36),
        (4, harp_d, 0.48), (5.5, harp_a, 0.38), (6, harp_c, 0.44), (7, harp_a, 0.35),
        (8, harp_f, 0.46), (9.5, harp_c, 0.38), (10, harp_a, 0.40), (11, harp_g, 0.36),
        (12, harp_g, 0.46), (13.5, harp_c, 0.38), (14, harp_e, 0.42), (15, harp_d, 0.40),
        (16, harp_d, 0.50), (17.5, harp_a, 0.40), (18, harp_f, 0.44), (19, harp_c, 0.40),
        (20, harp_g, 0.46), (21, harp_f, 0.40), (22, harp_a, 0.42), (23, harp_e, 0.38),
    ]
    for bp, note, g in melody:
        mix(note, bp, g)

    # Slight stereo widening via gentle 11ms L/R Haas delay
    delay = int(0.011 * TARGET_SR)
    stereo = np.stack([buf, np.roll(buf, delay) * 0.96], axis=1)
    stereo, peak_db, rms_db = trim_and_normalize(stereo, True)
    sf.write(str(master_wav), stereo, TARGET_SR, subtype="PCM_16")
    encode_ogg(master_wav, out_ogg, True)
    return {
        "file": f"res://assets/audio/{rel}.ogg",
        "master_wav": str(master_wav),
        "earshot_id": "composite:kick/deep+tom/floor+tom/mid+rim/click+note/harp",
        "event": "music_battle",
        "duration_s": round(len(stereo) / TARGET_SR, 3),
        "sample_rate": TARGET_SR,
        "loop": True,
        "peak_dbfs": peak_db,
        "rms_dbfs": rms_db,
        "ogg_kb": round(out_ogg.stat().st_size / 1024.0, 1),
        "license": "MIT (Earshot 1.0.0 generated)",
    }


def main() -> None:
    t_all = time.time()
    manifest_entries: list[dict] = []
    errors: list[str] = []

    with tempfile.TemporaryDirectory() as tmp_str:
        tmp_dir = pathlib.Path(tmp_str)
        for i, spec in enumerate(SPECS, 1):
            rel, sid, seed, dur, loop, is_long, ev_tag, axes = spec
            raw_wav = tmp_dir / f"raw_{i}.wav"
            master_wav = MASTER_ROOT / f"{rel}.wav"
            out_ogg = GAME_AUDIO_ROOT / f"{rel}.ogg"
            master_wav.parent.mkdir(parents=True, exist_ok=True)
            try:
                kwargs = {
                    "sound": sid,
                    "out": str(raw_wav),
                    "seed": seed,
                    "sr": TARGET_SR,
                    "bits": 16,
                    "mono": not is_long,
                }
                if dur is not None:
                    kwargs["dur"] = dur
                if loop:
                    kwargs["loop"] = True
                kwargs.update(axes)
                make(**kwargs)
                data, sr = sf.read(str(raw_wav), dtype="float32")
                if sr != TARGET_SR:
                    raise RuntimeError(f"Unexpected sr {sr}")
                data, peak_db, rms_db = trim_and_normalize(data, loop)
                sf.write(str(master_wav), data, TARGET_SR, subtype="PCM_16")
                encode_ogg(master_wav, out_ogg, is_long)
                entry = {
                    "file": f"res://assets/audio/{rel}.ogg",
                    "master_wav": str(master_wav),
                    "earshot_id": sid,
                    "event": ev_tag,
                    "duration_s": round(len(data) / TARGET_SR, 3),
                    "sample_rate": TARGET_SR,
                    "loop": loop,
                    "peak_dbfs": peak_db,
                    "rms_dbfs": rms_db,
                    "ogg_kb": round(out_ogg.stat().st_size / 1024.0, 1),
                    "license": "MIT (Earshot 1.0.0 generated)",
                }
                manifest_entries.append(entry)
                print(f"[{i:02d}/{len(SPECS)}] OK {rel}.ogg ({entry['duration_s']:.2f}s, {entry['ogg_kb']:.1f} KB, peak {peak_db} dBFS) <- {sid}")
            except Exception as exc:
                errors.append(f"{rel} ({sid}): {exc}")
                print(f"[{i:02d}/{len(SPECS)}] ERR {rel}: {exc}", file=sys.stderr)

        # Build composite battle music loop from Earshot instruments
        try:
            b_entry = build_battle_music_from_earshot(tmp_dir)
            manifest_entries.append(b_entry)
            print(f"[MUSIC] OK music/battle_music_0.ogg ({b_entry['duration_s']:.2f}s, {b_entry['ogg_kb']:.1f} KB, peak {b_entry['peak_dbfs']} dBFS)")
        except Exception as exc:
            errors.append(f"music/battle_music_0: {exc}")
            print(f"[MUSIC] ERR battle_music_0: {exc}", file=sys.stderr)

    # Clean up smoke test file
    smoke = MASTER_ROOT / "ui" / "_smoke_test.wav"
    if smoke.exists():
        smoke.unlink()

    total_kb = round(sum(e["ogg_kb"] for e in manifest_entries), 1)
    summary = {
        "generator": "Leonxlnx/earshot 1.0.0 (MIT)",
        "total_files": len(manifest_entries),
        "total_ogg_kb": total_kb,
        "errors": errors,
        "files": manifest_entries,
    }
    manifest_path = GAME_AUDIO_ROOT / "EARSHOT_MANIFEST.json"
    manifest_path.write_text(json.dumps(summary, indent=2), encoding="utf-8")
    print(f"\nDONE in {time.time()-t_all:.1f}s | {len(manifest_entries)} files | {total_kb:.1f} KB OGG | {len(errors)} errors")
    if errors:
        sys.exit(1)


if __name__ == "__main__":
    main()
