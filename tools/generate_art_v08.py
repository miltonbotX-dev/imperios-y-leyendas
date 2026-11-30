#!/usr/bin/env python3
"""v0.8 original art: selva tiles, buildings, Yacumama, Supay, icons."""
from __future__ import annotations
import importlib.util
import math
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

spec = importlib.util.spec_from_file_location(
    "art04", Path(__file__).resolve().parent / "generate_art_v04.py"
)
a = importlib.util.module_from_spec(spec)
spec.loader.exec_module(a)

OUT, new_rgba, save, iso_box, thatch_roof, downscale, icon_bg = (
    a.OUT, a.new_rgba, a.save, a.iso_box, a.thatch_roof, a.downscale, a.icon_bg
)
STONE, STONE_LT, STONE_MD, STONE_DK = a.STONE, a.STONE_LT, a.STONE_MD, a.STONE_DK
ADOBE, ADOBE_LT, ADOBE_DK = a.ADOBE, a.ADOBE_LT, a.ADOBE_DK
ICHU, GOLD, INK, PONCHO, SUN, CREAM = a.ICHU, a.GOLD, a.INK, a.PONCHO, a.SUN, a.CREAM
iso_pts = a.iso_pts
LEAF = (36, 92, 52, 255)
LEAF_LT = (62, 130, 70, 255)
LEAF_DK = (22, 58, 34, 255)
WATER = (48, 110, 130, 255)
WATER_LT = (80, 150, 160, 255)
WOOD = (120, 78, 42, 255)
WOOD_LT = (160, 110, 60, 255)


def make_tile_selva() -> Image.Image:
    s = 2
    w, h = 160 * s, 80 * s
    im = new_rgba(w, h)
    d = ImageDraw.Draw(im)
    d.polygon(iso_pts(w//2, h//2, 160*s, 80*s), fill=LEAF, outline=LEAF_DK)
    # moss flecks
    for ox, oy in [(-20, 0), (18, 6), (0, -8), (30, -2), (-28, 8)]:
        d.ellipse([w//2+ox*s-6*s, h//2+oy*s-3*s, w//2+ox*s+6*s, h//2+oy*s+3*s], fill=LEAF_LT)
    return downscale(im)


def make_tile_selva_alt() -> Image.Image:
    s = 2
    w, h = 160 * s, 80 * s
    im = new_rgba(w, h)
    d = ImageDraw.Draw(im)
    d.polygon(iso_pts(w//2, h//2, 160*s, 80*s), fill=LEAF_LT, outline=LEAF_DK)
    return downscale(im)


def make_tile_river() -> Image.Image:
    s = 2
    w, h = 160 * s, 80 * s
    im = new_rgba(w, h)
    d = ImageDraw.Draw(im)
    d.polygon(iso_pts(w//2, h//2, 160*s, 80*s), fill=WATER, outline=(30, 70, 90, 255))
    d.polygon(iso_pts(w//2, h//2, 120*s, 50*s), fill=WATER_LT, outline=(30, 70, 90, 255))
    d.arc([w//2-40*s, h//2-10*s, w//2+10*s, h//2+16*s], 200, 20, fill=CREAM, width=2)
    return downscale(im)


def make_bg_selva():
    im = Image.new("RGBA", (1600, 900), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for y in range(900):
        t = y / 899
        col = (
            int(40 + 30 * t),
            int(70 + 40 * t),
            int(58 + 20 * t),
            255,
        )
        d.line([(0, y), (1600, y)], fill=col)
    # forested ridges
    for pts, fill in [
        ([(0, 520), (220, 260), (480, 500), (700, 240), (980, 520), (1200, 280), (1600, 540), (1600, 900), (0, 900)], (28, 48, 36, 255)),
        ([(0, 640), (300, 400), (600, 620), (900, 380), (1300, 600), (1600, 420), (1600, 900), (0, 900)], (22, 40, 30, 255)),
    ]:
        d.polygon(pts, fill=fill)
    # canopy blobs
    for cx, cy, r in [(200, 500, 80), (500, 480, 100), (900, 510, 90), (1300, 490, 110), (1500, 560, 70)]:
        d.ellipse([cx-r, cy-r, cx+r, cy+int(r*0.6)], fill=LEAF_DK)
    im = im.filter(ImageFilter.SMOOTH)
    save(im, "bg_selva.png")


def make_chacra(level: int) -> Image.Image:
    s = 2
    im = new_rgba(200 * s, 200 * s)
    d = ImageDraw.Draw(im)
    cx, gy = 100 * s, 170 * s
    iso_box(d, cx, gy, 110 * s, 60 * s, 8 * s, WOOD, WOOD_LT, LEAF)
    for i in range(2 + level):
        ox = -30 * s + i * 22 * s
        d.ellipse([cx+ox-8*s, gy-18*s-i*2*s, cx+ox+8*s, gy-4*s], fill=LEAF_LT, outline=LEAF_DK)
        d.rectangle([cx+ox-2*s, gy-4*s, cx+ox+2*s, gy+2*s], fill=WOOD)
    return downscale(im)


def make_orilla(level: int) -> Image.Image:
    s = 2
    im = new_rgba(200 * s, 200 * s)
    d = ImageDraw.Draw(im)
    cx, gy = 100 * s, 170 * s
    iso_box(d, cx, gy, 100 * s, 50 * s, 8 * s, STONE, STONE_MD, STONE_LT)
    # canoe
    d.ellipse([cx-40*s, gy-18*s, cx+20*s, gy+6*s], fill=WOOD, outline=STONE_DK)
    d.ellipse([cx-30*s, gy-14*s, cx+10*s, gy], fill=WOOD_LT)
    # net posts
    for ox in (-20 * s, 30 * s):
        d.rectangle([cx+ox, gy-36*s-level*4*s, cx+ox+4*s, gy], fill=STONE_DK)
    d.line([(cx-20*s, gy-30*s), (cx+30*s, gy-30*s)], fill=CREAM, width=2)
    return downscale(im)


def make_claro() -> Image.Image:
    s = 2
    im = new_rgba(200 * s, 240 * s)
    d = ImageDraw.Draw(im)
    cx, gy = 100 * s, 200 * s
    iso_box(d, cx, gy, 90 * s, 50 * s, 8 * s, STONE, STONE_MD, LEAF)
    iso_box(d, cx, gy - 8 * s, 70 * s, 40 * s, 28 * s, WOOD, WOOD_LT, ADOBE_LT)
    thatch_roof(d, cx, gy - 36 * s, 80 * s, 48 * s, 22 * s, layers=4)
    d.polygon([(cx-8*s, gy-10*s), (cx+8*s, gy-10*s), (cx+5*s, gy-30*s), (cx-5*s, gy-30*s)], fill=STONE_DK)
    return downscale(im)


def make_yacumama() -> Image.Image:
    s = 2
    im = new_rgba(220 * s, 180 * s)
    d = ImageDraw.Draw(im)
    cx, gy = 110 * s, 110 * s
    cols = [(36, 90, 96, 255), (48, 120, 110, 255), (70, 140, 130, 255), (40, 80, 120, 255)]
    for i in range(9):
        t = i / 8
        ang = t * math.pi * 1.8
        r = (22 + i * 3) * s
        x = cx + int(math.cos(ang) * (18 + i * 4) * s) - 20 * s
        y = gy + int(math.sin(ang) * (10 + i * 2) * s)
        d.ellipse([x-r, y-int(r*0.6), x+r, y+int(r*0.6)], fill=cols[i % len(cols)], outline=STONE_DK)
    hx, hy = cx + 60 * s, gy - 10 * s
    d.ellipse([hx-30*s, hy-18*s, hx+32*s, hy+18*s], fill=(50, 128, 120, 255), outline=STONE_DK)
    d.ellipse([hx+8*s, hy-8*s, hx+16*s, hy+2*s], fill=CREAM, outline=INK)
    # water ripple
    d.arc([cx-40*s, gy+20*s, cx+80*s, gy+50*s], 200, 20, fill=WATER_LT, width=3)
    return downscale(im)


def make_supay() -> Image.Image:
    """Ambiguous lord of the inside world: dignified, not a Christian devil."""
    s = 2
    im = new_rgba(180 * s, 220 * s)
    d = ImageDraw.Draw(im)
    cx, gy = 90 * s, 200 * s
    robe = (72, 52, 40, 255)
    robe_lt = (110, 82, 58, 255)
    # body
    d.polygon([(cx-32*s, gy-8*s), (cx+32*s, gy-8*s), (cx+24*s, gy-90*s), (cx-24*s, gy-90*s)], fill=robe, outline=STONE_DK)
    # sash
    d.polygon([(cx-24*s, gy-50*s), (cx+24*s, gy-50*s), (cx+22*s, gy-62*s), (cx-22*s, gy-62*s)], fill=GOLD)
    # head / unkuña-like cap, earth colors
    d.ellipse([cx-18*s, gy-118*s, cx+18*s, gy-82*s], fill=(186, 150, 110, 255), outline=STONE_DK)
    d.polygon([(cx-22*s, gy-108*s), (cx, gy-140*s), (cx+22*s, gy-108*s)], fill=robe_lt, outline=STONE_DK)
    d.ellipse([cx-10*s, gy-108*s, cx-4*s, gy-102*s], fill=INK)
    d.ellipse([cx+4*s, gy-108*s, cx+10*s, gy-102*s], fill=INK)
    # staff of stone
    d.rectangle([cx+34*s, gy-150*s, cx+40*s, gy], fill=STONE_MD, outline=STONE_DK)
    d.ellipse([cx+28*s, gy-164*s, cx+46*s, gy-146*s], fill=(80, 70, 90, 255), outline=GOLD)
    return downscale(im)


def ico(name, fn, fill=(60, 46, 30, 255)):
    im, d = icon_bg(128, fill)
    fn(d)
    save(im, name)


def main():
    save(make_tile_selva(), "tile_selva.png")
    save(make_tile_selva_alt(), "tile_selva_alt.png")
    save(make_tile_river(), "tile_river.png")
    make_bg_selva()
    for lv in (1, 2, 3):
        save(make_chacra(lv), f"bld_chacra_{lv}.png")
        save(make_orilla(lv), f"bld_orilla_{lv}.png")
    save(make_claro(), "bld_claro_1.png")
    save(make_yacumama(), "leg_yacumama.png")
    save(make_supay(), "leg_supay.png")

    def i_chacra(d):
        d.polygon([(24, 100), (104, 100), (88, 70), (40, 70)], fill=LEAF, outline=LEAF_DK)
        d.ellipse([50, 40, 78, 72], fill=LEAF_LT, outline=LEAF_DK)
        d.rectangle([62, 70, 66, 90], fill=WOOD)
    ico("ico_chacra.png", i_chacra)

    def i_orilla(d):
        d.polygon([(20, 80), (108, 80), (64, 110)], fill=WATER, outline=STONE_DK)
        d.ellipse([30, 50, 96, 84], fill=WOOD, outline=STONE_DK)
    ico("ico_orilla.png", i_orilla)

    def i_selva(d):
        d.polygon([(64, 20), (100, 100), (28, 100)], fill=LEAF, outline=LEAF_DK)
        d.polygon([(40, 50), (64, 24), (88, 50)], fill=LEAF_LT)
        d.rectangle([60, 100, 68, 112], fill=WOOD)
    ico("ico_selva.png", i_selva, fill=(40, 50, 36, 255))

    def i_sierra(d):
        d.polygon([(20, 100), (50, 40), (80, 100)], fill=STONE_MD, outline=STONE_DK)
        d.polygon([(60, 100), (90, 28), (116, 100)], fill=STONE_LT, outline=STONE_DK)
        d.polygon([(80, 44), (90, 28), (100, 44)], fill=CREAM)
    ico("ico_sierra.png", i_sierra)

    def i_madera(d):
        d.rectangle([40, 36, 56, 100], fill=WOOD, outline=STONE_DK)
        d.rectangle([70, 28, 88, 100], fill=WOOD_LT, outline=STONE_DK)
        d.ellipse([36, 24, 60, 44], fill=LEAF, outline=LEAF_DK)
    ico("ico_madera.png", i_madera)

    def i_claro(d):
        d.polygon([(30, 100), (98, 100), (84, 70), (44, 70)], fill=WOOD, outline=STONE_DK)
        d.polygon([(36, 70), (64, 36), (92, 70)], fill=ICHU, outline=STONE_DK)
    ico("ico_claro.png", i_claro)
    # wood bubble for collect
    bub = new_rgba(64, 64)
    bd = ImageDraw.Draw(bub)
    bd.ellipse([2, 2, 61, 61], fill=(40, 28, 18, 230), outline=GOLD, width=3)
    bd.rectangle([22, 16, 32, 48], fill=WOOD)
    bd.rectangle([34, 20, 44, 48], fill=WOOD_LT)
    save(bub, "bubble_madera.png")
    print("v0.8 art done")


if __name__ == "__main__":
    main()
