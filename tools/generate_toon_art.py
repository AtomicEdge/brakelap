#!/usr/bin/env python3
"""Bake original smooth cartoon arena art for Brakelap.

Kenney packs checked for this project did not include a calm, seam-free
top-down grass / mud / sand floor, a fire-rate badge, a readable shot, a
cartoon spawn puff, or lasting blood / oil splats that match Toon Characters.
Those pieces are drawn here.
The objective gem is Kenney's New Platformer Pack sprite and is not generated.
"""

from __future__ import annotations

import math
import os
import random
import sys

from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
FLOOR_DIR = os.path.join(ROOT, "assets", "floors")
SPRITE_DIR = os.path.join(ROOT, "assets", "sprites")
SPLAT_DIR = os.path.join(ROOT, "assets", "splats")

DESIGN_W, DESIGN_H = 1280, 720
# Bake floors at 4K so 1080p and 4K output stay sharp. Gameplay still treats them as 1280x720.
W, H = 3840, 2160
SCALE = 4  # draw large, then shrink so edges stay smooth
SPRITE_OUT = 3  # original cartoon sprites baked at 3x for 4K output


def _rng(seed: int) -> random.Random:
    return random.Random(seed)


def _floor_canvas() -> tuple[int, int]:
    return (DESIGN_W * SCALE, DESIGN_H * SCALE)


def _new(size, color):
    return Image.new("RGBA", size, color)


def _down(im: Image.Image, size) -> Image.Image:
    return im.resize(size, Image.Resampling.LANCZOS)


def _ellipse(draw, box, fill):
    draw.ellipse(box, fill=fill)


def _soft_blobs(base: Image.Image, rng: random.Random, color, count: int, radius) -> None:
    overlay = Image.new("RGBA", base.size, (0, 0, 0, 0))
    draw = ImageDraw.Draw(overlay)
    w, h = base.size
    for _ in range(count):
        cx = rng.randint(-40, w + 40)
        cy = rng.randint(-40, h + 40)
        rx = rng.randint(radius[0], radius[1])
        ry = rng.randint(radius[0], radius[1])
        alpha = rng.randint(16, 32)
        _ellipse(draw, (cx - rx, cy - ry, cx + rx, cy + ry), color + (alpha,))
    overlay = overlay.filter(ImageFilter.GaussianBlur(radius=22))
    base.alpha_composite(overlay)


def _tuft(draw, x, y, scale, color):
    # Short blades drawn large, then shrunk, so they stay soft and never look like pickups.
    for dx, lean, h, w in ((-4.5, -2.4, 10.0, 2.4), (0.0, 0.0, 13.0, 2.6), (4.6, 2.2, 9.0, 2.2)):
        x0 = x + dx * scale
        draw.polygon(
            [
                (x0 - w * scale, y),
                (x0 + lean * scale, y - h * scale),
                (x0 + w * scale, y),
            ],
            fill=color,
        )


def _flower(draw, x, y, scale, petal, center):
    r = 2.6 * scale
    for ang in range(0, 360, 72):
        rad = math.radians(ang)
        px = x + math.cos(rad) * r * 1.15
        py = y + math.sin(rad) * r * 1.15
        _ellipse(draw, (px - r, py - r, px + r, py + r), petal)
    cr = 1.6 * scale
    _ellipse(draw, (x - cr, y - cr, x + cr, y + cr), center)


def _stone(draw, x, y, rx, ry, fill, shade):
    _ellipse(draw, (x - rx, y - ry, x + rx, y + ry), fill)
    _ellipse(draw, (x - rx * 0.45, y - ry * 0.55, x + rx * 0.15, y - ry * 0.05), shade)


def make_grass() -> Image.Image:
    rng = _rng(17)
    # Darker muted olive so the green Player shirt and teal Zombie stay readable.
    cw, ch = _floor_canvas()
    base = _new((cw, ch), (92, 114, 74, 255))
    _soft_blobs(base, rng, (78, 100, 64), 30, (80, 180))
    _soft_blobs(base, rng, (108, 128, 86), 22, (70, 150))
    draw = ImageDraw.Draw(base)
    tuft = (74, 98, 60, 120)
    tuft_dark = (66, 88, 54, 110)
    for i in range(64):
        x = rng.randint(24, cw - 24)
        y = rng.randint(36, ch - 18)
        _tuft(draw, x, y, SCALE * rng.uniform(0.8, 1.1), tuft if i % 2 == 0 else tuft_dark)
    # Sparse pale flowers, never gold like the objective gem.
    petals = [(206, 198, 164, 150), (188, 164, 170, 140), (170, 188, 196, 135)]
    for i in range(12):
        x = rng.randint(40, cw - 40)
        y = rng.randint(52, ch - 30)
        _flower(draw, x, y, SCALE * 0.85, petals[i % 3], (220, 204, 118, 160))
    return _down(base, (W, H)).convert("RGB")


def make_mud() -> Image.Image:
    rng = _rng(29)
    cw, ch = _floor_canvas()
    base = _new((cw, ch), (122, 92, 70, 255))
    _soft_blobs(base, rng, (104, 76, 58), 26, (90, 180))
    _soft_blobs(base, rng, (138, 106, 80), 20, (80, 160))
    puddles = Image.new("RGBA", base.size, (0, 0, 0, 0))
    pd = ImageDraw.Draw(puddles)
    for _ in range(11):
        x = rng.randint(50, cw - 50)
        y = rng.randint(60, ch - 40)
        rx = rng.randint(34, 70) * SCALE // 2
        ry = int(rx * rng.uniform(0.45, 0.7))
        _ellipse(pd, (x - rx, y - ry, x + rx, y + ry), (86, 66, 52, 64))
        _ellipse(pd, (x - rx * 0.4, y - ry * 0.5, x + rx * 0.1, y), (156, 132, 108, 36))
    puddles = puddles.filter(ImageFilter.GaussianBlur(radius=10))
    base.alpha_composite(puddles)
    draw = ImageDraw.Draw(base)
    for i in range(26):
        x = rng.randint(24, cw - 24)
        y = rng.randint(36, ch - 20)
        rx = rng.uniform(7.0, 12.0) * SCALE * 0.55
        ry = rx * 0.62
        fill = (96, 86, 76, 150) if i % 2 == 0 else (140, 124, 108, 140)
        _stone(draw, x, y, rx, ry, fill, (168, 154, 136, 80))
    return _down(base, (W, H)).convert("RGB")


def make_sand() -> Image.Image:
    rng = _rng(43)
    cw, ch = _floor_canvas()
    base = _new((cw, ch), (206, 178, 128, 255))
    _soft_blobs(base, rng, (190, 160, 112), 24, (90, 180))
    _soft_blobs(base, rng, (220, 194, 146), 20, (80, 160))
    ripples = Image.new("RGBA", base.size, (0, 0, 0, 0))
    rd = ImageDraw.Draw(ripples)
    ripple = (184, 154, 108, 70)
    for _ in range(16):
        x = rng.randint(40, cw - 40)
        y = rng.randint(50, ch - 30)
        rw = rng.randint(40, 96) * SCALE // 2
        rh = rng.randint(8, 16) * SCALE // 2
        rd.arc((x - rw, y - rh, x + rw, y + rh), 200, 340, fill=ripple, width=max(3, SCALE))
    ripples = ripples.filter(ImageFilter.GaussianBlur(radius=1.4))
    base.alpha_composite(ripples)
    draw = ImageDraw.Draw(base)
    for i in range(24):
        x = rng.randint(24, cw - 24)
        y = rng.randint(36, ch - 20)
        rx = rng.uniform(5.5, 9.5) * SCALE * 0.5
        ry = rx * 0.62
        fill = (168, 140, 98, 140) if i % 2 == 0 else (186, 160, 118, 130)
        _stone(draw, x, y, rx, ry, fill, (214, 192, 150, 70))
    return _down(base, (W, H)).convert("RGB")


def _badge(size, fill, outline):
    im = _new((size * SCALE, size * SCALE), (0, 0, 0, 0))
    draw = ImageDraw.Draw(im)
    m = 6 * SCALE
    draw.ellipse((m, m, size * SCALE - m, size * SCALE - m), fill=outline)
    inset = 11 * SCALE
    draw.ellipse((inset, inset, size * SCALE - inset, size * SCALE - inset), fill=fill)
    hi = Image.new("RGBA", im.size, (0, 0, 0, 0))
    hd = ImageDraw.Draw(hi)
    hd.ellipse((inset + 10, inset + 8, size * SCALE - inset - 22, inset + 34), fill=(255, 255, 255, 70))
    im.alpha_composite(hi)
    return im, draw


def make_powerup() -> Image.Image:
    size = 96
    im, draw = _badge(size, (56, 168, 214, 255), (28, 52, 78, 255))
    bolt = [
        (50, 20),
        (32, 50),
        (46, 50),
        (38, 78),
        (66, 42),
        (50, 42),
        (60, 20),
    ]
    pts = [(x * SCALE, y * SCALE) for x, y in bolt]
    draw.polygon(pts, fill=(255, 236, 120, 255))
    draw.line(pts + [pts[0]], fill=(92, 64, 24, 255), width=2 * SCALE)
    return _down(im, (size * SPRITE_OUT, size * SPRITE_OUT))


def make_bullet() -> Image.Image:
    w, h = 48, 24
    im = _new((w * SCALE, h * SCALE), (0, 0, 0, 0))
    draw = ImageDraw.Draw(im)
    draw.rounded_rectangle((2 * SCALE, 2 * SCALE, (w - 2) * SCALE, (h - 2) * SCALE), radius=10 * SCALE, fill=(48, 36, 28, 255))
    draw.rounded_rectangle((5 * SCALE, 5 * SCALE, (w - 5) * SCALE, (h - 5) * SCALE), radius=8 * SCALE, fill=(255, 214, 84, 255))
    draw.ellipse((10 * SCALE, 7 * SCALE, 24 * SCALE, 15 * SCALE), fill=(255, 244, 190, 220))
    return _down(im, (w * SPRITE_OUT, h * SPRITE_OUT))


def make_spawn(frame: int) -> Image.Image:
    size = 128
    im = _new((size * SCALE, size * SCALE), (0, 0, 0, 0))
    draw = ImageDraw.Draw(im)
    cx = cy = size * SCALE / 2
    grow = 18 + frame * 14
    alpha = 210 - frame * 55
    r = grow * SCALE
    draw.ellipse((cx - r, cy - r * 0.72, cx + r, cy + r * 0.72), fill=(255, 246, 226, max(28, alpha // 3)))
    puff = (255, 250, 236, max(50, alpha))
    for ang, dist, pr in ((20, 0.62, 12), (140, 0.7, 11), (250, 0.58, 13), (310, 0.46, 9)):
        rad = math.radians(ang + frame * 14)
        px = cx + math.cos(rad) * dist * r
        py = cy + math.sin(rad) * dist * r * 0.8
        rr = (pr - frame * 1.4) * SCALE
        if rr > 2:
            draw.ellipse((px - rr, py - rr, px + rr, py + rr), fill=puff)
    im = im.filter(ImageFilter.GaussianBlur(radius=1.6))
    return _down(im, (size * SPRITE_OUT, size * SPRITE_OUT))


def _splat_palette(kind: str) -> dict:
    if kind == "green":
        # Bright toxic green with a dark rim so it stays readable on olive grass.
        return {
            "outline": (18, 72, 28, 255),
            "fill": (78, 206, 58, 255),
            "shade": (46, 150, 42, 255),
            "highlight": (186, 236, 108, 200),
            "sheen": None,
        }
    if kind == "oil":
        # Near-black with a cool sheen. Not brown, so it cannot read as mud.
        return {
            "outline": (6, 8, 12, 255),
            "fill": (14, 16, 22, 255),
            "shade": (8, 9, 13, 255),
            "highlight": (92, 118, 148, 170),
            "sheen": (64, 92, 128, 150),
        }
    # Player blood: chunky cartoon red.
    return {
        "outline": (112, 22, 30, 255),
        "fill": (198, 44, 50, 255),
        "shade": (156, 28, 36, 255),
        "highlight": (236, 104, 96, 190),
        "sheen": None,
    }


def _blob(draw: ImageDraw.ImageDraw, cx: float, cy: float, rx: float, ry: float, fill) -> None:
    draw.ellipse((cx - rx, cy - ry, cx + rx, cy + ry), fill=fill)


def _streak(draw: ImageDraw.ImageDraw, cx: float, cy: float, ang: float, length: float, width: float, fill) -> None:
    dx = math.cos(ang)
    dy = math.sin(ang) * 0.90
    span = math.hypot(dx, dy)
    dx /= span
    dy /= span
    px = -dy
    py = dx
    left = []
    right = []
    steps = 14
    for i in range(steps):
        t = i / float(steps - 1)
        radius = width * (1.0 - t * 0.72)
        x = cx + dx * length * t
        y = cy + dy * length * t
        left.append((x + px * radius, y + py * radius))
        right.append((x - px * radius, y - py * radius))
    draw.polygon(left + right[::-1], fill=fill)
    _blob(draw, cx, cy, width, width * 0.82, fill)
    tip_x = cx + dx * length
    tip_y = cy + dy * length
    tip_r = width * 0.30
    _blob(draw, tip_x, tip_y, tip_r, tip_r * 0.82, fill)


def make_death_pool(variant: int) -> Image.Image:
    # Larger canvas than the hit splats so the wide pool and far droplets stay sharp at 4K.
    size = 1024
    rng = _rng(2400 + variant * 53)
    pal = _splat_palette("red")
    im = _new((size * SCALE, size * SCALE), (0, 0, 0, 0))
    draw = ImageDraw.Draw(im)
    cx = cy = size * SCALE / 2.0
    body = 0.30 * size * SCALE
    outline_pad = 8.0 * SCALE

    lobes = []
    for i in range(11):
        ang = (i / 11.0) * math.tau + rng.uniform(-0.34, 0.34) + variant * 0.41
        dist = body * rng.uniform(0.10, 0.62)
        rx = body * rng.uniform(0.34, 0.78)
        ry = rx * rng.uniform(0.58, 1.02)
        lobes.append((ang, dist, rx, ry))

    splashes = []
    for i in range(8):
        ang = (i / 8.0) * math.tau + rng.uniform(-0.22, 0.22) + variant * 0.27
        length = body * rng.uniform(1.22, 1.62)
        width = body * rng.uniform(0.16, 0.28)
        splashes.append((ang, length, width))

    drops = []
    for i in range(28):
        ang = rng.uniform(0.0, math.tau)
        dist = body * rng.uniform(1.26, 1.58)
        rr = body * rng.uniform(0.045, 0.12)
        drops.append((ang, dist, rr))

    def _paint(pad: float, fill) -> None:
        _blob(draw, cx, cy, body * 0.78 + pad, body * 0.66 + pad, fill)
        for ang, dist, rx, ry in lobes:
            px = cx + math.cos(ang) * dist
            py = cy + math.sin(ang) * dist * 0.88
            _blob(draw, px, py, rx + pad, ry + pad, fill)
        for ang, length, width in splashes:
            _streak(draw, cx, cy, ang, length, width + pad, fill)
            tip_x = cx + math.cos(ang) * length
            tip_y = cy + math.sin(ang) * length * 0.90
            _blob(draw, tip_x, tip_y, width * 0.55 + pad, width * 0.42 + pad, fill)
        for ang, dist, rr in drops:
            px = cx + math.cos(ang) * dist
            py = cy + math.sin(ang) * dist * 0.90
            _blob(draw, px, py, rr + pad * 0.55, rr * 0.84 + pad * 0.55, fill)

    _paint(outline_pad, pal["outline"])
    _paint(0.0, pal["fill"])
    _blob(draw, cx - body * 0.10, cy + body * 0.08, body * 0.42, body * 0.32, pal["shade"])

    hi = Image.new("RGBA", im.size, (0, 0, 0, 0))
    hd = ImageDraw.Draw(hi)
    _blob(hd, cx - body * 0.24, cy - body * 0.22, body * 0.30, body * 0.16, pal["highlight"])
    im.alpha_composite(hi)
    im = im.filter(ImageFilter.GaussianBlur(radius=1.45))
    return _down(im, (size * SPRITE_OUT, size * SPRITE_OUT))


def make_splat(kind: str, variant: int, death: bool = False) -> Image.Image:
    size = 512 if death else 256
    rng = _rng(1100 + variant * 37 + (80 if death else 0) + (0 if kind == "red" else 17 if kind == "green" else 41))
    pal = _splat_palette(kind)
    im = _new((size * SCALE, size * SCALE), (0, 0, 0, 0))
    draw = ImageDraw.Draw(im)
    cx = cy = size * SCALE / 2.0
    body = (0.30 if death else 0.26) * size * SCALE
    outline_pad = 7.0 * SCALE

    lobes = 7 if death else 5
    offsets = []
    for i in range(lobes):
        ang = (i / float(lobes)) * math.tau + rng.uniform(-0.28, 0.28) + variant * 0.35
        dist = body * rng.uniform(0.08, 0.42 if death else 0.34)
        rx = body * rng.uniform(0.42, 0.78 if death else 0.70)
        ry = rx * rng.uniform(0.62, 0.96)
        offsets.append((ang, dist, rx, ry))

    def _paint(pad: float, fill) -> None:
        _blob(draw, cx, cy, body * 0.72 + pad, body * 0.62 + pad, fill)
        for ang, dist, rx, ry in offsets:
            px = cx + math.cos(ang) * dist
            py = cy + math.sin(ang) * dist * 0.86
            _blob(draw, px, py, rx + pad, ry + pad, fill)

    _paint(outline_pad, pal["outline"])
    _paint(0.0, pal["fill"])
    _blob(draw, cx - body * 0.08, cy + body * 0.06, body * 0.38, body * 0.30, pal["shade"])

    drops = 9 if death else 5
    for i in range(drops):
        ang = rng.uniform(0.0, math.tau)
        dist = body * rng.uniform(0.78, 1.28 if death else 1.12)
        rr = body * rng.uniform(0.07, 0.16 if death else 0.13)
        px = cx + math.cos(ang) * dist
        py = cy + math.sin(ang) * dist * 0.88
        _blob(draw, px, py, rr + outline_pad * 0.55, rr * 0.86 + outline_pad * 0.55, pal["outline"])
        _blob(draw, px, py, rr, rr * 0.86, pal["fill"])

    hi = Image.new("RGBA", im.size, (0, 0, 0, 0))
    hd = ImageDraw.Draw(hi)
    _blob(hd, cx - body * 0.22, cy - body * 0.20, body * 0.28, body * 0.16, pal["highlight"])
    if pal["sheen"] is not None:
        # Cool streak so oil reads as wet metal fluid rather than a mud puddle.
        sx = cx + body * 0.10
        sy = cy - body * 0.04
        hd.ellipse((sx - body * 0.34, sy - body * 0.08, sx + body * 0.30, sy + body * 0.07), fill=pal["sheen"])
        hd.ellipse((sx - body * 0.12, sy - body * 0.18, sx + body * 0.18, sy - body * 0.04), fill=pal["highlight"])
    im.alpha_composite(hi)
    im = im.filter(ImageFilter.GaussianBlur(radius=1.35))
    return _down(im, (size * SPRITE_OUT, size * SPRITE_OUT))


def make_droplet(kind: str) -> Image.Image:
    size = 48
    pal = _splat_palette(kind)
    im = _new((size * SCALE, size * SCALE), (0, 0, 0, 0))
    draw = ImageDraw.Draw(im)
    cx = cy = size * SCALE / 2.0
    r = 11.0 * SCALE
    _blob(draw, cx, cy, r + 3.2 * SCALE, r * 0.92 + 3.2 * SCALE, pal["outline"])
    _blob(draw, cx, cy, r, r * 0.92, pal["fill"])
    _blob(draw, cx - r * 0.28, cy - r * 0.30, r * 0.34, r * 0.22, pal["highlight"])
    im = im.filter(ImageFilter.GaussianBlur(radius=1.1))
    return _down(im, (size * SPRITE_OUT, size * SPRITE_OUT))


def main() -> None:
    os.makedirs(FLOOR_DIR, exist_ok=True)
    os.makedirs(SPRITE_DIR, exist_ok=True)
    os.makedirs(SPLAT_DIR, exist_ok=True)
    make_grass().save(os.path.join(FLOOR_DIR, "grass.png"))
    make_mud().save(os.path.join(FLOOR_DIR, "mud.png"))
    make_sand().save(os.path.join(FLOOR_DIR, "sand.png"))
    make_powerup().save(os.path.join(SPRITE_DIR, "powerup.png"))
    make_bullet().save(os.path.join(SPRITE_DIR, "bullet.png"))
    for i in range(3):
        make_spawn(i).save(os.path.join(SPRITE_DIR, "spawn_%d.png" % i))
    for kind in ("red", "green", "oil"):
        for variant in range(4):
            make_splat(kind, variant, False).save(os.path.join(SPLAT_DIR, "splat_%s_%d.png" % (kind, variant)))
        make_droplet(kind).save(os.path.join(SPLAT_DIR, "droplet_%s.png" % kind))
    for variant in range(3):
        make_death_pool(variant).save(os.path.join(SPLAT_DIR, "splat_red_death_%d.png" % variant))
    print("wrote floors, original arena sprites, and ground splats")


def write_death_pools() -> None:
    os.makedirs(SPLAT_DIR, exist_ok=True)
    for variant in range(3):
        make_death_pool(variant).save(os.path.join(SPLAT_DIR, "splat_red_death_%d.png" % variant))
    print("wrote death pools")


if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] == "--death-only":
        write_death_pools()
    else:
        main()
