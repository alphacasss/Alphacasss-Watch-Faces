#!/usr/bin/env python3
"""Generate every bitmap, font and resource index for TVA Sacred Timeline.

The supplied HUD mockup (design/mockup_hud.jpg) is the visual source.  This
script keeps its static HUD frame, TVA crest, labels and circular rim, but
removes every baked live value (time, seconds, timeline, Miss Minutes, battery
fill, percentages, steps, date, bar charts) so the watch face can draw those
from live data.  Miss Minutes is lifted from the mockup into a 12-frame
opaque-region animation; the clock and seconds glyphs are chamfered CRT
digital digits matching design/mockup_hud.jpg, while the status values and the
AOD clock use Franklin Gothic Demi Cond Regular, the font requested by the
wearer (design/fonts/FranklinGothicDemiCond-Regular.ttf, byte-identical to
Windows FRADMCN.TTF).

Outputs:
  resources/drawables/bg_tva.png      390x390 static HUD backdrop
  resources/drawables/launcher_icon.png
  resources/drawables/clk0..9.png     large clock digit cells
  resources/drawables/clk_colon.png
  resources/drawables/sec0..9.png     seconds digit cells
  resources/drawables/mm_00..11.png   animated Miss Minutes frame regions
  resources/fonts/tva_stat.fnt/.png   Franklin Gothic Demi Cond 16 status font
  resources/fonts/tva_aod.fnt/.png    Franklin Gothic Demi Cond 72 AOD font
  resources/drawables/drawables.xml
  resources/fonts/fonts.xml
  preview/*.png                       verification sheets
"""
from collections import deque
from pathlib import Path
import math
import random
import re

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent
DESIGN = ROOT / "design" / "mockup_hud.jpg"
DRAW = ROOT / "resources" / "drawables"
FONTS = ROOT / "resources" / "fonts"
PREVIEW = ROOT / "preview"
for d in (DRAW, FONTS, PREVIEW):
    d.mkdir(parents=True, exist_ok=True)

W = H = 390
S_BASE = W / 1254.0

FONT_FRANKLIN = ROOT / "design" / "fonts" / "FranklinGothicDemiCond-Regular.ttf"
if not FONT_FRANKLIN.exists():
    FONT_FRANKLIN = Path(r"C:\Windows\Fonts\FRADMCN.TTF")

# Layout contract shared with source/TVAWatchView.mc -------------------------
TL_X0, TL_X1, TL_Y = 99, 324, 122       # timeline interior x99..323, centre line
TL_Y0, TL_Y1 = 96, 143
CLK_DIGIT_W, CLK_CELL_H = 31, 48
CLK_Y = 165
CLK_DIGIT_X = (104, 135)               # HH starts; colon at 166, MM at 178, 209
CLK_COLON_X, CLK_COLON_W = 166, 12
CLK_MM_X = (178, 209)
SEC_CELL_W, SEC_CELL_H, SEC_Y = 15, 33, 181
SEC_X = (244, 259)
MM_X, MM_Y, MM_W, MM_H = 284, 143, 84, 92
MM_FRAMES = 12
BAT_INNER = (60, 243, 83, 253)         # x0,y0,x1,y1 exclusive
BAR_L = (64, 303, 142, 315)
BAR_R = (256, 302, 290, 315)


def clamp(v, lo=0.0, hi=1.0):
    return lo if v < lo else hi if v > hi else v


def crt_tile(w, h, cx, cy, center, edge, seed=1, scan=0.10, noise=0.9):
    """Low-key warm CRT fill with scanlines, used where live data was erased."""
    rng = random.Random(seed)
    im = Image.new("RGB", (w, h))
    px = im.load()
    rx = max(1.0, w * 0.62)
    ry = max(1.0, h * 0.62)
    for y in range(h):
        sy = 1.0 + scan * math.sin(2 * math.pi * (y + 0.5) / 2.0)
        for x in range(w):
            dx = (x - cx) / rx
            dy = (y - cy) / ry
            t = clamp(math.sqrt(dx * dx + dy * dy), 0.0, 1.4) / 1.4
            t = t ** 1.25
            n = (rng.random() - 0.5) * 2.0 * noise
            r = (center[0] * (1 - t) + edge[0] * t) * sy + n
            g = (center[1] * (1 - t) + edge[1] * t) * sy + n * 0.45
            b = (center[2] * (1 - t) + edge[2] * t) * sy + n * 0.25
            px[x, y] = (int(clamp(r, 0, 255)), int(clamp(g, 0, 255)), int(clamp(b, 0, 255)))
    return im


def fill_rect(img, box, center, edge, seed=1, scan=0.10, glow_xy=None, feather=3):
    x0, y0, x1, y1 = box
    w, h = x1 - x0, y1 - y0
    cx, cy = glow_xy if glow_xy else (w / 2.0, h / 2.0)
    tile = crt_tile(w, h, cx, cy, center, edge, seed=seed, scan=scan)
    if feather > 0:
        # Feather into the dark original edge so erased panels do not read as
        # rectangles.  Boxes are padded, so the feathered rim is empty CRT.
        m = Image.new("L", (w, h), 0)
        mp = m.load()
        for yy in range(h):
            for xx in range(w):
                d = min(xx, yy, w - 1 - xx, h - 1 - yy)
                mp[xx, yy] = int(round(255.0 * clamp(d / float(feather), 0.0, 1.0)))
        img.paste(tile, (x0, y0), m)
    else:
        img.paste(tile, (x0, y0))


def make_background():
    """Scale the HUD mockup and erase every piece that changes at runtime."""
    src = Image.open(DESIGN).convert("RGB")
    base = src.resize((W, H), Image.LANCZOS)

    # Sacred Timeline interior, keeping both dividers and outer box border.
    # The interior is bounded by bright orange lines on all four sides, so it
    # is cleared exactly up to them with no feather (and no leftover line end).
    fill_rect(base, (98, 95, 325, 143), (20, 8, 3), (8, 3, 1),
              seed=11, glow_xy=(112, 26), scan=0.07, feather=0)
    # Clock interior, keeping inner frame, left emblem and borders.
    fill_rect(base, (99, 163, 275, 217), (25, 6, 1), (7, 2, 0),
              seed=21, glow_xy=(86, 25), scan=0.08, feather=2)
    # Miss Minutes body + rays; panel borders at y143-144 and y232+ and the
    # right rim arcs stay baked, while ray tips out to x364 are removed.
    fill_rect(base, (286, 157, 365, 232), (16, 7, 3), (7, 2, 1),
              seed=31, glow_xy=(42, 44), scan=0.07, feather=0)
    fill_rect(base, (306, 145, 365, 166), (14, 6, 2), (7, 2, 1),
              seed=32, glow_xy=(26, 10), scan=0.07, feather=0)
    # Status values (battery percentage, steps, date) and battery fill cells.
    # The battery cell erase stops at x82 so the right outline and terminal
    # nub stay intact.
    fill_rect(base, (93, 239, 131, 257), (20, 8, 2), (9, 3, 1), seed=41, feather=2)
    fill_rect(base, (186, 239, 231, 257), (20, 8, 2), (9, 3, 1), seed=42, feather=2)
    fill_rect(base, (260, 239, 336, 257), (20, 8, 2), (9, 3, 1), seed=43, feather=2)
    fill_rect(base, (59, 242, 82, 253), (10, 4, 1), (6, 2, 1), seed=44, scan=0.04, feather=0)
    # Bottom live bar charts: left clears y300..314 (label and the short
    # underline at x73..93,y298..299 stay), right clears y302..314 (label
    # descenders end at y301, tallest original bar starts at y303).
    fill_rect(base, (75, 300, 138, 315), (20, 8, 2), (8, 3, 1), seed=51, feather=0)
    fill_rect(base, (256, 302, 289, 315), (20, 8, 2), (8, 3, 1), seed=52, feather=0)

    # A whisper of vertical CRT glass streaking in the erased panels.
    px = base.load()
    for y in range(TL_Y0, TL_Y1):
        for x in range(TL_X0, TL_X1 + 1):
            if x % 17 == 0:
                r, g, b = px[x, y]
                px[x, y] = (min(255, r + 3), min(255, g + 1), b)
    return base


# ---------------------------------------------------------------------------
#  Miss Minutes extraction + 12 frame animation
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
    # Flood-fill dark exterior; enclosed pupils/mouth/outline stay opaque.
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
            # Discard the chart/line fragments in the lower corners of the crop.
            if x > 226 and y > 175:
                continue
            if y > 262:
                continue
            if x < 6:
                continue
            if not ext[y][x]:
                # Drop isolated JPEG specks not belonging to the mascot.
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
    """Return a copy with both eyes closed (a 2-frame blink every 2 s)."""
    im = rgba.copy()
    skin = (244, 122, 19)
    dark = (38, 10, 4)
    # Eye boxes in original mockup coordinates converted to crop coordinates.
    x0, y0 = MM_CROP[0], MM_CROP[1]
    for ex0, ex1, ey0, ey1 in ((1005, 1047, 566, 623), (1058, 1101, 566, 624)):
        box = (ex0 - x0, ey0 - y0, ex1 - x0, ey1 - y0)
        d = ImageDraw.Draw(im)
        d.ellipse(box, fill=skin + (255,))
        # curved lid + little lashes
        cx = (box[0] + box[2]) // 2
        cy = (box[1] + box[3]) // 2 + 2
        left, right = box[0] + 5, box[2] - 5
        d.arc((left, cy - 9, right, cy + 11), 15, 165, fill=dark + (255,), width=5)
        for lx in (left + 5, cx, right - 5):
            ly = cy + 5 if lx == cx else cy + 2
            d.line((lx, ly, lx + (lx - cx) // 4, ly + 7), fill=dark + (255,), width=4)
    return im


def warp_waving_arm(rgba, wave_px):
    """Bend the pointing hand/arm horizontally around its shoulder pivot."""
    w, h = rgba.size
    src = rgba.load()
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    op = out.load()
    x0, y0 = MM_CROP[0], MM_CROP[1]
    if abs(wave_px) < 0.01:
        return rgba.copy()
    for y in range(h):
        oy = y + y0
        wy = clamp((655.0 - oy) / 42.0, 0.0, 1.0)
        wy = wy * wy * (3 - 2 * wy)
        if wy <= 0.0:
            for x in range(w):
                op[x, y] = src[x, y]
            continue
        for x in range(w):
            ox = x + x0
            wx = clamp((ox - 1124.0) / 22.0, 0.0, 1.0)
            wx = wx * wx * (3 - 2 * wx)
            sx = int(round(x - wave_px * wx * wy))
            if 0 <= sx < w:
                op[x, y] = src[sx, y]
    return out


def rotate_paste_region(base, char_rgba, frame_index):
    """Render one supersampled Miss Minutes frame and bake it on the backdrop."""
    phase = 2.0 * math.pi * frame_index / MM_FRAMES
    bob_x = 0.7 * math.sin(phase + 0.6)
    bob_y = -2.1 * math.sin(phase) - 0.4
    tilt = math.radians(2.4 * math.sin(phase + 1.1))
    wave = 6.0 * math.sin(2.0 * phase + 0.35)

    char = warp_waving_arm(char_rgba, wave)
    if frame_index in (8, 9):
        # Blink is applied after warping so closed eyes never shear.
        char = draw_closed_eyes(char)

    SS = 4
    out_w, out_h = MM_W * SS, MM_H * SS
    s = S_BASE
    # Pivot at the body centre in crop coords.
    pcx = 1038.0 - MM_CROP[0]
    pcy = 611.0 - MM_CROP[1]
    # Body centre in 1x region coords, then 4x canvas coords.
    ocx = 1038.0 * s - MM_X + bob_x
    ocy = 611.0 * s - MM_Y + bob_y
    cos_t, sin_t = math.cos(tilt), math.sin(tilt)
    k = 1.0 / (s * SS)
    a = cos_t * k
    b = sin_t * k
    c = pcx - (cos_t * ocx + sin_t * ocy) / s
    d = -sin_t * k
    e = cos_t * k
    f = pcy - (-sin_t * ocx + cos_t * ocy) / s
    layer4 = char.transform((out_w, out_h), Image.AFFINE, (a, b, c, d, e, f),
                            resample=Image.BICUBIC)
    layer = layer4.resize((MM_W, MM_H), Image.LANCZOS)

    # Region background comes from the final backdrop so seams stay invisible.
    region = base.crop((MM_X, MM_Y, MM_X + MM_W, MM_Y + MM_H)).convert("RGBA")
    alpha = layer.getchannel("A")
    # Warm CRT halo behind the mascot.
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
    return region


# ---------------------------------------------------------------------------
#  Large clock / seconds sprites, baked over their own cleared background
# ---------------------------------------------------------------------------
def glyph_mask(ch, cell_w, cell_h, ink_h, max_ink_w, font_path, variation, font_scale=0.72,
               SS=8, colon=False):
    """Return a supersampled L mask of one glyph fitted inside the cell."""
    cw, chh = cell_w * SS, cell_h * SS
    mask_hi = Image.new("L", (cw, chh), 0)
    d = ImageDraw.Draw(mask_hi)
    if colon:
        # Two rounded dots, matching the mockup's square-ish colon.
        dot_w, dot_h = int(6.0 * SS), int(7.0 * SS)
        cx = cw // 2
        for cy in (int(16.0 * SS), int(34.0 * SS)):
            d.rounded_rectangle((cx - dot_w // 2, cy - dot_h // 2,
                                 cx + dot_w // 2, cy + dot_h // 2),
                                radius=int(1.2 * SS), fill=255)
    else:
        fsize = int(round(ink_h * SS / font_scale))
        font = ImageFont.truetype(font_path, fsize)
        if variation:
            font.set_variation_by_name(variation)
        tmp = Image.new("L", (fsize * 2, fsize * 2), 0)
        td = ImageDraw.Draw(tmp)
        td.text((fsize, fsize), ch, font=font, fill=255, anchor="mm")
        bb = tmp.getbbox()
        glyph = tmp.crop(bb)
        tw = int(round(max_ink_w * SS))
        th = int(round(ink_h * SS))
        # Fit height, allow slight horizontal stretch for a chunky HUD look.
        gw, gh = glyph.size
        scale_h = th / float(gh)
        scale_w = min(tw / float(gw), scale_h)
        nw, nh = max(1, int(round(gw * scale_w))), max(1, int(round(th)))
        glyph = glyph.resize((nw, nh), Image.LANCZOS)
        px = (cw - nw) // 2
        py = (chh - nh) // 2
        mask_hi.paste(glyph, (px, py))
    return mask_hi.resize((cell_w, cell_h), Image.LANCZOS)


def style_glyph(bg_crop, mask, glow_scale=1.0, top=(255, 236, 186),
                bottom=(255, 137, 34)):
    """Composite a glowing orange/yellow glyph over a local backdrop crop."""
    w, h = bg_crop.size
    out = bg_crop.convert("RGB").copy()
    op = out.load()
    mp = mask.load()
    g1 = mask.filter(ImageFilter.GaussianBlur(2.3 * glow_scale))
    g2 = mask.filter(ImageFilter.GaussianBlur(0.95 * glow_scale))
    p1, p2 = g1.load(), g2.load()
    ys = [y for y in range(h) if any(mp[x, y] > 8 for x in range(w))]
    y0, y1 = (min(ys), max(ys)) if ys else (0, h - 1)
    for y in range(h):
        t = clamp((y - y0) / float(max(1, y1 - y0)))
        # warm cream crown, hot amber body, deep orange foot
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
            glow = p1[x, y] * 0.72 + p2[x, y] * 0.50
            r = int(clamp(r + glow * 1.05, 0, 255))
            g = int(clamp(g + glow * 0.36, 0, 255))
            b = int(clamp(b + glow * 0.04, 0, 255))
            if a > 0:
                r = int(r * (1 - a) + col[0] * a)
                g = int(g * (1 - a) + col[1] * a)
                b = int(b * (1 - a) + col[2] * a)
            op[x, y] = (r, g, b)
    # A crisp one-pixel soft top highlight inside the glyph.
    return out


# Chamfered CRT digital clock glyphs matching design/mockup_hud.jpg.
# Coordinates are normalized to a 100 x 150 glyph box; seven chunky bars with
# a small 45-degree bevel on convex corners and subtle horizontal scanlines.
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
    """Octagonal morphological opening: 45-degree bevel on convex corners."""
    e = mask
    for dx, dy in ((r, 0), (-r, 0), (0, r), (0, -r)):
        e = ImageChops.multiply(e, ImageChops.offset(mask, dx, dy))
    out = e
    for dx, dy in ((r, 0), (-r, 0), (0, r), (0, -r),
                   (r, r), (r, -r), (-r, r), (-r, -r)):
        out = ImageChops.lighter(out, ImageChops.offset(e, dx, dy))
    return out


def digital_mask(ch, cell_w, cell_h, ink_w, ink_h, SS=8,
                 yoff=1.0, rpx=1.1, scan=True):
    """Supersampled L mask of the mockup's beveled digital digit."""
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
        # Mockup '1': angled top-left flag, stem and wide flat base.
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
            if (y // SS) % 2 == 1:
                for x in range(W):
                    v = px[x, y]
                    if v:
                        px[x, y] = int(v * 0.78)
    return m.resize((cell_w, cell_h), Image.LANCZOS)


def make_clock_sprites(bg):
    files = []
    # Large HH:MM digits (chamfered CRT digital style from the mockup).
    for n in range(10):
        cell = bg.crop((CLK_DIGIT_X[0], CLK_Y,
                        CLK_DIGIT_X[0] + CLK_DIGIT_W, CLK_Y + CLK_CELL_H))
        m = digital_mask(str(n), CLK_DIGIT_W, CLK_CELL_H, 26, 36, rpx=1.1)
        im = style_glyph(cell, m, glow_scale=1.0)
        fn = f"clk{n}.png"
        im.save(DRAW / fn)
        files.append((f"Clk{n}", fn))
    # Colon cell (two square CRT dots).
    ccell = bg.crop((CLK_COLON_X, CLK_Y,
                     CLK_COLON_X + CLK_COLON_W, CLK_Y + CLK_CELL_H))
    cm = glyph_mask(":", CLK_COLON_W, CLK_CELL_H, 42, 8,
                    str(FONT_FRANKLIN), None, colon=True)
    style_glyph(ccell, cm, glow_scale=0.85).save(DRAW / "clk_colon.png")
    files.append(("ClkColon", "clk_colon.png"))
    # Seconds digits: same digital style at smaller scale.
    for n in range(10):
        cell = bg.crop((SEC_X[0], SEC_Y,
                        SEC_X[0] + SEC_CELL_W, SEC_Y + SEC_CELL_H))
        m = digital_mask(str(n), SEC_CELL_W, SEC_CELL_H, 13, 21,
                         SS=8, yoff=1.0, rpx=0.55)
        im = style_glyph(cell, m, glow_scale=0.60,
                         top=(255, 226, 166), bottom=(255, 133, 32))
        fn = f"sec{n}.png"
        im.save(DRAW / fn)
        files.append((f"Sec{n}", fn))
    return files


# ---------------------------------------------------------------------------
#  BMFont generators (CIQ custom font resources)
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
    # Status row font: the requested Franklin Gothic Demi Cond Regular, sized
    # to match the mockup's 27 px "85%", 36 px steps and 66 px short date.
    chars = "".join(chr(c) for c in range(32, 127))
    make_bmfont(str(FONT_FRANKLIN), 16, None, chars, "FranklinGothicDemiCond",
                FONTS / "tva_stat.fnt", FONTS / "tva_stat.png")
    # AOD font: large low-burn digits + colon, loaded as a CIQ font resource.
    aod_chars = "0123456789:"
    make_bmfont(str(FONT_FRANKLIN), 72, None, aod_chars, "FranklinGothicDemiCond",
                FONTS / "tva_aod.fnt", FONTS / "tva_aod.png")
    (FONTS / "fonts.xml").write_text(
        '<?xml version="1.0"?>\n'
        '<resources>\n'
        '    <fonts>\n'
        '        <font id="TvaStat" filename="tva_stat.fnt" antialias="true"/>\n'
        '        <font id="TvaAod" filename="tva_aod.fnt" antialias="true"/>\n'
        '    </fonts>\n'
        '</resources>\n', encoding="utf-8")


# ---------------------------------------------------------------------------
#  Launcher icon + resource indexes + previews
# ---------------------------------------------------------------------------
def make_launcher(base):
    # Pull the glowing TVA crest from the completed backdrop, centre on black.
    crop = base.crop((146, 18, 250, 68)).convert("RGBA")
    # Make near-black transparent by flood mask is unnecessary: a dark square
    # icon with the orange crest reads cleanly under Garmin's round mask.
    icon = Image.new("RGB", (54, 54), (2, 1, 1))
    cw, ch = crop.size
    scale = min(46.0 / cw, 28.0 / ch)
    nw, nh = int(cw * scale), int(ch * scale)
    small = crop.resize((nw, nh), Image.LANCZOS)
    icon.paste(small.convert("RGB"), ((54 - nw) // 2, (54 - nh) // 2))
    # small orange rule under the crest
    d = ImageDraw.Draw(icon)
    d.line((10, 45, 44, 45), fill=(255, 120, 18), width=1)
    icon.save(DRAW / "launcher_icon.png")
    return icon


def write_index(bg, extras):
    lines = ['<?xml version="1.0"?>', '<resources>', '    <drawables>']
    lines.append('        <bitmap id="BgMain" filename="bg_tva.png"/>')
    lines.append('        <bitmap id="LauncherIcon" filename="launcher_icon.png"/>')
    for rid, fn in extras:
        lines.append(f'        <bitmap id="{rid}" filename="{fn}"/>')
    lines.append('    </drawables>')
    lines.append('</resources>')
    (DRAW / "drawables.xml").write_text("\n".join(lines) + "\n", encoding="utf-8")


def main():
    base = make_background()
    base.save(DRAW / "bg_tva.png")

    clock_files = make_clock_sprites(base)

    mm_raw = extract_miss_minutes()
    mm_files = []
    frames = []
    for i in range(MM_FRAMES):
        reg = rotate_paste_region(base, mm_raw, i)
        fn = f"mm_{i:02d}.png"
        reg.convert("RGB").save(DRAW / fn)
        frames.append(reg.convert("RGB"))
        mm_files.append((f"Mm{i:02d}", fn))

    make_fonts()
    make_launcher(base)
    write_index(base, clock_files + mm_files)

    # ---- verification previews -------------------------------------------
    # 1) clean backdrop at 2x
    base.resize((780, 780), Image.LANCZOS).save(PREVIEW / "backdrop_2x.png")
    # 2) Miss Minutes contact sheet on black + on backdrop region
    sheet = Image.new("RGB", (MM_W * 4 * 2, MM_H * 3 * 2), (4, 2, 1))
    for i, fr in enumerate(frames):
        tile = fr.resize((MM_W * 2, MM_H * 2), Image.LANCZOS)
        sheet.paste(tile, ((i % 4) * MM_W * 2, (i // 4) * MM_H * 2))
    sheet.save(PREVIEW / "miss_minutes_sheet.png")
    # 3) clock sample: render "19:47" and "32" assembled with sprites over bg
    demo = base.copy()
    for idx, ch in ((0, "1"), (1, "9")):
        demo.paste(Image.open(DRAW / f"clk{ch}.png"), (CLK_DIGIT_X[idx], CLK_Y))
    demo.paste(Image.open(DRAW / "clk_colon.png"), (CLK_COLON_X, CLK_Y))
    for idx, ch in ((0, "4"), (1, "7")):
        demo.paste(Image.open(DRAW / f"clk{ch}.png"), (CLK_MM_X[idx], CLK_Y))
    demo.paste(Image.open(DRAW / "sec3.png"), (SEC_X[0], SEC_Y))
    demo.paste(Image.open(DRAW / "sec2.png"), (SEC_X[1], SEC_Y))
    demo.paste(frames[0], (MM_X, MM_Y))
    demo.resize((780, 780), Image.LANCZOS).save(PREVIEW / "assembled_demo_2x.png")
    print("generated:", len(list(DRAW.glob('*.png'))), "drawables")
    print("mm raw bbox:", mm_raw.getbbox())


if __name__ == "__main__":
    main()
