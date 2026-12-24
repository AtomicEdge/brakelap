#!/usr/bin/env python3
"""Original maraca-party audio for Brakelap.

All clips are synthesized here. Nothing is sampled from a recording, and the
tune is an original fiesta phrase, not a traditional or copyrighted song.
"""

from __future__ import annotations

import math
import os
import wave

import numpy as np

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
AUDIO_DIR = os.path.join(ROOT, "assets", "audio")
SR = 44100
BPM = 120.0
BEAT = 60.0 / BPM


def midi(n: float) -> float:
    return 440.0 * (2.0 ** ((n - 69.0) / 12.0))


def env_adsr(n: int, attack: float, decay: float, sustain: float, release: float) -> np.ndarray:
    a = max(1, int(attack * SR))
    d = max(1, int(decay * SR))
    r = max(1, int(release * SR))
    s = max(0, n - a - d - r)
    parts = [
        np.linspace(0.0, 1.0, a, endpoint=False),
        np.linspace(1.0, sustain, d, endpoint=False),
        np.full(s, sustain),
        np.linspace(sustain, 0.0, r, endpoint=True),
    ]
    out = np.concatenate(parts)
    if out.size < n:
        out = np.pad(out, (0, n - out.size))
    return out[:n]


def tone(freq: float, dur: float, kind: str = "sine", vibrato: float = 0.0) -> np.ndarray:
    n = max(1, int(dur * SR))
    t = np.arange(n) / SR
    vib = 1.0 + vibrato * np.sin(2 * math.pi * 5.4 * t)
    phase = 2 * math.pi * freq * vib * t
    if kind == "trumpet":
        wave_ = (
            0.62 * np.sin(phase)
            + 0.22 * np.sin(2 * phase)
            + 0.10 * np.sin(3 * phase)
            + 0.06 * np.sin(4 * phase)
        )
        wave_ = np.tanh(wave_ * 1.35)
    elif kind == "bass":
        wave_ = 0.78 * np.sin(phase) + 0.18 * np.sin(2 * phase)
    elif kind == "guitar":
        wave_ = np.sin(phase) * np.exp(-t * 7.5)
        wave_ += 0.35 * np.sin(2 * phase) * np.exp(-t * 11.0)
        noise = (np.random.RandomState(int(freq * 10)).rand(n) * 2 - 1) * np.exp(-t * 28.0) * 0.12
        wave_ = wave_ + noise
    else:
        wave_ = np.sin(phase)
    return wave_.astype(np.float64)


def place(buf: np.ndarray, start: float, samples: np.ndarray, gain: float = 1.0) -> None:
    i = int(start * SR)
    if i >= buf.size:
        return
    chunk = samples[: max(0, buf.size - i)]
    buf[i : i + chunk.size] += chunk * gain


def maraca_hit(dur: float = 0.09, seed: int = 1) -> np.ndarray:
    n = int(dur * SR)
    rng = np.random.RandomState(seed)
    noise = rng.randn(n)
    # Bright shaker: high-passed noise with a fast decay.
    hp = np.diff(noise, prepend=noise[0])
    t = np.arange(n) / SR
    body = hp * np.exp(-t * 38.0)
    click = np.sin(2 * math.pi * 2400 * t) * np.exp(-t * 70.0) * 0.18
    return (body * 0.55 + click).astype(np.float64)


def kick(dur: float = 0.18) -> np.ndarray:
    n = int(dur * SR)
    t = np.arange(n) / SR
    freq = 92.0 * np.exp(-t * 14.0) + 42.0
    phase = 2 * math.pi * np.cumsum(freq) / SR
    return (np.sin(phase) * np.exp(-t * 10.0)).astype(np.float64)


def write_wav(path: str, samples: np.ndarray) -> None:
    peak = np.max(np.abs(samples)) + 1e-9
    # Leave headroom so the mix never clips.
    samples = samples / peak * 0.86
    pcm = np.clip(samples * 32767.0, -32767, 32767).astype(np.int16)
    with wave.open(path, "w") as wav:
        wav.setnchannels(1)
        wav.setsampwidth(2)
        wav.setframerate(SR)
        wav.writeframes(pcm.tobytes())
    print("wrote", path, "peak", float(np.max(np.abs(samples))), "seconds", samples.size / SR)


def make_shake_loop() -> np.ndarray:
    # Two bars of eighth-note shakes, loopable.
    dur = BEAT * 8
    buf = np.zeros(int(dur * SR) + 8)
    step = BEAT / 2.0
    t = 0.0
    i = 0
    while t < dur - 0.001:
        accent = 1.0 if i % 2 == 0 else 0.62
        place(buf, t, maraca_hit(0.08, seed=11 + i), accent)
        t += step
        i += 1
    fade = int(0.012 * SR)
    buf[:fade] *= np.linspace(0.0, 1.0, fade)
    buf[-fade:] *= np.linspace(1.0, 0.0, fade)
    return buf[: int(dur * SR)]


def make_fiesta() -> np.ndarray:
    # 5.0 seconds at 120 BPM = 10 beats. Last two beats are the flourish cue.
    duration = 5.0
    buf = np.zeros(int(duration * SR) + SR // 10)

    # Original bounce in G: G-B-D-E-D-B-A-G, then a rising tag. Not a folk quote.
    melody = [
        (0.00, 67, 0.42),
        (0.50, 71, 0.42),
        (1.00, 74, 0.42),
        (1.50, 76, 0.28),
        (1.75, 74, 0.22),
        (2.00, 71, 0.42),
        (2.50, 69, 0.42),
        (3.00, 67, 0.42),
        (3.50, 71, 0.22),
        (3.75, 74, 0.22),
        (4.00, 79, 0.36),  # flourish
        (4.40, 83, 0.28),
        (4.70, 86, 0.28),
    ]
    harmony = [
        (0.00, 62, 0.42),
        (0.50, 67, 0.42),
        (1.00, 71, 0.42),
        (1.50, 72, 0.42),
        (2.00, 67, 0.42),
        (2.50, 64, 0.42),
        (3.00, 62, 0.42),
        (3.50, 67, 0.42),
        (4.00, 74, 0.70),
    ]
    bassline = [
        (0.00, 43, 0.46),
        (0.50, 43, 0.46),
        (1.00, 38, 0.46),
        (1.50, 38, 0.46),
        (2.00, 43, 0.46),
        (2.50, 45, 0.46),
        (3.00, 43, 0.46),
        (3.50, 38, 0.46),
        (4.00, 43, 0.90),
    ]
    chords = [
        (0.00, [55, 59, 62]),
        (1.00, [50, 54, 57]),
        (2.00, [55, 59, 62]),
        (3.00, [52, 55, 59]),
        (4.00, [55, 59, 62, 67]),
    ]

    for start, note, dur in melody:
        samples = tone(midi(note), dur, "trumpet", vibrato=0.012)
        samples *= env_adsr(samples.size, 0.018, 0.06, 0.78, min(0.12, dur * 0.35))
        place(buf, start, samples, 0.34)

    for start, note, dur in harmony:
        samples = tone(midi(note), dur, "trumpet", vibrato=0.008)
        samples *= env_adsr(samples.size, 0.02, 0.07, 0.7, min(0.12, dur * 0.35))
        place(buf, start, samples, 0.18)

    for start, note, dur in bassline:
        samples = tone(midi(note), dur, "bass")
        samples *= env_adsr(samples.size, 0.01, 0.08, 0.7, 0.1)
        place(buf, start, samples, 0.38)

    for start, notes in chords:
        for j, note in enumerate(notes):
            samples = tone(midi(note), 0.42, "guitar")
            place(buf, start + j * 0.018, samples, 0.16)

    # Bouncy pulse and shaker locked to the same 120 BPM grid as the dance.
    t = 0.0
    i = 0
    while t < 4.95:
        if i % 2 == 0:
            place(buf, t, kick(), 0.42)
        place(buf, t, maraca_hit(0.07, seed=40 + i), 0.28 if i % 2 == 0 else 0.18)
        t += BEAT / 2.0
        i += 1

    # Quick clean fade on the flourish so the ending is a cue, not a hard cut.
    fade_start = int(4.72 * SR)
    fade = buf.size - fade_start
    if fade > 0:
        buf[fade_start:] *= np.linspace(1.0, 0.0, fade)
    return buf[: int(duration * SR)]


def make_surge() -> np.ndarray:
    duration = 1.35
    n = int(duration * SR)
    t = np.arange(n) / SR
    drone = 0.34 * np.sin(2 * math.pi * 55.0 * t)
    drone += 0.18 * np.sin(2 * math.pi * 82.4 * t)
    drone += 0.10 * np.sin(2 * math.pi * 110.0 * t + 0.4)
    sting_freq = 196.0 * np.exp(-t * 0.55)
    sting = 0.22 * np.sin(2 * math.pi * np.cumsum(sting_freq) / SR)
    noise = np.random.RandomState(7).randn(n) * np.exp(-t * 2.4) * 0.05
    env = env_adsr(n, 0.04, 0.18, 0.7, 0.42)
    return ((drone + sting + noise) * env).astype(np.float64)


def main() -> None:
    os.makedirs(AUDIO_DIR, exist_ok=True)
    write_wav(os.path.join(AUDIO_DIR, "maraca_shake.wav"), make_shake_loop())
    write_wav(os.path.join(AUDIO_DIR, "maraca_fiesta.wav"), make_fiesta())
    write_wav(os.path.join(AUDIO_DIR, "overlord_surge.wav"), make_surge())


if __name__ == "__main__":
    main()
