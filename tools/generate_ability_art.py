#!/usr/bin/env python3
"""Bake original cartoon ability art for Brakelap.

Ice, flames, lightning sparks, warning marks, and D-pad ability icons are
original smooth, chunky drawings made for this project. They are baked at 3x
so they stay readable at 4K. Character poses are not generated here.
"""

from __future__ import annotations

import math
import os

from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT_DIR = os.path.join(ROOT, "assets", "abilities")
SCALE = 3


def _new(size: int) -> Image.Image:
    return Image.new("RGBA", (size * SCALE, size * SCALE), (0, 0, 0, 0))


def _down(im: Image.Image, size: int) -> Image.Image:
    return im.resize((size, size), Image.Resampling.LANCZOS)


def _ellipse(draw: ImageDraw.ImageDraw, box, fill) -> None:
    draw.ellipse(box, fill=fill)


def make_icon_freeze() -> Image.Image:
    size = 96
    im = _new(size)
    draw = ImageDraw.Draw(im)
    cx = cy = size * SCALE / 2
    # Chunky six-arm snowflake, readable on grass, mud, and sand.
    arm = 34 * SCALE
    width = 7 * SCALE
    for i in range(6):
        ang = math.radians(i * 60 - 90)
        x2 = cx + math.cos(ang) * arm
        y2 = cy + math.sin(ang) * arm
        draw.line((cx, cy, x2, y2), fill=(28, 78, 128, 255), width=width + 4 * SCALE)
        draw.line((cx, cy, x2, y2), fill=(168, 226, 255, 255), width=width)
        for side in (-1, 1):
            bang = ang + side * math.radians(38)
            bx = cx + math.cos(ang) * arm * 0.62
            by = cy + math.sin(ang) * arm * 0.62
            draw.line(
                (bx, by, bx + math.cos(bang) * 12 * SCALE, by + math.sin(bang) * 12 * SCALE),
                fill=(214, 244, 255, 255),
                width=4 * SCALE,
            )
    _ellipse(draw, (cx - 9 * SCALE, cy - 9 * SCALE, cx + 9 * SCALE, cy + 9 * SCALE), (236, 250, 255, 255))
    return _down(im, size)


def make_icon_flame() -> Image.Image:
    size = 96
    im = _new(size)
    draw = ImageDraw.Draw(im)
    s = SCALE
    outer = [(48, 10), (70, 38), (78, 62), (64, 84), (32, 84), (18, 62), (28, 36)]
    inner = [(48, 28), (60, 48), (62, 66), (48, 76), (34, 66), (36, 48)]
    core = [(48, 44), (55, 58), (48, 70), (41, 58)]
    draw.polygon([(x * s, y * s) for x, y in outer], fill=(92, 28, 18, 255))
    draw.polygon([(x * s, y * s) for x, y in [(48, 16), (66, 40), (72, 60), (60, 80), (36, 80), (24, 60), (32, 40)]], fill=(232, 86, 32, 255))
    draw.polygon([(x * s, y * s) for x, y in inner], fill=(255, 176, 48, 255))
    draw.polygon([(x * s, y * s) for x, y in core], fill=(255, 236, 150, 255))
    return _down(im, size)


def make_icon_lightning() -> Image.Image:
    size = 96
    im = _new(size)
    draw = ImageDraw.Draw(im)
    s = SCALE
    bolt = [(54, 8), (28, 50), (46, 50), (38, 88), (72, 40), (52, 40), (64, 8)]
    outline = [(x * s, y * s) for x, y in bolt]
    draw.line(outline + [outline[0]], fill=(72, 48, 12, 255), width=6 * s)
    draw.polygon(outline, fill=(255, 220, 64, 255))
    shine = [(50, 18), (38, 46), (48, 46), (44, 62)]
    draw.polygon([(x * s, y * s) for x, y in shine], fill=(255, 246, 190, 230))
    return _down(im, size)


def make_icon_horde() -> Image.Image:
    size = 96
    im = _new(size)
    draw = ImageDraw.Draw(im)
    s = SCALE
    # Three chunky cartoon skulls, not character art.
    for cx, cy, r, fill in (
        (30, 58, 16, (86, 150, 92, 255)),
        (66, 58, 16, (86, 150, 92, 255)),
        (48, 40, 20, (118, 186, 108, 255)),
    ):
        _ellipse(draw, ((cx - r) * s, (cy - r) * s, (cx + r) * s, (cy + r + 4) * s), (28, 48, 32, 255))
        _ellipse(draw, ((cx - r + 2) * s, (cy - r + 2) * s, (cx + r - 2) * s, (cy + r) * s), fill)
        _ellipse(draw, ((cx - 8) * s, (cy - 4) * s, (cx - 2) * s, (cy + 3) * s), (28, 36, 30, 255))
        _ellipse(draw, ((cx + 2) * s, (cy - 4) * s, (cx + 8) * s, (cy + 3) * s), (28, 36, 30, 255))
        draw.polygon(
            [((cx - 3) * s, (cy + 6) * s), ((cx + 3) * s, (cy + 6) * s), (cx * s, (cy + 12) * s)],
            fill=(28, 36, 30, 255),
        )
    return _down(im, size)


def make_flame_blob() -> Image.Image:
    size = 384
    im = _new(size)
    draw = ImageDraw.Draw(im)
    cx = cy = size * SCALE / 2
    # Soft outer heat, then a chunky orange body that reads on every floor.
    for radius, color in (
        (178, (120, 28, 12, 70)),
        (162, (196, 52, 18, 150)),
        (142, (232, 92, 24, 210)),
        (112, (255, 156, 36, 230)),
        (72, (255, 214, 84, 235)),
        (36, (255, 244, 180, 240)),
    ):
        r = radius * SCALE
        _ellipse(draw, (cx - r, cy - r * 0.92, cx + r, cy + r * 0.92), color)
    # A few cartoon flame tongues around the rim.
    tongues = Image.new("RGBA", im.size, (0, 0, 0, 0))
    td = ImageDraw.Draw(tongues)
    for i, ang in enumerate(range(0, 360, 30)):
        rad = math.radians(ang)
        dist = (128 + (i % 3) * 8) * SCALE
        px = cx + math.cos(rad) * dist
        py = cy + math.sin(rad) * dist * 0.9
        rw = (22 + (i % 2) * 6) * SCALE
        rh = (34 + (i % 3) * 5) * SCALE
        td.ellipse((px - rw, py - rh, px + rw, py + rh * 0.4), fill=(255, 120, 32, 200))
        td.ellipse((px - rw * 0.45, py - rh * 0.7, px + rw * 0.45, py), fill=(255, 214, 90, 210))
    im.alpha_composite(tongues)
    im = im.filter(ImageFilter.GaussianBlur(radius=1.2))
    return _down(im, size)


def make_warning_ring() -> Image.Image:
    size = 384
    im = _new(size)
    draw = ImageDraw.Draw(im)
    cx = cy = size * SCALE / 2
    outer = 176 * SCALE
    inner = 148 * SCALE
    draw.ellipse((cx - outer, cy - outer, cx + outer, cy + outer), fill=(255, 214, 64, 230))
    draw.ellipse((cx - inner, cy - inner, cx + inner, cy + inner), fill=(0, 0, 0, 0))
    # Dark rim so the ring stays readable on sand.
    ring = Image.new("RGBA", im.size, (0, 0, 0, 0))
    rd = ImageDraw.Draw(ring)
    rd.ellipse((cx - outer - 6 * SCALE, cy - outer - 6 * SCALE, cx + outer + 6 * SCALE, cy + outer + 6 * SCALE), outline=(72, 36, 8, 220), width=8 * SCALE)
    im.alpha_composite(ring)
    # Cross ticks
    tick = 18 * SCALE
    for ang in (0, 90, 180, 270):
        rad = math.radians(ang)
        x = cx + math.cos(rad) * 162 * SCALE
        y = cy + math.sin(rad) * 162 * SCALE
        draw.ellipse((x - tick * 0.35, y - tick * 0.35, x + tick * 0.35, y + tick * 0.35), fill=(255, 244, 180, 255))
    return _down(im, size)


def make_ice_overlay() -> Image.Image:
    size = 160
    im = _new(size)
    draw = ImageDraw.Draw(im)
    s = SCALE
    # Crystal shards drawn over the supplied Champion pose, never replacing it.
    shards = [
        [(28, 70), (48, 18), (62, 74)],
        [(70, 86), (92, 22), (108, 90)],
        [(108, 78), (132, 30), (142, 86)],
        [(40, 120), (58, 78), (74, 128)],
        [(96, 128), (118, 84), (136, 132)],
    ]
    for pts in shards:
        outline = [((x + 1) * s, (y + 1) * s) for x, y in pts]
        draw.polygon(outline, fill=(24, 70, 120, 180))
        draw.polygon([(x * s, y * s) for x, y in pts], fill=(176, 230, 255, 200))
        hx, hy = pts[1]
        draw.polygon(
            [((hx - 4) * s, (hy + 16) * s), (hx * s, hy * s), ((hx + 5) * s, (hy + 18) * s)],
            fill=(236, 250, 255, 220),
        )
    return _down(im, size)


def make_spark() -> Image.Image:
    size = 64
    im = _new(size)
    draw = ImageDraw.Draw(im)
    s = SCALE
    cx = cy = size * s / 2
    draw.polygon(
        [
            (cx, 4 * s),
            (cx + 7 * s, cy - 6 * s),
            (60 * s, cy),
            (cx + 7 * s, cy + 6 * s),
            (cx, 60 * s),
            (cx - 7 * s, cy + 6 * s),
            (4 * s, cy),
            (cx - 7 * s, cy - 6 * s),
        ],
        fill=(255, 236, 120, 255),
    )
    draw.ellipse((cx - 8 * s, cy - 8 * s, cx + 8 * s, cy + 8 * s), fill=(255, 252, 230, 255))
    return _down(im, size)


def main() -> None:
    os.makedirs(OUT_DIR, exist_ok=True)
    make_icon_freeze().save(os.path.join(OUT_DIR, "icon_freeze.png"))
    make_icon_flame().save(os.path.join(OUT_DIR, "icon_flame.png"))
    make_icon_lightning().save(os.path.join(OUT_DIR, "icon_lightning.png"))
    make_icon_horde().save(os.path.join(OUT_DIR, "icon_horde.png"))
    make_flame_blob().save(os.path.join(OUT_DIR, "flame_blob.png"))
    make_warning_ring().save(os.path.join(OUT_DIR, "warning_ring.png"))
    make_ice_overlay().save(os.path.join(OUT_DIR, "ice_overlay.png"))
    make_spark().save(os.path.join(OUT_DIR, "spark.png"))
    print("wrote ability art to", OUT_DIR)


if __name__ == "__main__":
    main()
