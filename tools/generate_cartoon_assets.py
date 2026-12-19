#!/usr/bin/env python3
"""Generates original 2D cartoon sprite sheets and UI/parallax art for Battle Arena Draw.

Uses 4x supersampling with Pillow for crisp anti-aliased comic outlines, highlights,
and real multi-frame idle/march/flag-wave animations (zero copyrighted assets).
"""

import math
from pathlib import Path
from PIL import Image, ImageDraw

OUT_DIR = Path(__file__).resolve().parent.parent / "assets" / "sprites"
SS = 4  # 4x supersampling factor


def _new_canvas(w: int, h: int) -> Image.Image:
    return Image.new("RGBA", (w * SS, h * SS), (0, 0, 0, 0))


def _save_downsampled(img: Image.Image, path: Path, w: int, h: int) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    out = img.resize((w, h), Image.Resampling.LANCZOS)
    out.save(path, "PNG", optimize=True)


def _rot_pt(px: float, py: float, ox: float, oy: float, ang: float) -> tuple[float, float]:
    c, s = math.cos(ang), math.sin(ang)
    dx, dy = px - ox, py - oy
    return ox + dx * c - dy * s, oy + dx * s + dy * c


def draw_soldier_frame(
    team: str,
    phase: float,
    marching: bool,
    size: int = 96,
) -> Image.Image:
    """Renders one 96x96 cartoon soldier frame with bold outlines and layered shading."""
    img = _new_canvas(size, size)
    d = ImageDraw.Draw(img)
    s = SS

    is_red = team == "red"
    facing = 1.0 if is_red else -1.0
    ink = (30, 36, 48, 255)
    body_main = (229, 62, 62, 255) if is_red else (45, 122, 230, 255)
    body_dark = (178, 36, 36, 255) if is_red else (28, 84, 182, 255)
    body_hi = (255, 130, 120, 255) if is_red else (118, 178, 255, 255)
    gold = (244, 182, 34, 255)
    steel = (214, 224, 238, 255)
    steel_dark = (146, 160, 182, 255)
    skin = (252, 218, 184, 255)
    boot = (72, 52, 42, 255)

    t = phase * math.tau
    if marching:
        stride_l = math.sin(t)
        stride_r = -math.sin(t)
        lift_l = max(0.0, math.cos(t)) * 5.0
        lift_r = max(0.0, -math.cos(t)) * 5.0
        bob = -abs(math.sin(t)) * 4.5
        squash_x = 1.0 + math.sin(t * 2.0) * 0.03
        squash_y = 1.0 - math.sin(t * 2.0) * 0.03
        lean = 4.0 * facing
        arm_swing = math.sin(t) * 0.42
        plume_wave = math.sin(t + 0.8) * 6.0
    else:
        stride_l = -0.18
        stride_r = 0.18
        lift_l = 0.0
        lift_r = 0.0
        bob = math.sin(t) * 1.8
        squash_x = 1.0 - math.sin(t) * 0.025
        squash_y = 1.0 + math.sin(t) * 0.025
        lean = 0.0
        arm_swing = math.sin(t) * 0.08
        plume_wave = math.sin(t + 0.6) * 3.5

    cx = size * 0.5
    ground_y = 82.0
    hip_y = ground_y - 19.0 + bob
    ow = int(2.6 * s)

    # Ground shadow
    sh_rx = (19.0 + (2.0 if not marching else -abs(math.sin(t)) * 3.0)) * s
    sh_ry = 5.5 * s
    d.ellipse([cx * s - sh_rx, (ground_y + 1) * s - sh_ry, cx * s + sh_rx, (ground_y + 1) * s + sh_ry], fill=(24, 34, 52, 65))

    # Helper to draw a boot + leg
    def draw_leg(side_x: float, stride: float, lift: float) -> None:
        lx0 = cx + side_x * facing
        ly0 = hip_y
        foot_x = lx0 + stride * 12.0 * facing
        foot_y = ground_y - lift
        d.line([(lx0 * s, ly0 * s), (foot_x * s, (foot_y - 3) * s)], fill=ink, width=int(10 * s))
        d.line([(lx0 * s, ly0 * s), (foot_x * s, (foot_y - 3) * s)], fill=body_dark, width=int(5.5 * s))
        # Boot oval
        bx = foot_x + 3.0 * facing
        d.ellipse([(bx - 7.5) * s, (foot_y - 5.5) * s, (bx + 7.5) * s, (foot_y + 3.5) * s], fill=boot, outline=ink, width=ow)

    # Back leg
    draw_leg(-6.0, stride_l, lift_l)

    # Back sword arm + gleaming sword (connected from shoulder)
    shoulder_back_x = cx + 10.0 * facing + lean * 0.45
    shoulder_y = hip_y - 14.0
    sword_angle = (-0.85 if is_red else (math.pi + 0.85)) + arm_swing * facing
    hilt_x = shoulder_back_x + 11.0 * facing
    hilt_y = shoulder_y + 1.0 + math.sin(t) * (2.5 if marching else 0.8)
    # Visible armored arm connecting shoulder to sword hilt
    d.line([(shoulder_back_x * s, shoulder_y * s), (hilt_x * s, hilt_y * s)], fill=ink, width=int(9.5 * s))
    d.line([(shoulder_back_x * s, shoulder_y * s), (hilt_x * s, hilt_y * s)], fill=body_main, width=int(5.2 * s))
    tip_x, tip_y = _rot_pt(hilt_x + 28.0, hilt_y, hilt_x, hilt_y, sword_angle)
    cross_1 = _rot_pt(hilt_x + 2.0, hilt_y - 6.5, hilt_x, hilt_y, sword_angle)
    cross_2 = _rot_pt(hilt_x + 2.0, hilt_y + 6.5, hilt_x, hilt_y, sword_angle)
    # Blade
    edge_a = _rot_pt(hilt_x + 2.0, hilt_y - 3.6, hilt_x, hilt_y, sword_angle)
    edge_b = _rot_pt(hilt_x + 2.0, hilt_y + 3.6, hilt_x, hilt_y, sword_angle)
    d.polygon([(edge_a[0] * s, edge_a[1] * s), (tip_x * s, tip_y * s), (edge_b[0] * s, edge_b[1] * s)], fill=steel, outline=ink, width=int(2.2 * s))
    # Blade highlight streak
    hi_mid = ((edge_a[0] + tip_x) * 0.5, (edge_a[1] + tip_y) * 0.5)
    d.line([(edge_a[0] * s, edge_a[1] * s), (hi_mid[0] * s, hi_mid[1] * s)], fill=(255, 255, 255, 210), width=int(1.6 * s))
    # Guard & pommel
    d.line([(cross_1[0] * s, cross_1[1] * s), (cross_2[0] * s, cross_2[1] * s)], fill=gold, width=int(3.6 * s))
    d.ellipse([(hilt_x - 3.6) * s, (hilt_y - 3.6) * s, (hilt_x + 3.6) * s, (hilt_y + 3.6) * s], fill=gold, outline=ink, width=int(1.6 * s))

    # Front leg
    draw_leg(6.0, stride_r, lift_r)

    # Torso (cartoon rounded tunic/breastplate)
    tx = cx + lean * 0.4
    tw = 15.0 * squash_x
    th = 16.5 * squash_y
    torso_y = hip_y - 10.0
    d.rounded_rectangle(
        [(tx - tw) * s, (torso_y - th) * s, (tx + tw) * s, (torso_y + th * 0.65) * s],
        radius=int(9 * s),
        fill=body_main,
        outline=ink,
        width=ow,
    )
    # Armor highlight
    d.ellipse([(tx - tw * 0.65) * s, (torso_y - th * 0.8) * s, (tx + tw * 0.25) * s, (torso_y - th * 0.1) * s], fill=body_hi)
    # Belt with gold buckle
    belt_y = torso_y + 3.0
    d.rectangle([(tx - tw + 1) * s, (belt_y - 3) * s, (tx + tw - 1) * s, (belt_y + 3.5) * s], fill=ink)
    d.rectangle([(tx - 4.5) * s, (belt_y - 3.6) * s, (tx + 4.5) * s, (belt_y + 4.0) * s], fill=gold, outline=ink, width=int(1.4 * s))

    # Front cape/plume behind head
    hx = cx + lean * 0.75
    hy = torso_y - th - 9.0
    plume_pts = [
        ((hx - 2.0 * facing) * s, (hy - 13.5) * s),
        ((hx - 14.0 * facing) * s, (hy - 21.0 + plume_wave * 0.6) * s),
        ((hx - 22.0 * facing) * s, (hy - 10.0 + plume_wave) * s),
        ((hx - 9.0 * facing) * s, (hy - 8.0 + plume_wave * 0.3) * s),
    ]
    d.polygon(plume_pts, fill=body_main, outline=ink, width=int(2.2 * s))

    # Head
    hr = 14.0
    d.ellipse([(hx - hr) * s, (hy - hr) * s, (hx + hr) * s, (hy + hr) * s], fill=skin, outline=ink, width=ow)

    # Eyes (expressive cartoon eyes with glint)
    ex1 = hx + (2.5 if is_red else -2.5)
    ex2 = hx + (8.2 if is_red else -8.2)
    ey = hy + 1.5
    blink = (not marching) and (abs(phase - 0.75) < 0.08)
    for ex in (ex1, ex2):
        if blink:
            d.line([((ex - 2.2) * s, ey * s), ((ex + 2.2) * s, ey * s)], fill=ink, width=int(2.0 * s))
        else:
            d.ellipse([(ex - 2.3) * s, (ey - 2.8) * s, (ex + 2.3) * s, (ey + 2.8) * s], fill=ink)
            d.ellipse([(ex - 0.9) * s, (ey - 2.0) * s, (ex + 0.7) * s, (ey - 0.4) * s], fill=(255, 255, 255, 255))

    # Glossy steel helmet dome
    d.pieslice([(hx - hr - 1.5) * s, (hy - hr - 2.5) * s, (hx + hr + 1.5) * s, (hy + hr - 2.5) * s], 180, 360, fill=steel, outline=ink, width=ow)
    # Helmet shine arc
    d.arc([(hx - 10) * s, (hy - 12) * s, (hx + 8) * s, (hy + 4) * s], 205, 290, fill=(255, 255, 255, 220), width=int(2.6 * s))
    # Helmet rim band
    d.rounded_rectangle([(hx - hr - 2.0) * s, (hy - 5.0) * s, (hx + hr + 2.0) * s, (hy + 0.5) * s], radius=int(2.5 * s), fill=steel_dark, outline=ink, width=int(2.0 * s))
    # Cheek guard / nose accent
    d.rectangle([(hx - 1.6) * s, (hy - 3.5) * s, (hx + 1.6) * s, (hy + 1.8) * s], fill=gold)

    # Shield (front arm)
    sh_x = tx + (-8.5 * facing) + (-math.sin(t) * 3.5 * facing if marching else 0.0)
    sh_y = torso_y - 1.0 + math.sin(t + 1.1) * (2.2 if marching else 0.8)
    d.rounded_rectangle([(sh_x - 10.5) * s, (sh_y - 12.0) * s, (sh_x + 10.5) * s, (sh_y + 11.5) * s], radius=int(8 * s), fill=body_dark, outline=ink, width=ow)
    d.rounded_rectangle([(sh_x - 7.5) * s, (sh_y - 9.0) * s, (sh_x + 7.5) * s, (sh_y + 8.5) * s], radius=int(5.5 * s), fill=body_main, outline=gold, width=int(1.8 * s))
    d.ellipse([(sh_x - 3.2) * s, (sh_y - 3.2) * s, (sh_x + 3.2) * s, (sh_y + 3.2) * s], fill=gold)

    return img


def generate_soldier_sheets() -> None:
    for team in ("red", "blue"):
        # Idle: 4 frames
        idle_w, idle_h, n_idle = 96, 96, 4
        sheet = Image.new("RGBA", (idle_w * n_idle, idle_h), (0, 0, 0, 0))
        for i in range(n_idle):
            frame = draw_soldier_frame(team, i / n_idle, marching=False, size=idle_w)
            sheet.paste(frame.resize((idle_w, idle_h), Image.Resampling.LANCZOS), (i * idle_w, 0))
        sheet.save(OUT_DIR / f"{team}_soldier_idle.png", "PNG", optimize=True)

        # March: 6 frames
        n_march = 6
        sheet_m = Image.new("RGBA", (idle_w * n_march, idle_h), (0, 0, 0, 0))
        for i in range(n_march):
            frame = draw_soldier_frame(team, i / n_march, marching=True, size=idle_w)
            sheet_m.paste(frame.resize((idle_w, idle_h), Image.Resampling.LANCZOS), (i * idle_w, 0))
        sheet_m.save(OUT_DIR / f"{team}_soldier_march.png", "PNG", optimize=True)


def generate_flag_sheet(team: str) -> None:
    """Generates a 4-frame waving swallowtail flag sprite sheet (512x80)."""
    fw, fh, frames = 128, 80, 4
    is_red = team == "red"
    col = (229, 62, 62, 255) if is_red else (45, 122, 230, 255)
    col_hi = (252, 118, 112, 255) if is_red else (112, 174, 255, 255)
    gold = (244, 182, 34, 255)
    ink = (30, 36, 48, 255)

    sheet = Image.new("RGBA", (fw * frames, fh), (0, 0, 0, 0))
    for f in range(frames):
        img = _new_canvas(fw, fh)
        d = ImageDraw.Draw(img)
        ph = (f / frames) * math.tau
        segs = 18
        top_pts = []
        bot_pts = []
        start_x = 12.0
        length = 94.0
        for k in range(segs + 1):
            u = k / segs
            x = start_x + u * length
            wave = math.sin(u * math.tau * 1.15 - ph) * (2.5 + u * 8.5)
            top_pts.append((x * SS, (14.0 + wave) * SS))
            bot_pts.append((x * SS, (58.0 + wave) * SS))
        # Swallowtail notch
        notch_wave = math.sin(0.85 * math.tau * 1.15 - ph) * 8.0
        notch = ((start_x + length * 0.78) * SS, (36.0 + notch_wave) * SS)
        poly = top_pts + [notch] + list(reversed(bot_pts))
        d.polygon(poly, fill=col, outline=ink, width=int(2.4 * SS))
        # Glossy top ripple band spanning cleanly to swallowtail tip
        hi_poly = top_pts + [(p[0], p[1] + 9.5 * SS) for p in reversed(top_pts)]
        d.polygon(hi_poly, fill=col_hi)
        # Re-stroke clean outline on top edge so comic ink stays crisp
        d.line(top_pts, fill=ink, width=int(2.4 * SS))
        d.line([top_pts[-1], notch, bot_pts[-1]], fill=ink, width=int(2.4 * SS))
        # Gold emblem star/diamond
        ex = (start_x + 36.0) * SS
        ey = (36.0 + math.sin(0.45 * math.tau * 1.15 - ph) * 5.0) * SS
        r = 10.0 * SS
        d.polygon([(ex, ey - r), (ex + r * 0.75, ey), (ex, ey + r), (ex - r * 0.75, ey)], fill=gold, outline=ink, width=int(1.6 * SS))
        sheet.paste(img.resize((fw, fh), Image.Resampling.LANCZOS), (f * fw, 0))
    sheet.save(OUT_DIR / f"{team}_flag_wave.png", "PNG", optimize=True)


def generate_clouds() -> None:
    specs = [
        ("cloud_1.png", 256, 112, [(68, 72, 34), (112, 54, 42), (162, 58, 38), (200, 74, 28)]),
        ("cloud_2.png", 220, 96, [(58, 60, 28), (98, 46, 36), (144, 50, 32), (176, 64, 24)]),
    ]
    for fname, w, h, puffs in specs:
        img = _new_canvas(w, h)
        d = ImageDraw.Draw(img)
        # Underside cool shadow
        for px, py, pr in puffs:
            d.ellipse([(px - pr) * SS, (py - pr + 6) * SS, (px + pr) * SS, (py + pr + 6) * SS], fill=(212, 226, 244, 235))
        # Flat fluffy bottom
        min_x = min(p[0] - p[2] * 0.6 for p in puffs)
        max_x = max(p[0] + p[2] * 0.6 for p in puffs)
        base_y = h - 22
        d.rounded_rectangle([min_x * SS, (base_y - 22) * SS, max_x * SS, (base_y + 10) * SS], radius=int(14 * SS), fill=(255, 255, 255, 248))
        for px, py, pr in puffs:
            d.ellipse([(px - pr) * SS, (py - pr) * SS, (px + pr) * SS, (py + pr) * SS], fill=(255, 255, 255, 250))
        _save_downsampled(img, OUT_DIR / fname, w, h)


def generate_crossed_swords() -> None:
    w, h = 160, 128
    img = _new_canvas(w, h)
    d = ImageDraw.Draw(img)
    ink = (30, 36, 48, 255)
    steel = (224, 232, 244, 255)
    gold = (244, 182, 34, 255)
    red = (229, 62, 62, 255)
    blue = (45, 122, 230, 255)

    def draw_blade(ang: float, grip_col: tuple) -> None:
        cx, cy = w * 0.5, h * 0.5
        p_tip = _rot_pt(cx + 56, cy, cx, cy, ang)
        p_a = _rot_pt(cx - 18, cy - 8, cx, cy, ang)
        p_b = _rot_pt(cx - 18, cy + 8, cx, cy, ang)
        d.polygon([(p_a[0] * SS, p_a[1] * SS), (p_tip[0] * SS, p_tip[1] * SS), (p_b[0] * SS, p_b[1] * SS)], fill=steel, outline=ink, width=int(2.6 * SS))
        # Center ridge highlight
        p_base = _rot_pt(cx - 16, cy, cx, cy, ang)
        d.line([(p_base[0] * SS, p_base[1] * SS), (p_tip[0] * SS, p_tip[1] * SS)], fill=(255, 255, 255, 220), width=int(2.0 * SS))
        # Crossguard
        g1 = _rot_pt(cx - 19, cy - 17, cx, cy, ang)
        g2 = _rot_pt(cx - 19, cy + 17, cx, cy, ang)
        d.line([(g1[0] * SS, g1[1] * SS), (g2[0] * SS, g2[1] * SS)], fill=ink, width=int(10 * SS))
        d.line([(g1[0] * SS, g1[1] * SS), (g2[0] * SS, g2[1] * SS)], fill=gold, width=int(6 * SS))
        # Grip
        gr1 = _rot_pt(cx - 21, cy, cx, cy, ang)
        gr2 = _rot_pt(cx - 42, cy, cx, cy, ang)
        d.line([(gr1[0] * SS, gr1[1] * SS), (gr2[0] * SS, gr2[1] * SS)], fill=ink, width=int(11 * SS))
        d.line([(gr1[0] * SS, gr1[1] * SS), (gr2[0] * SS, gr2[1] * SS)], fill=grip_col, width=int(7 * SS))
        # Pommel
        pm = _rot_pt(cx - 45, cy, cx, cy, ang)
        d.ellipse([(pm[0] - 6) * SS, (pm[1] - 6) * SS, (pm[0] + 6) * SS, (pm[1] + 6) * SS], fill=gold, outline=ink, width=int(2.2 * SS))

    draw_blade(-0.72, red)
    draw_blade(-math.pi + 0.72, blue)
    _save_downsampled(img, OUT_DIR / "crossed_swords.png", w, h)


def generate_particles() -> None:
    # Soft dust puff
    sz = 32
    img = _new_canvas(sz, sz)
    d = ImageDraw.Draw(img)
    for r, a in [(13, 60), (9, 120), (5, 190)]:
        d.ellipse([(16 - r) * SS, (16 - r) * SS, (16 + r) * SS, (16 + r) * SS], fill=(255, 252, 240, a))
    _save_downsampled(img, OUT_DIR / "particle_dot.png", sz, sz)

    # 4-point cartoon sparkle star
    img2 = _new_canvas(sz, sz)
    d2 = ImageDraw.Draw(img2)
    pts = [
        (16 * SS, 2 * SS), (20 * SS, 12 * SS), (30 * SS, 16 * SS), (20 * SS, 20 * SS),
        (16 * SS, 30 * SS), (12 * SS, 20 * SS), (2 * SS, 16 * SS), (12 * SS, 12 * SS),
    ]
    d2.polygon(pts, fill=(255, 244, 175, 255))
    _save_downsampled(img2, OUT_DIR / "sparkle_star.png", sz, sz)


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    generate_soldier_sheets()
    generate_flag_sheet("red")
    generate_flag_sheet("blue")
    generate_clouds()
    generate_crossed_swords()
    generate_particles()
    files = sorted(OUT_DIR.glob("*.png"))
    print(f"Generated {len(files)} original cartoon PNG assets in {OUT_DIR}:")
    for f in files:
        im = Image.open(f)
        print(f"  {f.name}: {im.width}x{im.height} ({f.stat().st_size / 1024:.1f} KB)")


if __name__ == "__main__":
    main()
