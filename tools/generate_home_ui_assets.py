#!/usr/bin/env python3
"""Generates original stick-warrior sprite sheets, crown/crest waving flags,
logo art (paint slash swords & yellow pencil), and crisp HUD/menu icons
matching the vibrant cel-shaded comic look of Battle Arena Draw.
"""

import math
from pathlib import Path
from PIL import Image, ImageDraw

OUT_DIR = Path(__file__).resolve().parent.parent / "assets" / "sprites"
SS = 4


def _canvas(w: int, h: int) -> Image.Image:
    return Image.new("RGBA", (w * SS, h * SS), (0, 0, 0, 0))


def _save(img: Image.Image, name: str, w: int, h: int) -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    img.resize((w, h), Image.Resampling.LANCZOS).save(OUT_DIR / name, "PNG", optimize=True)


def _rot(px: float, py: float, ox: float, oy: float, ang: float) -> tuple[float, float]:
    c, s = math.cos(ang), math.sin(ang)
    dx, dy = px - ox, py - oy
    return ox + dx * c - dy * s, oy + dx * s + dy * c


def _draw_stick_warrior(team: str, phase: float, marching: bool, variant: str = "melee", size: int = 104) -> Image.Image:
    """Draws a sleek armored stickman warrior with bold ink outlines and bright team highlights."""
    img = _canvas(size, size)
    d = ImageDraw.Draw(img)
    s = SS
    is_red = team == "red"
    f = 1.0 if is_red else -1.0

    ink = (22, 26, 36, 255)
    main = (232, 54, 42, 255) if is_red else (38, 122, 240, 255)
    hi = (255, 134, 98, 255) if is_red else (126, 190, 255, 255)
    dark = (165, 28, 22, 255) if is_red else (20, 74, 178, 255)
    gold = (250, 194, 42, 255)
    steel = (218, 228, 242, 255)
    wood = (158, 102, 52, 255)

    t = phase * math.tau
    if marching:
        stride = math.sin(t)
        lift_l = max(0.0, math.cos(t)) * 5.0
        lift_r = max(0.0, -math.cos(t)) * 5.0
        bob = -abs(math.sin(t)) * 4.0
        lean = 8.0 * f
        arm_sw = math.sin(t) * 0.25
    else:
        stride = 0.42
        lift_l = 0.0
        lift_r = 0.0
        bob = math.sin(t) * 1.8
        lean = 5.0 * f
        arm_sw = math.sin(t) * 0.08

    cx = size * 0.48
    gy = 86.0
    hip = (cx - 2.0 * f, gy - 26.0 + bob)
    sh = (hip[0] + lean, hip[1] - 24.0)
    hd = (sh[0] + 2.5 * f, sh[1] - 11.0)

    # Ground shadow
    d.ellipse([(cx - 20) * s, (gy - 3) * s, (cx + 22) * s, (gy + 6) * s], fill=(24, 30, 42, 58))

    def limb(p0: tuple[float, float], p1: tuple[float, float], p2: tuple[float, float], w_px: float, col: tuple) -> None:
        pts = [(p0[0] * s, p0[1] * s), (p1[0] * s, p1[1] * s), (p2[0] * s, p2[1] * s)]
        r_out = (w_px * 0.5 + 2.2) * s
        r_in = w_px * 0.5 * s
        # Pass 1: full continuous ink silhouette (no internal joint rings!)
        d.line(pts, fill=ink, width=int((w_px + 4.4) * s))
        for px, py in pts:
            d.ellipse([px - r_out, py - r_out, px + r_out, py + r_out], fill=ink)
        # Pass 2: smooth solid inner fill
        d.line(pts, fill=col, width=int(w_px * s))
        for px, py in pts:
            d.ellipse([px - r_in, py - r_in, px + r_in, py + r_in], fill=col)

    # Back leg
    lk = (hip[0] - stride * 10.0 * f, hip[1] + 13.0)
    lf = (lk[0] - stride * 9.0 * f, gy - lift_l)
    limb(hip, lk, lf, 5.2, dark)

    # Front leg
    rk = (hip[0] + stride * 11.0 * f + 3.0 * f, hip[1] + 13.0)
    rf = (rk[0] + stride * 8.0 * f, gy - lift_r)
    limb(hip, rk, rf, 5.4, main)

    # Torso spine
    limb(hip, ((hip[0] + sh[0]) * 0.5, (hip[1] + sh[1]) * 0.5), sh, 6.2, main)
    # Torso warm highlight stripe
    d.line([(hip[0] * s + f * s, hip[1] * s), (sh[0] * s + f * s, sh[1] * s)], fill=hi, width=int(2.2 * s))

    # Head
    hr = 10.5
    d.ellipse([(hd[0] - hr) * s, (hd[1] - hr) * s, (hd[0] + hr) * s, (hd[1] + hr) * s], fill=main, outline=ink, width=int(2.4 * s))
    # Eyes (crisp determination!)
    ex = hd[0] + 4.8 * f
    d.ellipse([(ex - 1.8) * s, (hd[1] - 1.0) * s, (ex + 1.8) * s, (hd[1] + 3.0) * s], fill=ink)

    # Helmet dome with bold outline
    d.pieslice([(hd[0] - hr - 1.8) * s, (hd[1] - hr - 2.6) * s, (hd[0] + hr + 1.8) * s, (hd[1] + hr - 2.0) * s], 180, 360, fill=main if not is_red else (216, 48, 38, 255), outline=ink, width=int(2.4 * s))
    d.arc([(hd[0] - 8.5) * s, (hd[1] - 11.5) * s, (hd[0] + 6.5) * s, (hd[1] + 2.0) * s], 200, 290, fill=hi, width=int(2.4 * s))
    d.line([((hd[0] - hr - 2.0) * s, (hd[1] - 2.5) * s), ((hd[0] + hr + 2.0) * s, (hd[1] - 2.5) * s)], fill=ink, width=int(3.2 * s))

    if variant == "archer":
        # Back arm drawing string
        draw_pull = math.sin(t) * 2.5
        bow_hand = (sh[0] + 19.0 * f, sh[1] - 3.0)
        str_hand = (sh[0] - (2.0 + draw_pull) * f, sh[1] - 2.0)
        limb(sh, ((sh[0] + bow_hand[0]) * 0.5, sh[1] + 3.0), bow_hand, 4.4, dark)
        # Curved wooden bow
        bx = bow_hand[0]
        by = bow_hand[1]
        a0, a1 = (-72, 72) if is_red else (108, 252)
        d.arc([(bx - 13 * f - 11) * s, (by - 22) * s, (bx - 13 * f + 11) * s, (by + 22) * s], a0, a1, fill=ink, width=int(6.2 * s))
        d.arc([(bx - 13 * f - 11) * s, (by - 22) * s, (bx - 13 * f + 11) * s, (by + 22) * s], a0, a1, fill=wood, width=int(3.2 * s))
        # Bowstring
        d.line([(bx * s - 9 * f * s, (by - 20) * s), (str_hand[0] * s, str_hand[1] * s), (bx * s - 9 * f * s, (by + 20) * s)], fill=ink, width=int(1.6 * s))
        # Arrow
        d.line([(str_hand[0] * s, str_hand[1] * s), ((bx + 14.0 * f) * s, (by - 2.0) * s)], fill=ink, width=int(2.4 * s))
        d.polygon([((bx + 14.0 * f) * s, (by - 2.0) * s), ((bx + 8.0 * f) * s, (by - 5.5) * s), ((bx + 8.0 * f) * s, (by + 1.5) * s)], fill=gold)
        limb(sh, ((sh[0] + str_hand[0]) * 0.5, sh[1] + 6.0), str_hand, 4.4, main)
        return img

    # Weapon arm + weapon
    if is_red:
        # Sword arm swinging forward
        hilt = (sh[0] + 18.0, sh[1] - 4.0 + math.sin(t) * 3.0)
        limb(sh, (sh[0] + 9.0, sh[1] + 5.0), hilt, 4.6, main)
        ang = -0.82 + arm_sw
        tip = _rot(hilt[0] + 30.0, hilt[1], hilt[0], hilt[1], ang)
        b1 = _rot(hilt[0] + 3.0, hilt[1] - 4.2, hilt[0], hilt[1], ang)
        b2 = _rot(hilt[0] + 3.0, hilt[1] + 4.2, hilt[0], hilt[1], ang)
        d.polygon([(b1[0] * s, b1[1] * s), (tip[0] * s, tip[1] * s), (b2[0] * s, b2[1] * s)], fill=(255, 178, 52, 255), outline=ink, width=int(2.2 * s))
        g1 = _rot(hilt[0] + 2.0, hilt[1] - 7.5, hilt[0], hilt[1], ang)
        g2 = _rot(hilt[0] + 2.0, hilt[1] + 7.5, hilt[0], hilt[1], ang)
        d.line([(g1[0] * s, g1[1] * s), (g2[0] * s, g2[1] * s)], fill=ink, width=int(4.4 * s))
        d.line([(g1[0] * s, g1[1] * s), (g2[0] * s, g2[1] * s)], fill=gold, width=int(2.4 * s))
        # Kite shield on off-hand
        sc = (sh[0] - 8.0, sh[1] + 12.0 + math.sin(t + 1.0) * 2.0)
        poly_sh = [
            ((sc[0] - 10) * s, (sc[1] - 13) * s),
            ((sc[0] + 10) * s, (sc[1] - 13) * s),
            ((sc[0] + 9) * s, (sc[1] + 4) * s),
            (sc[0] * s, (sc[1] + 17) * s),
            ((sc[0] - 9) * s, (sc[1] + 4) * s),
        ]
        d.polygon(poly_sh, fill=gold, outline=ink, width=int(2.6 * s))
        inner_sh = [
            ((sc[0] - 6.5) * s, (sc[1] - 9.5) * s),
            ((sc[0] + 6.5) * s, (sc[1] - 9.5) * s),
            ((sc[0] + 5.8) * s, (sc[1] + 2.5) * s),
            (sc[0] * s, (sc[1] + 12.0) * s),
            ((sc[0] - 5.8) * s, (sc[1] + 2.5) * s),
        ]
        d.polygon(inner_sh, fill=dark)
        d.line([((sc[0]) * s, (sc[1] - 8) * s), ((sc[0]) * s, (sc[1] + 10) * s)], fill=gold, width=int(2.2 * s))
    else:
        # Blue spearman + bright steel kite shield
        grip = (sh[0] - 13.0, sh[1] + 2.0 + math.sin(t) * 2.5)
        limb(sh, (sh[0] - 5.0, sh[1] + 7.0), grip, 4.6, main)
        p_back = (grip[0] + 28.0, grip[1] + 18.0)
        p_tip = (grip[0] - 26.0, grip[1] - 32.0 + math.sin(t) * 3.0)
        d.line([(p_back[0] * s, p_back[1] * s), (p_tip[0] * s, p_tip[1] * s)], fill=ink, width=int(5.6 * s))
        d.line([(p_back[0] * s, p_back[1] * s), (p_tip[0] * s, p_tip[1] * s)], fill=wood, width=int(2.8 * s))
        # Steel spearhead
        d.polygon([
            ((p_tip[0] - 6.0) * s, (p_tip[1] - 8.0) * s),
            ((p_tip[0] + 5.5) * s, (p_tip[1] - 1.0) * s),
            ((p_tip[0] + 1.0) * s, (p_tip[1] + 5.5) * s),
        ], fill=steel, outline=ink, width=int(2.0 * s))
        # Steel blue-trimmed kite shield
        sc = (sh[0] - 12.0, sh[1] + 12.0 + math.sin(t + 1.0) * 2.0)
        poly_sh = [
            ((sc[0] - 11) * s, (sc[1] - 13) * s),
            ((sc[0] + 11) * s, (sc[1] - 13) * s),
            ((sc[0] + 10) * s, (sc[1] + 4) * s),
            (sc[0] * s, (sc[1] + 18) * s),
            ((sc[0] - 10) * s, (sc[1] + 4) * s),
        ]
        d.polygon(poly_sh, fill=steel, outline=ink, width=int(2.6 * s))
        inner_sh = [
            ((sc[0] - 7.0) * s, (sc[1] - 9.0) * s),
            ((sc[0] + 7.0) * s, (sc[1] - 9.0) * s),
            ((sc[0] + 6.2) * s, (sc[1] + 2.5) * s),
            (sc[0] * s, (sc[1] + 12.5) * s),
            ((sc[0] - 6.2) * s, (sc[1] + 2.5) * s),
        ]
        d.polygon(inner_sh, fill=main)
        d.line([(sc[0] * s, (sc[1] - 8) * s), (sc[0] * s, (sc[1] + 11) * s)], fill=steel, width=int(2.4 * s))

    return img


def generate_soldiers() -> None:
    sz = 104
    for team in ("red", "blue"):
        # 4-frame idle
        s_idle = Image.new("RGBA", (sz * 4, sz), (0, 0, 0, 0))
        for i in range(4):
            s_idle.paste(_draw_stick_warrior(team, i / 4.0, False, "melee", sz).resize((sz, sz), Image.Resampling.LANCZOS), (i * sz, 0))
        s_idle.save(OUT_DIR / f"{team}_soldier_idle.png", "PNG", optimize=True)

        # 6-frame march
        s_march = Image.new("RGBA", (sz * 6, sz), (0, 0, 0, 0))
        for i in range(6):
            s_march.paste(_draw_stick_warrior(team, i / 6.0, True, "melee", sz).resize((sz, sz), Image.Resampling.LANCZOS), (i * sz, 0))
        s_march.save(OUT_DIR / f"{team}_soldier_march.png", "PNG", optimize=True)

        # 4-frame archer idle
        s_arch = Image.new("RGBA", (sz * 4, sz), (0, 0, 0, 0))
        for i in range(4):
            s_arch.paste(_draw_stick_warrior(team, i / 4.0, False, "archer", sz).resize((sz, sz), Image.Resampling.LANCZOS), (i * sz, 0))
        s_arch.save(OUT_DIR / f"{team}_archer_idle.png", "PNG", optimize=True)


def generate_crown_flags() -> None:
    fw, fh, frames = 136, 88, 4
    ink = (26, 28, 36, 255)
    for team in ("red", "blue"):
        is_red = team == "red"
        col = (224, 46, 38, 255) if is_red else (36, 126, 238, 255)
        hi = (252, 108, 92, 255) if is_red else (108, 182, 255, 255)
        emb = (252, 206, 46, 255) if is_red else (246, 250, 255, 255)
        sheet = Image.new("RGBA", (fw * frames, fh), (0, 0, 0, 0))
        for f in range(frames):
            img = _canvas(fw, fh)
            d = ImageDraw.Draw(img)
            ph = (f / frames) * math.tau
            segs = 18
            sx, length = 10.0, 106.0
            top_pts, bot_pts = [], []
            for k in range(segs + 1):
                u = k / segs
                x = sx + u * length
                wave = math.sin(u * math.tau * 1.1 - ph) * (2.5 + u * 9.0)
                top_pts.append((x * SS, (14.0 + wave) * SS))
                bot_pts.append((x * SS, (66.0 + wave) * SS))
            notch_w = math.sin(0.84 * math.tau * 1.1 - ph) * 8.0
            notch = ((sx + length * 0.80) * SS, (40.0 + notch_w) * SS)
            d.polygon(top_pts + [notch] + list(reversed(bot_pts)), fill=col, outline=ink, width=int(2.6 * SS))
            # Clamp glossy top highlight cleanly inside flag silhouette
            hi_inner = []
            for k, p in enumerate(top_pts):
                u = k / segs
                depth = 10.0 * SS if u < 0.85 else (10.0 * (1.0 - (u - 0.85) / 0.15) * SS)
                hi_inner.append((p[0], p[1] + depth))
            d.polygon(top_pts + list(reversed(hi_inner)), fill=hi)
            d.line(top_pts, fill=ink, width=int(2.6 * SS))
            d.line([top_pts[-1], notch, bot_pts[-1]], fill=ink, width=int(2.6 * SS))

            # Bold crown emblem inside flag
            ew = math.sin(0.40 * math.tau * 1.1 - ph) * 5.0
            ex, ey = (sx + 42.0) * SS, (42.0 + ew) * SS
            crown = [
                (ex - 15 * SS, ey + 10 * SS),
                (ex - 18 * SS, ey - 8 * SS),
                (ex - 7 * SS, ey + 1 * SS),
                (ex, ey - 14 * SS),
                (ex + 7 * SS, ey + 1 * SS),
                (ex + 18 * SS, ey - 8 * SS),
                (ex + 15 * SS, ey + 10 * SS),
            ]
            d.polygon(crown, fill=emb, outline=ink, width=int(1.8 * SS))
            sheet.paste(img.resize((fw, fh), Image.Resampling.LANCZOS), (f * fw, 0))
        sheet.save(OUT_DIR / f"{team}_flag_wave.png", "PNG", optimize=True)


def generate_pencil_and_slash() -> None:
    # Chunky yellow cartoon pencil tilted cleanly
    w, h = 112, 112
    img = _canvas(w, h)
    d = ImageDraw.Draw(img)
    ink = (26, 28, 36, 255)
    cx, cy = 56, 56
    ang = -0.68
    def rp(x: float, y: float) -> tuple[float, float]:
        rx, ry = _rot(cx + x, cy + y, cx, cy, ang)
        return rx * SS, ry * SS
    # Pencil body
    d.polygon([rp(-26, -12), rp(26, -12), rp(26, 12), rp(-26, 12)], fill=(252, 198, 42, 255), outline=ink, width=int(3.0 * SS))
    d.polygon([rp(-26, -12), rp(26, -12), rp(26, -3), rp(-26, -3)], fill=(255, 228, 108, 255))
    # Metal ferrule
    d.polygon([rp(26, -12), rp(36, -12), rp(36, 12), rp(26, 12)], fill=(208, 218, 232, 255), outline=ink, width=int(2.6 * SS))
    # Eraser (blue-lavender matching mockup!)
    d.polygon([rp(36, -12), rp(46, -10), rp(46, 10), rp(36, 12)], fill=(156, 148, 228, 255), outline=ink, width=int(2.6 * SS))
    # Wood cone + dark graphite tip
    d.polygon([rp(-26, -12), rp(-48, 0), rp(-26, 12)], fill=(242, 210, 168, 255), outline=ink, width=int(2.8 * SS))
    d.polygon([rp(-38, -5.5), rp(-48, 0), rp(-38, 5.5)], fill=ink)
    _save(img, "icon_pencil.png", w, h)

    # Red + Blue dramatic paint brush slash behind title
    sw, sh = 460, 210
    pimg = _canvas(sw, sh)
    pd = ImageDraw.Draw(pimg)
    red_pts = [
        (56, 145), (125, 92), (188, 60), (242, 46), (255, 96), (210, 152), (128, 184), (72, 168),
    ]
    blue_pts = [
        (215, 58), (288, 34), (392, 26), (402, 58), (370, 114), (312, 156), (235, 162), (205, 112),
    ]
    pd.polygon([(x * SS, y * SS) for x, y in red_pts], fill=(224, 38, 34, 240))
    pd.polygon([(x * SS, y * SS) for x, y in blue_pts], fill=(32, 108, 224, 240))
    # Dynamic splatter strokes
    for ox, oy, r, col in [
        (46, 168, 9, (224, 38, 34, 230)), (92, 192, 6, (224, 38, 34, 210)),
        (408, 34, 8, (32, 108, 224, 230)), (386, 118, 6, (32, 108, 224, 210)),
    ]:
        pd.ellipse([(ox - r) * SS, (oy - r) * SS, (ox + r) * SS, (oy + r) * SS], fill=col)
    _save(pimg, "title_slash.png", sw, sh)


def generate_hud_icons() -> None:
    sz = 64
    ink = (26, 28, 36, 255)
    gold = (252, 196, 38, 255)

    # 1. Spartan avatar medallion
    im = _canvas(sz, sz)
    d = ImageDraw.Draw(im)
    d.ellipse([3 * SS, 3 * SS, 61 * SS, 61 * SS], fill=(148, 42, 34, 255), outline=gold, width=int(4.5 * SS))
    d.ellipse([16 * SS, 14 * SS, 48 * SS, 48 * SS], fill=(208, 146, 72, 255), outline=ink, width=int(2.4 * SS))
    # Plume crest
    d.polygon([(26 * SS, 14 * SS), (32 * SS, 6 * SS), (38 * SS, 14 * SS)], fill=(230, 58, 48, 255), outline=ink, width=int(2.0 * SS))
    # T-visor cutout
    d.polygon([(20 * SS, 28 * SS), (44 * SS, 28 * SS), (44 * SS, 33 * SS), (34 * SS, 33 * SS), (34 * SS, 46 * SS), (30 * SS, 46 * SS), (30 * SS, 33 * SS), (20 * SS, 33 * SS)], fill=ink)
    _save(im, "icon_spartan.png", sz, sz)

    # 2. Gold coin
    im = _canvas(sz, sz)
    d = ImageDraw.Draw(im)
    d.ellipse([6 * SS, 6 * SS, 58 * SS, 58 * SS], fill=gold, outline=ink, width=int(3.6 * SS))
    d.ellipse([12 * SS, 12 * SS, 52 * SS, 52 * SS], fill=(255, 224, 92, 255), outline=(204, 132, 14, 255), width=int(2.2 * SS))
    # Star
    star = [(32 + math.cos(i * math.pi / 5 - math.pi / 2) * (13 if i % 2 == 0 else 5.5),
             32 + math.sin(i * math.pi / 5 - math.pi / 2) * (13 if i % 2 == 0 else 5.5)) for i in range(10)]
    d.polygon([(x * SS, y * SS) for x, y in star], fill=(214, 138, 12, 255))
    _save(im, "icon_coin.png", sz, sz)

    # 3. Purple gem
    im = _canvas(sz, sz)
    d = ImageDraw.Draw(im)
    gem = [(20, 12), (44, 12), (56, 26), (32, 56), (8, 26)]
    d.polygon([(x * SS, y * SS) for x, y in gem], fill=(182, 56, 232, 255), outline=ink, width=int(3.4 * SS))
    d.polygon([(20 * SS, 12 * SS), (44 * SS, 12 * SS), (38 * SS, 26 * SS), (26 * SS, 26 * SS)], fill=(236, 152, 255, 255))
    d.polygon([(8 * SS, 26 * SS), (26 * SS, 26 * SS), (32 * SS, 56 * SS)], fill=(128, 26, 182, 255))
    _save(im, "icon_gem.png", sz, sz)

    # 4. Gear icon
    im = _canvas(sz, sz)
    d = ImageDraw.Draw(im)
    pts = []
    for i in range(16):
        a = i * math.tau / 16.0
        r = 24.0 if (i % 2 == 0) else 17.5
        pts.append(((32 + math.cos(a) * r) * SS, (32 + math.sin(a) * r) * SS))
    d.polygon(pts, fill=(244, 248, 254, 255), outline=ink, width=int(2.4 * SS))
    d.ellipse([22 * SS, 22 * SS, 42 * SS, 42 * SS], fill=(34, 42, 56, 255), outline=ink, width=int(2.0 * SS))
    _save(im, "icon_gear.png", sz, sz)

    # 5. Gift box (Daily Reward)
    im = _canvas(sz, sz)
    d = ImageDraw.Draw(im)
    d.rounded_rectangle([12 * SS, 24 * SS, 52 * SS, 54 * SS], radius=4 * SS, fill=(238, 62, 54, 255), outline=ink, width=int(3.0 * SS))
    d.rounded_rectangle([9 * SS, 16 * SS, 55 * SS, 27 * SS], radius=3 * SS, fill=(252, 198, 42, 255), outline=ink, width=int(3.0 * SS))
    d.rectangle([28 * SS, 17 * SS, 36 * SS, 54 * SS], fill=(252, 198, 42, 255), outline=ink, width=int(2.2 * SS))
    d.ellipse([18 * SS, 7 * SS, 32 * SS, 18 * SS], fill=(252, 198, 42, 255), outline=ink, width=int(2.4 * SS))
    d.ellipse([32 * SS, 7 * SS, 46 * SS, 18 * SS], fill=(252, 198, 42, 255), outline=ink, width=int(2.4 * SS))
    _save(im, "icon_gift.png", sz, sz)

    # 6. Trophy (Achievements)
    im = _canvas(sz, sz)
    d = ImageDraw.Draw(im)
    d.arc([8 * SS, 14 * SS, 24 * SS, 32 * SS], 90, 270, fill=gold, width=int(5.0 * SS))
    d.arc([40 * SS, 14 * SS, 56 * SS, 32 * SS], -90, 90, fill=gold, width=int(5.0 * SS))
    d.polygon([(17 * SS, 10 * SS), (47 * SS, 10 * SS), (42 * SS, 36 * SS), (32 * SS, 42 * SS), (22 * SS, 36 * SS)], fill=gold, outline=ink, width=int(3.0 * SS))
    d.rectangle([28 * SS, 40 * SS, 36 * SS, 50 * SS], fill=(214, 150, 20, 255), outline=ink, width=int(2.4 * SS))
    d.rounded_rectangle([20 * SS, 48 * SS, 44 * SS, 56 * SS], radius=3 * SS, fill=(142, 84, 34, 255), outline=ink, width=int(2.4 * SS))
    _save(im, "icon_trophy.png", sz, sz)

    # 7. Podium (Leaderboard)
    im = _canvas(sz, sz)
    d = ImageDraw.Draw(im)
    d.rectangle([6 * SS, 34 * SS, 24 * SS, 56 * SS], fill=(198, 212, 228, 255), outline=ink, width=int(2.6 * SS))
    d.rectangle([24 * SS, 20 * SS, 40 * SS, 56 * SS], fill=gold, outline=ink, width=int(2.6 * SS))
    d.rectangle([40 * SS, 38 * SS, 58 * SS, 56 * SS], fill=(224, 168, 72, 255), outline=ink, width=int(2.6 * SS))
    d.ellipse([27 * SS, 8 * SS, 37 * SS, 18 * SS], fill=gold, outline=ink, width=int(2.2 * SS))
    _save(im, "icon_podium.png", sz, sz)

    # 8. Question mark circle (How to Play)
    im = _canvas(sz, sz)
    d = ImageDraw.Draw(im)
    d.ellipse([7 * SS, 7 * SS, 57 * SS, 57 * SS], fill=(228, 236, 248, 255), outline=ink, width=int(3.2 * SS))
    d.arc([22 * SS, 16 * SS, 42 * SS, 34 * SS], 190, 60, fill=ink, width=int(5.6 * SS))
    d.line([(32 * SS, 32 * SS), (32 * SS, 39 * SS)], fill=ink, width=int(5.6 * SS))
    d.ellipse([28.5 * SS, 43 * SS, 35.5 * SS, 50 * SS], fill=ink)
    _save(im, "icon_help.png", sz, sz)

    # Menu silhouette icons (crisp dark ink)
    def save_swords() -> None:
        m = _canvas(48, 48)
        md = ImageDraw.Draw(m)
        for a in (-0.78, -2.36):
            p0 = _rot(24 - 16, 24, 24, 24, a)
            p1 = _rot(24 + 18, 24, 24, 24, a)
            g1 = _rot(24 - 7, 24 - 8, 24, 24, a)
            g2 = _rot(24 - 7, 24 + 8, 24, 24, a)
            md.line([(p0[0] * SS, p0[1] * SS), (p1[0] * SS, p1[1] * SS)], fill=ink, width=int(5.4 * SS))
            md.line([(g1[0] * SS, g1[1] * SS), (g2[0] * SS, g2[1] * SS)], fill=ink, width=int(4.0 * SS))
        _save(m, "menu_swords.png", 48, 48)

    def save_flask() -> None:
        m = _canvas(48, 48)
        md = ImageDraw.Draw(m)
        md.polygon([(19 * SS, 8 * SS), (29 * SS, 8 * SS), (29 * SS, 18 * SS), (40 * SS, 39 * SS), (8 * SS, 39 * SS), (19 * SS, 18 * SS)], outline=ink, width=int(3.6 * SS), fill=(0, 0, 0, 0))
        md.polygon([(13 * SS, 31 * SS), (35 * SS, 31 * SS), (38 * SS, 38 * SS), (10 * SS, 38 * SS)], fill=ink)
        md.rectangle([16 * SS, 6 * SS, 32 * SS, 11 * SS], fill=ink)
        _save(m, "menu_flask.png", 48, 48)

    def save_helmet() -> None:
        m = _canvas(48, 48)
        md = ImageDraw.Draw(m)
        md.ellipse([11 * SS, 9 * SS, 37 * SS, 39 * SS], fill=ink)
        md.polygon([(17 * SS, 22 * SS), (31 * SS, 22 * SS), (31 * SS, 26 * SS), (26 * SS, 26 * SS), (26 * SS, 39 * SS), (22 * SS, 39 * SS), (22 * SS, 26 * SS), (17 * SS, 26 * SS)], fill=(238, 228, 212, 255))
        _save(m, "menu_helmet.png", 48, 48)

    def save_crown() -> None:
        m = _canvas(48, 48)
        md = ImageDraw.Draw(m)
        crown = [(10, 35), (7, 16), (17, 25), (24, 11), (31, 25), (41, 16), (38, 35)]
        md.polygon([(x * SS, y * SS) for x, y in crown], fill=ink)
        md.rounded_rectangle([10 * SS, 33 * SS, 38 * SS, 39 * SS], radius=2 * SS, fill=ink)
        _save(m, "menu_crown.png", 48, 48)

    save_swords()
    save_flask()
    save_helmet()
    save_crown()


def main() -> None:
    generate_soldiers()
    generate_crown_flags()
    generate_pencil_and_slash()
    generate_hud_icons()
    print(f"Generated upgraded comic assets in {OUT_DIR}:")
    for f in sorted(OUT_DIR.glob("*.png")):
        print(f"  {f.name} ({f.stat().st_size / 1024:.1f} KB)")


if __name__ == "__main__":
    main()
