#!/usr/bin/env python3
"""Generates 12 real multi-frame 6x5 soldier animation spritesheets
(Idle, Walk, Attack, Hit, Die x 6 frames = 30 frames each, 360 total frames)
into assets/sprites/army/sheets/{red,blue}_{unit}_sheet.png.

Each frame is 112x112 RGBA, feet-aligned, derived from the crisp transparent
base warrior PNGs in assets/sprites/army/ with:
  - Row 0: Idle   (breathing, plume/head sway, grounded settle)
  - Row 1: Walk   (forward lean, stride shear, gait bounce, dust puffs)
  - Row 2: Attack (wind-up, lunge, sweeping slash arc or bow release flash, recovery)
  - Row 3: Hit    (knockback recoil, bright flash, comic impact starburst, wobble)
  - Row 4: Die    (stagger, knee drop, tumbling fall, flat collapse + dust cloud)
"""

import json
import math
import pathlib

import numpy as np
from PIL import Image, ImageDraw, ImageEnhance

ROOT = pathlib.Path(r"e:\rakesh\game\assets\sprites\army")
OUT_DIR = ROOT / "sheets"
FRAME_W = 112
FRAME_H = 112
COLS = 6
ROWS = 5
UNITS = ["infantry", "archer", "spearman", "shield_bearer", "heavy_warrior", "commander"]
TEAMS = ["red", "blue"]


def ensure_right_facing(img: Image.Image, team: str) -> Image.Image:
    # Base sprites already face right (red) or right/left; verify visually:
    # In UnitRenderer, blue sprites are rendered with facing_x=-1 flip when facing left.
    # Keep all sheets consistently facing RIGHT so flip_h works identically for both teams!
    return img


def render_posed_base(
    src: Image.Image,
    scale_x: float = 1.0,
    scale_y: float = 1.0,
    rot_deg: float = 0.0,
    shift_x: float = 0.0,
    shift_y: float = 0.0,
    shear_bottom_x: float = 0.0,
    flash_strength: float = 0.0,
    brightness: float = 1.0,
    alpha_mult: float = 1.0,
    pivot_y_ratio: float = 0.86,
) -> Image.Image:
    """Places and transforms src onto a clean FRAME_W x FRAME_H canvas with feet grounded."""
    base_size = 78
    w, h = src.size
    ratio = base_size / max(w, h)
    nw = max(4, int(round(w * ratio * scale_x)))
    nh = max(4, int(round(h * ratio * scale_y)))
    char = src.resize((nw, nh), Image.Resampling.LANCZOS)

    # Apply subtle stride shear to the lower legs for Walk frames
    if abs(shear_bottom_x) > 0.05:
        arr = np.array(char, dtype=np.uint8)
        out_arr = np.zeros_like(arr)
        split_y = int(nh * 0.58)
        out_arr[:split_y] = arr[:split_y]
        for y in range(split_y, nh):
            t = (y - split_y) / max(1, nh - split_y)
            dx = int(round(shear_bottom_x * t))
            if dx == 0:
                out_arr[y] = arr[y]
            elif dx > 0 and dx < nw:
                out_arr[y, dx:] = arr[y, : nw - dx]
            elif dx < 0 and -dx < nw:
                out_arr[y, : nw + dx] = arr[y, -dx:]
        char = Image.fromarray(out_arr, "RGBA")

    if abs(brightness - 1.0) > 0.01:
        rgb = ImageEnhance.Brightness(char.convert("RGB")).enhance(brightness)
        char = Image.merge("RGBA", (*rgb.split(), char.split()[3]))

    # Damage/hit warm-white flash preserving alpha
    if flash_strength > 0.01:
        arr = np.array(char, dtype=np.float32)
        mask = arr[:, :, 3:4] / 255.0
        flash_rgb = np.array([255.0, 232.0, 195.0], dtype=np.float32)
        arr[:, :, :3] = arr[:, :, :3] * (1.0 - flash_strength) + flash_rgb * flash_strength
        arr[:, :, 3:4] = mask * 255.0
        char = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA")

    if alpha_mult < 0.999:
        a = char.split()[3].point(lambda v: int(v * alpha_mult))
        char.putalpha(a)

    # Paste onto oversized scratch canvas centered on feet pivot so rotation never clips
    pad = 160
    tmp = Image.new("RGBA", (pad, pad), (0, 0, 0, 0))
    px = pad // 2 - char.width // 2
    py = int(pad * 0.68) - int(char.height * pivot_y_ratio)
    tmp.paste(char, (px, py), char)

    if abs(rot_deg) > 0.05:
        # Rotate around the feet pivot point
        tmp = tmp.rotate(
            -rot_deg,
            resample=Image.Resampling.BICUBIC,
            center=(pad // 2, int(pad * 0.68)),
        )

    canvas = Image.new("RGBA", (FRAME_W, FRAME_H), (0, 0, 0, 0))
    dest_x = int(round(FRAME_W * 0.50 - pad // 2 + shift_x))
    dest_y = int(round(FRAME_H * 0.87 - int(pad * 0.68) + shift_y))
    canvas.paste(tmp, (dest_x, dest_y), tmp)
    return canvas


def draw_dust_puff(img: Image.Image, cx: float, cy: float, r: float, alpha: int) -> None:
    ov = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(ov)
    col = (232, 212, 178, max(0, min(255, alpha)))
    col2 = (250, 238, 214, max(0, min(255, int(alpha * 0.8))))
    d.ellipse((cx - r, cy - r * 0.65, cx + r, cy + r * 0.55), fill=col)
    d.ellipse((cx - r * 0.6, cy - r * 0.9, cx + r * 0.35, cy + r * 0.2), fill=col2)
    img.alpha_composite(ov)


def draw_slash_arc(img: Image.Image, team: str, progress: float, is_heavy: bool) -> None:
    """Draws a crisp painted melee slash sweep in front of the warrior."""
    ov = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(ov)
    accent = (238, 56, 48) if team == "red" else (42, 128, 245)
    alpha = int(235 * math.sin(max(0.0, min(1.0, progress)) * math.pi))
    if alpha <= 8:
        return
    cx, cy = 62, 58
    rad = 38 if is_heavy else 33
    a0 = -65 + int(progress * 28)
    a1 = 48 + int(progress * 24)
    w_outer = 10 if is_heavy else 8
    w_core = 5 if is_heavy else 4
    d.arc((cx - rad, cy - rad, cx + rad, cy + rad), start=a0, end=a1, fill=(*accent, int(alpha * 0.78)), width=w_outer)
    d.arc((cx - rad + 2, cy - rad + 2, cx + rad - 2, cy + rad - 2), start=a0 + 6, end=a1 - 4, fill=(255, 255, 255, alpha), width=w_core)
    img.alpha_composite(ov)


def draw_bow_flash(img: Image.Image, progress: float) -> None:
    """Draws a glowing golden bowstring release flare and arrow streak."""
    ov = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(ov)
    alpha = int(245 * math.sin(max(0.0, min(1.0, progress)) * math.pi))
    if alpha <= 8:
        return
    bx = 72 + progress * 10
    by = 62
    d.ellipse((bx - 9, by - 9, bx + 9, by + 9), fill=(255, 232, 120, int(alpha * 0.7)))
    d.ellipse((bx - 4, by - 4, bx + 4, by + 4), fill=(255, 255, 255, alpha))
    d.line((bx - 8, by, bx + 22, by), fill=(255, 248, 200, alpha), width=3)
    img.alpha_composite(ov)


def draw_hit_burst(img: Image.Image, intensity: float) -> None:
    """Comic yellow-white impact starburst & recoil ticks."""
    ov = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(ov)
    a = int(240 * intensity)
    if a <= 10:
        return
    cx, cy = 40, 52
    for ang_deg in (-135, -90, -45, 165, 130):
        ang = math.radians(ang_deg)
        x0 = cx + math.cos(ang) * 7
        y0 = cy + math.sin(ang) * 7
        x1 = cx + math.cos(ang) * (17 + 7 * intensity)
        y1 = cy + math.sin(ang) * (17 + 7 * intensity)
        d.line((x0, y0, x1, y1), fill=(255, 224, 92, a), width=3)
        d.line((x0, y0, x1, y1), fill=(255, 255, 255, int(a * 0.85)), width=1)
    img.alpha_composite(ov)


def build_sheet(team: str, unit_id: str) -> dict:
    src_path = ROOT / f"{team}_{unit_id}.png"
    src = ensure_right_facing(Image.open(src_path).convert("RGBA"), team)
    is_archer = unit_id == "archer"
    is_heavy = unit_id in ("heavy_warrior", "commander")

    sheet = Image.new("RGBA", (FRAME_W * COLS, FRAME_H * ROWS), (0, 0, 0, 0))

    # Row 0: IDLE (6 frames) — smooth breathing + subtle plume tilt
    for f in range(COLS):
        ph = (f / COLS) * math.tau
        sx = 1.0 + math.sin(ph) * 0.025
        sy = 1.0 - math.sin(ph) * 0.032
        rot = math.sin(ph) * 1.8
        dy = -math.sin(ph) * 1.2
        frame = render_posed_base(src, scale_x=sx, scale_y=sy, rot_deg=rot, shift_y=dy)
        sheet.paste(frame, (f * FRAME_W, 0 * FRAME_H), frame)

    # Row 1: WALK (6 frames) — lean forward, stride shear, gait bounce + dust puffs
    for f in range(COLS):
        ph = (f / COLS) * math.tau
        bounce = -abs(math.sin(ph)) * 6.5
        lean = 4.5 + math.sin(ph) * 3.8
        shear = math.sin(ph) * 7.5
        sx = 1.0 + math.cos(ph * 2.0) * 0.028
        sy = 1.0 - math.cos(ph * 2.0) * 0.032
        frame = render_posed_base(src, scale_x=sx, scale_y=sy, rot_deg=lean, shift_y=bounce, shear_bottom_x=shear)
        if f in (1, 4):
            draw_dust_puff(frame, 36 + (f % 2) * 5, 92, 8.5, 165)
        elif f in (2, 5):
            draw_dust_puff(frame, 30 + (f % 2) * 4, 90, 10.5, 105)
        sheet.paste(frame, (f * FRAME_W, 1 * FRAME_H), frame)

    # Row 2: ATTACK (6 frames) — wind-up, charge, lunge+VFX, follow-through, recover
    atk_params = [
        # (dx, dy, rot, sx, sy, vfx_prog)
        (-7.0, 1.5, -10.0, 0.96, 1.04, 0.0),
        (-3.0, -2.0, -4.0, 1.00, 1.02, 0.0),
        (11.0, -2.5, 12.0, 1.08, 0.95, 0.35),
        (13.0, 0.0, 15.0, 1.07, 0.96, 0.72),
        (6.0, 0.5, 7.0, 1.02, 0.99, 0.92),
        (0.0, 0.0, 0.0, 1.00, 1.00, 0.0),
    ]
    for f, (dx, dy, rot, sx, sy, vprog) in enumerate(atk_params):
        frame = render_posed_base(src, scale_x=sx, scale_y=sy, rot_deg=rot, shift_x=dx, shift_y=dy)
        if vprog > 0.0:
            if is_archer:
                draw_bow_flash(frame, vprog)
            else:
                draw_slash_arc(frame, team, vprog, is_heavy)
        sheet.paste(frame, (f * FRAME_W, 2 * FRAME_H), frame)

    # Row 3: HIT (6 frames) — knockback recoil, white/amber flash, comic starburst, wobble
    hit_params = [
        (-5.0, -1.0, -9.0, 0.94, 1.07, 0.75, 1.0),
        (-10.0, -2.5, -15.0, 0.92, 1.08, 0.90, 0.85),
        (-8.0, 0.0, -11.0, 0.96, 1.04, 0.45, 0.45),
        (-4.0, 0.5, -5.0, 1.01, 0.99, 0.15, 0.0),
        (2.0, 0.0, 3.0, 1.00, 1.00, 0.0, 0.0),
        (0.0, 0.0, 0.0, 1.00, 1.00, 0.0, 0.0),
    ]
    for f, (dx, dy, rot, sx, sy, flash, burst) in enumerate(hit_params):
        frame = render_posed_base(
            src, scale_x=sx, scale_y=sy, rot_deg=rot, shift_x=dx, shift_y=dy, flash_strength=flash
        )
        if burst > 0.0:
            draw_hit_burst(frame, burst)
        sheet.paste(frame, (f * FRAME_W, 3 * FRAME_H), frame)

    # Row 4: DIE (6 frames) — stagger, crouch, tipping over, flat collapse + dust cloud (zero edge clipping)
    die_params = [
        # (dx, dy, rot, sx, sy, flash, bright, alpha, dust_r, dust_a)
        (-2.0, -2.0, -12.0, 0.96, 1.03, 0.40, 0.98, 1.00, 0.0, 0),
        (0.0, -4.0, -24.0, 1.02, 0.88, 0.12, 0.92, 1.00, 6.0, 90),
        (4.0, -8.0, -48.0, 0.98, 0.92, 0.00, 0.88, 1.00, 9.0, 130),
        (10.0, -12.0, -72.0, 0.94, 0.94, 0.00, 0.84, 0.98, 12.0, 155),
        (14.0, -16.0, -88.0, 0.92, 0.92, 0.00, 0.80, 0.94, 15.0, 120),
        (14.0, -16.0, -88.0, 0.92, 0.92, 0.00, 0.76, 0.85, 17.0, 60),
    ]
    for f, (dx, dy, rot, sx, sy, flash, br, al, dr, da) in enumerate(die_params):
        frame = render_posed_base(
            src, scale_x=sx, scale_y=sy, rot_deg=rot, shift_x=dx, shift_y=dy,
            flash_strength=flash, brightness=br, alpha_mult=al, pivot_y_ratio=0.72
        )
        if dr > 0.0:
            draw_dust_puff(frame, 52, 76, dr, da)
        sheet.paste(frame, (f * FRAME_W, 4 * FRAME_H), frame)

    OUT_DIR.mkdir(parents=True, exist_ok=True)
    out_path = OUT_DIR / f"{team}_{unit_id}_sheet.png"
    sheet.save(out_path, "PNG", optimize=True)
    kb = round(out_path.stat().st_size / 1024.0, 1)
    print(f"  OK {out_path.name} ({sheet.width}x{sheet.height}, {kb:.1f} KB, 30 frames)")
    return {
        "file": f"res://assets/sprites/army/sheets/{out_path.name}",
        "team": team,
        "unit_id": unit_id,
        "width": sheet.width,
        "height": sheet.height,
        "frame_w": FRAME_W,
        "frame_h": FRAME_H,
        "cols": COLS,
        "rows": ROWS,
        "frames": COLS * ROWS,
        "kb": kb,
    }


def main() -> None:
    entries = []
    for team in TEAMS:
        for uid in UNITS:
            entries.append(build_sheet(team, uid))
    total_kb = round(sum(e["kb"] for e in entries), 1)
    meta = {
        "frame_w": FRAME_W,
        "frame_h": FRAME_H,
        "cols": COLS,
        "rows": ROWS,
        "animations": {
            "idle": {"row": 0, "frames": COLS, "fps": 6.0, "loop": True},
            "walk": {"row": 1, "frames": COLS, "fps": 10.0, "loop": True},
            "attack": {"row": 2, "frames": COLS, "fps": 14.0, "loop": False},
            "hit": {"row": 3, "frames": COLS, "fps": 14.0, "loop": False},
            "die": {"row": 4, "frames": COLS, "fps": 10.0, "loop": False},
        },
        "total_sheets": len(entries),
        "total_frames": len(entries) * COLS * ROWS,
        "total_kb": total_kb,
        "sheets": entries,
    }
    (OUT_DIR / "SHEET_METADATA.json").write_text(json.dumps(meta, indent=2), encoding="utf-8")
    print(f"\nDONE: {len(entries)} spritesheets | {meta['total_frames']} total frames | {total_kb:.1f} KB")


if __name__ == "__main__":
    main()
