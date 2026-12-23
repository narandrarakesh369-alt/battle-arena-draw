#!/usr/bin/env python3
"""Creates the Google Play Store feature graphic (exact 1024x500 PNG)
from existing original Battle Arena Draw artwork in assets/sprites/.
"""

import pathlib
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = pathlib.Path(r"e:\rakesh\game")
OUT = ROOT / "play_store" / "feature_graphic_1024x500.png"
OUT.parent.mkdir(parents=True, exist_ok=True)

W, H = 1024, 500
bg = Image.open(ROOT / "assets/sprites/home_bg_valley.jpg").convert("RGBA")
# Aspect-cover resize into 1024x500
bw, bh = bg.size
scale = max(W / bw, H / bh)
nw, nh = int(round(bw * scale)), int(round(bh * scale))
bg = bg.resize((nw, nh), Image.Resampling.LANCZOS)
cx, cy = (nw - W) // 2, (nh - H) // 2
canvas = bg.crop((cx, cy, cx + W, cy + H))

# Subtle warm sunlight radial glow behind center title
glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
gd = ImageDraw.Draw(glow)
gd.ellipse((W // 2 - 280, H // 2 - 210, W // 2 + 280, H // 2 + 150), fill=(255, 246, 200, 95))
glow = glow.filter(ImageFilter.GaussianBlur(42))
canvas.alpha_composite(glow)

# Center paint slash + crossed swords
slash = Image.open(ROOT / "assets/sprites/title_slash.png").convert("RGBA")
slash = slash.resize((460, 210), Image.Resampling.LANCZOS)
canvas.alpha_composite(slash, ((W - slash.width) // 2, 52))

swords = Image.open(ROOT / "assets/sprites/crossed_swords.png").convert("RGBA")
swords = swords.resize((290, 220), Image.Resampling.LANCZOS)
canvas.alpha_composite(swords, ((W - swords.width) // 2, 34))

# Flanking Red & Blue Commanders (mirrored face-off!)
red_c = Image.open(ROOT / "assets/sprites/army/red_commander.png").convert("RGBA").resize((250, 250), Image.Resampling.LANCZOS)
blue_c = Image.open(ROOT / "assets/sprites/army/blue_commander.png").convert("RGBA").resize((250, 250), Image.Resampling.LANCZOS).transpose(Image.FLIP_LEFT_RIGHT)
red_h = Image.open(ROOT / "assets/sprites/army/red_heavy_warrior.png").convert("RGBA").resize((190, 190), Image.Resampling.LANCZOS)
blue_h = Image.open(ROOT / "assets/sprites/army/blue_heavy_warrior.png").convert("RGBA").resize((190, 190), Image.Resampling.LANCZOS).transpose(Image.FLIP_LEFT_RIGHT)

canvas.alpha_composite(red_h, (6, 232))
canvas.alpha_composite(red_c, (124, 218))
canvas.alpha_composite(blue_h, (W - 196, 232))
canvas.alpha_composite(blue_c, (W - 374, 218))

# Crisp bold outlined title typography
draw = ImageDraw.Draw(canvas)

def load_font(size: int) -> ImageFont.FreeTypeFont:
    for p in [
        r"C:\Windows\Fonts\arialbd.ttf",
        r"C:\Windows\Fonts\impact.ttf",
        r"C:\Windows\Fonts\seguisb.ttf",
    ]:
        if pathlib.Path(p).exists():
            return ImageFont.truetype(p, size)
    return ImageFont.load_default()

def draw_outlined(text: str, y: int, font_size: int, fill, stroke_w: int = 8) -> None:
    f = load_font(font_size)
    bbox = draw.textbbox((0, 0), text, font=f, stroke_width=stroke_w)
    tw = bbox[2] - bbox[0]
    x = (W - tw) // 2
    draw.text((x, y + 4), text, font=f, fill=(14, 18, 28, 130), stroke_width=stroke_w, stroke_fill=(14, 18, 28, 130))
    draw.text((x, y), text, font=f, fill=fill, stroke_width=stroke_w, stroke_fill=(18, 16, 14, 255))

draw_outlined("BATTLE", 58, 66, (255, 255, 255, 255), 8)
draw_outlined("ARENA", 120, 62, (255, 255, 255, 255), 8)
draw_outlined("DRAW", 178, 86, (255, 212, 34, 255), 10)

# Bottom golden pill tagline
tag_w, tag_h = 376, 48
tx0, ty0 = (W - tag_w) // 2, 396
draw.rounded_rectangle((tx0, ty0, tx0 + tag_w, ty0 + tag_h), radius=24, fill=(24, 34, 52, 238), outline=(250, 198, 42, 255), width=4)
ft = load_font(22)
tag = "Sketch Your Army. Rule the Clash!"
tb = draw.textbbox((0, 0), tag, font=ft)
draw.text(((W - (tb[2] - tb[0])) // 2, ty0 + 11), tag, font=ft, fill=(255, 246, 214, 255))

# Thin golden border frame for extra Play Store polish
draw.rectangle((0, 0, W - 1, H - 1), outline=(248, 196, 38, 255), width=8)

canvas.convert("RGB").save(OUT, "PNG", optimize=True)
print(f"SAVED {OUT} ({W}x{H}, {OUT.stat().st_size / 1024:.1f} KB)")
