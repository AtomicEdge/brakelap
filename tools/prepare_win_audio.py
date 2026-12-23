#!/usr/bin/env python3
"""Bake win-screen audio: thud, crowd cheer, and announcer lines.

Voice lines are generated offline with Kokoro-82M (Apache-2.0) and then
processed into arena-announcer takes. The game only ships the baked WAVs.
"""

from __future__ import annotations

import subprocess
from pathlib import Path

import numpy as np
import soundfile as sf

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets" / "audio"
VOICE_RAW = Path("/tmp/assets_dl/voice")
CHEER_SRC = Path("/tmp/assets_dl/crowd/foolboy_crowd_cheer.wav")
KENNEY = Path("/tmp/assets_dl/kenney_impact/Audio")
KOKORO_MODEL = Path("/tmp/assets_dl/kokoro/kokoro-v1.0.onnx")
KOKORO_VOICES = Path("/tmp/assets_dl/kokoro/voices-v1.0.bin")


def run(cmd: list[str]) -> None:
	subprocess.check_call(cmd)


def generate_raw_voices() -> None:
	VOICE_RAW.mkdir(parents=True, exist_ok=True)
	from kokoro_onnx import Kokoro

	kokoro = Kokoro(str(KOKORO_MODEL), str(KOKORO_VOICES))
	for line, tag in [("Champion wins!", "champion"), ("Overlord wins!", "overlord")]:
		samples, sr = kokoro.create(line, voice="am_fenrir", speed=1.10, lang="en-us")
		sf.write(VOICE_RAW / f"am_fenrir_{tag}.wav", samples, sr)


def bake_voice(src: Path, dest: Path, dark: bool) -> None:
	# Stadium announcer: presence, compression, short slap, then a darker
	# treatment for Overlord that stays intelligible.
	filters = [
		"highpass=f=80",
		"lowpass=f=9000",
		"equalizer=f=180:t=q:w=0.9:g=2.5",
		"equalizer=f=2800:t=q:w=1.1:g=3.5",
		"acompressor=threshold=-18dB:ratio=3.2:attack=8:release=80:makeup=4",
		"aecho=0.8:0.7:28:0.18",
	]
	if dark:
		filters = [
			"aresample=44100",
			"rubberband=pitch=0.92",
			"highpass=f=70",
			"lowpass=f=7800",
			"equalizer=f=140:t=q:w=0.8:g=3.5",
			"equalizer=f=2400:t=q:w=1.0:g=2.8",
			"acompressor=threshold=-18dB:ratio=3.4:attack=8:release=90:makeup=4",
			"aecho=0.8:0.72:34:0.2",
		]
	filters.append("loudnorm=I=-14:TP=-1.5:LRA=8")
	run(
		[
			"ffmpeg",
			"-y",
			"-i",
			str(src),
			"-af",
			",".join(filters),
			"-ar",
			"44100",
			"-ac",
			"1",
			str(dest),
		]
	)


def bake_cheer(dest: Path) -> None:
	# Swell in, stay under the voice, then fade out naturally.
	run(
		[
			"ffmpeg",
			"-y",
			"-i",
			str(CHEER_SRC),
			"-af",
			"highpass=f=120,lowpass=f=8000,afade=t=in:st=0:d=0.38,afade=t=out:st=3.15:d=1.3,volume=0.42,loudnorm=I=-20:TP=-3:LRA=9",
			"-ar",
			"44100",
			"-ac",
			"1",
			str(dest),
		]
	)


def bake_thud(dest: Path) -> None:
	soft = KENNEY / "impactSoft_heavy_002.ogg"
	wood = KENNEY / "impactWood_heavy_001.ogg"
	run(
		[
			"ffmpeg",
			"-y",
			"-i",
			str(soft),
			"-i",
			str(wood),
			"-filter_complex",
			"[0:a]volume=1.0,lowpass=f=4200[a0];[1:a]volume=0.72,adelay=12|12[a1];[a0][a1]amix=inputs=2:duration=longest:dropout_transition=0,acompressor=threshold=-16dB:ratio=3:attack=4:release=60:makeup=3,loudnorm=I=-13:TP=-1.5:LRA=7",
			"-ar",
			"44100",
			"-ac",
			"1",
			str(dest),
		]
	)


def report(path: Path) -> None:
	audio, sr = sf.read(path)
	if audio.ndim > 1:
		audio = audio.mean(axis=1)
	peak = float(np.max(np.abs(audio)))
	rms = float(np.sqrt(np.mean(audio * audio)))
	clip = int(np.sum(np.abs(audio) >= 0.999))
	print(f"{path.name:28} dur={len(audio)/sr:.3f}s peak={peak:.3f} rms={rms:.3f} clip_samples={clip}")


def main() -> None:
	OUT.mkdir(parents=True, exist_ok=True)
	if not (VOICE_RAW / "am_fenrir_champion.wav").exists():
		generate_raw_voices()
	bake_voice(VOICE_RAW / "am_fenrir_champion.wav", OUT / "champion_wins.wav", dark=False)
	bake_voice(VOICE_RAW / "am_fenrir_overlord.wav", OUT / "overlord_wins.wav", dark=True)
	bake_cheer(OUT / "crowd_cheer.wav")
	bake_thud(OUT / "token_thud.wav")
	for name in ["champion_wins.wav", "overlord_wins.wav", "crowd_cheer.wav", "token_thud.wav"]:
		report(OUT / name)


if __name__ == "__main__":
	main()
