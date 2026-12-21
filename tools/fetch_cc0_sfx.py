#!/usr/bin/env python3
"""Downloads a curated set of real CC0-licensed OGG sound effects from
Mcamento8/open-game-sfx-index (Kenney.nl CC0 packs) into assets/audio/sfx/.
"""

import json
import pathlib
import urllib.request

OUT_ROOT = pathlib.Path(__file__).resolve().parent.parent / "assets" / "audio" / "sfx"
INDEX_URL = "https://raw.githubusercontent.com/Mcamento8/open-game-sfx-index/main/index.json"


def get_bytes(url: str) -> bytes:
    req = urllib.request.Request(url, headers={"User-Agent": "Antigravity"})
    return urllib.request.urlopen(req, timeout=25).read()


def main() -> None:
    idx = json.loads(get_bytes(INDEX_URL).decode("utf-8"))
    by_id = {e["id"]: e for e in idx.get("sounds", [])}

    picks: dict[str, list[str]] = {
        "melee_hit": [
            "rpg-audio_knifeSlice",
            "rpg-audio_knifeSlice2",
            "impact-sounds_impactMetal_heavy_000",
            "impact-sounds_impactMetal_heavy_001",
        ],
        "heavy_hit": [
            "impact-sounds_impactPunch_heavy_000",
            "impact-sounds_impactPunch_heavy_001",
            "impact-sounds_impactPunch_heavy_002",
        ],
        "shield_block": [
            "impact-sounds_impactPlate_heavy_000",
            "impact-sounds_impactPlate_heavy_001",
            "impact-sounds_impactPlate_heavy_002",
        ],
        "bow_shot": [
            "rpg-audio_drawKnife1",
            "rpg-audio_drawKnife2",
            "rpg-audio_drawKnife3",
        ],
        "defeat": [
            "rpg-audio_dropLeather",
            "interface-sounds_drop_001",
            "interface-sounds_drop_002",
        ],
        "click": [
            "interface-sounds_select_001",
            "interface-sounds_select_002",
        ],
        "confirm": [
            "interface-sounds_confirmation_001",
            "interface-sounds_confirmation_002",
        ],
        "back": [
            "interface-sounds_back_001",
            "interface-sounds_back_002",
        ],
        "start": [
            "impact-sounds_impactBell_heavy_000",
        ],
        "unlock": [
            "interface-sounds_confirmation_003",
        ],
    }

    # Prefer real CC0 bow/swing/jingle sounds if present in index
    bow_hits = [
        k for k, e in by_id.items()
        if ("bow" in k.lower() or "swing" in k.lower())
        and "cc0" in str(e.get("license", "")).lower()
        and e.get("download_url_ogg")
    ]
    if bow_hits:
        picks["bow_shot"] = sorted(bow_hits)[:3]
        print("Found CC0 bow/swing:", picks["bow_shot"])

    jingle_hits = [
        k for k, e in by_id.items()
        if ("jingle" in k.lower() or "victory" in k.lower())
        and "cc0" in str(e.get("license", "")).lower()
        and e.get("download_url_ogg")
    ]
    if jingle_hits:
        picks["victory"] = [sorted(jingle_hits)[0]]
        print("Found CC0 victory:", picks["victory"])

    OUT_ROOT.mkdir(parents=True, exist_ok=True)
    total = 0
    manifest: dict[str, list[dict]] = {}
    for group, ids in picks.items():
        manifest[group] = []
        for i, sid in enumerate(ids):
            e = by_id.get(sid)
            if not e:
                print("  MISSING:", sid)
                continue
            url = e.get("download_url_ogg") or e.get("download_url_wav")
            if not url:
                continue
            lic = str(e.get("license", ""))
            if "cc0" not in lic.lower() and "public" not in lic.lower():
                print("  SKIP non-CC0:", sid, lic)
                continue
            ext = ".ogg" if e.get("download_url_ogg") else ".wav"
            fname = f"{group}_{i}{ext}"
            data = get_bytes(url)
            (OUT_ROOT / fname).write_bytes(data)
            total += len(data)
            manifest[group].append({
                "file": fname,
                "id": sid,
                "pack": e.get("pack"),
                "license": lic,
                "source": e.get("source"),
            })
            print(f"  OK {fname} ({len(data)/1024:.1f} KB) [{lic}] <- {sid}")

    (OUT_ROOT / "ATTRIBUTION.json").write_text(json.dumps(manifest, indent=2), encoding="utf-8")
    print(f"\nTotal CC0 SFX downloaded: {total/1024:.1f} KB across {sum(len(v) for v in manifest.values())} files")


if __name__ == "__main__":
    main()
