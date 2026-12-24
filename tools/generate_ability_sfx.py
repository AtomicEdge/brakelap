#!/usr/bin/env python3
"""Bake original short ability sounds for Brakelap.

These WAV files are original tones made for this project: a ready chime for
the ultimate pop-up, plus freeze, flame, lightning, and horde cues.
"""

from __future__ import annotations

import math
import os
import struct
import wave

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT_DIR = os.path.join(ROOT, "assets", "sfx")
RATE = 22050


def _write(path: str, samples: list[float]) -> None:
    os.makedirs(OUT_DIR, exist_ok=True)
    with wave.open(path, "w") as wav:
        wav.setnchannels(1)
        wav.setsampwidth(2)
        wav.setframerate(RATE)
        frames = bytearray()
        for sample in samples:
            clipped = max(-1.0, min(1.0, sample))
            frames += struct.pack("<h", int(clipped * 30000))
        wav.writeframes(frames)


def _env(i: int, n: int, attack: float = 0.02, release: float = 0.2) -> float:
    t = i / max(n - 1, 1)
    a = min(1.0, t / attack) if attack > 0.0 else 1.0
    r = min(1.0, (1.0 - t) / release) if release > 0.0 else 1.0
    return a * r


def ready_chime() -> list[float]:
    n = int(RATE * 0.28)
    out = []
    for i in range(n):
        t = i / RATE
        tone = 0.45 * math.sin(2 * math.pi * 660 * t) + 0.28 * math.sin(2 * math.pi * 990 * t)
        out.append(tone * _env(i, n, 0.01, 0.45))
    return out


def freeze_sound() -> list[float]:
    n = int(RATE * 0.32)
    out = []
    for i in range(n):
        t = i / RATE
        freq = 920 - 380 * (i / n)
        tone = 0.38 * math.sin(2 * math.pi * freq * t)
        sparkle = 0.16 * math.sin(2 * math.pi * 1840 * t) * (1.0 if i % 17 < 8 else 0.2)
        out.append((tone + sparkle) * _env(i, n, 0.005, 0.4))
    return out


def flame_sound() -> list[float]:
    n = int(RATE * 0.36)
    out = []
    noise = 0.0
    for i in range(n):
        t = i / RATE
        noise = noise * 0.72 + (((i * 1103515245 + 12345) >> 16) % 1000 / 500.0 - 1.0) * 0.28
        rumble = 0.22 * math.sin(2 * math.pi * 90 * t)
        out.append((noise * 0.55 + rumble) * _env(i, n, 0.02, 0.35))
    return out


def lightning_sound() -> list[float]:
    n = int(RATE * 0.30)
    out = []
    for i in range(n):
        t = i / RATE
        crack = 0.0
        if i % 90 < 8:
            crack = 0.7 * (1.0 if (i // 3) % 2 == 0 else -1.0)
        buzz = 0.22 * math.sin(2 * math.pi * 1400 * t)
        out.append((crack + buzz) * _env(i, n, 0.002, 0.5))
    return out


def horde_sound() -> list[float]:
    n = int(RATE * 0.40)
    out = []
    for i in range(n):
        t = i / RATE
        moan = 0.34 * math.sin(2 * math.pi * (140 + 18 * math.sin(2 * math.pi * 3 * t)) * t)
        thud = 0.28 * math.sin(2 * math.pi * 70 * t) if i < RATE * 0.08 else 0.0
        out.append((moan + thud) * _env(i, n, 0.02, 0.4))
    return out


def main() -> None:
    _write(os.path.join(OUT_DIR, "ultimate_ready.wav"), ready_chime())
    _write(os.path.join(OUT_DIR, "ability_freeze.wav"), freeze_sound())
    _write(os.path.join(OUT_DIR, "ability_flame.wav"), flame_sound())
    _write(os.path.join(OUT_DIR, "ability_lightning.wav"), lightning_sound())
    _write(os.path.join(OUT_DIR, "ability_horde.wav"), horde_sound())
    print("wrote ability sounds to", OUT_DIR)


if __name__ == "__main__":
    main()
