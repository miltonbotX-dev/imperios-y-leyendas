#!/usr/bin/env python3
"""v0.5 original art: kallanka, templo, units, legend creatures, HUD icons."""
from __future__ import annotations
import math
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter, ImageEnhance

# Reuse palette and primitives from the v0.4 pass.
import importlib.util
spec = importlib.util.spec_from_file_location(
    "art04", Path(__file__).resolve().parent / "generate_art_v04.py"
)
a = importlib.util.module_from_spec(spec)
spec.loader.exec_module(a)

OUT = a.OUT
new_rgba, save, iso_box, thatch_roof, downscale, icon_bg = (
    a.new_rgba, a.save, a.iso_box, a.thatch_roof, a.downscale, a.icon_bg
)
STONE, STONE_LT, STONE_MD, STONE_DK = a.STONE, a.STONE_LT, a.STONE_MD, a.STONE_DK
ADOBE, ADOBE_LT, ADOBE_DK = a.ADOBE, a.ADOBE_LT, a.ADOBE_DK
ICHU, ICHU_LT, ICHU_DK = a.ICHU, a.ICHU_LT, a.ICHU_DK
GOLD, CREAM, INK, PONCHO, SUN = a.GOLD, a.CREAM, a.INK, a.PONCHO, a.SUN
WOOL, LLAMA_BR = a.WOOL, a.LLAMA_BR


def make_kallanka(level: int) -> Image.Image:
    s = 2
    im = new_rgba(200 * s, 240 * s)
    d = ImageDraw.Draw(im)
    cx, gy = 100 * s, 200 * s
    # Long rectangular hall, wider with level
    bw = (118 + level * 6) * s
    bd = (48 + level * 2) * s
    bh = (36 + level * 6) * s
    iso_box(d, cx, gy, bw, bd, bh, STONE, STONE_MD, STONE_LT)
    # trapezoidal doors along the long face
    doors = 1 + (level >= 2) + (level >= 4)
    for i in range(doors):
        ox = cx - 28 * s + i * 28 * s
        # painted on right-ish wall
        d.polygon(
            [(ox - 8 * s, gy - 8 * s), (ox + 8 * s, gy - 8 * s),
             (ox + 5 * s, gy - bh + 8 * s), (ox - 5 * s, gy - bh + 8 * s)],
            fill=STONE_DK,
        )
    thatch_roof(d, cx, gy - bh, bw + 10 * s, bd + 8 * s, 26 * s + level * 3 * s, layers=5)
    # banner
    d.rectangle([cx + 40 * s, gy - bh - 36 * s, cx + 46 * s, gy - bh + 4 * s], fill=STONE_DK)
    d.polygon(
        [(cx + 46 * s, gy - bh - 34 * s), (cx + 70 * s, gy - bh - 26 * s), (cx + 46 * s, gy - bh - 16 * s)],
        fill=PONCHO,
    )
    if level >= 3:
        d.ellipse([cx - 8 * s, gy - bh - 22 * s, cx + 8 * s, gy - bh - 8 * s], fill=GOLD, outline=STONE_DK)
    return downscale(im)


def make_templo(level: int) -> Image.Image:
    s = 2
    im = new_rgba(200 * s, 240 * s)
    d = ImageDraw.Draw(im)
    cx, gy = 100 * s, 200 * s
    steps = 2 + (level >= 3)
    for i in range(steps):
        w = (90 - i * 16) * s
        dep = (50 - i * 8) * s
        h = 12 * s
        cy = gy - i * 12 * s
        iso_box(d, cx, cy, w, dep, h, STONE, STONE_MD, STONE_LT)
    top_y = gy - steps * 12 * s
    # offering pillar
    iso_box(d, cx, top_y, 18 * s, 14 * s, 22 * s + level * 4 * s, ADOBE_DK, ADOBE, ADOBE_LT)
    # sun disc
    r = (10 + level) * s
    py = top_y - 22 * s - level * 4 * s - r
    d.ellipse([cx - r, py - r, cx + r, py + r], fill=SUN, outline=STONE_DK)
    # pots
    for ox in (-28 * s, 28 * s):
        d.ellipse([cx + ox - 8 * s, gy - 10 * s, cx + ox + 8 * s, gy + 4 * s], fill=(120, 72, 46, 255), outline=STONE_DK)
        d.ellipse([cx + ox - 5 * s, gy - 16 * s, cx + ox + 5 * s, gy - 6 * s], fill=GOLD)
    return downscale(im)


def _figure_base(im, d, cx, gy, skin, tunic, hair=INK):
    # simple standing person used by unit icons / walkers later
    d.ellipse([cx - 10, gy - 58, cx + 10, gy - 38], fill=skin, outline=INK)
    d.ellipse([cx - 8, gy - 62, cx + 12, gy - 48], fill=hair)  # hair
    d.polygon([(cx - 14, gy - 36), (cx + 14, gy - 36), (cx + 12, gy - 6), (cx - 12, gy - 6)], fill=tunic, outline=INK)
    d.rectangle([cx - 7, gy - 6, cx - 2, gy + 16], fill=STONE_DK)
    d.rectangle([cx + 2, gy - 6, cx + 7, gy + 16], fill=STONE_DK)


def make_ukuku() -> Image.Image:
    s = 2
    im = new_rgba(180 * s, 200 * s)
    d = ImageDraw.Draw(im)
    cx, gy = 90 * s, 175 * s
    fur = (118, 86, 54, 255)
    fur_dk = (74, 52, 32, 255)
    fur_lt = (150, 116, 78, 255)
    # legs
    d.ellipse([cx - 28 * s, gy - 40 * s, cx - 6 * s, gy + 4 * s], fill=fur_dk)
    d.ellipse([cx + 4 * s, gy - 40 * s, cx + 26 * s, gy + 4 * s], fill=fur_dk)
    # body
    d.ellipse([cx - 34 * s, gy - 110 * s, cx + 34 * s, gy - 20 * s], fill=fur, outline=fur_dk)
    d.ellipse([cx - 16 * s, gy - 80 * s, cx + 16 * s, gy - 30 * s], fill=fur_lt)  # chest
    # head
    d.ellipse([cx - 26 * s, gy - 150 * s, cx + 26 * s, gy - 96 * s], fill=fur, outline=fur_dk)
    # ears
    d.polygon([(cx - 26 * s, gy - 140 * s), (cx - 38 * s, gy - 168 * s), (cx - 10 * s, gy - 148 * s)], fill=fur_dk)
    d.polygon([(cx + 26 * s, gy - 140 * s), (cx + 38 * s, gy - 168 * s), (cx + 10 * s, gy - 148 * s)], fill=fur_dk)
    # snout
    d.ellipse([cx - 12 * s, gy - 120 * s, cx + 12 * s, gy - 100 * s], fill=fur_lt)
    d.ellipse([cx - 4 * s, gy - 112 * s, cx + 4 * s, gy - 104 * s], fill=INK)
    # eyes
    d.ellipse([cx - 14 * s, gy - 136 * s, cx - 6 * s, gy - 128 * s], fill=CREAM, outline=INK)
    d.ellipse([cx + 6 * s, gy - 136 * s, cx + 14 * s, gy - 128 * s], fill=CREAM, outline=INK)
    d.ellipse([cx - 11 * s, gy - 133 * s, cx - 8 * s, gy - 130 * s], fill=INK)
    d.ellipse([cx + 9 * s, gy - 133 * s, cx + 12 * s, gy - 130 * s], fill=INK)
    # staff
    d.rectangle([cx + 36 * s, gy - 160 * s, cx + 42 * s, gy + 2 * s], fill=STONE_DK)
    d.ellipse([cx + 30 * s, gy - 172 * s, cx + 48 * s, gy - 154 * s], fill=GOLD, outline=STONE_DK)
    return downscale(im)


def make_muqui() -> Image.Image:
    s = 2
    im = new_rgba(160 * s, 180 * s)
    d = ImageDraw.Draw(im)
    cx, gy = 80 * s, 155 * s
    hood = (70, 78, 70, 255)
    skin = (210, 176, 140, 255)
    # lamp glow
    d.ellipse([cx + 18 * s, gy - 90 * s, cx + 50 * s, gy - 50 * s], fill=(255, 210, 80, 60))
    # body short
    d.ellipse([cx - 22 * s, gy - 70 * s, cx + 22 * s, gy - 8 * s], fill=hood, outline=STONE_DK)
    d.rectangle([cx - 16 * s, gy - 20 * s, cx - 8 * s, gy + 8 * s], fill=STONE_DK)
    d.rectangle([cx + 8 * s, gy - 20 * s, cx + 16 * s, gy + 8 * s], fill=STONE_DK)
    # hooded head
    d.ellipse([cx - 20 * s, gy - 110 * s, cx + 20 * s, gy - 62 * s], fill=hood, outline=STONE_DK)
    d.polygon([(cx - 20 * s, gy - 84 * s), (cx + 20 * s, gy - 84 * s), (cx, gy - 50 * s)], fill=hood)
    # face in shadow
    d.ellipse([cx - 10 * s, gy - 96 * s, cx + 10 * s, gy - 72 * s], fill=skin)
    d.ellipse([cx - 7 * s, gy - 90 * s, cx - 2 * s, gy - 85 * s], fill=INK)
    d.ellipse([cx + 2 * s, gy - 90 * s, cx + 7 * s, gy - 85 * s], fill=INK)
    # lamp
    d.rectangle([cx + 24 * s, gy - 70 * s, cx + 28 * s, gy - 20 * s], fill=STONE_DK)
    d.ellipse([cx + 18 * s, gy - 88 * s, cx + 36 * s, gy - 68 * s], fill=SUN, outline=STONE_DK)
    # pick
    d.line([(cx - 40 * s, gy - 20 * s), (cx - 18 * s, gy - 50 * s)], fill=STONE_DK, width=4 * s)
    d.polygon(
        [(cx - 22 * s, gy - 54 * s), (cx - 8 * s, gy - 48 * s), (cx - 18 * s, gy - 40 * s)],
        fill=STONE_LT, outline=STONE_DK,
    )
    return downscale(im)


def make_amaru() -> Image.Image:
    s = 2
    im = new_rgba(200 * s, 180 * s)
    d = ImageDraw.Draw(im)
    cx, gy = 100 * s, 120 * s
    # coiled body with restrained teal/gold, not a cartoon demon
    colors = [
        (52, 98, 96, 255),
        (70, 122, 110, 255),
        (186, 150, 64, 255),
        (62, 88, 120, 255),
    ]
    for i in range(8):
        t = i / 7
        ang = t * math.pi * 2.2
        r = (28 + i * 4) * s
        x = cx + int(math.cos(ang) * (20 + i * 3) * s)
        y = gy + int(math.sin(ang) * (12 + i * 2) * s) + i * 2 * s
        col = colors[i % len(colors)]
        d.ellipse([x - r, y - int(r * 0.7), x + r, y + int(r * 0.7)], fill=col, outline=STONE_DK)
    # head
    hx, hy = cx + 55 * s, gy - 20 * s
    d.ellipse([hx - 28 * s, hy - 20 * s, hx + 28 * s, hy + 18 * s], fill=(72, 128, 118, 255), outline=STONE_DK)
    d.ellipse([hx + 4 * s, hy - 8 * s, hx + 12 * s, hy], fill=CREAM, outline=INK)
    d.ellipse([hx + 7 * s, hy - 6 * s, hx + 10 * s, hy - 3 * s], fill=INK)
    # small crest feathers, gold, restrained
    for k, dx in enumerate((-8, 0, 8)):
        d.polygon(
            [(hx + dx * s, hy - 18 * s), (hx + (dx - 6) * s, hy - 40 * s), (hx + (dx + 6) * s, hy - 20 * s)],
            fill=GOLD, outline=STONE_DK,
        )
    return downscale(im)


def make_chullachaqui() -> Image.Image:
    s = 2
    im = new_rgba(160 * s, 200 * s)
    d = ImageDraw.Draw(im)
    cx, gy = 80 * s, 175 * s
    skin = (150, 118, 86, 255)
    leaf = (46, 96, 62, 255)
    # uneven feet (the defining trait, drawn clearly but not grotesque)
    d.ellipse([cx - 28 * s, gy - 8 * s, cx - 4 * s, gy + 8 * s], fill=STONE_DK)  # large foot
    d.ellipse([cx + 10 * s, gy - 4 * s, cx + 20 * s, gy + 6 * s], fill=STONE_DK)  # small foot
    d.rectangle([cx - 16 * s, gy - 40 * s, cx - 8 * s, gy - 4 * s], fill=leaf)
    d.rectangle([cx + 10 * s, gy - 40 * s, cx + 16 * s, gy - 2 * s], fill=leaf)
    d.polygon([(cx - 22 * s, gy - 40 * s), (cx + 22 * s, gy - 40 * s), (cx + 14 * s, gy - 88 * s), (cx - 14 * s, gy - 88 * s)], fill=leaf, outline=STONE_DK)
    d.ellipse([cx - 16 * s, gy - 118 * s, cx + 16 * s, gy - 84 * s], fill=skin, outline=STONE_DK)
    d.ellipse([cx - 8 * s, gy - 104 * s, cx - 2 * s, gy - 98 * s], fill=INK)
    d.ellipse([cx + 4 * s, gy - 104 * s, cx + 10 * s, gy - 98 * s], fill=INK)
    # leaf hat
    d.polygon([(cx - 22 * s, gy - 108 * s), (cx, gy - 140 * s), (cx + 22 * s, gy - 108 * s)], fill=leaf, outline=STONE_DK)
    return downscale(im)


def icon_frame(size=128, fill=(60, 46, 30, 255)):
    im, d = icon_bg(size, fill)
    return im, d


def ico_kallanka():
    im, d = icon_frame()
    d.rectangle([28, 58, 100, 100], fill=STONE_MD, outline=STONE_DK)
    d.polygon([(22, 58), (64, 28), (106, 58)], fill=ICHU, outline=STONE_DK)
    d.polygon([(54, 100), (64, 70), (74, 100)], fill=STONE_DK)  # door
    save(im, "ico_kallanka.png")


def ico_templo():
    im, d = icon_frame()
    d.polygon([(24, 100), (104, 100), (88, 70), (40, 70)], fill=STONE_MD, outline=STONE_DK)
    d.polygon([(40, 70), (88, 70), (78, 50), (50, 50)], fill=STONE_LT, outline=STONE_DK)
    d.rectangle([58, 28, 70, 50], fill=ADOBE, outline=STONE_DK)
    d.ellipse([52, 14, 76, 36], fill=SUN, outline=STONE_DK)
    save(im, "ico_templo.png")


def ico_guerrero():
    im, d = icon_frame()
    d.polygon([(40, 96), (64, 28), (88, 96)], fill=PONCHO, outline=INK)
    d.ellipse([50, 16, 78, 44], fill=(210, 176, 140, 255), outline=INK)
    d.rectangle([90, 24, 96, 100], fill=STONE_DK)
    d.polygon([(96, 24), (118, 40), (96, 44)], fill=STONE_LT, outline=INK)
    save(im, "ico_guerrero.png")


def ico_hondero():
    im, d = icon_frame()
    d.polygon([(40, 96), (64, 30), (88, 96)], fill=(70, 102, 86, 255), outline=INK)
    d.ellipse([50, 16, 78, 44], fill=(210, 176, 140, 255), outline=INK)
    d.arc([86, 40, 118, 86], 200, 40, fill=STONE_DK, width=5)
    d.ellipse([108, 70, 120, 82], fill=STONE_MD, outline=INK)
    save(im, "ico_hondero.png")


def ico_bestiary():
    im, d = icon_frame()
    d.rounded_rectangle([30, 22, 98, 108], radius=8, fill=(120, 86, 50, 255), outline=GOLD, width=3)
    d.line([(64, 26), (64, 104)], fill=GOLD, width=3)
    d.ellipse([48, 46, 60, 62], fill=SUN)
    d.arc([68, 50, 90, 86], 200, 20, fill=STONE_DK, width=3)
    save(im, "ico_bestiary.png")


def ico_ofrenda():
    im, d = icon_frame()
    d.polygon([(40, 96), (88, 96), (80, 70), (48, 70)], fill=STONE_MD, outline=STONE_DK)
    d.ellipse([50, 48, 78, 78], fill=(120, 72, 46, 255), outline=STONE_DK)
    d.polygon([(64, 24), (70, 50), (58, 50)], fill=SUN, outline=STONE_DK)
    d.ellipse([58, 18, 70, 32], fill=(255, 160, 60, 255))
    save(im, "ico_ofrenda.png")


def ico_raid():
    im, d = icon_frame(fill=(70, 40, 28, 255))
    d.polygon([(64, 18), (86, 70), (42, 70)], fill=(200, 90, 50, 255), outline=STONE_DK)
    d.ellipse([50, 76, 78, 108], fill=STONE_MD, outline=STONE_DK)
    save(im, "ico_raid.png")


def main():
    for lv in range(1, 6):
        save(make_kallanka(lv), f"bld_kallanka_{lv}.png")
        save(make_templo(lv), f"bld_templo_{lv}.png")
    save(make_ukuku(), "leg_ukuku.png")
    save(make_muqui(), "leg_muqui.png")
    save(make_amaru(), "leg_amaru.png")
    save(make_chullachaqui(), "leg_chullachaqui.png")
    ico_kallanka()
    ico_templo()
    ico_guerrero()
    ico_hondero()
    ico_bestiary()
    ico_ofrenda()
    ico_raid()
    print("v0.5 art done")


if __name__ == "__main__":
    main()
