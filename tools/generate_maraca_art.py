#!/usr/bin/env python3
"""Draw the original cartoon maraca pickup and hand prop.

Matches the smooth, chunky arena sprites: thick outline, bright fill, and a
simple highlight. The maraca is deliberately unlike the gold gem and the blue
fire-rate badge so it reads on grass, mud, and sand.
"""

from __future__ import annotations

import os

from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
SPRITE_DIR = os.path.join(ROOT, "assets", "sprites")
SCALE = 4
OUT = 3  # bake at 3x so the maraca stays sharp at 4K, matching the other arena sprites


def _down(im: Image.Image, size) -> Image.Image:
    return im.resize(size, Image.Resampling.LANCZOS)


def make_maraca() -> Image.Image:
    size = 96
    im = Image.new("RGBA", (size * SCALE, size * SCALE), (0, 0, 0, 0))
    draw = ImageDraw.Draw(im)

    # Handle, tilted so the gourd sits up and to the right.
    handle = [
        (22 * SCALE, 80 * SCALE),
        (40 * SCALE, 88 * SCALE),
        (66 * SCALE, 42 * SCALE),
        (48 * SCALE, 34 * SCALE),
    ]
    draw.polygon(handle, fill=(92, 48, 28, 255))
    inner_handle = [
        (28 * SCALE, 78 * SCALE),
        (38 * SCALE, 82 * SCALE),
        (60 * SCALE, 44 * SCALE),
        (50 * SCALE, 40 * SCALE),
    ]
    draw.polygon(inner_handle, fill=(214, 142, 72, 255))

    # Gourd outline and body.
    gourd = (28 * SCALE, 4 * SCALE, 90 * SCALE, 64 * SCALE)
    draw.ellipse(gourd, fill=(92, 28, 64, 255))
    inner = (36 * SCALE, 12 * SCALE, 82 * SCALE, 56 * SCALE)
    draw.ellipse(inner, fill=(232, 64, 118, 255))

    # Painted bands so it reads as a party shaker, not a gem.
    band = Image.new("RGBA", im.size, (0, 0, 0, 0))
    bd = ImageDraw.Draw(band)
    bd.pieslice(inner, 200, 340, fill=(255, 206, 64, 255))
    bd.pieslice(inner, 20, 90, fill=(64, 196, 168, 255))
    im.alpha_composite(band)

    # Seed dots.
    for cx, cy, r in ((50, 30, 3.6), (64, 24, 3.0), (72, 36, 3.2), (58, 40, 2.8)):
        draw.ellipse(
            ((cx - r) * SCALE, (cy - r) * SCALE, (cx + r) * SCALE, (cy + r) * SCALE),
            fill=(255, 244, 210, 230),
        )

    highlight = Image.new("RGBA", im.size, (0, 0, 0, 0))
    hd = ImageDraw.Draw(highlight)
    hd.ellipse((42 * SCALE, 16 * SCALE, 64 * SCALE, 32 * SCALE), fill=(255, 255, 255, 80))
    im.alpha_composite(highlight)
    im = im.filter(ImageFilter.GaussianBlur(radius=0.6))
    return _down(im, (size * OUT, size * OUT))


def main() -> None:
    os.makedirs(SPRITE_DIR, exist_ok=True)
    path = os.path.join(SPRITE_DIR, "maraca.png")
    make_maraca().save(path)
    print("wrote", path)


if __name__ == "__main__":
    main()
