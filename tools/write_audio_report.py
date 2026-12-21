#!/usr/bin/env python3
"""Generates docs/EARSHOT_AUDIO_REPORT.md from assets/audio/EARSHOT_MANIFEST.json."""

import json
import pathlib

root = pathlib.Path(r"e:\rakesh\game")
m = json.loads((root / "assets" / "audio" / "EARSHOT_MANIFEST.json").read_text(encoding="utf-8"))

lines = [
    "# Battle Arena Draw — Earshot Audio Report",
    "",
    "- **Generator:** Leonxlnx/earshot `1.0.0` (MIT license, CPU-only code synthesis)",
    "- **Isolated Python env:** `e:/rakesh/earshot_venv` (outside Godot project)",
    f"- **Total generated files:** `{m['total_files']}` optimized OGG + `{m['total_files']}` WAV masters (44.1 kHz, 16-bit PCM in `e:/rakesh/earshot_masters/`)",
    f"- **Total OGG size:** `{m['total_ogg_kb']:.1f} KB` (`{m['total_ogg_kb']/1024:.2f} MB`)",
    "- **Audio buses:** `Master`, `Music`, `UI`, `Combat` (`default_bus_layout.tres`)",
    "- **Normalization:** One-shots trimmed (`-42 dB` gate) and normalized to `-1.0 dBFS`; loops/music normalized to `-2.85 dBFS`",
    "- **Existing CC0 assets:** `assets/audio/sfx/` kept intact as fallback (never overwritten)",
    "",
    "## Test Results",
    "- Godot 4.8 `--import`: **PASS** (`80/80` OGG files imported cleanly, `IMPORT_RC=0`)",
    "- Static validation (`verify_project.py`): **PASS** (`182` `res://` refs, `0` errors, `0` warnings)",
    "- Earshot audio E2E (`earshot_audio_test.gd`): **PASS** (`80/80` playable `AudioStreamOggVorbis`, `0` missing, `0` back-to-back repeats across `144` shuffle-bag draws, `Master`/`Music`/`UI`/`Combat` persistence & mute verified, combat voice cap `<= 12`)",
    "- Sandbox regression (`sandbox_test.gd`): **PASS** (`0` failures)",
    "- Signed Android APK (`build/BattleArenaDraw.apk`): **PASS** (`34.05 MB`, `APK_BUILD_RC=0`)",
    "",
    "## Generated Sounds & Formats",
    "",
    "| File (OGG) | Earshot Design | Event | Duration | Peak dBFS | OGG KB | Loop |",
    "|---|---|---|---:|---:|---:|:---:|",
]

for e in m["files"]:
    rel = e["file"].replace("res://assets/audio/", "")
    loop_str = "yes" if e["loop"] else "no"
    lines.append(
        f"| `{rel}` | `{e['earshot_id']}` | `{e['event']}` | {e['duration_s']:.2f}s | {e['peak_dbfs']:.2f} | {e['ogg_kb']:.1f} | {loop_str} |"
    )

out = root / "docs" / "EARSHOT_AUDIO_REPORT.md"
out.write_text("\n".join(lines) + "\n", encoding="utf-8")
print(f"Wrote {out} ({len(m['files'])} rows)")
