"""Generate every bitmap, font and resource index for the TVA Chronometer face.

Original 390x390 composition (not a copy of the earlier mockup):
  * film-accurate retro CRT amber TemPad grid, scanlines and thin frame
  * large chamfered digital hero clock + aligned seconds
  * animated Sacred Timeline band with growing/pruning branches
  * compact left status column + animated Miss Minutes on a lit plinth
  * bottom micro charts and dim AOD digits

All runtime bitmaps are opaque RGB baked over their own local backdrop regions
so animation frames composite without seams.  Status text and AOD use Franklin
Gothic Demi Cond Regular (design/fonts/FranklinGothicDemiCond-Regular.ttf).
"""
from __future__ import annotations

import math
import random
from collections import deque
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent
DESIGN = ROOT / "design" / "mockup_hud.jpg"
FONT_FRANKLIN = ROOT / "design" / "fonts" / "FranklinGothicDemiCond-Regular.ttf"
DRAW = ROOT / "resources" / "drawables"
FONTS = ROOT / "resources" / "fonts"
PREVIEW = ROOT / "preview"
for d in (DRAW, FONTS, PREVIEW):
    d.mkdir(parents=True, exist_ok=True)

W = H = 390
MM_FRAMES = 12
MM_X, MM_Y, MM_W, MM_H = 234, 246, 84, 92
MM_TARGET_CX, MM_TARGET_CY = 276.0, 292.0
S_BASE = W / 1254.0

# Hero clock cells (chamfered CRT digital digits).
CLK_DIGIT_W, CLK_CELL_H, CLK_Y = 40, 72, 86
CLK_HOUR_X = (70, 112)
CLK_COLON_X, CLK_COLON_W = 154, 18
CLK_MIN_X = (172, 214)
CLK_INK_W, CLK_INK_H = 34, 54
SEC_CELL_W, SEC_CELL_H, SEC_Y = 18, 44, 112
SEC_X = (282, 301)
SEC_INK_W, SEC_INK_H = 15, 30

# AOD dim digits (centred HH:MM).
AOD_CELL_W, AOD_CELL_H, AOD_Y = 40, 72, 159
AOD_X = (104, 146, 188, 232)

# Timeline band.
TL_X0, TL_X1, TL_CY = 44, 346, 224.0

# Status column and bottom charts.
STAT_BAT_X, STAT_BAT_Y = 38, 268
STAT_ROW_Y = (270, 296, 322)


def clamp(v, lo=0.0, hi=1.0):
    return max(lo, min(hi, v))


def crt_tile(w, h, cx, cy, center, edge, seed=1, scan=0.10, noise=0.9):
    rng = random.Random(seed)
    tile = Image.new("RGB", (w, h))
    px = tile.load()
    for y in range(h):
        sy = scan if (y % 3) else 0.0
        for x in range(w):
            d = math.hypot((x - cx) / max(1, cx), (y - cy) / max(1, cy))
            d = clamp(d)
            t = d * d
            r = center[0] * (1 - t) + edge[0] * t
            g = center[1] * (1 - t) + edge[1] * t
            b = center[2] * (1 - t) + edge[2] * t
            n = (rng.random() - 0.5) * noise
            s = 1.0 - sy
            px[x, y] = (int(clamp(r * s + n, 0, 255)),
                        int(clamp(g * s + n, 0, 255)),
                        int(clamp(b * s + n, 0, 255)))
    return tile


def fill_rect(img, box, center, edge, seed=1, scan=0.10, glow_xy=None, feather=3):
    x0, y0, x1, y1 = box
    tile = crt_tile(x1 - x0, y1 - y0, (x1 - x0) / 2, (y1 - y0) / 2,
                    center, edge, seed=seed, scan=scan)
    if glow_xy is None:
        img.paste(tile, (x0, y0))
        return
    mask = Image.new("L", tile.size, 0)
    md = ImageDraw.Draw(mask)
    md.rectangle((feather, feather, tile.width - feather - 1,
                  tile.height - feather - 1), fill=255)
    mask = mask.filter(ImageFilter.GaussianBlur(feather))
    img.paste(tile, (x0, y0), mask)


# ---------------------------------------------------------------------------
#  Static CRT backdrop (live regions are cleaned to uniform dark CRT fill)
# ---------------------------------------------------------------------------
def make_background():
    """Static CRT chrome only; live regions keep the exact same grid/scanlines.

    No flat dark erase rectangles: every dynamic sprite cell is baked straight
    from this backdrop, so grid lines and scanlines continue seamlessly across
    all clock, timeline, status and Miss Minutes regions (no black boxes).
    """
    im = crt_tile(W, H, W / 2, H / 2, (13, 7, 4), (4, 2, 1), seed=11,
                  scan=0.09, noise=1.1)

    # Faint TemPad CRT grid, clipped to the circular display.
    grid = Image.new("RGB", (W, H), (0, 0, 0))
    gd = ImageDraw.Draw(grid)
    for x in range(20, W - 19, 13):
        gd.line((x, 20, x, H - 21), fill=(30, 15, 6), width=1)
    for y in range(20, H - 19, 13):
        gd.line((20, y, W - 21, y), fill=(30, 15, 6), width=1)
    cmask = Image.new("L", (W, H), 0)
    ImageDraw.Draw(cmask).ellipse((20, 20, W - 21, H - 21), fill=255)
    im.paste(grid, (0, 0), cmask)
    d = ImageDraw.Draw(im)

    # Circular chronometer rings + cardinal ticks.
    d.ellipse((18, 18, W - 19, H - 19), outline=(116, 46, 10), width=2)
    d.ellipse((24, 24, W - 25, H - 25), outline=(48, 20, 6), width=1)
    for ang in range(0, 360, 45):
        a = math.radians(ang)
        r0 = 168 if ang % 90 == 0 else 172
        d.line((W / 2 + r0 * math.cos(a), H / 2 + r0 * math.sin(a),
                W / 2 + 175 * math.cos(a), H / 2 + 175 * math.sin(a)),
               fill=(255, 128, 26) if ang % 90 == 0 else (116, 46, 10), width=2)

    # ---- header: fully inside the inner ring (radius 169) ----
    hx, hy = 134, 54
    d.polygon([(hx - 7, hy - 9), (hx + 7, hy - 9),
               (hx + 1, hy), (hx + 7, hy + 9),
               (hx - 7, hy + 9), (hx - 1, hy)], fill=(255, 122, 0))
    d.line((hx - 8, hy - 10, hx + 8, hy - 10), fill=(255, 170, 60), width=2)
    d.line((hx - 8, hy + 10, hx + 8, hy + 10), fill=(255, 170, 60), width=2)
    f_title = ImageFont.truetype(str(FONT_FRANKLIN), 12)
    d.text((150, 48), "TIME VARIANCE AUTHORITY", font=f_title,
           fill=(255, 190, 100))
    d.line((112, 68, 278, 68), fill=(122, 48, 10), width=1)

    # ---- hero clock underline & tagline ----
    d.line((100, 170, 290, 170), fill=(122, 48, 10), width=1)
    f_tag = ImageFont.truetype(str(FONT_FRANKLIN), 12)
    d.text((W / 2, 174), "FOR ALL TIME. ALWAYS.", font=f_tag,
           fill=(196, 92, 22), anchor="mt")

    # ---- Sacred Timeline panel (clear of outer ring) ----
    d.rounded_rectangle((38, 188, W - 39, 252), radius=8,
                        outline=(140, 56, 12), width=2)
    d.rounded_rectangle((42, 191, W - 43, 249), radius=6,
                        outline=(54, 22, 6), width=1)
    f_lbl = ImageFont.truetype(str(FONT_FRANKLIN), 12)
    d.text((48, 194), "SACRED TIMELINE", font=f_lbl, fill=(214, 106, 30))
    d.text((W - 48, 194), "TVA // 001", font=f_lbl, fill=(154, 70, 16),
           anchor="rt")
    d.line((44, 208, 44, 240), fill=(122, 48, 10), width=1)
    d.line((W - 45, 208, W - 45, 240), fill=(122, 48, 10), width=1)

    # ---- lower divider + left status icons (border only, grid stays) ----
    d.line((40, 260, 350, 260), fill=(122, 48, 10), width=1)
    # Uniform 28px icon column x92..120, clear of the circular ring.
    d.rounded_rectangle((92, 268, 120, 282), radius=2,
                        outline=(214, 118, 40), width=2)
    d.rectangle((120, 271, 123, 279), fill=(214, 118, 40))
    for bx, by, rx, ry in ((98, 294, 4, 5), (108, 300, 4, 5)):
        d.ellipse((bx - rx, by - ry, bx + rx, by + ry), fill=(255, 138, 31))
        d.ellipse((bx - 3, by + 4, bx + 3, by + 8), fill=(255, 138, 31))
    # Calendar icon: same 28px width as battery, binder tabs + header rule.
    d.rectangle((92, 318, 120, 328), outline=(214, 118, 40), width=1)
    d.line((92, 322, 120, 322), fill=(214, 118, 40), width=1)
    d.line((99, 315, 99, 318), fill=(214, 118, 40), width=2)
    d.line((113, 315, 113, 318), fill=(214, 118, 40), width=2)
    for gx in (98, 106, 114):
        d.point((gx, 325), fill=(214, 118, 40))

    # ---- Miss Minutes plinth outline (clear of outer ring) ----
    d.ellipse((242, 258, 310, 326), outline=(86, 34, 8), width=2)

    # Bottom kept clear for a clean circular silhouette.
    return im


# ---------------------------------------------------------------------------
#  Miss Minutes extraction + 12 frame animation (from mockup_hud.jpg)
# ---------------------------------------------------------------------------
MM_CROP = (925, 478, 1176, 748)


def extract_miss_minutes():
    src = Image.open(DESIGN).convert("RGB")
    crop = src.crop(MM_CROP)
    w, h = crop.size
    px = crop.load()

    def fg(r, g, b):
        return ((r > 95 and g > 30) or (r > 130 and g > 15) or
                (g > 95 and r > 70) or (b > 80 and r > 110))

    mask = [[fg(*px[x, y]) for x in range(w)] for y in range(h)]
    ext = [[False] * w for _ in range(h)]
    dq = deque()
    for x in range(w):
        for y in (0, h - 1):
            if not mask[y][x] and not ext[y][x]:
                ext[y][x] = True
                dq.append((x, y))
    for y in range(h):
        for x in (0, w - 1):
            if not mask[y][x] and not ext[y][x]:
                ext[y][x] = True
                dq.append((x, y))
    while dq:
        x, y = dq.popleft()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nx, ny = x + dx, y + dy
            if 0 <= nx < w and 0 <= ny < h and not mask[ny][nx] and not ext[ny][nx]:
                ext[ny][nx] = True
                dq.append((nx, ny))

    rgba = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    op = rgba.load()
    for y in range(h):
        for x in range(w):
            if x > 226 and y > 175:
                continue
            if y > 262 or x < 6:
                continue
            if not ext[y][x]:
                neighbours = 0
                for nx in range(max(0, x - 2), min(w, x + 3)):
                    for ny in range(max(0, y - 2), min(h, y + 3)):
                        if not ext[ny][nx]:
                            neighbours += 1
                if neighbours < 7:
                    continue
                op[x, y] = (*px[x, y], 255)
    return rgba


def draw_closed_eyes(rgba):
    im = rgba.copy()
    skin = (244, 122, 19)
    dark = (38, 10, 4)
    x0, y0 = MM_CROP[0], MM_CROP[1]
    for ex0, ex1, ey0, ey1 in ((1005, 1047, 566, 623), (1058, 1101, 566, 624)):
        box = (ex0 - x0, ey0 - y0, ex1 - x0, ey1 - y0)
        d = ImageDraw.Draw(im)
        d.ellipse(box, fill=skin + (255,))
        cx = (box[0] + box[2]) // 2
        cy = (box[1] + box[3]) // 2 + 2
        left, right = box[0] + 5, box[2] - 5
        d.arc((left, cy - 9, right, cy + 11), 15, 165, fill=dark + (255,), width=5)
        for lx in (left + 5, cx, right - 5):
            ly = cy + 5 if lx == cx else cy + 2
            d.line((lx, ly, lx + (lx - cx) // 4, ly + 7), fill=dark + (255,), width=4)
    return im


def warp_waving_arm(rgba, wave_px):
    w, h = rgba.size
    src = rgba.load()
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    op = out.load()
    x0, y0 = MM_CROP[0], MM_CROP[1]
    if abs(wave_px) < 0.01:
        return rgba.copy()
    for y in range(h):
        oy = y + y0
        wy = clamp((655.0 - oy) / 42.0)
        wy = wy * wy * (3 - 2 * wy)
        if wy <= 0.0:
            for x in range(w):
                op[x, y] = src[x, y]
            continue
        for x in range(w):
            ox = x + x0
            wx = clamp((ox - 1124.0) / 22.0)
            wx = wx * wx * (3 - 2 * wx)
            sx = int(round(x - wave_px * wx * wy))
            if 0 <= sx < w:
                op[x, y] = src[sx, y]
    return out


def make_mm_frames(base, char_rgba):
    files = []
    for frame_index in range(MM_FRAMES):
        phase = 2.0 * math.pi * frame_index / MM_FRAMES
        bob_x = 0.9 * math.sin(phase + 0.6)
        bob_y = -2.4 * math.sin(phase) - 0.4
        tilt = math.radians(3.0 * math.sin(phase + 1.1))
        wave = 7.0 * math.sin(2.0 * phase + 0.35)

        char = warp_waving_arm(char_rgba, wave)
        if frame_index in (8, 9):
            char = draw_closed_eyes(char)

        SS = 4
        out_w, out_h = MM_W * SS, MM_H * SS
        s = S_BASE
        pcx = 1038.0 - MM_CROP[0]
        pcy = 611.0 - MM_CROP[1]
        ocx = MM_TARGET_CX - MM_X + bob_x
        ocy = MM_TARGET_CY - MM_Y + bob_y
        cos_t, sin_t = math.cos(tilt), math.sin(tilt)
        k = 1.0 / (s * SS)
        a, b = cos_t * k, sin_t * k
        d, e = -sin_t * k, cos_t * k
        ox, oy = ocx * SS, ocy * SS
        c = pcx - (a * ox + b * oy)
        f = pcy - (d * ox + e * oy)
        layer4 = char.transform((out_w, out_h), Image.AFFINE,
                                (a, b, c, d, e, f), resample=Image.BICUBIC)
        layer = layer4.resize((MM_W, MM_H), Image.LANCZOS)

        region = base.crop((MM_X, MM_Y, MM_X + MM_W, MM_Y + MM_H)).convert("RGBA")
        alpha = layer.getchannel("A")
        g1 = alpha.filter(ImageFilter.GaussianBlur(4.2))
        g2 = alpha.filter(ImageFilter.GaussianBlur(1.5))
        rpx, lpx, gpx, apx = region.load(), layer.load(), g1.load(), g2.load()
        for y in range(MM_H):
            for x in range(MM_W):
                rb, gb, bb, _ = rpx[x, y]
                gl = apx[x, y] * 0.62 + gpx[x, y] * 0.35
                rb = int(clamp(rb + gl * 1.05, 0, 255))
                gb = int(clamp(gb + gl * 0.33, 0, 255))
                bb = int(clamp(bb + gl * 0.05, 0, 255))
                lr, lg, lb, la = lpx[x, y]
                if la:
                    aa = la / 255.0
                    rb = int(rb * (1 - aa) + lr * aa)
                    gb = int(gb * (1 - aa) + lg * aa)
                    bb = int(bb * (1 - aa) + lb * aa)
                rpx[x, y] = (rb, gb, bb, 255)
        fn = f"mm_{frame_index:02d}.png"
        region.convert("RGB").save(DRAW / fn)
        files.append((f"Mm{frame_index:02d}", fn))
    return files


# ---------------------------------------------------------------------------
#  Chamfered CRT digital clock + dim AOD digits
# ---------------------------------------------------------------------------
_DIG_SEG = {
    "0": "abcdef", "1": "bcd", "2": "abged", "3": "abgcd", "4": "fgbc",
    "5": "afgcd", "6": "afgecd", "7": "abc", "8": "abcdefg", "9": "abcdfg",
}
_DIG_RECT = {
    "a": (0, 0, 100, 24), "g": (0, 66, 100, 90), "d": (0, 126, 100, 150),
    "f": (0, 0, 24, 78), "b": (76, 0, 100, 78),
    "e": (0, 72, 24, 150), "c": (76, 72, 100, 150),
}


def _bevel_open(mask, r):
    e = mask
    for dx, dy in ((r, 0), (-r, 0), (0, r), (0, -r)):
        e = ImageChops.multiply(e, ImageChops.offset(mask, dx, dy))
    out = e
    for dx, dy in ((r, 0), (-r, 0), (0, r), (0, -r),
                   (r, r), (r, -r), (-r, r), (-r, -r)):
        out = ImageChops.lighter(out, ImageChops.offset(e, dx, dy))
    return out


def digital_mask(ch, cell_w, cell_h, ink_w, ink_h, SS=6,
                 yoff=0.0, rpx=1.5, scan=True):
    W, H = cell_w * SS, cell_h * SS
    r = max(2, int(round(rpx * SS)))
    PW, PH = W + 2 * r, H + 2 * r
    m = Image.new("L", (PW, PH), 0)
    d = ImageDraw.Draw(m)
    sx = ink_w * SS / 100.0
    sy = ink_h * SS / 150.0
    ox = r + (cell_w - ink_w) * 0.5 * SS
    oy = r + (cell_h - ink_h) * 0.5 * SS + yoff * SS

    def rect(x0, y0, x1, y1):
        d.rectangle((ox + x0 * sx, oy + y0 * sy,
                     ox + x1 * sx, oy + y1 * sy), fill=255)

    def poly(pts):
        d.polygon([(ox + x * sx, oy + y * sy) for x, y in pts], fill=255)

    if ch == "1":
        rect(24, 24, 50, 135)
        rect(0, 126, 100, 150)
        poly([(24, 38), (48, 0), (68, 0), (50, 38)])
    else:
        for key in _DIG_SEG[ch]:
            x0, y0, x1, y1 = _DIG_RECT[key]
            rect(x0, y0, x1, y1)

    m = _bevel_open(m, r).crop((r, r, r + W, r + H))
    if scan:
        px = m.load()
        for y in range(H):
            if (y // SS) % 3 == 2:
                for x in range(W):
                    v = px[x, y]
                    if v:
                        px[x, y] = int(v * 0.80)
    return m.resize((cell_w, cell_h), Image.LANCZOS)


def style_glyph(bg_crop, mask, glow_scale=1.0, top=(255, 236, 186),
                bottom=(255, 137, 34)):
    w, h = bg_crop.size
    out = bg_crop.convert("RGB").copy()
    op = out.load()
    mp = mask.load()
    g1 = mask.filter(ImageFilter.GaussianBlur(2.4 * glow_scale))
    g2 = mask.filter(ImageFilter.GaussianBlur(0.95 * glow_scale))
    p1, p2 = g1.load(), g2.load()
    ys = [y for y in range(h) if any(mp[x, y] > 8 for x in range(w))]
    y0, y1 = (min(ys), max(ys)) if ys else (0, h - 1)
    for y in range(h):
        t = clamp((y - y0) / float(max(1, y1 - y0)))
        if t < 0.48:
            u = t / 0.48
            col = (int(top[0] * (1 - u) + 255 * u),
                   int(top[1] * (1 - u) + 184 * u),
                   int(top[2] * (1 - u) + 88 * u))
        else:
            u = (t - 0.48) / 0.52
            col = (int(255 * (1 - u) + bottom[0] * u),
                   int(184 * (1 - u) + bottom[1] * u),
                   int(88 * (1 - u) + bottom[2] * u))
        for x in range(w):
            r, g, b = op[x, y]
            a = mp[x, y] / 255.0
            glow = p1[x, y] * 0.70 + p2[x, y] * 0.48
            r = int(clamp(r + glow * 1.05, 0, 255))
            g = int(clamp(g + glow * 0.36, 0, 255))
            b = int(clamp(b + glow * 0.04, 0, 255))
            if a > 0:
                r = int(r * (1 - a) + col[0] * a)
                g = int(g * (1 - a) + col[1] * a)
                b = int(b * (1 - a) + col[2] * a)
            op[x, y] = (r, g, b)
    return out


def make_clock_sprites(bg):
    files = []
    # Large HH:MM hero digits.
    for n in range(10):
        cell = bg.crop((70, CLK_Y, 70 + CLK_DIGIT_W, CLK_Y + CLK_CELL_H))
        m = digital_mask(str(n), CLK_DIGIT_W, CLK_CELL_H,
                         CLK_INK_W, CLK_INK_H, rpx=1.6)
        fn = f"clk{n}.png"
        style_glyph(cell, m, glow_scale=1.15).save(DRAW / fn)
        files.append((f"Clk{n}", fn))
    # Square CRT colon (two dots).
    ccell = bg.crop((CLK_COLON_X, CLK_Y,
                     CLK_COLON_X + CLK_COLON_W, CLK_Y + CLK_CELL_H))
    cm = Image.new("L", ccell.size, 0)
    cd = ImageDraw.Draw(cm)
    for cy in (26, 48):
        cd.rectangle((CLK_COLON_W // 2 - 4, cy - 4,
                      CLK_COLON_W // 2 + 4, cy + 4), fill=255)
    style_glyph(ccell, cm, glow_scale=0.9).save(DRAW / "clk_colon.png")
    files.append(("ClkColon", "clk_colon.png"))
    # Aligned smaller seconds digits.
    for n in range(10):
        cell = bg.crop((SEC_X[0], SEC_Y,
                        SEC_X[0] + SEC_CELL_W, SEC_Y + SEC_CELL_H))
        m = digital_mask(str(n), SEC_CELL_W, SEC_CELL_H,
                         SEC_INK_W, SEC_INK_H, SS=8, rpx=0.7)
        fn = f"sec{n}.png"
        style_glyph(cell, m, glow_scale=0.65,
                    top=(255, 226, 166), bottom=(255, 133, 32)).save(DRAW / fn)
        files.append((f"Sec{n}", fn))
    return files


def make_aod_sprites():
    """Dim orange classic AOD digits on pure black (no glow, no resources)."""
    black = Image.new("RGB", (AOD_CELL_W, AOD_CELL_H), (0, 0, 0))
    files = []
    for n in range(10):
        m = digital_mask(str(n), AOD_CELL_W, AOD_CELL_H,
                         CLK_INK_W, CLK_INK_H, rpx=1.6, scan=False)
        out = black.copy()
        op, mp = out.load(), m.load()
        for y in range(AOD_CELL_H):
            for x in range(AOD_CELL_W):
                a = mp[x, y] / 255.0
                if a:
                    op[x, y] = (int(190 * a), int(85 * a), int(12 * a))
        fn = f"aod{n}.png"
        out.save(DRAW / fn)
        files.append((f"Aod{n}", fn))
    # Colon for AOD.
    cm = Image.new("L", (14, AOD_CELL_H), 0)
    cd = ImageDraw.Draw(cm)
    for cy in (26, 48):
        cd.rectangle((3, cy - 4, 11, cy + 4), fill=255)
    out = Image.new("RGB", (14, AOD_CELL_H), (0, 0, 0))
    op, mp = out.load(), cm.load()
    for y in range(AOD_CELL_H):
        for x in range(14):
            a = mp[x, y] / 255.0
            if a:
                op[x, y] = (int(190 * a), int(85 * a), int(12 * a))
    out.save(DRAW / "aod_colon.png")
    files.append(("AodColon", "aod_colon.png"))
    return files


# ---------------------------------------------------------------------------
#  Custom BMFonts (Franklin Gothic Demi Cond) + launcher + resource index
# ---------------------------------------------------------------------------
def make_bmfont(font_path, size, variation, chars, face, fnt_path, png_path):
    font = ImageFont.truetype(font_path, size)
    if variation:
        font.set_variation_by_name(variation)
    ascent, descent = font.getmetrics()
    line_h = ascent + descent
    glyphs = []
    for ch in chars:
        adv = int(round(font.getlength(ch)))
        code = ord(ch)
        cell_w = max(adv + 8, 16)
        cell_h = line_h + 8
        im = Image.new("L", (cell_w, cell_h), 0)
        ImageDraw.Draw(im).text((4, 4), ch, font=font, fill=255, anchor="la")
        bb = im.getbbox()
        if bb is None:
            glyphs.append((code, None, 0, 0, adv))
            continue
        g = im.crop(bb)
        xoff = bb[0] - 4
        yoff = bb[1] - 4
        glyphs.append((code, g, xoff, yoff, adv))

    # Row-pack the alpha masks into a power-of-two atlas.
    pad = 2
    x = pad
    y = pad
    row_h = 0
    placed = []
    for code, g, xoff, yoff, adv in glyphs:
        if g is None:
            placed.append((code, None, 0, 0, 0, 0, xoff, yoff, adv))
            continue
        gw, gh = g.size
        if x + gw + pad > 512:
            x = pad
            y += row_h + pad
            row_h = 0
        placed.append((code, g, x, y, gw, gh, xoff, yoff, adv))
        x += gw + pad
        row_h = max(row_h, gh)
    atlas_h = 1
    while atlas_h < y + row_h + pad:
        atlas_h *= 2
    atlas_w = 512
    # CIQ BMFont atlases (see SDK Analog sample) are 8-bit luminance sheets:
    # white glyphs on black, not RGBA with alpha.
    atlas = Image.new("L", (atlas_w, atlas_h), 0)
    px = atlas.load()
    for code, g, ax, ay, gw, gh, xoff, yoff, adv in placed:
        if g is None:
            continue
        gp = g.load()
        for yy in range(gh):
            for xx in range(gw):
                a = gp[xx, yy]
                if a > 0:
                    px[ax + xx, ay + yy] = a
    atlas.save(png_path)

    lines = []
    lines.append(f'info face="{face}" size={size} bold=1 italic=0 charset="" unicode=1 '
                 f'stretchH=100 smooth=1 aa=1 padding=0,0,0,0 spacing=1,1 outline=0')
    lines.append(f'common lineHeight={line_h + 2} base={ascent} scaleW={atlas_w} scaleH={atlas_h} '
                 f'pages=1 packed=0 alphaChnl=1 redChnl=0 greenChnl=0 blueChnl=0')
    lines.append(f'page id=0 file="{png_path.name}"')
    lines.append(f'chars count={len(placed)}')
    for code, g, ax, ay, gw, gh, xoff, yoff, adv in placed:
        if g is None:
            lines.append(f'char id={code} x=0 y=0 width=0 height=0 xoffset=0 yoffset=0 '
                         f'xadvance={adv} page=0 chnl=15')
        else:
            lines.append(f'char id={code} x={ax} y={ay} width={gw} height={gh} '
                         f'xoffset={xoff} yoffset={yoff} xadvance={adv} page=0 chnl=15')
    fnt_path.write_text("\n".join(lines) + "\n", encoding="ascii")


def make_fonts():
    chars = "".join(chr(c) for c in range(32, 127))
    make_bmfont(FONT_FRANKLIN, 17, None, chars, "TvaStat",
                FONTS / "tva_stat.fnt", FONTS / "tva_stat.png")
    make_bmfont(FONT_FRANKLIN, 15, None, chars, "TvaTiny",
                FONTS / "tva_tiny.fnt", FONTS / "tva_tiny.png")
    (FONTS / "fonts.xml").write_text(
        '<?xml version="1.0"?>\n'
        '<resources>\n'
        '    <fonts>\n'
        '        <font id="TvaStat" filename="tva_stat.fnt" antialias="true"/>\n'
        '        <font id="TvaTiny" filename="tva_tiny.fnt" antialias="true"/>\n'
        '    </fonts>\n'
        '</resources>\n', encoding="utf-8")


def make_launcher(base):
    S = 54
    im = Image.new("RGB", (S, S), (6, 3, 2))
    d = ImageDraw.Draw(im)
    d.rounded_rectangle((2, 2, S - 3, S - 3), radius=6,
                        outline=(255, 122, 0), width=2)
    d.polygon([(12, 10), (42, 10), (27, 27), (42, 44),
               (12, 44), (27, 27)], fill=(255, 122, 0))
    d.line((11, 8, 43, 8), fill=(255, 180, 80), width=2)
    d.line((11, 46, 43, 46), fill=(255, 180, 80), width=2)
    im.save(DRAW / "launcher_icon.png")
    return [("LauncherIcon", "launcher_icon.png")]


def write_index(bg, extras):
    bg.save(DRAW / "bg_tva.png")
    lines = ['<?xml version="1.0" encoding="UTF-8"?>', '<drawables>']
    lines.append('  <bitmap id="BgMain" filename="bg_tva.png"/>')
    for rid, fn in extras:
        lines.append('  <bitmap id="%s" filename="%s"/>' % (rid, fn))
    lines.append('</drawables>')
    (DRAW / "drawables.xml").write_text("\n".join(lines) + "\n", encoding="utf-8")


def main():
    bg = make_background()
    files = []
    files += make_clock_sprites(bg)
    files += make_aod_sprites()
    files += make_mm_frames(bg, extract_miss_minutes())
    files += make_launcher(bg)
    write_index(bg, files)
    make_fonts()
    (ROOT / "resources" / "strings").mkdir(parents=True, exist_ok=True)
    (ROOT / "resources" / "strings" / "strings.xml").write_text(
        '<?xml version="1.0" encoding="UTF-8"?>\n'
        '<strings><string id="AppName">TVA Chronometer</string></strings>\n',
        encoding="utf-8")
    print("generated: %d drawables" % (len(files) + 1))


if __name__ == "__main__":
    main()
