"""Render a static 2x design preview of the TVA Chronometer composition."""
from __future__ import annotations

import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
DRAW = ROOT / "resources" / "drawables"
FONT = ROOT / "design" / "fonts" / "FranklinGothicDemiCond-Regular.ttf"
OUT = ROOT / "preview" / "concept_2x.png"

CTRL_X = [44.0, 71.1, 86.2, 107.9, 129.5, 183.6, 205.3, 248.6, 270.2, 291.9, 313.5, 346.0]
CTRL_Y = [0.7, -3.0, -2.7, 3.0, 3.0, -3.7, -7.5, 0.7, 1.5, 1.5, 0.0, -1.5]
YC = 224.0
BR = [
    (-1, 44.0, 19.3, -47.6, 0.0, 1, 0.29, 0.09),
    (-1, 46.2, 32.0, 36.2, -0.51, 2, 0.23, 0.10),
    (-1, 78.6, 43.2, -13.7, 0.07, 2, 0.27, 0.11),
    (-1, 102.5, 30.2, 33.8, -0.22, 2, 0.31, 0.10),
    (-1, 128.4, 35.3, -25.5, 0.15, 2, 0.34, 0.11),
    (-1, 154.4, 43.6, 25.5, -0.29, 2, 0.37, 0.12),
    (-1, 183.6, 53.9, -19.3, 0.15, 2, 0.40, 0.13),
    (-1, 185.8, 35.9, 38.8, -0.36, 2, 0.43, 0.11),
    (-1, 248.6, 29.9, -21.8, 0.15, 2, 0.46, 0.10),
    (-1, 252.9, 32.1, 32.3, -0.22, 2, 0.49, 0.10),
    (-1, 287.5, 25.6, -30.0, 0.22, 2, 0.52, 0.10),
    (-1, 287.5, 24.1, 28.0, -0.15, 1, 0.55, 0.09),
    (-1, 330.8, 15.4, -10.1, 0.0, 1, 0.58, 0.08),
    (-1, 330.8, 15.2, 3.3, 0.0, 1, 0.60, 0.08),
    (6, 0.50, 23.1, 14.7, 0.25, 1, 0.54, 0.07),
    (5, 0.50, 18.4, 41.8, -0.13, 1, 0.51, 0.07),
    (2, 0.50, 20.6, -23.6, 0.07, 1, 0.42, 0.07),
]


def smooth(v):
    v = max(0.0, min(1.0, v))
    return v * v * (3 - 2 * v)


def trunk_y(x, t=0.7 * 2 * math.pi):
    n = len(CTRL_X) - 1
    if x <= CTRL_X[0]:
        y = CTRL_Y[0]
    elif x >= CTRL_X[n]:
        y = CTRL_Y[n]
    else:
        i = 0
        while i < n - 1 and x > CTRL_X[i + 1]:
            i += 1
        x1, x2 = CTRL_X[i], CTRL_X[i + 1]
        s = (x - x1) / (x2 - x1)
        p0 = CTRL_Y[max(0, i - 1)]
        p1, p2 = CTRL_Y[i], CTRL_Y[i + 1]
        p3 = CTRL_Y[min(n, i + 2)]
        m1, m2 = (p2 - p0) / 2.0, (p3 - p1) / 2.0
        s2, s3 = s * s, s * s * s
        y = ((2 * s3 - 3 * s2 + 1) * p1 + (s3 - 2 * s2 + s) * m1 +
             (-2 * s3 + 3 * s2) * p2 + (s3 - s2) * m2)
    return YC + y + 0.55 * math.sin(x * 0.075 + t * 0.65) + 0.25 * math.sin(x * 0.145 - t * 0.9)


def integrate(x, y, a0, k, L, n=16):
    a, kr, ds = math.radians(a0), math.radians(k), L / float(n)
    for j in range(n):
        am = a + kr * (L * (j + 0.5) / n)
        x += math.cos(am) * ds
        y += math.sin(am) * ds
    return x, y


def draw_timeline(d, u=0.72):
    t = u * 2 * math.pi
    cream, glow, deep = (240, 225, 187), (92, 56, 18), (48, 26, 8)
    tp = [(float(x), trunk_y(float(x), t)) for x in range(44, 347, 3)]
    for w, c in ((5, deep), (3, glow), (1, cream)):
        d.line([(int(round(x)), int(round(y))) for x, y in tp],
               fill=c, width=w, joint="curve")
    roots = {}
    for i, (par, s0, L, a0, k, thick, t0, dur) in enumerate(BR):
        if par == -1:
            rx, ry = s0, trunk_y(s0, t)
        else:
            prx, pry, pL, pa, pk = roots[par]
            rx, ry = integrate(prx, pry, pa, pk, pL * s0)
        roots[i] = (rx, ry, L, a0, k)
        g = smooth((u - t0) / dur)
        if g <= 0.004:
            continue
        sTot = L * g
        x, y = rx, ry
        a, kr, ds = math.radians(a0), math.radians(k), sTot / 14.0
        pts = [(x, y)]
        for j in range(14):
            am = a + kr * (sTot * (j + 0.5) / 14.0)
            x += math.cos(am) * ds
            y += math.sin(am) * ds
            pts.append((x, y))
        ipts = [(int(round(px)), int(round(py))) for px, py in pts]
        d.line(ipts, fill=glow if thick == 2 else deep,
               width=3 if thick == 2 else 2, joint="curve")
        cut = max(2, int(len(ipts) * 0.42))
        if thick == 2:
            d.line(ipts[:cut], fill=cream, width=2, joint="curve")
        d.line(ipts, fill=cream, width=1, joint="curve")


def main():
    im = Image.open(DRAW / "bg_tva.png").convert("RGB")
    d = ImageDraw.Draw(im)

    # Hero clock 19:47 + seconds 32
    for ch, x in zip("1947", (70, 112, 172, 214)):
        im.paste(Image.open(DRAW / f"clk{ch}.png"), (x, 86))
    im.paste(Image.open(DRAW / "clk_colon.png"), (154, 86))
    for ch, x in zip("32", (282, 301)):
        im.paste(Image.open(DRAW / f"sec{ch}.png"), (x, 112))

    # Timeline
    draw_timeline(d, 0.72)

    # Miss Minutes + plinth ticks
    cx, cy, rr = 276, 292, 34
    for i in range(24):
        ang = 2 * math.pi * i / 24.0 + 0.13
        r0 = rr - (4 if i % 6 == 0 else 2)
        d.line((cx + r0 * math.cos(ang), cy + r0 * math.sin(ang),
                cx + (rr - 1) * math.cos(ang), cy + (rr - 1) * math.sin(ang)),
               fill=(255, 138, 31) if i % 6 == 0 else (122, 48, 10), width=1)
    im.paste(Image.open(DRAW / "mm_04.png"), (234, 246))

    # Status text + green battery cells
    f = ImageFont.truetype(str(FONT), 17)
    d.text((132, 275), "85%", font=f, fill=(255, 196, 126))
    d.text((132, 300), "8.750", font=f, fill=(255, 196, 126))
    d.text((132, 325), "THU, DEC 24", font=f, fill=(255, 196, 126))
    for x, w in ((95, 6), (103, 6), (111, 6)):
        d.rectangle((x, 271, x + w, 280), fill=(82, 255, 74))
        d.rectangle((x, 271, x + w, 272), fill=(164, 255, 138))

    im.resize((W * 2, W * 2) if False else (780, 780), Image.LANCZOS).save(OUT)
    print("preview saved", OUT)


if __name__ == "__main__":
    main()
