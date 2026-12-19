#!/usr/bin/env python3
"""Slices the generated Red & Blue 6-unit chibi warrior sheets into 12 crisp
feet-aligned transparent 160x160 RGBA PNG sprites inside assets/sprites/army/.

Uses exterior BFS flood-fill + bowstring/gap interior white cleanup so eyes,
steel highlights, and silver crests remain opaque while white background vanishes.
"""

from collections import deque
from pathlib import Path
import numpy as np
from PIL import Image

OUT_DIR = Path(__file__).resolve().parent.parent / "assets" / "sprites" / "army"
UNIT_IDS = ["infantry", "archer", "spearman", "shield_bearer", "heavy_warrior", "commander"]
SHEETS = {
    "red": Path(r"C:\Users\user\.gemini\antigravity\brain\3f69f55d-bbbd-48e7-841b-4f984cdd3185\chibi_roman_warriors_spritesheet_1797676344303.jpg"),
    "blue": Path(r"C:\Users\user\.gemini\antigravity\brain\3f69f55d-bbbd-48e7-841b-4f984cdd3185\blue_roman_warriors_sheet_1797676341903.jpg"),
}
CANVAS_SIZE = 160


def is_near_white(r: int, g: int, b: int, thresh: int = 238) -> bool:
    return r >= thresh and g >= thresh and b >= thresh and (max(r, g, b) - min(r, g, b)) <= 22


def remove_white_bg_floodfill(crop_rgba: np.ndarray) -> np.ndarray:
    """Removes exterior near-white background + pure-white enclosed holes (legs/bow)."""
    h, w, _ = crop_rgba.shape
    rgb = crop_rgba[:, :, :3].astype(np.int16)
    alpha = crop_rgba[:, :, 3].copy()

    # Exterior flood-fill seed along all 4 borders
    bg_mask = np.zeros((h, w), dtype=bool)
    near_w = (
        (rgb[:, :, 0] >= 232)
        & (rgb[:, :, 1] >= 232)
        & (rgb[:, :, 2] >= 232)
        & ((rgb.max(axis=2) - rgb.min(axis=2)) <= 26)
    )

    q: deque[tuple[int, int]] = deque()
    for x in range(w):
        if near_w[0, x]:
            bg_mask[0, x] = True
            q.append((0, x))
        if near_w[h - 1, x]:
            bg_mask[h - 1, x] = True
            q.append((h - 1, x))
    for y in range(h):
        if near_w[y, 0] and not bg_mask[y, 0]:
            bg_mask[y, 0] = True
            q.append((y, 0))
        if near_w[y, w - 1] and not bg_mask[y, w - 1]:
            bg_mask[y, w - 1] = True
            q.append((y, w - 1))

    while q:
        cy, cx = q.popleft()
        for ny, nx in ((cy - 1, cx), (cy + 1, cx), (cy, cx - 1), (cy, cx + 1)):
            if 0 <= ny < h and 0 <= nx < w and not bg_mask[ny, nx] and near_w[ny, nx]:
                bg_mask[ny, nx] = True
                q.append((ny, nx))

    # Also clear very-pure-white enclosed pockets larger than 18px (e.g. inside bowstring/cape/legs)
    pure_w = (
        (rgb[:, :, 0] >= 249)
        & (rgb[:, :, 1] >= 249)
        & (rgb[:, :, 2] >= 249)
        & ((rgb.max(axis=2) - rgb.min(axis=2)) <= 6)
        & (~bg_mask)
    )
    visited = np.zeros((h, w), dtype=bool)
    for y in range(h):
        for x in range(w):
            if pure_w[y, x] and not visited[y, x]:
                comp = []
                cq: deque[tuple[int, int]] = deque([(y, x)])
                visited[y, x] = True
                while cq:
                    py, px = cq.popleft()
                    comp.append((py, px))
                    for ny, nx in ((py - 1, px), (py + 1, px), (py, px - 1), (py, px + 1)):
                        if 0 <= ny < h and 0 <= nx < w and not visited[ny, nx] and pure_w[ny, nx]:
                            visited[ny, nx] = True
                            cq.append((ny, nx))
                if len(comp) >= 24:
                    for py, px in comp:
                        bg_mask[py, px] = True

    alpha[bg_mask] = 0

    # Gentle 1px edge halo cleanup for JPEG compression fringe next to bg
    padded = np.pad(bg_mask, 1, mode="constant", constant_values=True)
    touch_bg = (
        padded[:-2, 1:-1] | padded[2:, 1:-1] | padded[1:-1, :-2] | padded[1:-1, 2:]
    ) & (~bg_mask)
    lum = rgb.mean(axis=2)
    sat = rgb.max(axis=2) - rgb.min(axis=2)
    soft_fringe = touch_bg & (lum >= 200) & (sat <= 26)
    alpha[soft_fringe] = np.clip(((250 - lum[soft_fringe]) / 50.0) * 255.0, 0, 255).astype(np.uint8)

    out = crop_rgba.copy()
    out[:, :, 3] = alpha
    return out


def find_6_columns(img_rgb: np.ndarray) -> list[tuple[int, int]]:
    """Finds the 6 warriors by locating the 5 deepest ink-free/minimal valleys."""
    non_white = (img_rgb[:, :, 0] < 238) | (img_rgb[:, :, 1] < 238) | (img_rgb[:, :, 2] < 238)
    col_counts = non_white.sum(axis=0)
    # Trim outer margins
    active_xs = np.where(col_counts > 2)[0]
    left, right = int(active_xs[0]), int(active_xs[-1])

    # First try clean zero-gap spans
    spans: list[tuple[int, int]] = []
    in_span = False
    start = left
    for x in range(left, right + 2):
        has = (x <= right) and (col_counts[x] > 6)
        if has and not in_span:
            in_span = True
            start = x
        elif not has and in_span:
            in_span = False
            if x - start > 35:
                spans.append((start, x))
    if len(spans) == 6:
        return spans

    # Fallback: split the widest span(s) at the lowest column ink count in its central region
    while len(spans) < 6:
        widest_idx = max(range(len(spans)), key=lambda i: spans[i][1] - spans[i][0])
        sx, ex = spans[widest_idx]
        mid_a = sx + int((ex - sx) * 0.22)
        mid_b = sx + int((ex - sx) * 0.78)
        best_cut = min(range(mid_a, mid_b), key=lambda x: int(col_counts[x]))
        # Better: if multiple equal minimum cols exist, choose their center
        min_val = int(col_counts[best_cut])
        lows = [x for x in range(mid_a, mid_b) if int(col_counts[x]) == min_val]
        cut = lows[len(lows) // 2]
        spans[widest_idx : widest_idx + 1] = [(sx, cut), (cut + 1, ex)]
    return spans


def keep_largest_component(clean_rgba: np.ndarray) -> np.ndarray:
    """Removes tiny disconnected fragments from neighboring sprites (e.g. an axe tip)."""
    h, w, _ = clean_rgba.shape
    fg = clean_rgba[:, :, 3] > 25
    visited = np.zeros((h, w), dtype=bool)
    comps: list[tuple[int, list[tuple[int, int]], int, int]] = []
    for y in range(h):
        for x in range(w):
            if fg[y, x] and not visited[y, x]:
                q: deque[tuple[int, int]] = deque([(y, x)])
                visited[y, x] = True
                pts = []
                min_x, max_x = x, x
                while q:
                    cy, cx = q.popleft()
                    pts.append((cy, cx))
                    if cx < min_x: min_x = cx
                    if cx > max_x: max_x = cx
                    for ny, nx in ((cy - 1, cx), (cy + 1, cx), (cy, cx - 1), (cy, cx + 1)):
                        if 0 <= ny < h and 0 <= nx < w and not visited[ny, nx] and fg[ny, nx]:
                            visited[ny, nx] = True
                            q.append((ny, nx))
                comps.append((len(pts), pts, min_x, max_x))
    if not comps:
        return clean_rgba
    comps.sort(key=lambda c: c[0], reverse=True)
    main_size = comps[0][0]
    out = clean_rgba.copy()
    # Remove any small fragment (<8% of main body) touching left/right crop border
    for size, pts, min_x, max_x in comps[1:]:
        if size < main_size * 0.08 and (min_x <= 3 or max_x >= w - 4):
            for py, px in pts:
                out[py, px, 3] = 0
    return out


def slice_sheet(team: str, path: Path) -> None:
    im = Image.open(path).convert("RGBA")
    arr = np.array(im)
    # Better split: use pure foreground connected-component horizontal clustering on the full image first
    fg_raw = (
        (arr[:, :, 0] < 236) | (arr[:, :, 1] < 236) | (arr[:, :, 2] < 236)
    )
    h_img, w_img = fg_raw.shape
    visited = np.zeros((h_img, w_img), dtype=bool)
    big_comps: list[tuple[int, int, np.ndarray]] = []
    for y in range(h_img):
        for x in range(w_img):
            if fg_raw[y, x] and not visited[y, x]:
                q: deque[tuple[int, int]] = deque([(y, x)])
                visited[y, x] = True
                pts = []
                while q:
                    cy, cx = q.popleft()
                    pts.append((cy, cx))
                    for ny, nx in ((cy - 1, cx), (cy + 1, cx), (cy, cx - 1), (cy, cx + 1)):
                        if 0 <= ny < h_img and 0 <= nx < w_img and not visited[ny, nx] and fg_raw[ny, nx]:
                            visited[ny, nx] = True
                            q.append((ny, nx))
                if len(pts) > 800:
                    xs = [p[1] for p in pts]
                    mask = np.zeros((h_img, w_img), dtype=bool)
                    for py, px in pts:
                        mask[py, px] = True
                    big_comps.append((int(sum(xs) / len(xs)), len(pts), mask))

    if len(big_comps) == 6:
        big_comps.sort(key=lambda c: c[0])
        cropped_list: list[Image.Image] = []
        for _, _, mask in big_comps:
            ys, xs = np.where(mask)
            y0, y1 = max(0, int(ys.min()) - 4), min(h_img, int(ys.max()) + 5)
            x0, x1 = max(0, int(xs.min()) - 4), min(w_img, int(xs.max()) + 5)
            sub = arr[y0:y1, x0:x1].copy()
            # Keep only pixels belonging to this component's bounding mask (dilated by 1px for AA)
            sub_mask = mask[y0:y1, x0:x1]
            clean = remove_white_bg_floodfill(sub)
            # Zero out any pixels far from this component mask
            from PIL import ImageFilter
            m_img = Image.fromarray((sub_mask.astype(np.uint8) * 255), "L").filter(ImageFilter.MaxFilter(5))
            clean[:, :, 3] = np.where(np.array(m_img) > 0, clean[:, :, 3], 0)
            ys2, xs2 = np.where(clean[:, :, 3] > 20)
            tight = Image.fromarray(clean[int(ys2.min()):int(ys2.max())+1, int(xs2.min()):int(xs2.max())+1], "RGBA")
            cropped_list.append(tight)
    else:
        spans = find_6_columns(arr[:, :, :3])
        if len(spans) != 6:
            raise RuntimeError(f"{team}: expected 6 warrior spans, found {len(spans)}: {spans}")
        cropped_list = []
        for x0, x1 in spans:
            sub = arr[:, max(0, x0 - 2) : min(arr.shape[1], x1 + 2), :]
            clean = keep_largest_component(remove_white_bg_floodfill(sub))
            ys, xs = np.where(clean[:, :, 3] > 20)
            y0, y1 = int(ys.min()), int(ys.max()) + 1
            cx0, cx1 = int(xs.min()), int(xs.max()) + 1
            cropped_list.append(Image.fromarray(clean[y0:y1, cx0:cx1], "RGBA"))

    max_h = max(c.height for c in cropped_list)
    target_max_h = CANVAS_SIZE - 14
    scale_global = target_max_h / float(max_h)

    OUT_DIR.mkdir(parents=True, exist_ok=True)
    for uid, sprite in zip(UNIT_IDS, cropped_list):
        sc = min(scale_global, (CANVAS_SIZE - 10) / float(sprite.width))
        nw = max(1, int(round(sprite.width * sc)))
        nh = max(1, int(round(sprite.height * sc)))
        resized = sprite.resize((nw, nh), Image.Resampling.LANCZOS)
        canvas = Image.new("RGBA", (CANVAS_SIZE, CANVAS_SIZE), (0, 0, 0, 0))
        ox = (CANVAS_SIZE - nw) // 2
        oy = CANVAS_SIZE - nh - 6  # feet-aligned!
        canvas.paste(resized, (ox, oy), resized)
        out_path = OUT_DIR / f"{team}_{uid}.png"
        canvas.save(out_path, "PNG", optimize=True)
        print(f"  Saved {out_path.name}: {nw}x{nh} inside {CANVAS_SIZE}x{CANVAS_SIZE} ({out_path.stat().st_size / 1024:.1f} KB)")


def main() -> None:
    for team, path in SHEETS.items():
        print(f"=== Slicing {team.upper()} Army from {path.name} ===")
        slice_sheet(team, path)


if __name__ == "__main__":
    main()
