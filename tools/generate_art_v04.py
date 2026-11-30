#!/usr/bin/env python3
"""v0.4 art pass: isometric buildings, terraced tiles, walkers, props. Original work."""
from __future__ import annotations
import math
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageEnhance

OUT = Path(__file__).resolve().parents[1] / "assets"
OUT.mkdir(parents=True, exist_ok=True)

STONE = (92, 74, 55, 255)
STONE_LT = (148, 126, 98, 255)
STONE_MD = (118, 96, 74, 255)
STONE_DK = (58, 44, 32, 255)
ADOBE = (186, 140, 90, 255)
ADOBE_LT = (208, 168, 114, 255)
ADOBE_DK = (148, 108, 66, 255)
ICHU = (210, 168, 82, 255)
ICHU_LT = (232, 200, 120, 255)
ICHU_DK = (150, 112, 44, 255)
GRASS = (86, 124, 58, 255)
GRASS_LT = (126, 158, 78, 255)
GRASS_DK = (58, 90, 40, 255)
CROP = (196, 176, 72, 255)
CROP_G = (70, 118, 54, 255)
SUN = (246, 198, 86, 255)
GOLD = (214, 168, 64, 255)
CREAM = (244, 230, 204, 255)
WOOL = (232, 224, 210, 255)
LLAMA_BR = (150, 108, 68, 255)
INK = (42, 30, 18, 255)
PONCHO = (164, 62, 48, 255)
SKY_TOP = (78, 118, 158, 255)
SKY_HZ = (240, 196, 136, 255)
MTN_1 = (98, 108, 122, 255)
MTN_2 = (74, 82, 94, 255)
MTN_3 = (56, 62, 72, 255)
SNOW = (236, 238, 242, 255)
FONT_TITLE = "/usr/share/fonts/truetype/sand-box/google/Cinzel/Cinzel-VariableFont_wght.ttf"


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(len(a)))


def new_rgba(w, h):
    return Image.new("RGBA", (w, h), (0, 0, 0, 0))


def save(im: Image.Image, name: str):
    path = OUT / name
    im.save(path, "PNG")
    print("wrote", name, im.size, path.stat().st_size)


def iso_pts(cx, cy, w, h):
    return [(cx, cy - h // 2), (cx + w // 2, cy), (cx, cy + h // 2), (cx - w // 2, cy)]


def iso_box(d, cx, cy, w, dep, h, left, right, top, outline=STONE_DK):
    """cy is the ground contact. Box goes up by h."""
    # ground diamond center is (cx, cy)
    # top diamond center is (cx, cy-h)
    tw, td = w, dep
    def diamond(ox, oy):
        return [(ox, oy - td // 2), (ox + tw // 2, oy), (ox, oy + td // 2), (ox - tw // 2, oy)]
    top_d = diamond(cx, cy - h)
    bot_d = diamond(cx, cy)
    # right face (bottom-right)
    d.polygon([top_d[1], bot_d[1], bot_d[2], top_d[2]], fill=right, outline=outline)
    # left face
    d.polygon([top_d[3], bot_d[3], bot_d[2], top_d[2]], fill=left, outline=outline)
    # top
    d.polygon(top_d, fill=top, outline=outline)
    return top_d, bot_d


def thatch_roof(d, cx, cy, w, dep, h, layers=5):
    """Prism roof sitting on top of a box. cy is roof base (top of walls)."""
    tw, td = w + 12, dep + 8
    peak = (cx, cy - h)
    # two sloped faces
    # front-left and front-right down to the eaves diamond
    eaves = [(cx, cy - td // 2), (cx + tw // 2, cy), (cx, cy + td // 2), (cx - tw // 2, cy)]
    # ridge runs from near-left to near-right of the short axis: (cx, cy-td/2) is back? 
    # Our iso: top of diamond is north (back), bottom is south (front).
    back = eaves[0]
    right = eaves[1]
    front = eaves[2]
    left = eaves[3]
    # left slope
    d.polygon([peak, back, left], fill=ICHU_DK, outline=ICHU_DK)
    d.polygon([peak, left, front], fill=ICHU, outline=ICHU_DK)
    d.polygon([peak, front, right], fill=ICHU_LT, outline=ICHU_DK)
    d.polygon([peak, right, back], fill=ICHU, outline=ICHU_DK)
    # thatch lines on front-right face
    for i in range(1, layers):
        t = i / layers
        p1 = (peak[0] + (front[0] - peak[0]) * t, peak[1] + (front[1] - peak[1]) * t)
        p2 = (peak[0] + (right[0] - peak[0]) * t, peak[1] + (right[1] - peak[1]) * t)
        d.line([p1, p2], fill=ICHU_DK, width=1)


def trap_door_face(d, x, y, w, h, fill=STONE_DK):
    d.polygon([(x + 2, y), (x + w - 2, y), (x + w, y + h), (x, y + h)], fill=fill, outline=INK)


def downscale(im, factor=2):
    w, h = im.size
    return im.resize((w // factor, h // factor), Image.Resampling.LANCZOS)


def make_tile(kind: str) -> Image.Image:
    s = 2
    w, h = 160 * s, 96 * s
    im = new_rgba(w, h)
    d = ImageDraw.Draw(im)
    cx, cy = w // 2, h // 2 + 8
    TW, TH = 148 * s, 80 * s
    if kind == "blocked":
        top, side, outline = STONE_MD, STONE_DK, STONE_DK
    elif kind == "alt":
        top, side, outline = (108, 130, 70, 255), (90, 80, 50, 255), (60, 48, 32, 200)
    elif kind == "highlight":
        top, side, outline = (220, 196, 100, 180), (180, 150, 60, 180), GOLD
    else:
        top, side, outline = GRASS, (96, 78, 48, 255), (50, 38, 24, 200)
    pts_top = iso_pts(cx, cy - 16, TW, TH)
    pts_bot = iso_pts(cx, cy + 12, TW, TH)
    d.polygon([pts_top[1], pts_bot[1], pts_bot[2], pts_top[2]], fill=STONE_DK)
    d.polygon([pts_top[2], pts_bot[2], pts_bot[3], pts_top[3]], fill=STONE)
    # stone wall bricks on front edge
    d.polygon(pts_top, fill=top, outline=outline)
    if kind != "highlight":
        d.line([pts_top[1], pts_top[2], pts_top[3]], fill=STONE_DK, width=3 * s)
        if kind == "blocked":
            for (rx, ry, rw) in ((cx - 36, cy - 36, 44), (cx + 16, cy - 22, 36), (cx - 8, cy - 8, 32)):
                d.ellipse((rx, ry, rx + rw, ry + rw - 8), fill=STONE_LT, outline=STONE_DK)
                d.ellipse((rx + 6, ry + 4, rx + 16, ry + 12), fill=STONE)
        else:
            # terrace crop rows following iso
            for i in range(-4, 5):
                ox = i * 14 * s
                p1 = (cx + ox - 28, cy - 18 + abs(i) * 5)
                p2 = (cx + ox + 28, cy - 6 + abs(i) * 4)
                col = GRASS_DK if kind == "plot" else (72, 108, 52, 200)
                d.line([p1, p2], fill=col, width=s)
                if i % 2 == 0:
                    mx, my = (p1[0] + p2[0]) // 2, (p1[1] + p2[1]) // 2
                    d.ellipse((mx - 2 * s, my - 3 * s, mx + 2 * s, my + 1 * s), fill=CROP_G)
    else:
        d.line(pts_top + [pts_top[0]], fill=GOLD, width=3 * s)
    return downscale(im)


def make_vivienda(level: int) -> Image.Image:
    s = 2
    im = new_rgba(160 * s, 220 * s)
    d = ImageDraw.Draw(im)
    cx, gy = 160 * s // 2, 200 * s
    d.ellipse((cx - 50 * s, gy - 10 * s, cx + 50 * s, gy + 8 * s), fill=(20, 12, 8, 60))
    bw = (54 + level * 10) * s
    bd = (36 + level * 4) * s
    bh = (28 + level * 6) * s
    iso_box(d, cx, gy, bw, bd, bh, ADOBE_DK, ADOBE, ADOBE_LT)
    # door on right-front
    trap_door_face(d, cx + 6 * s, gy - bh + 8 * s, 10 * s, 16 * s, STONE_DK)
    if level >= 2:
        d.rectangle((cx - 22 * s, gy - bh + 8 * s, cx - 12 * s, gy - bh + 16 * s), fill=(70, 90, 100, 255), outline=STONE_DK)
    if level >= 3:
        # small side patio wall
        iso_box(d, cx - 40 * s, gy + 4 * s, 22 * s, 18 * s, 12 * s, STONE, STONE_LT, STONE_MD)
    thatch_roof(d, cx, gy - bh, bw + 8 * s, bd + 6 * s, 28 * s + level * 4 * s, layers=5 + level)
    return downscale(im)


def make_anden(level: int) -> Image.Image:
    s = 2
    im = new_rgba(160 * s, 220 * s)
    d = ImageDraw.Draw(im)
    cx, gy = 160 * s // 2, 200 * s
    d.ellipse((cx - 52 * s, gy - 8 * s, cx + 52 * s, gy + 8 * s), fill=(20, 12, 8, 50))
    steps = 2 + level
    for i in range(steps):
        w = (90 - i * 8) * s
        dep = (44 - i * 4) * s
        h = 10 * s
        cy = gy - i * 14 * s
        topc = GRASS_LT if i % 2 else GRASS
        iso_box(d, cx, cy, w, dep, h, STONE, STONE_MD, topc)
        # crops on top diamond
        for k in range(-2, 3):
            px = cx + k * 8 * s
            py = cy - h - 2 * s + abs(k) * s
            col = CROP if level >= 2 and i == steps - 1 else CROP_G
            d.line([(px, py), (px, py - 6 * s - level)], fill=col, width=2 * s)
            d.ellipse((px - 2 * s, py - 8 * s - level, px + 2 * s, py - 4 * s), fill=col)
    return downscale(im)


def make_qollqa(level: int) -> Image.Image:
    s = 2
    im = new_rgba(160 * s, 220 * s)
    d = ImageDraw.Draw(im)
    cx, gy = 160 * s // 2, 200 * s
    d.ellipse((cx - 40 * s, gy - 8 * s, cx + 40 * s, gy + 8 * s), fill=(20, 12, 8, 55))
    r = (26 + level * 4) * s
    h = (36 + level * 8) * s
    # cylinder approximation: stacked ellipses + sides
    d.ellipse((cx - r, gy - 8 * s, cx + r, gy + 10 * s), fill=STONE_DK)
    d.rectangle((cx - r, gy - h, cx + r, gy), fill=STONE_MD, outline=STONE_DK)
    # brick lines
    for i in range(3 + level):
        y = gy - (i + 1) * (h // (3 + level))
        d.line([(cx - r, y), (cx + r, y)], fill=STONE_DK, width=s)
    d.ellipse((cx - r, gy - h - 8 * s, cx + r, gy - h + 10 * s), fill=STONE_LT, outline=STONE_DK)
    trap_door_face(d, cx - 6 * s, gy - 22 * s, 12 * s, 18 * s, STONE_DK)
    # vents
    for i in range(2 + level):
        ang = -2.4 + i * 0.6
        vx = cx + int((r - 8 * s) * math.cos(ang))
        vy = gy - h // 2 + int(6 * s * math.sin(ang))
        d.rectangle((vx - 2 * s, vy - 4 * s, vx + 2 * s, vy + 4 * s), fill=STONE_DK)
    thatch_roof(d, cx, gy - h, r * 2 - 4 * s, int(r * 1.1), 22 * s + level * 3 * s, layers=3)
    return downscale(im)


def make_cantera(level: int) -> Image.Image:
    s = 2
    im = new_rgba(160 * s, 220 * s)
    d = ImageDraw.Draw(im)
    cx, gy = 160 * s // 2, 200 * s
    d.ellipse((cx - 50 * s, gy - 8 * s, cx + 50 * s, gy + 8 * s), fill=(20, 12, 8, 50))
    # cut terrace of stone
    iso_box(d, cx - 10 * s, gy, 80 * s, 44 * s, 18 * s, STONE_DK, STONE, STONE_MD)
    iso_box(d, cx + 8 * s, gy - 16 * s, 50 * s, 30 * s, 16 * s, STONE, STONE_LT, STONE_MD)
    # blocks
    for i in range(2 + level * 2):
        bx = cx - 30 * s + (i % 3) * 22 * s
        by = gy - 6 * s - (i // 3) * 10 * s
        iso_box(d, bx, by, 18 * s, 12 * s, 8 * s, STONE_DK, STONE_LT, STONE_MD)
    # mallet
    d.rectangle((cx + 36 * s, gy - 50 * s, cx + 40 * s, gy - 16 * s), fill=ADOBE_DK)
    d.ellipse((cx + 30 * s, gy - 60 * s, cx + 46 * s, gy - 46 * s), fill=STONE, outline=STONE_DK)
    return downscale(im)


def make_corral(level: int) -> Image.Image:
    s = 2
    im = new_rgba(160 * s, 220 * s)
    d = ImageDraw.Draw(im)
    cx, gy = 160 * s // 2, 200 * s
    d.ellipse((cx - 54 * s, gy - 8 * s, cx + 54 * s, gy + 8 * s), fill=(20, 12, 8, 45))
    # enclosure as low iso walls
    iso_box(d, cx, gy, 100 * s, 56 * s, 14 * s, STONE, STONE_MD, (120, 108, 72, 90))
    # opening front
    d.polygon(iso_pts(cx, gy + 4 * s, 20 * s, 12 * s), fill=(120, 108, 72, 40))
    return downscale(im)  # llamas are animated walkers, not baked in


def make_centro(level: int) -> Image.Image:
    s = 2
    im = new_rgba(160 * s, 240 * s)
    d = ImageDraw.Draw(im)
    cx, gy = 160 * s // 2, 220 * s
    d.ellipse((cx - 56 * s, gy - 8 * s, cx + 56 * s, gy + 8 * s), fill=(20, 12, 8, 55))
    steps = 2 + min(level, 5)
    for i in range(steps):
        w = (96 - i * 12) * s
        dep = (52 - i * 6) * s
        h = 12 * s
        cy = gy - i * 14 * s
        iso_box(d, cx, cy, w, dep, h, STONE, STONE_LT if i == steps - 1 else STONE_MD, STONE_LT if i == steps - 1 else STONE_MD)
    top_y = gy - steps * 14 * s
    # shrine
    iso_box(d, cx, top_y, 28 * s, 20 * s, 18 * s, ADOBE_DK, ADOBE, ADOBE_LT)
    thatch_roof(d, cx, top_y - 18 * s, 32 * s, 22 * s, 16 * s, layers=3)
    if level >= 2:
        d.ellipse((cx - 10 * s, top_y - 44 * s, cx + 10 * s, top_y - 26 * s), fill=SUN, outline=GOLD)
    if level >= 3:
        d.line([(cx, top_y - 46 * s), (cx, top_y - 62 * s)], fill=STONE_DK, width=2 * s)
        d.polygon([(cx, top_y - 62 * s), (cx + 12 * s, top_y - 56 * s), (cx, top_y - 50 * s)], fill=GOLD)
    return downscale(im)


def make_background():
    w, h = 2560, 1440
    im = Image.new("RGBA", (w, h), SKY_TOP)
    d = ImageDraw.Draw(im)
    for y in range(h):
        if y < int(h * 0.48):
            t = y / (h * 0.48)
            col = lerp(SKY_TOP, SKY_HZ, t)
        else:
            t = min(1.0, (y - h * 0.48) / (h * 0.52))
            col = lerp(SKY_HZ, (118, 92, 60, 255), t)
        d.line((0, y, w, y), fill=col)
    sx, sy, r = int(w * 0.74), int(h * 0.26), 100
    for i in range(10, 0, -1):
        rr = r + i * 20
        sun = Image.new("RGBA", im.size, (0, 0, 0, 0))
        ImageDraw.Draw(sun).ellipse((sx - rr, sy - rr, sx + rr, sy + rr), fill=(*SUN[:3], 14))
        im = Image.alpha_composite(im, sun)
        d = ImageDraw.Draw(im)
    d.ellipse((sx - r, sy - r, sx + r, sy + r), fill=SUN)

    def mountain(peaks, fill, snow=False):
        d.polygon(peaks, fill=fill)
        if snow:
            top = min(peaks, key=lambda p: p[1])
            d.polygon([(top[0] - 70, top[1] + 80), top, (top[0] + 80, top[1] + 90)], fill=SNOW)

    mountain([(0, 820), (260, 400), (500, 620), (760, 260), (1080, 680), (0, 900)], MTN_3, True)
    mountain([(580, 900), (960, 360), (1260, 600), (1540, 240), (1980, 680), (2560, 840), (2560, 1100), (580, 1100)], MTN_2, True)
    mountain([(-20, 1080), (180, 740), (460, 900), (700, 620), (980, 860), (1220, 680), (1520, 840), (1820, 600), (2220, 880), (2560, 760), (2560, 1440), (0, 1440)], MTN_1, False)
    # richer andenes
    for band in range(14):
        y0 = 740 + band * 36
        shade = lerp((112, 128, 78, 255), (88, 80, 48, 255), band / 13)
        wall = lerp(STONE_MD, STONE_DK, band / 13)
        d.polygon([(0, y0 + 16), (w, y0 - 36), (w, y0 + 10), (0, y0 + 50)], fill=shade)
        d.line([(0, y0 + 48), (w, y0 + 8)], fill=wall, width=3)
    d.polygon([(0, 1200), (w, 1060), (w, h), (0, h)], fill=(86, 66, 44, 255))
    save(im, "bg_valley.png")


def make_logo():
    w, h = 1600, 900
    bg = Image.open(OUT / "bg_valley.png").convert("RGBA").resize((w, h), Image.Resampling.LANCZOS)
    overlay = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    od = ImageDraw.Draw(overlay)
    for i in range(180):
        a = int(150 * (i / 180))
        od.rectangle((0, h - 180 + i, w, h - 179 + i), fill=(20, 12, 6, a))
    panel = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    pd = ImageDraw.Draw(panel)
    pd.rounded_rectangle((160, 310, w - 160, 640), 20, fill=(18, 12, 8, 160), outline=GOLD)
    im = Image.alpha_composite(Image.alpha_composite(bg, overlay), panel)
    d = ImageDraw.Draw(im)
    title_f = ImageFont.truetype(FONT_TITLE, 96)
    title = "IMPERIOS Y LEYENDAS"
    bbox = d.textbbox((0, 0), title, font=title_f)
    tw = bbox[2] - bbox[0]
    x = (w - tw) // 2
    y = 380
    d.text((x + 3, y + 3), title, font=title_f, fill=(30, 18, 8, 220))
    d.text((x, y), title, font=title_f, fill=CREAM)
    d.rectangle((x, y + 118, x + tw, y + 122), fill=GOLD)
    ex, ey = w // 2, 250
    d.ellipse((ex - 34, ey - 34, ex + 34, ey + 34), fill=SUN, outline=GOLD)
    d.polygon([(ex - 90, ey + 78), (ex, ey + 18), (ex + 90, ey + 78)], fill=STONE)
    d.polygon([(ex - 76, ey + 68), (ex, ey + 28), (ex + 76, ey + 68)], fill=GRASS)
    save(im, "logo.png")


def make_app_icon():
    s = 512
    im = new_rgba(s, s)
    d = ImageDraw.Draw(im)
    for y in range(s // 2):
        d.line((0, y, s, y), fill=lerp(SKY_TOP, SKY_HZ, y / (s / 2)))
    d.ellipse((300, 70, 430, 200), fill=SUN)
    d.polygon([(0, 280), (150, 130), (300, 230), (430, 90), (512, 210), (512, 512), (0, 512)], fill=MTN_2)
    d.polygon([(430, 90), (400, 120), (460, 130)], fill=SNOW)
    for i in range(7):
        y = 260 + i * 34
        d.polygon([(0, y + 18), (s, y - 12), (s, y + 16), (0, y + 46)], fill=GRASS if i % 2 == 0 else GRASS_DK)
        d.line([(0, y + 44), (s, y + 14)], fill=STONE, width=5)
    # house from vivienda sprite if exists we'll draw simple iso house
    iso_box(d, 256, 430, 110, 64, 50, ADOBE_DK, ADOBE, ADOBE_LT)
    thatch_roof(d, 256, 380, 120, 70, 48, layers=5)
    trap_door_face(d, 262, 400, 22, 28, STONE_DK)
    save(im, "icon.png")
    im.resize((192, 192), Image.Resampling.LANCZOS).save(OUT / "icon_192.png")
    fg = new_rgba(432, 432)
    fd = ImageDraw.Draw(fg)
    fd.ellipse((150, 70, 282, 202), fill=SUN)
    fd.polygon([(80, 300), (216, 150), (350, 300)], fill=STONE)
    fd.polygon([(100, 286), (216, 170), (330, 286)], fill=GRASS)
    iso_box(fd, 216, 340, 80, 48, 36, ADOBE_DK, ADOBE, ADOBE_LT)
    thatch_roof(fd, 216, 304, 88, 52, 32, layers=4)
    save(fg, "icon_adaptive_fg.png")
    bg = Image.new("RGBA", (432, 432), (74, 100, 128, 255))
    bd = ImageDraw.Draw(bg)
    for y in range(220):
        bd.line((0, y, 432, y), fill=lerp(SKY_TOP, SKY_HZ, y / 220))
    save(bg, "icon_adaptive_bg.png")


def draw_llama(d, x, y, scale=1.0, brown=False, frame=0, flip=False):
    s = scale
    body = LLAMA_BR if brown else WOOL
    # walk offset
    leg = [0, 3, 0, -3][frame % 4]
    pts = []
    def px(a, b):
        xx = x + a * s if not flip else x - a * s
        return xx, y + b * s
    d.ellipse([*px(0, 4), *px(28, 20)], fill=body, outline=INK)
    d.polygon([px(22, 8), px(30, -10), px(26, -10), px(16, 10)], fill=body, outline=INK)
    d.ellipse([*px(24, -16), *px(36, -6)], fill=body, outline=INK)
    d.polygon([px(26, -14), px(24, -22), px(28, -14)], fill=body, outline=INK)
    d.polygon([px(30, -14), px(32, -22), px(34, -14)], fill=body, outline=INK)
    legs = [(6, 16 + leg), (12, 16 - leg), (16, 16 + leg), (22, 16 - leg)]
    for lx, ly in legs:
        x1, y1 = px(lx, 12)
        x2, y2 = px(lx - 1, 24 + (ly - 16))
        d.line([(x1, y1), (x2, y2)], fill=INK, width=max(2, int(2 * s)))
    eye = px(33, -12)
    d.ellipse((eye[0] - 1, eye[1] - 1, eye[0] + 2, eye[1] + 2), fill=INK)


def draw_villager(d, x, y, scale=1.0, frame=0, flip=False, poncho=PONCHO):
    s = scale
    leg = [0, 3, 0, -3][frame % 4]
    def px(a, b):
        xx = x + a * s if not flip else x - a * s
        return xx, y + b * s
    # head
    d.ellipse([*px(-6, -22), *px(6, -10)], fill=(210, 170, 130, 255), outline=INK)
    # hat
    d.ellipse([*px(-8, -24), *px(8, -16)], fill=STONE, outline=INK)
    # poncho body
    d.polygon([px(-10, -8), px(10, -8), px(12, 10), px(-12, 10)], fill=poncho, outline=INK)
    d.line([px(0, -8), px(0, 10)], fill=GOLD, width=max(1, int(s)))
    # legs
    d.line([px(-4, 10), px(-4, 20 + leg)], fill=INK, width=max(2, int(2 * s)))
    d.line([px(4, 10), px(4, 20 - leg)], fill=INK, width=max(2, int(2 * s)))


def frames_sheet(kind: str):
    """4 walk frames, facing SE (default). Flip in-game for SW."""
    for i in range(4):
        im = new_rgba(80, 80)
        d = ImageDraw.Draw(im)
        if kind == "llama":
            draw_llama(d, 16, 36, 1.6, brown=(False), frame=i)
            save(im, f"llama_{i}.png")
            im2 = new_rgba(80, 80)
            draw_llama(ImageDraw.Draw(im2), 16, 36, 1.6, brown=True, frame=i)
            save(im2, f"llama_br_{i}.png")
        else:
            draw_villager(d, 40, 40, 1.8, frame=i, poncho=PONCHO if i % 2 == 0 else (60, 90, 70, 255))
            save(im, f"villager_{i}.png")


def props():
    # rock
    im = new_rgba(80, 56)
    d = ImageDraw.Draw(im)
    d.ellipse((8, 20, 44, 48), fill=STONE_MD, outline=STONE_DK)
    d.ellipse((28, 16, 70, 50), fill=STONE_LT, outline=STONE_DK)
    save(im, "prop_rock.png")
    # ichu tuft
    im = new_rgba(64, 64)
    d = ImageDraw.Draw(im)
    for i, ang in enumerate((-30, -10, 10, 30, 0)):
        rad = math.radians(ang - 90)
        x2 = 32 + int(math.cos(rad) * 26)
        y2 = 48 + int(math.sin(rad) * 26)
        d.line([(32, 50), (x2, y2)], fill=ICHU if i % 2 else ICHU_DK, width=3)
    save(im, "prop_ichu.png")
    # pot
    im = new_rgba(40, 48)
    d = ImageDraw.Draw(im)
    d.ellipse((8, 8, 32, 20), fill=ADOBE, outline=STONE_DK)
    d.polygon([(8, 14), (32, 14), (28, 40), (12, 40)], fill=ADOBE_DK, outline=STONE_DK)
    d.ellipse((12, 34, 28, 44), fill=ADOBE, outline=STONE_DK)
    save(im, "prop_pot.png")
    # particle dot
    im = new_rgba(16, 16)
    d = ImageDraw.Draw(im)
    d.ellipse((2, 2, 14, 14), fill=GOLD)
    save(im, "fx_spark.png")
    im = new_rgba(16, 16)
    d = ImageDraw.Draw(im)
    d.ellipse((2, 2, 14, 14), fill=CREAM)
    save(im, "fx_dust.png")


def icon_bg(size=128, fill=(60, 46, 30, 255)):
    im = new_rgba(size, size)
    d = ImageDraw.Draw(im)
    d.rounded_rectangle((4, 4, size - 5, size - 5), 22, fill=fill, outline=GOLD, width=3)
    return im, d


def ico_from_building(src: Image.Image) -> Image.Image:
    im, d = icon_bg()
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
    first = {}
    for key, fn in makers.items():
        for lv in (1, 2, 3):
            im = fn(lv)
            save(im, f"bld_{key}_{lv}.png")
            if lv == 1:
                first[key] = im
        save(ico_from_building(first[key]), f"ico_{key}.png")
    first_c = None
    for lv in range(1, 6):
        im = make_centro(lv)
        save(im, f"bld_centro_{lv}.png")
        if lv == 1:
            first_c = im
    save(ico_from_building(first_c), "ico_centro.png")
    frames_sheet("llama")
    frames_sheet("villager")
    props()
    make_logo()
    make_app_icon()
    print("v0.4 art done")


if __name__ == "__main__":
    main()
