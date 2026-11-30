#!/usr/bin/env python3
"""v0.10 art pass: longer kallanka, bigger walkers, smoke/water, logo."""
from __future__ import annotations
import importlib.util
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageEnhance

spec = importlib.util.spec_from_file_location(
    "art04", Path(__file__).resolve().parent / "generate_art_v04.py"
)
a = importlib.util.module_from_spec(spec)
spec.loader.exec_module(a)
new_rgba, save, iso_box, thatch_roof, downscale, iso_pts = (
    a.new_rgba, a.save, a.iso_box, a.thatch_roof, a.downscale, a.iso_pts
)
STONE, STONE_LT, STONE_MD, STONE_DK = a.STONE, a.STONE_LT, a.STONE_MD, a.STONE_DK
ADOBE, ADOBE_LT, ADOBE_DK = a.ADOBE, a.ADOBE_LT, a.ADOBE_DK
ICHU, GOLD, INK, PONCHO, SUN, CREAM = a.ICHU, a.GOLD, a.INK, a.PONCHO, a.SUN, a.CREAM
FONT_TITLE = a.FONT_TITLE


def make_kallanka(level: int) -> Image.Image:
    """Long rectangular hall, distinctly not a square house."""
    s = 2
    im = new_rgba(240 * s, 240 * s)
    d = ImageDraw.Draw(im)
    cx, gy = 120 * s, 200 * s
    bw = (150 + level * 4) * s
    bd = (40 + level) * s
    bh = (32 + level * 5) * s
    # stone plinth
    iso_box(d, cx, gy, bw + 10 * s, bd + 8 * s, 8 * s, STONE, STONE_MD, STONE_LT)
    iso_box(d, cx, gy - 8 * s, bw, bd, bh, STONE, STONE_MD, ADOBE_LT)
    doors = 2 + (1 if level >= 3 else 0)
    span = 36 * s
    start = cx - (doors - 1) * span // 2
    for i in range(doors):
        ox = start + i * span
        d.polygon(
            [(ox - 9 * s, gy - 10 * s), (ox + 9 * s, gy - 10 * s),
             (ox + 6 * s, gy - 8 * s - bh + 6 * s), (ox - 6 * s, gy - 8 * s - bh + 6 * s)],
            fill=STONE_DK,
        )
    thatch_roof(d, cx, gy - 8 * s - bh, bw + 14 * s, bd + 10 * s, 20 * s + level * 3 * s, layers=6)
    # end banner
    d.rectangle([cx + bw // 2 - 4 * s, gy - bh - 50 * s, cx + bw // 2 + 2 * s, gy - 8 * s], fill=STONE_DK)
    d.polygon(
        [(cx + bw // 2 + 2 * s, gy - bh - 48 * s),
         (cx + bw // 2 + 28 * s, gy - bh - 38 * s),
         (cx + bw // 2 + 2 * s, gy - bh - 26 * s)],
        fill=PONCHO, outline=INK,
    )
    return downscale(im)


def make_smoke(frame: int) -> Image.Image:
    im = new_rgba(48, 64)
    d = ImageDraw.Draw(im)
    yoff = frame * 3
    for i, (x, y, r, a) in enumerate([
        (24, 50 - yoff, 8, 90),
        (20, 36 - yoff, 10, 70),
        (28, 22 - yoff, 12, 50),
        (22, 10 - yoff, 9, 30),
    ]):
        col = (210, 210, 215, a)
        d.ellipse([x - r, y - r, x + r, y + r], fill=col)
    return im


def make_water(frame: int) -> Image.Image:
    im = new_rgba(80, 30)
    d = ImageDraw.Draw(im)
    phase = frame * 6
    for i in range(4):
        x = 8 + i * 18 + (phase % 8)
        d.arc([x, 8, x + 16, 22], 200, 20, fill=(80, 140, 170, 140), width=2)
    return im


def bigger_walkers():
    # redraw villagers/llamas larger by scaling existing then redrawing via v04 helpers at bigger size
    for i in range(4):
        im = new_rgba(140, 180)
        d = ImageDraw.Draw(im)
        a.draw_villager(d, 70, 160, scale=2.2, frame=i)
        save(downscale(im, 1) if im.size[0] < 200 else im, f"villager_{i}.png")
        # actually no downscale - draw already at scale 2.2 on 140x180
    # The v04 draw_villager was designed for small frames. scale 2.2 on 140 canvas should be readable.
    for i in range(4):
        im = new_rgba(160, 180)
        d = ImageDraw.Draw(im)
        a.draw_llama(d, 80, 155, scale=2.1, brown=False, frame=i)
        save(im, f"llama_{i}.png")
        im = new_rgba(160, 180)
        d = ImageDraw.Draw(im)
        a.draw_llama(d, 80, 155, scale=2.1, brown=True, frame=i)
        save(im, f"llama_br_{i}.png")


def make_logo():
    im = Image.new("RGBA", (1024, 512), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # dusk sky wash
    for y in range(512):
        t = y / 511
        col = (
            int(40 + 80 * t),
            int(55 + 70 * t),
            int(80 - 10 * t),
            255,
        )
        d.line([(0, y), (1024, y)], fill=col)
    d.polygon([(0, 340), (180, 160), (360, 300), (520, 120), (700, 280), (860, 140), (1024, 320), (1024, 512), (0, 512)], fill=(54, 60, 70, 255))
    d.polygon([(520, 120), (580, 150), (540, 150)], fill=(230, 232, 236, 255))
    # ushnu + sun
    iso_box(d, 512, 430, 160, 80, 36, STONE, STONE_LT, STONE_MD)
    iso_box(d, 512, 394, 110, 56, 24, STONE, STONE_LT, STONE_MD)
    d.ellipse([470, 250, 554, 334], fill=SUN, outline=STONE_DK, width=3)
    try:
        font = ImageFont.truetype(FONT_TITLE, 72)
        font_s = ImageFont.truetype(FONT_TITLE, 28)
    except Exception:
        font = ImageFont.load_default()
        font_s = font
    title = "Imperios y Leyendas"
    # shadow + gold
    for ox, oy, col in ((2, 3, (20, 14, 8, 200)), (0, 0, CREAM)):
        d.text((512 + ox, 70 + oy), title, font=font, fill=col, anchor="mt")
    d.text((512, 150), "Un ayllu en la ladera", font=font_s, fill=GOLD, anchor="mt")
    save(im, "logo.png")


def main():
    for lv in range(1, 6):
        save(make_kallanka(lv), f"bld_kallanka_{lv}.png")
    for i in range(4):
        save(make_smoke(i), f"fx_smoke_{i}.png")
        save(make_water(i), f"fx_water_{i}.png")
    bigger_walkers()
    make_logo()
    print("v0.10 art done")


if __name__ == "__main__":
    main()
