#!/usr/bin/env python3
"""v0.9 original art: combat units, projectile, kuraka."""
from __future__ import annotations
import importlib.util
from pathlib import Path
from PIL import Image, ImageDraw

spec = importlib.util.spec_from_file_location(
    "art04", Path(__file__).resolve().parent / "generate_art_v04.py"
)
a = importlib.util.module_from_spec(spec)
spec.loader.exec_module(a)
new_rgba, save, downscale, INK, STONE_DK, GOLD, CREAM, PONCHO = (
    a.new_rgba, a.save, a.downscale, a.INK, a.STONE_DK, a.GOLD, a.CREAM, a.PONCHO
)
SKIN = (210, 176, 140, 255)
HONDO = (70, 102, 86, 255)
KURA = (80, 56, 110, 255)


def figure(kind: str, frame: int) -> Image.Image:
    s = 2
    im = new_rgba(80 * s, 120 * s)
    d = ImageDraw.Draw(im)
    cx, gy = 40 * s, 110 * s
    bob = (0, 2, 0, -2)[frame % 4] * s
    gy += bob
    tunic = PONCHO if kind == "guerrero" else HONDO if kind == "hondero" else KURA
    if frame % 2 == 0:
        d.rectangle([cx-10*s, gy-28*s, cx-4*s, gy+2*s], fill=STONE_DK)
        d.rectangle([cx+4*s, gy-20*s, cx+10*s, gy-2*s], fill=STONE_DK)
    else:
        d.rectangle([cx-10*s, gy-20*s, cx-4*s, gy-2*s], fill=STONE_DK)
        d.rectangle([cx+4*s, gy-28*s, cx+10*s, gy+2*s], fill=STONE_DK)
    d.polygon([(cx-14*s, gy-58*s), (cx+14*s, gy-58*s), (cx+12*s, gy-24*s), (cx-12*s, gy-24*s)], fill=tunic, outline=INK)
    d.ellipse([cx-10*s, gy-82*s, cx+10*s, gy-60*s], fill=SKIN, outline=INK)
    if kind == "guerrero":
        d.rectangle([cx+16*s, gy-100*s, cx+20*s, gy-20*s], fill=STONE_DK)
        d.polygon([(cx+16*s, gy-100*s), (cx+32*s, gy-88*s), (cx+16*s, gy-84*s)], fill=(180, 180, 190, 255), outline=INK)
        d.ellipse([cx-8*s, gy-76*s, cx+8*s, gy-68*s], fill=STONE_DK)  # simple helmet band
    elif kind == "hondero":
        d.arc([cx+14*s, gy-70*s, cx+34*s, gy-46*s], 200, 20, fill=STONE_DK, width=3)
        d.ellipse([cx+28*s, gy-48*s, cx+36*s, gy-40*s], fill=STONE_DK)
    else:
        d.polygon([(cx-14*s, gy-80*s), (cx, gy-100*s), (cx+14*s, gy-80*s)], fill=GOLD, outline=INK)
        d.rectangle([cx-20*s, gy-110*s, cx-16*s, gy-20*s], fill=STONE_DK)
        d.ellipse([cx-26*s, gy-118*s, cx-10*s, gy-104*s], fill=GOLD, outline=INK)
    return downscale(im)


def projectile():
    im = new_rgba(24, 24)
    d = ImageDraw.Draw(im)
    d.ellipse([4, 4, 20, 20], fill=(130, 110, 90, 255), outline=STONE_DK)
    save(im, "fx_stone.png")


def main():
    for kind in ("guerrero", "hondero", "kuraka"):
        for i in range(4):
            save(figure(kind, i), f"{kind}_{i}.png")
    projectile()
    print("v0.9 art done")


if __name__ == "__main__":
    main()
