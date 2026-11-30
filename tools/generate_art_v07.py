#!/usr/bin/env python3
"""v0.7 original art: tambo, camino tiles, chaski, icons."""
from __future__ import annotations
import importlib.util
from pathlib import Path
from PIL import Image, ImageDraw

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


def make_tambo(level: int) -> Image.Image:
    s = 2
    im = new_rgba(200 * s, 240 * s)
    d = ImageDraw.Draw(im)
    cx, gy = 100 * s, 200 * s
    # porch platform
    iso_box(d, cx, gy, 120 * s, 64 * s, 10 * s, STONE, STONE_MD, STONE_LT)
    bw = (96 + level * 4) * s
    bd = (44 + level * 2) * s
    bh = (30 + level * 6) * s
    iso_box(d, cx, gy - 10 * s, bw, bd, bh, ADOBE_DK, ADOBE, ADOBE_LT)
    # trapezoid door
    d.polygon(
        [(cx - 8 * s, gy - 12 * s), (cx + 8 * s, gy - 12 * s),
         (cx + 5 * s, gy - 10 * s - bh + 8 * s), (cx - 5 * s, gy - 10 * s - bh + 8 * s)],
        fill=STONE_DK,
    )
    thatch_roof(d, cx, gy - 10 * s - bh, bw + 10 * s, bd + 8 * s, 24 * s + level * 3 * s, layers=5)
    # post + hanging gourd
    d.rectangle([cx + 50 * s, gy - 70 * s, cx + 55 * s, gy], fill=STONE_DK)
    d.ellipse([cx + 48 * s, gy - 82 * s, cx + 62 * s, gy - 68 * s], fill=GOLD, outline=STONE_DK)
    if level >= 2:
        a.draw_llama(d, cx - 70 * s, gy - 8 * s, scale=s * 0.45, brown=True, frame=0)
    return downscale(im)


def make_camino() -> Image.Image:
    s = 2
    w, h = 160 * s, 80 * s
    im = new_rgba(w, h)
    d = ImageDraw.Draw(im)
    pts = iso_pts(w // 2, h // 2, 148 * s, 72 * s)
    d.polygon(pts, fill=(128, 108, 82, 255), outline=STONE_DK)
    # inner packed stones
    inner = iso_pts(w // 2, h // 2, 118 * s, 52 * s)
    d.polygon(inner, fill=(150, 128, 98, 255), outline=STONE_DK)
    # packed cobbles
    for i, (ox, oy) in enumerate([(-20, 0), (20, 0), (0, -8), (0, 8), (-10, 6), (10, -6), (-30, 4), (30, 4)]):
        d.ellipse([w//2 + ox*s - 8*s, h//2 + oy*s - 5*s, w//2 + ox*s + 8*s, h//2 + oy*s + 5*s],
                  fill=STONE_LT if i % 2 == 0 else STONE_MD, outline=STONE_DK)
    # center line of lighter flagstones suggesting a route
    d.line([(w//2 - 40*s, h//2), (w//2 + 40*s, h//2)], fill=GOLD, width=2)
    return downscale(im, 2)


def make_chaski_frame(frame: int) -> Image.Image:
    s = 2
    im = new_rgba(90 * s, 120 * s)
    d = ImageDraw.Draw(im)
    cx, gy = 45 * s, 110 * s
    bob = (0, 2, 0, -2)[frame % 4] * s
    gy += bob
    skin = (210, 176, 140, 255)
    tunic = (156, 58, 46, 255)
    # legs mid-stride
    if frame % 2 == 0:
        d.rectangle([cx - 10 * s, gy - 28 * s, cx - 4 * s, gy + 2 * s], fill=STONE_DK)
        d.rectangle([cx + 4 * s, gy - 20 * s, cx + 10 * s, gy - 2 * s], fill=STONE_DK)
    else:
        d.rectangle([cx - 10 * s, gy - 20 * s, cx - 4 * s, gy - 2 * s], fill=STONE_DK)
        d.rectangle([cx + 4 * s, gy - 28 * s, cx + 10 * s, gy + 2 * s], fill=STONE_DK)
    d.polygon([(cx - 14 * s, gy - 58 * s), (cx + 14 * s, gy - 58 * s), (cx + 12 * s, gy - 24 * s), (cx - 12 * s, gy - 24 * s)], fill=tunic, outline=INK)
    # qipi pack
    d.ellipse([cx + 6 * s, gy - 64 * s, cx + 22 * s, gy - 44 * s], fill=(120, 86, 50, 255), outline=INK)
    d.rectangle([cx + 12 * s, gy - 70 * s, cx + 16 * s, gy - 58 * s], fill=STONE_DK)
    # head
    d.ellipse([cx - 10 * s, gy - 82 * s, cx + 10 * s, gy - 60 * s], fill=skin, outline=INK)
    d.polygon([(cx - 12 * s, gy - 78 * s), (cx, gy - 96 * s), (cx + 12 * s, gy - 78 * s)], fill=tunic)  # chullo-like
    # staff / pututu
    d.rectangle([cx - 22 * s, gy - 100 * s, cx - 18 * s, gy - 20 * s], fill=STONE_DK)
    d.ellipse([cx - 26 * s, gy - 108 * s, cx - 14 * s, gy - 96 * s], fill=GOLD, outline=INK)
    return downscale(im)


def ico(name, draw_fn):
    im, d = icon_bg()
    draw_fn(d)
    save(im, name)


def main():
    for lv in range(1, 4):
        save(make_tambo(lv), f"bld_tambo_{lv}.png")
    # reuse last for 4-5 if ever upgraded past 3 — not needed
    save(make_camino(), "bld_camino_1.png")
    save(make_camino(), "tile_camino.png")
    for i in range(4):
        save(make_chaski_frame(i), f"chaski_{i}.png")

    def tambo(d):
        d.polygon([(24, 100), (104, 100), (88, 70), (40, 70)], fill=STONE_MD, outline=STONE_DK)
        d.rectangle([44, 48, 84, 78], fill=ADOBE, outline=STONE_DK)
        d.polygon([(36, 48), (64, 24), (92, 48)], fill=ICHU, outline=STONE_DK)
        d.polygon([(58, 78), (64, 58), (70, 78)], fill=STONE_DK)
    ico("ico_tambo.png", tambo)

    def camino(d):
        d.polygon([(64, 20), (108, 64), (64, 108), (20, 64)], fill=(150, 128, 98, 255), outline=STONE_DK)
        d.polygon([(64, 36), (92, 64), (64, 92), (36, 64)], fill=STONE_LT, outline=STONE_DK)
        d.line([(40, 64), (88, 64)], fill=GOLD, width=3)
    ico("ico_camino.png", camino)

    def chaski(d):
        d.polygon([(48, 100), (64, 40), (82, 100)], fill=PONCHO, outline=INK)
        d.ellipse([52, 20, 78, 46], fill=(210, 176, 140, 255), outline=INK)
        d.ellipse([78, 48, 100, 70], fill=(120, 86, 50, 255), outline=INK)
        d.rectangle([36, 28, 42, 100], fill=STONE_DK)
    ico("ico_chaski.png", chaski)
    print("v0.7 art done")


if __name__ == "__main__":
    main()
