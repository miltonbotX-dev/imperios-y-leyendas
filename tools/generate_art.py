#!/usr/bin/env python3
"""Original placeholder art for Imperios y Leyendas. Earth tones, ichu roofs, stone terraces."""
from __future__ import annotations

import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

OUT = Path(__file__).resolve().parents[1] / "assets"
OUT.mkdir(parents=True, exist_ok=True)

# Palette
STONE = (92, 74, 55, 255)
STONE_LT = (138, 116, 88, 255)
STONE_MD = (112, 92, 70, 255)
STONE_DK = (58, 44, 32, 255)
ADOBE = (176, 132, 82, 255)
ADOBE_LT = (198, 158, 104, 255)
ADOBE_DK = (138, 100, 60, 255)
ICHU = (206, 164, 78, 255)
ICHU_LT = (228, 196, 112, 255)
ICHU_DK = (150, 112, 44, 255)
GRASS = (86, 120, 58, 255)
GRASS_LT = (126, 158, 78, 255)
GRASS_DK = (58, 88, 40, 255)
DIRT = (140, 108, 70, 255)
DIRT_LT = (168, 132, 88, 255)
CROP = (196, 176, 72, 255)
CROP_G = (70, 118, 54, 255)
SKY_TOP = (78, 118, 158, 255)
SKY_MID = (156, 176, 196, 255)
SKY_HZ = (240, 196, 136, 255)
MTN_1 = (98, 108, 122, 255)
MTN_2 = (74, 82, 94, 255)
MTN_3 = (56, 62, 72, 255)
SNOW = (236, 238, 242, 255)
CREAM = (244, 230, 204, 255)
INK = (42, 30, 18, 255)
WOOL = (232, 224, 210, 255)
LLAMA_BR = (150, 108, 68, 255)
GOLD = (214, 168, 64, 255)
SUN = (246, 198, 86, 255)

FONT_TITLE = "/usr/share/fonts/truetype/sand-box/google/Cinzel/Cinzel-VariableFont_wght.ttf"
FONT_SANS = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"


def font(path: str, size: int) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(path, size)


def new_rgba(w: int, h: int) -> Image.Image:
    return Image.new("RGBA", (w, h), (0, 0, 0, 0))


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(len(a)))


def vert_gradient(im: Image.Image, top, bottom):
    d = ImageDraw.Draw(im)
    w, h = im.size
    for y in range(h):
        d.line((0, y, w, y), fill=lerp(top, bottom, y / max(h - 1, 1)))


def iso_pts(cx, cy, w, h):
    return [(cx, cy - h // 2), (cx + w // 2, cy), (cx, cy + h // 2), (cx - w // 2, cy)]


def draw_iso(d: ImageDraw.ImageDraw, cx, cy, w, h, fill, outline=None, width=1):
    pts = iso_pts(cx, cy, w, h)
    d.polygon(pts, fill=fill, outline=outline)
    if outline and width > 1:
        d.line(pts + [pts[0]], fill=outline, width=width)


def rounded_poly_rect(d, xy, r, fill, outline=None):
    d.rounded_rectangle(xy, radius=r, fill=fill, outline=outline)


def save(im: Image.Image, name: str):
    path = OUT / name
    im.save(path, "PNG")
    print("wrote", path.name, im.size)


def make_background():
    w, h = 2560, 1440
    im = Image.new("RGBA", (w, h), SKY_TOP)
    d = ImageDraw.Draw(im)
    for y in range(h):
        if y < int(h * 0.52):
            t = y / (h * 0.52)
            col = lerp(SKY_TOP, SKY_HZ, t)
        else:
            t = (y - h * 0.52) / (h * 0.48)
            col = lerp(SKY_HZ, (122, 96, 64, 255), min(t, 1))
        d.line((0, y, w, y), fill=col)
    # sun
    sx, sy, r = int(w * 0.72), int(h * 0.28), 90
    for i in range(8, 0, -1):
        rr = r + i * 18
        alpha = 18
        sun = Image.new("RGBA", im.size, (0, 0, 0, 0))
        ImageDraw.Draw(sun).ellipse((sx - rr, sy - rr, sx + rr, sy + rr), fill=(*SUN[:3], alpha))
        im = Image.alpha_composite(im, sun)
        d = ImageDraw.Draw(im)
    d.ellipse((sx - r, sy - r, sx + r, sy + r), fill=SUN)

    def mountain(peaks, fill, snow=False):
        d.polygon(peaks, fill=fill)
        if snow:
            # snow caps near highest points
            xs = peaks[::]
            top = min(xs, key=lambda p: p[1])
            cap = [
                (top[0] - 80, top[1] + 90),
                top,
                (top[0] + 90, top[1] + 100),
            ]
            d.polygon(cap, fill=SNOW)

    mountain([(0, 820), (280, 420), (520, 640), (780, 300), (1100, 700), (0, 900)], MTN_3, True)
    mountain([(600, 900), (980, 380), (1280, 620), (1560, 280), (2000, 700), (2560, 860), (2560, 1100), (600, 1100)], MTN_2, True)
    mountain([(-20, 1080), (200, 760), (480, 920), (700, 640), (980, 880), (1200, 700), (1500, 860), (1800, 620), (2200, 900), (2560, 780), (2560, 1440), (0, 1440)], MTN_1, False)

    # distant painted andenes on the mid slope
    for band in range(10):
        y0 = 780 + band * 42
        shade = lerp((108, 118, 80, 255), (90, 86, 54, 255), band / 9)
        wall = lerp(STONE_MD, STONE_DK, band / 9)
        d.polygon([(0, y0 + 18), (w, y0 - 30), (w, y0 + 16), (0, y0 + 52)], fill=shade)
        d.line([(0, y0 + 50), (w, y0 + 14)], fill=wall, width=3)

    # darker foreground earth under the playfield
    d.polygon([(0, 1180), (w, 1040), (w, h), (0, h)], fill=(92, 72, 48, 255))
    save(im, "bg_valley.png")


def make_tile(kind: str) -> Image.Image:
    w, h = 160, 96
    im = new_rgba(w, h)
    d = ImageDraw.Draw(im)
    cx, cy = w // 2, h // 2 + 4
    if kind == "blocked":
        top, side, outline = STONE_MD, STONE_DK, STONE_DK
    elif kind == "alt":
        top, side, outline = (110, 132, 72, 255), (90, 80, 50, 255), (60, 48, 32, 200)
    elif kind == "highlight":
        top, side, outline = (220, 196, 100, 180), (180, 150, 60, 180), GOLD
    else:
        top, side, outline = GRASS, (96, 78, 48, 255), (50, 38, 24, 200)
    # side (thickness)
    pts_top = iso_pts(cx, cy - 8, 148, 80)
    pts_bot = iso_pts(cx, cy + 6, 148, 80)
    d.polygon([pts_top[1], pts_bot[1], pts_bot[2], pts_top[2]], fill=STONE_DK)
    d.polygon([pts_top[2], pts_bot[2], pts_bot[3], pts_top[3]], fill=STONE)
    d.polygon(pts_top, fill=top, outline=outline)
    if kind != "highlight":
        # retaining wall edge
        d.line([pts_top[1], pts_top[2], pts_top[3]], fill=STONE_DK, width=2)
        if kind != "blocked":
            # subtle crop rows
            for i in range(-3, 4):
                p1 = (cx + i * 14 - 20, cy - 8 + abs(i) * 4)
                p2 = (cx + i * 14 + 20, cy - 8 + 10 + abs(i) * 2)
                d.line([p1, p2], fill=GRASS_DK if kind == "plot" else (70, 100, 50, 180), width=1)
        else:
            # rocks
            for (rx, ry, rw) in ((cx - 18, cy - 18, 22), (cx + 10, cy - 10, 18), (cx - 4, cy - 4, 16)):
                d.ellipse((rx, ry, rx + rw, ry + rw - 4), fill=STONE_LT, outline=STONE_DK)
    else:
        d.line(pts_top + [pts_top[0]], fill=GOLD, width=3)
    return im


def thatch_roof(d, box, layers=5):
    x0, y0, x1, y1 = box
    mid = (x0 + x1) / 2
    # triangle roof
    peak = (mid, y0)
    left, right = (x0, y1), (x1, y1)
    d.polygon([peak, right, left], fill=ICHU, outline=ICHU_DK)
    for i in range(layers):
        t = (i + 1) / (layers + 1)
        y = y0 + (y1 - y0) * t
        # width at this height
        span = (x1 - x0) * t
        d.line((mid - span / 2, y, mid + span / 2, y), fill=ICHU_DK, width=2)
    # ridge
    d.line((mid, y0, mid, y0 + 2), fill=ICHU_LT, width=2)
    d.line((peak, ((left[0] + peak[0]) / 2, (left[1] + peak[1]) / 2)), fill=ICHU_LT, width=1)


def trap_door(d, x, y, w, h, fill=STONE_DK):
    # trapezoidal Andean doorway
    d.polygon([(x + 3, y), (x + w - 3, y), (x + w, y + h), (x, y + h)], fill=fill, outline=INK)


def stone_blocks(d, box, cols, rows):
    x0, y0, x1, y1 = box
    bw = (x1 - x0) / cols
    bh = (y1 - y0) / rows
    for r in range(rows):
        for c in range(cols):
            ox = (bh * 0.15) if r % 2 else 0
            xa, ya = x0 + c * bw + ox, y0 + r * bh
            col = STONE_LT if (c + r) % 2 == 0 else STONE_MD
            d.rectangle((xa, ya, xa + bw - 1, ya + bh - 1), fill=col, outline=STONE_DK)


def draw_llama(d, x, y, scale=1.0, brown=False):
    s = scale
    body = LLAMA_BR if brown else WOOL
    edge = STONE_DK
    # body
    d.ellipse((x, y, x + 28 * s, y + 16 * s), fill=body, outline=edge)
    # neck
    d.polygon(
        [
            (x + 22 * s, y + 4 * s),
            (x + 30 * s, y - 14 * s),
            (x + 26 * s, y - 14 * s),
            (x + 16 * s, y + 6 * s),
        ],
        fill=body,
        outline=edge,
    )
    # head
    d.ellipse((x + 24 * s, y - 20 * s, x + 36 * s, y - 10 * s), fill=body, outline=edge)
    # ears
    d.polygon([(x + 26 * s, y - 18 * s), (x + 24 * s, y - 26 * s), (x + 28 * s, y - 18 * s)], fill=body, outline=edge)
    d.polygon([(x + 30 * s, y - 18 * s), (x + 32 * s, y - 26 * s), (x + 34 * s, y - 18 * s)], fill=body, outline=edge)
    # legs
    for lx in (x + 6 * s, x + 12 * s, x + 16 * s, x + 22 * s):
        d.line((lx, y + 12 * s, lx - 1, y + 24 * s), fill=edge, width=max(2, int(2 * s)))
    d.ellipse((x + 32 * s, y - 16 * s, x + 34 * s, y - 14 * s), fill=INK)  # eye


def building_base(w=160, h=200) -> tuple[Image.Image, ImageDraw.ImageDraw]:
    im = new_rgba(w, h)
    d = ImageDraw.Draw(im)
    # ground shadow
    d.ellipse((w // 2 - 48, h - 28, w // 2 + 48, h - 8), fill=(20, 12, 8, 70))
    return im, d


def make_vivienda(level: int) -> Image.Image:
    im, d = building_base()
    w, h = im.size
    # size grows with level
    bw = 70 + level * 12
    bh = 44 + level * 6
    x0 = (w - bw) // 2
    y1 = h - 30
    y0 = y1 - bh
    # walls
    d.rectangle((x0, y0, x0 + bw, y1), fill=ADOBE, outline=ADOBE_DK)
    # stone foundation
    stone_blocks(d, (x0, y1 - 10, x0 + bw, y1), 5 + level, 1)
    # roof
    thatch_roof(d, (x0 - 10, y0 - 36 - level * 6, x0 + bw + 10, y0 + 4), layers=4 + level)
    # trapezoid door
    dw, dh = 16, 26
    trap_door(d, x0 + bw // 2 - dw // 2, y1 - dh - 2, dw, dh, STONE_DK)
    # windows
    wins = 1 if level == 1 else 2
    for i in range(wins):
        wx = x0 + 10 + i * (bw - 28)
        if wins == 1:
            wx = x0 + 8
        d.rectangle((wx, y0 + 12, wx + 12, y0 + 22), fill=(60, 80, 90, 255), outline=STONE_DK)
    if level == 3:
        # side wall enclosure
        d.rectangle((x0 - 16, y1 - 18, x0, y1), fill=STONE_MD, outline=STONE_DK)
        d.rectangle((x0 + bw, y1 - 18, x0 + bw + 16, y1), fill=STONE_MD, outline=STONE_DK)
    return im


def make_anden(level: int) -> Image.Image:
    im, d = building_base()
    w, h = im.size
    steps = 2 + level
    top = h - 30 - steps * 22
    width = 100 + level * 8
    for i in range(steps):
        y = top + i * 22
        x0 = (w - width) // 2 + i * 4
        x1 = (w + width) // 2 - i * 4
        # terrace top
        d.polygon([(x0, y + 8), (x1, y + 8), (x1 - 6, y + 22), (x0 + 6, y + 22)], fill=GRASS if i % 2 == 0 else GRASS_LT)
        d.rectangle((x0 + 4, y + 20, x1 - 4, y + 26), fill=STONE, outline=STONE_DK)
        # crops
        for cx in range(x0 + 12, x1 - 8, 10):
            if level >= 2:
                d.line((cx, y + 16, cx, y + 6), fill=CROP if i == 0 else CROP_G, width=2)
            d.ellipse((cx - 2, y + 8, cx + 4, y + 16), fill=CROP_G)
    return im


def make_qollqa(level: int) -> Image.Image:
    im, d = building_base()
    w, h = im.size
    r = 28 + level * 6
    cx, cy = w // 2, h - 30 - r
    # cylindrical storehouse
    d.ellipse((cx - r, cy + r - 14, cx + r, cy + r + 8), fill=STONE_DK)
    d.rectangle((cx - r, cy - 8, cx + r, cy + r), fill=STONE_MD, outline=STONE_DK)
    stone_blocks(d, (cx - r, cy - 8, cx + r, cy + r), 4 + level, 3 + level)
    d.ellipse((cx - r, cy - 22, cx + r, cy + 8), fill=STONE_LT, outline=STONE_DK)
    # vent holes
    for i in range(2 + level):
        ang = -2.6 + i * 0.7
        vx = cx + int((r - 8) * math.cos(ang))
        vy = cy + int(6 * math.sin(ang))
        d.rectangle((vx - 3, vy - 5, vx + 3, vy + 5), fill=STONE_DK)
    trap_door(d, cx - 8, cy + r - 28, 16, 24, STONE_DK)
    # cap / thatch
    thatch_roof(d, (cx - r - 6, cy - 50 - level * 4, cx + r + 6, cy - 6), layers=3)
    return im


def make_cantera(level: int) -> Image.Image:
    im, d = building_base()
    w, h = im.size
    base_y = h - 28
    # cut stone steps
    for i, (sx, sy, sw, sh) in enumerate(
        [(30, base_y - 40, 36, 28), (58, base_y - 58, 40, 30), (90, base_y - 36, 34, 24)]
    ):
        col = STONE_LT if i % 2 == 0 else STONE_MD
        d.rectangle((sx, sy, sx + sw, sy + sh), fill=col, outline=STONE_DK)
        d.line((sx, sy + 8, sx + sw, sy + 8), fill=STONE_DK, width=1)
    # pile of blocks, more at higher level
    for i in range(2 + level * 2):
        bx = 36 + (i % 3) * 22
        by = base_y - 18 - (i // 3) * 14
        d.rectangle((bx, by, bx + 20, by + 12), fill=STONE_LT, outline=STONE_DK)
    # mallet
    d.rectangle((118, base_y - 50, 124, base_y - 10), fill=ADOBE_DK)
    d.ellipse((110, base_y - 62, 132, base_y - 46), fill=STONE, outline=STONE_DK)
    if level >= 2:
        d.rectangle((24, base_y - 16, 136, base_y - 8), fill=STONE, outline=STONE_DK)
    return im


def make_corral(level: int) -> Image.Image:
    im, d = building_base()
    w, h = im.size
    x0, y0, x1, y1 = 24, h - 100, 136, h - 24
    # stone enclosure
    d.rounded_rectangle((x0, y0, x1, y1), 6, outline=STONE_DK, width=6, fill=(120, 108, 72, 80))
    # opening at front
    d.rectangle((w // 2 - 10, y1 - 8, w // 2 + 10, y1 + 2), fill=(120, 108, 72, 80))
    llamas = 1 + level
    positions = [(36, h - 70), (70, h - 62), (48, h - 86), (90, h - 78)]
    for i in range(llamas):
        px, py = positions[i]
        draw_llama(d, px, py, 1.0, brown=(i % 2 == 1))
    if level == 3:
        # small hay trough
        d.rectangle((x0 + 8, y1 - 22, x0 + 28, y1 - 12), fill=ICHU, outline=ICHU_DK)
    return im


def make_icon_bg(size=128, fill=(60, 46, 30, 255)) -> tuple[Image.Image, ImageDraw.ImageDraw]:
    im = new_rgba(size, size)
    d = ImageDraw.Draw(im)
    d.rounded_rectangle((4, 4, size - 5, size - 5), 22, fill=fill, outline=GOLD, width=3)
    return im, d


def ico_comida():
    im, d = make_icon_bg()
    # potato + maize cob
    d.ellipse((28, 40, 74, 96), fill=(176, 140, 72, 255), outline=STONE_DK)
    d.ellipse((40, 52, 50, 62), fill=ADOBE_DK)
    d.ellipse((52, 68, 62, 80), fill=ADOBE_DK)
    # maize
    d.ellipse((70, 28, 102, 100), fill=CROP, outline=ICHU_DK)
    for y in range(36, 92, 8):
        d.line((76, y, 96, y), fill=ICHU_DK, width=1)
    d.polygon([(86, 16), (76, 32), (96, 32)], fill=GRASS_DK)
    return im


def ico_piedra():
    im, d = make_icon_bg()
    d.polygon([(30, 90), (22, 60), (48, 40), (70, 52), (64, 90)], fill=STONE_LT, outline=STONE_DK)
    d.polygon([(60, 92), (72, 48), (108, 58), (100, 96), (68, 100)], fill=STONE_MD, outline=STONE_DK)
    d.polygon([(48, 50), (62, 28), (88, 36), (70, 58)], fill=STONE, outline=STONE_DK)
    return im


def ico_lana():
    im, d = make_icon_bg()
    draw_llama(d, 36, 54, 2.05, brown=False)
    return im


def ico_poblacion():
    im, d = make_icon_bg()
    # simple figures, no emoji, no faces cartoonish
    for i, x in enumerate((32, 58, 84)):
        d.ellipse((x, 28, x + 22, 50), fill=ADOBE_LT, outline=STONE_DK)
        d.rounded_rectangle((x - 2, 50, x + 24, 96), 8, fill=ADOBE, outline=STONE_DK)
    return im


def ico_upgrade():
    im, d = make_icon_bg(fill=(46, 64, 40, 255))
    d.polygon([(64, 22), (104, 70), (80, 70), (80, 104), (48, 104), (48, 70), (24, 70)], fill=GOLD, outline=STONE_DK)
    return im


def ico_cancel():
    im, d = make_icon_bg(fill=(70, 36, 28, 255))
    d.line((36, 36, 92, 92), fill=CREAM, width=8)
    d.line((92, 36, 36, 92), fill=CREAM, width=8)
    return im


def ico_reset():
    im, d = make_icon_bg(fill=(50, 42, 34, 255))
    d.arc((28, 28, 100, 100), 40, 300, fill=CREAM, width=8)
    d.polygon([(96, 28), (112, 52), (80, 50)], fill=CREAM)
    return im


def bubble(resource_im: Image.Image) -> Image.Image:
    im = new_rgba(96, 96)
    d = ImageDraw.Draw(im)
    d.ellipse((4, 4, 92, 84), fill=(255, 248, 230, 230), outline=GOLD, width=3)
    d.polygon([(40, 80), (56, 80), (48, 94)], fill=(255, 248, 230, 230), outline=GOLD)
    icon = resource_im.resize((56, 56), Image.Resampling.LANCZOS)
    im.alpha_composite(icon, (20, 14))
    return im


def make_logo():
    w, h = 1600, 900
    bg = Image.open(OUT / "bg_valley.png").convert("RGBA").resize((w, h), Image.Resampling.LANCZOS)
    # vignette
    overlay = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    od = ImageDraw.Draw(overlay)
    od.rectangle((0, 0, w, 140), fill=(0, 0, 0, 0))
    for i in range(160):
        a = int(140 * (i / 160))
        od.rectangle((0, h - 160 + i, w, h - 159 + i), fill=(20, 12, 6, a))
    # dark panel behind title
    panel = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    pd = ImageDraw.Draw(panel)
    pd.rounded_rectangle((180, 300, w - 180, 620), 18, fill=(20, 14, 8, 150))
    im = Image.alpha_composite(Image.alpha_composite(bg, overlay), panel)
    d = ImageDraw.Draw(im)
    title_f = font(FONT_TITLE, 92)
    subtitle_f = font(FONT_SANS, 28)
    title = "IMPERIOS Y LEYENDAS"
    # shadow + gold text
    bbox = d.textbbox((0, 0), title, font=title_f)
    tw = bbox[2] - bbox[0]
    x = (w - tw) // 2
    y = 360
    d.text((x + 3, y + 3), title, font=title_f, fill=(30, 18, 8, 220))
    d.text((x, y), title, font=title_f, fill=CREAM)
    # thin gold underline
    d.rectangle((x, y + 110, x + tw, y + 114), fill=GOLD)
    sub = "v0.1"
    # no version on logo for clean boot? keep tiny and quiet - skip version on boot art
    # emblem: simple sun over a terrace, above the title
    ex, ey = w // 2, 250
    d.ellipse((ex - 36, ey - 36, ex + 36, ey + 36), fill=SUN, outline=GOLD)
    d.polygon([(ex - 80, ey + 70), (ex, ey + 20), (ex + 80, ey + 70)], fill=STONE)
    d.polygon([(ex - 70, ey + 62), (ex, ey + 28), (ex + 70, ey + 62)], fill=GRASS)
    save(im, "logo.png")


def make_app_icon():
    s = 512
    im = new_rgba(s, s)
    d = ImageDraw.Draw(im)
    d.rounded_rectangle((0, 0, s - 1, s - 1), 90, fill=(64, 92, 120, 255))
    # sky
    for y in range(s // 2):
        d.line((0, y, s, y), fill=lerp(SKY_TOP, SKY_HZ, y / (s / 2)))
    d.ellipse((300, 80, 420, 200), fill=SUN)
    d.polygon([(0, 280), (160, 140), (300, 240), (420, 100), (512, 220), (512, 512), (0, 512)], fill=MTN_2)
    d.polygon([(420, 100), (390, 130), (450, 140)], fill=SNOW)
    # terraces
    for i in range(6):
        y = 280 + i * 36
        d.polygon([(0, y + 20), (s, y - 10), (s, y + 18), (0, y + 48)], fill=GRASS if i % 2 == 0 else GRASS_DK)
        d.line([(0, y + 46), (s, y + 16)], fill=STONE, width=4)
    # small house
    d.rectangle((200, 360, 312, 450), fill=ADOBE)
    thatch_roof(d, (180, 300, 332, 370), layers=4)
    trap_door(d, 236, 400, 36, 50, STONE_DK)
    save(im, "icon.png")
    im.resize((192, 192), Image.Resampling.LANCZOS).save(OUT / "icon_192.png")
    # adaptive fg 432 — emblem only, transparent, in safe zone
    fg = new_rgba(432, 432)
    # scale icon content into 264 safe circle (66% of 432)
    emblem = im.resize((280, 280), Image.Resampling.LANCZOS)
    # punch rounded? just composite centered
    # remake a cleaner emblem without rounded bg
    e = new_rgba(432, 432)
    ed = ImageDraw.Draw(e)
    ed.ellipse((150, 70, 282, 202), fill=SUN)
    ed.polygon([(80, 280), (216, 150), (350, 280)], fill=STONE)
    ed.polygon([(100, 268), (216, 170), (330, 268)], fill=GRASS)
    ed.rectangle((170, 270, 262, 340), fill=ADOBE)
    thatch_roof(ed, (150, 220, 282, 280), layers=4)
    save(e, "icon_adaptive_fg.png")
    bg = Image.new("RGBA", (432, 432), (74, 100, 128, 255))
    bd = ImageDraw.Draw(bg)
    for y in range(220):
        bd.line((0, y, 432, y), fill=lerp(SKY_TOP, SKY_HZ, y / 220))
    save(bg, "icon_adaptive_bg.png")


def ico_from_building(src: Image.Image) -> Image.Image:
    im, d = make_icon_bg()
    cut = src.resize((110, 138), Image.Resampling.LANCZOS)
    im.alpha_composite(cut, (9, -4))
    return im


def main():
    make_background()
    for kind, name in (("plot", "tile_plot.png"), ("alt", "tile_alt.png"), ("blocked", "tile_blocked.png"), ("highlight", "tile_highlight.png")):
        save(make_tile(kind), name)

    makers = {
        "vivienda": make_vivienda,
        "anden": make_anden,
        "qollqa": make_qollqa,
        "cantera": make_cantera,
        "corral": make_corral,
    }
    first_levels = {}
    for key, fn in makers.items():
        for lv in (1, 2, 3):
            im = fn(lv)
            save(im, f"bld_{key}_{lv}.png")
            if lv == 1:
                first_levels[key] = im
        save(ico_from_building(first_levels[key]), f"ico_{key}.png")

    c, p, l = ico_comida(), ico_piedra(), ico_lana()
    save(c, "ico_comida.png")
    save(p, "ico_piedra.png")
    save(l, "ico_lana.png")
    save(ico_poblacion(), "ico_poblacion.png")
    save(ico_upgrade(), "ico_upgrade.png")
    save(ico_cancel(), "ico_cancel.png")
    save(ico_reset(), "ico_reset.png")
    save(bubble(c), "bubble_comida.png")
    save(bubble(p), "bubble_piedra.png")
    save(bubble(l), "bubble_lana.png")
    make_logo()
    make_app_icon()
    print("art done in", OUT)


if __name__ == "__main__":
    main()
