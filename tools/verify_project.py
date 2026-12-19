#!/usr/bin/env python3
"""Static validator for the Battle Arena Draw Godot 4 project.

Verifies:
- All res:// references resolve to real files
- Unique class_name declarations across all GDScript files
- Balanced delimiters, tab indentation, and no Godot 3 yield() leftovers
- Valid .tscn/.tres load_steps and ExtResource references
- Valid icon.svg XML
"""

import os
import re
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def res_to_path(res_uri: str) -> Path:
    return ROOT / res_uri[6:].replace("/", os.sep)


def main() -> int:
    errors: list[str] = []
    warnings: list[str] = []
    res_refs = 0

    for p in ROOT.rglob("*"):
        if ".godot" in p.parts:
            continue
        if p.suffix not in {".godot", ".tscn", ".tres", ".gd"}:
            continue
        text = p.read_text(encoding="utf-8")
        for m in re.finditer(r"res://[A-Za-z0-9_./\-]+", text):
            res_refs += 1
            if not res_to_path(m.group(0)).exists():
                errors.append(f"Missing resource {m.group(0)} in {p.relative_to(ROOT)}")

    classes: dict[str, str] = {}
    gd_files = sorted(p for p in ROOT.rglob("*.gd") if ".godot" not in p.parts)
    for p in gd_files:
        text = p.read_text(encoding="utf-8")
        m = re.search(r"^class_name\s+(\w+)", text, re.M)
        if m:
            cname = m.group(1)
            if cname in classes:
                errors.append(f"Duplicate class_name {cname}: {classes[cname]} & {p.relative_to(ROOT)}")
            classes[cname] = str(p.relative_to(ROOT))
        for idx, line in enumerate(text.splitlines(), 1):
            if re.match(r"^ +[^ \t]", line) and not line.strip().startswith("*"):
                warnings.append(f"{p.relative_to(ROOT)}:{idx}: leading spaces instead of tab")
            if "yield(" in line:
                errors.append(f"{p.relative_to(ROOT)}:{idx}: Godot 3 yield() used")
        stripped = re.sub(r'"(?:\\.|[^"\\])*"', '""', text)
        stripped = re.sub(r"#.*", "", stripped)
        for op, cl in [("(", ")"), ("[", "]"), ("{", "}")]:
            if stripped.count(op) != stripped.count(cl):
                errors.append(
                    f"{p.relative_to(ROOT)}: unbalanced {op}{cl} ({stripped.count(op)} vs {stripped.count(cl)})"
                )

    scene_and_res = [
        p for p in list(ROOT.rglob("*.tscn")) + list(ROOT.rglob("*.tres")) if ".godot" not in p.parts
    ]
    for p in scene_and_res:
        text = p.read_text(encoding="utf-8")
        header = text.splitlines()[0]
        m = re.search(r"load_steps=(\d+)", header)
        ext_count = len(re.findall(r"^\[ext_resource\b", text, re.M))
        sub_count = len(re.findall(r"^\[sub_resource\b", text, re.M))
        expected = ext_count + sub_count + 1
        if m and int(m.group(1)) != expected:
            errors.append(f"{p.relative_to(ROOT)}: load_steps={m.group(1)} expected {expected}")
        ext_ids = set(re.findall(r'^\[ext_resource[^\]]*id="([^"]+)"', text, re.M))
        for ref_id in re.findall(r'ExtResource\("([^"]+)"\)', text):
            if ref_id not in ext_ids:
                errors.append(f"{p.relative_to(ROOT)}: unresolved ExtResource id={ref_id}")

    ET.parse(ROOT / "icon.svg")

    if not (ROOT / "export_presets.cfg").exists():
        errors.append("Missing export_presets.cfg")

    print(f"Battle Arena Draw Static Validation")
    print(f"  GDScript files: {len(gd_files)}")
    print(f"  Scenes/Resources: {len(scene_and_res)}")
    print(f"  Registered classes ({len(classes)}): {', '.join(sorted(classes.keys()))}")
    print(f"  res:// references checked: {res_refs}")
    print(f"  Errors: {len(errors)} | Warnings: {len(warnings)}")
    for e in errors:
        print("  ERROR:", e)
    for w in warnings:
        print("  WARN:", w)
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
