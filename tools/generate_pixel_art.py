#!/usr/bin/env python3
"""Generate arena floors from CC0 tiles and original matching pixel-art sprites."""

from __future__ import annotations

import random
from pathlib import Path

from PIL import Image

ROOT = Path("/agent/repos/brakelap")
FLOOR_SRC = ROOT / "assets/floors/source"
FLOOR_OUT = ROOT / "assets/floors"
SPRITE_OUT = ROOT / "assets/sprites"

TILE = 16
ARENA = (1280, 720)
SCALE_NOTE = "1 art pixel = 1 floor pixel; Godot draws sprites at 2x nearest"

# Shared outline / shading palette, sampled to sit on grass, mud and sand.
OUT = (28, 22, 24, 255)
OUT2 = (52, 38, 36, 255)
SKIN = (232, 196, 148, 255)
SKIN_D = (188, 140, 100, 255)
TUNIC = (48, 156, 188, 255)
TUNIC_D = (28, 104, 140, 255)
HAIR = (72, 48, 36, 255)
GOB = (78, 168, 62, 255)
GOB_D = (40, 108, 42, 255)
GOB_L = (132, 204, 86, 255)
TANK = (176, 96, 52, 255)
TANK_D = (112, 56, 32, 255)
TANK_L = (212, 140, 78, 255)
GOLD = (244, 196, 52, 255)
GOLD_D = (184, 132, 28, 255)
GOLD_L = (255, 236, 140, 255)
POW = (56, 188, 228, 255)
POW_D = (28, 112, 168, 255)
POW_L = (180, 236, 255, 255)
SHOT = (255, 232, 96, 255)
SHOT_D = (196, 148, 32, 255)
WHITE = (255, 255, 255, 255)
SHADOW = (0, 0, 0, 70)


def tile_from(sheet: Image.Image, row: int, col: int) -> Image.Image:
    return sheet.crop((col * TILE, row * TILE, (col + 1) * TILE, (row + 1) * TILE)).convert("RGBA")


def darken(im: Image.Image, factor: float) -> Image.Image:
    px = im.load()
    out = im.copy()
    op = out.load()
    for y in range(im.size[1]):
        for x in range(im.size[0]):
            r, g, b, a = px[x, y]
            op[x, y] = (int(r * factor), int(g * factor), int(b * factor), a)
    return out


def stamp(dst: Image.Image, src: Image.Image, x: int, y: int) -> None:
    dst.alpha_composite(src, (x, y))


def put(im: Image.Image, x: int, y: int, color) -> None:
    if 0 <= x < im.size[0] and 0 <= y < im.size[1]:
        im.putpixel((x, y), color)


def fill_rect(im: Image.Image, x: int, y: int, w: int, h: int, color) -> None:
    for yy in range(y, y + h):
        for xx in range(x, x + w):
            put(im, xx, yy, color)


def outline_opaque(im: Image.Image, color=OUT) -> Image.Image:
    src = im.load()
    out = Image.new("RGBA", im.size, (0, 0, 0, 0))
    dst = out.load()
    w, h = im.size
    for y in range(h):
        for x in range(w):
            if src[x, y][3] == 0:
                continue
            for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                nx, ny = x + dx, y + dy
                if nx < 0 or ny < 0 or nx >= w or ny >= h or src[nx, ny][3] == 0:
                    dst[x, y] = color
                    break
            else:
                dst[x, y] = src[x, y]
    # second pass: keep interior pixels
    for y in range(h):
        for x in range(w):
            if src[x, y][3] and dst[x, y] != color:
                dst[x, y] = src[x, y]
            elif src[x, y][3] and dst[x, y] == color:
                # keep outline only on edge pixels
                edge = False
                for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                    nx, ny = x + dx, y + dy
                    if nx < 0 or ny < 0 or nx >= w or ny >= h or src[nx, ny][3] == 0:
                        edge = True
                        break
                dst[x, y] = color if edge else src[x, y]
    return out


def new_sprite(w: int, h: int) -> Image.Image:
    return Image.new("RGBA", (w, h), (0, 0, 0, 0))


def build_floors() -> None:
    grass_sheet = Image.open(FLOOR_SRC / "grassmud_compact.png")
    sand_sheet = Image.open(FLOOR_SRC / "demetrius_grass_sand.png")
    grass_a = darken(tile_from(grass_sheet, 0, 5), 0.78)
    grass_b = darken(tile_from(grass_sheet, 3, 5), 0.86)
    mud_a = darken(tile_from(grass_sheet, 1, 1), 0.92)
    mud_b = darken(tile_from(grass_sheet, 4, 1), 0.88)
    sand_a = darken(tile_from(sand_sheet, 4, 4), 0.90)
    sand_b = darken(tile_from(sand_sheet, 3, 2), 0.86)

    rng = random.Random(1280)

    def make_floor(name: str, base_a, base_b, decorate) -> None:
        floor = Image.new("RGBA", ARENA, (0, 0, 0, 255))
        cols, rows = ARENA[0] // TILE, ARENA[1] // TILE
        for row in range(rows):
            for col in range(cols):
                # Keep one seamless base tile so the field does not checkerboard.
                stamp(floor, base_a, col * TILE, row * TILE)
        decorate(floor, rng)
        floor.save(FLOOR_OUT / f"{name}.png")
        print("floor", name, floor.size)

    def grass_deco(floor: Image.Image, rng: random.Random) -> None:
        tuft = [
            (0, 2, (36, 112, 40, 255)),
            (1, 1, (56, 148, 48, 255)),
            (1, 2, (28, 88, 34, 255)),
            (2, 2, (48, 132, 44, 255)),
            (1, 3, (24, 72, 30, 255)),
        ]
        for _ in range(90):
            x = rng.randint(8, ARENA[0] - 12)
            y = rng.randint(90, ARENA[1] - 12)
            for dx, dy, col in tuft:
                put(floor, x + dx, y + dy, col)

    def mud_deco(floor: Image.Image, rng: random.Random) -> None:
        for _ in range(70):
            x = rng.randint(8, ARENA[0] - 12)
            y = rng.randint(90, ARENA[1] - 12)
            stone = (92, 78, 70, 255)
            hi = (132, 116, 104, 255)
            put(floor, x, y, OUT)
            put(floor, x + 1, y, stone)
            put(floor, x + 2, y, stone)
            put(floor, x, y + 1, stone)
            put(floor, x + 1, y + 1, hi)
            put(floor, x + 2, y + 1, stone)
            put(floor, x + 1, y + 2, OUT2)

    def sand_deco(floor: Image.Image, rng: random.Random) -> None:
        ripple = (214, 196, 112, 255)
        ripple_d = (188, 168, 88, 255)
        for _ in range(80):
            x = rng.randint(8, ARENA[0] - 16)
            y = rng.randint(90, ARENA[1] - 10)
            for i in range(6):
                put(floor, x + i, y, ripple if i % 2 == 0 else ripple_d)
            put(floor, x + 1, y + 1, ripple_d)
            put(floor, x + 4, y + 1, ripple)

    make_floor("grass", grass_a, grass_b, grass_deco)
    make_floor("mud", mud_a, mud_b, mud_deco)
    make_floor("sand", sand_a, sand_b, sand_deco)


def draw_player(facing: str, frame: int) -> Image.Image:
    """Small pixel stick-figure. 2px limbs keep a light interior after outlining."""
    im = new_sprite(16, 20)
    step = 1 if frame == 1 else 0
    # head
    fill_rect(im, 6, 1, 4, 4, SKIN)
    fill_rect(im, 6, 1, 4, 1, HAIR)
    # stick torso
    fill_rect(im, 7, 5, 2, 6, TUNIC)
    fill_rect(im, 7, 9, 2, 2, TUNIC_D)
    # legs, walk cycle
    if facing in ("down", "up"):
        fill_rect(im, 5, 11, 2, 6 - step, SKIN_D)
        fill_rect(im, 9, 11 + step, 2, 6 - step, SKIN)
    elif facing == "right":
        fill_rect(im, 6, 11, 2, 6, SKIN_D)
        fill_rect(im, 9, 11 + step, 2, 6 - step, SKIN)
    else:
        fill_rect(im, 5, 11 + step, 2, 6 - step, SKIN)
        fill_rect(im, 8, 11, 2, 6, SKIN_D)
    # arms and gun show aim
    if facing == "right":
        put(im, 9, 3, OUT)
        fill_rect(im, 9, 7, 3, 2, SKIN)
        fill_rect(im, 11, 7, 4, 2, SHOT)
        put(im, 14, 7, SHOT_D)
        fill_rect(im, 4, 7, 3, 2, SKIN_D)
    elif facing == "left":
        put(im, 6, 3, OUT)
        fill_rect(im, 4, 7, 3, 2, SKIN)
        fill_rect(im, 1, 7, 4, 2, SHOT)
        put(im, 1, 7, SHOT_D)
        fill_rect(im, 9, 7, 3, 2, SKIN_D)
    elif facing == "up":
        fill_rect(im, 4, 6, 2, 3, SKIN_D)
        fill_rect(im, 10, 6, 2, 3, SKIN)
        fill_rect(im, 7, 0, 2, 3, SHOT)
    else:
        put(im, 6, 3, OUT)
        put(im, 9, 3, OUT)
        fill_rect(im, 4, 7, 3, 2, SKIN_D)
        fill_rect(im, 9, 7, 3, 2, SKIN)
        fill_rect(im, 7, 11, 2, 4, SHOT)
    return outline_opaque(im)


def draw_goblin(frame: int, facing: str) -> Image.Image:
    im = new_sprite(16, 16)
    hop = 1 if frame == 1 else 0
    # hunched, small, pointed ears so it reads quick next to the tank
    fill_rect(im, 5, 6 - hop, 6, 5, GOB)
    fill_rect(im, 6, 9 - hop, 4, 2, GOB_D)
    fill_rect(im, 5, 3 - hop, 6, 4, GOB_L)
    fill_rect(im, 2, 2 - hop, 3, 3, GOB)
    fill_rect(im, 11, 2 - hop, 3, 3, GOB)
    put(im, 2, 2 - hop, GOB_L)
    put(im, 13, 2 - hop, GOB_L)
    # stride
    fill_rect(im, 4, 11, 2, 3 + hop, GOB_D)
    fill_rect(im, 10, 11 + hop, 2, 3, GOB_D)
    if facing == "right":
        put(im, 9, 5 - hop, OUT)
        fill_rect(im, 11, 7 - hop, 4, 2, GOB)
        put(im, 14, 7 - hop, GOB_D)
    elif facing == "left":
        put(im, 6, 5 - hop, OUT)
        fill_rect(im, 1, 7 - hop, 4, 2, GOB)
        put(im, 1, 7 - hop, GOB_D)
    elif facing == "up":
        fill_rect(im, 6, 2 - hop, 4, 2, GOB_D)
        put(im, 7, 1 - hop, OUT)
        put(im, 8, 1 - hop, OUT)
    else:
        put(im, 6, 5 - hop, OUT)
        put(im, 9, 5 - hop, OUT)
        fill_rect(im, 7, 8 - hop, 2, 3, GOB_D)
    return outline_opaque(im)


def draw_tank(frame: int, facing: str) -> Image.Image:
    im = new_sprite(32, 32)
    tread = 1 if frame == 1 else 0
    # treads
    fill_rect(im, 3, 8, 6, 18, TANK_D)
    fill_rect(im, 23, 8, 6, 18, TANK_D)
    for y in range(9, 25, 3):
        put(im, 4, y + tread, TANK_L)
        put(im, 26, y + (1 - tread), TANK_L)
    # hull
    fill_rect(im, 8, 7, 16, 18, TANK)
    fill_rect(im, 8, 20, 16, 5, TANK_D)
    fill_rect(im, 10, 9, 12, 4, TANK_L)
    # turret / barrel shows facing; the barrel is long enough to read at 2x
    fill_rect(im, 12, 12, 8, 8, TANK_D)
    fill_rect(im, 13, 13, 6, 6, TANK)
    if facing == "right":
        fill_rect(im, 20, 14, 10, 4, TANK_L)
        fill_rect(im, 28, 14, 3, 4, TANK_D)
    elif facing == "left":
        fill_rect(im, 2, 14, 10, 4, TANK_L)
        fill_rect(im, 1, 14, 3, 4, TANK_D)
    elif facing == "up":
        fill_rect(im, 14, 2, 4, 10, TANK_L)
        fill_rect(im, 14, 1, 4, 3, TANK_D)
    else:
        fill_rect(im, 14, 20, 4, 10, TANK_L)
        fill_rect(im, 14, 28, 4, 3, TANK_D)
    put(im, 14, 14, OUT)
    put(im, 17, 14, OUT)
    return outline_opaque(im)


def draw_objective(frame: int) -> Image.Image:
    im = new_sprite(16, 16)
    bob = 1 if frame == 1 else 0
    # diamond gem, large enough to read on sand
    pts = [
        (7, 1 + bob), (8, 1 + bob),
        (6, 2 + bob), (7, 2 + bob), (8, 2 + bob), (9, 2 + bob),
        (5, 3 + bob), (6, 3 + bob), (7, 3 + bob), (8, 3 + bob), (9, 3 + bob), (10, 3 + bob),
        (4, 4 + bob), (5, 4 + bob), (6, 4 + bob), (7, 4 + bob), (8, 4 + bob), (9, 4 + bob), (10, 4 + bob), (11, 4 + bob),
        (3, 5 + bob), (4, 5 + bob), (5, 5 + bob), (6, 5 + bob), (7, 5 + bob), (8, 5 + bob), (9, 5 + bob), (10, 5 + bob), (11, 5 + bob), (12, 5 + bob),
        (4, 6 + bob), (5, 6 + bob), (6, 6 + bob), (7, 6 + bob), (8, 6 + bob), (9, 6 + bob), (10, 6 + bob), (11, 6 + bob),
        (5, 7 + bob), (6, 7 + bob), (7, 7 + bob), (8, 7 + bob), (9, 7 + bob), (10, 7 + bob),
        (6, 8 + bob), (7, 8 + bob), (8, 8 + bob), (9, 8 + bob),
        (7, 9 + bob), (8, 9 + bob),
    ]
    for x, y in pts:
        put(im, x, y, GOLD)
    for x, y in [(7, 2 + bob), (8, 2 + bob), (7, 3 + bob), (8, 3 + bob)]:
        put(im, x, y, GOLD_L)
    for x, y in [(4, 6 + bob), (11, 6 + bob), (7, 9 + bob), (8, 9 + bob)]:
        put(im, x, y, GOLD_D)
    return outline_opaque(im)


def draw_powerup(frame: int) -> Image.Image:
    im = new_sprite(16, 16)
    bob = 1 if frame == 1 else 0
    fill_rect(im, 4, 2 + bob, 8, 12, POW)
    fill_rect(im, 5, 3 + bob, 6, 3, POW_L)
    fill_rect(im, 5, 11 + bob, 6, 2, POW_D)
    # bolt
    put(im, 8, 5 + bob, WHITE)
    put(im, 7, 6 + bob, WHITE)
    put(im, 8, 7 + bob, WHITE)
    put(im, 9, 7 + bob, WHITE)
    put(im, 7, 8 + bob, WHITE)
    put(im, 8, 9 + bob, WHITE)
    put(im, 7, 10 + bob, WHITE)
    return outline_opaque(im)


def draw_bullet() -> Image.Image:
    im = new_sprite(8, 8)
    # Bright bolt with a dark rim so it stays visible on sand.
    fill_rect(im, 1, 2, 6, 4, OUT)
    fill_rect(im, 2, 3, 4, 2, SHOT)
    fill_rect(im, 3, 3, 2, 2, WHITE)
    put(im, 2, 3, SHOT_D)
    return im


def draw_spawn(frame: int) -> Image.Image:
    # 32x32 so the burst still reads around the large tank.
    im = new_sprite(32, 32)
    radii = [8, 12, 15]
    fill = [SHOT, POW_L, WHITE][frame]
    r = radii[frame]
    cx, cy = 15, 15
    for y in range(32):
        for x in range(32):
            d = ((x - cx) ** 2 + (y - cy) ** 2) ** 0.5
            if r - 1.2 <= d <= r + 0.6:
                put(im, x, y, fill)
    return outline_opaque(im)


def save_sprites() -> None:
    SPRITE_OUT.mkdir(parents=True, exist_ok=True)
    for facing in ("down", "up", "left", "right"):
        for frame in (0, 1):
            draw_player(facing, frame).save(SPRITE_OUT / f"player_{facing}_{frame}.png")
    for frame in (0, 1):
        for facing in ("down", "up", "left", "right"):
            draw_goblin(frame, facing).save(SPRITE_OUT / f"goblin_{facing}_{frame}.png")
        for facing in ("down", "up", "left", "right"):
            draw_tank(frame, facing).save(SPRITE_OUT / f"tank_{facing}_{frame}.png")
        draw_objective(frame).save(SPRITE_OUT / f"objective_{frame}.png")
        draw_powerup(frame).save(SPRITE_OUT / f"powerup_{frame}.png")
    draw_bullet().save(SPRITE_OUT / "bullet.png")
    for frame in (0, 1, 2):
        draw_spawn(frame).save(SPRITE_OUT / f"spawn_{frame}.png")
    print("sprites written", len(list(SPRITE_OUT.glob('*.png'))))


if __name__ == "__main__":
    FLOOR_OUT.mkdir(parents=True, exist_ok=True)
    build_floors()
    save_sprites()
