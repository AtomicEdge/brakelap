#!/usr/bin/env python3
"""Cut the approved Champion and Overlord logos and bake WINS tokens.

The source files are 1024x1024 JPEGs on a light grey field. This script:
- flood-fills the grey background from the edges
- keeps enclosed cream lettering and white/yellow eyes
- chokes the JPEG fringe and unmixes leftover grey
- adds WINS under the name in the same cream rounded lettering
- upscales with Real-ESRGAN anime so the tokens stay sharp at 4K
"""

from __future__ import annotations

import argparse
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
SOURCE_DIR = ROOT / "tools" / "logo_sources"
OUT_DIR = ROOT / "assets" / "logos"
FONT_PATH = ROOT / "tools" / "fonts" / "LilitaOne-Regular.ttf"
ESRGAN_WEIGHTS = Path("/tmp/assets_dl/realesrgan/RealESRGAN_x4plus_anime_6B.pth")

CREAM = (253, 234, 194)
CHAMPION_BANNER = (8, 118, 78)
CHAMPION_OUTLINE = (2, 48, 42)
OVERLORD_BANNER = (164, 27, 53)
OVERLORD_OUTLINE = (38, 22, 50)


def load_rgb(path: Path) -> np.ndarray:
	return np.array(Image.open(path).convert("RGB"))


def estimate_background(rgb: np.ndarray) -> np.ndarray:
	border = np.concatenate(
		[
			rgb[:16].reshape(-1, 3),
			rgb[-16:].reshape(-1, 3),
			rgb[:, :16].reshape(-1, 3),
			rgb[:, -16:].reshape(-1, 3),
		]
	)
	return np.median(border, axis=0).astype(np.float32)


def flood_background(rgb: np.ndarray, bg: np.ndarray, tolerance: float = 30.0) -> np.ndarray:
	dist = np.linalg.norm(rgb.astype(np.float32) - bg, axis=2)
	near = (dist < tolerance).astype(np.uint8)
	h, w = near.shape
	filled = near.copy()
	mask = np.zeros((h + 2, w + 2), np.uint8)
	for x in range(w):
		if filled[0, x] == 1:
			cv2.floodFill(filled, mask, (x, 0), 2)
		if filled[h - 1, x] == 1:
			cv2.floodFill(filled, mask, (x, h - 1), 2)
	for y in range(h):
		if filled[y, 0] == 1:
			cv2.floodFill(filled, mask, (0, y), 2)
		if filled[y, w - 1] == 1:
			cv2.floodFill(filled, mask, (w - 1, y), 2)
	return filled == 2


def cut_logo(rgb: np.ndarray) -> np.ndarray:
	bg = estimate_background(rgb)
	bg_mask = flood_background(rgb, bg)
	fg = (~bg_mask).astype(np.uint8) * 255
	kernel = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (3, 3))
	fg = cv2.morphologyEx(fg, cv2.MORPH_CLOSE, kernel, iterations=2)
	# Fill enclosed holes so cream letters and eyes stay solid.
	inv = cv2.bitwise_not(fg)
	h, w = fg.shape
	ff = inv.copy()
	mask = np.zeros((h + 2, w + 2), np.uint8)
	cv2.floodFill(ff, mask, (0, 0), 128)
	holes = (ff == 255)
	fg[holes] = 255

	# Choke the contaminated JPEG fringe, then rebuild a short soft edge.
	core = cv2.erode(fg, kernel, iterations=2)
	soft = cv2.GaussianBlur(core, (0, 0), 0.9)
	alpha = soft.astype(np.float32) / 255.0
	alpha[core == 0] = np.minimum(alpha[core == 0], 0.72)
	alpha[fg == 0] = 0.0
	alpha = np.clip(alpha, 0.0, 1.0)

	rgb_f = rgb.astype(np.float32)
	out = rgb_f.copy()
	edge = (alpha > 0.02) & (alpha < 0.98)
	a = np.clip(alpha, 1e-4, 1.0)[..., None]
	unmixed = (rgb_f - (1.0 - a) * bg) / a
	out[edge] = np.clip(unmixed[edge], 0, 255)

	# Pull leftover light fringe toward nearby interior colour.
	core_rgb = out.copy()
	core_rgb[core == 0] = 0
	weight = (core > 0).astype(np.float32)
	for c in range(3):
		blur_c = cv2.GaussianBlur(core_rgb[:, :, c] * weight, (0, 0), 1.6)
		blur_w = cv2.GaussianBlur(weight, (0, 0), 1.6)
		nearest = np.divide(blur_c, np.maximum(blur_w, 1e-4))
		fringe = edge & (np.linalg.norm(out - bg, axis=2) < 55)
		out[:, :, c][fringe] = nearest[fringe]

	# Kill remaining grey halo: edge pixels still close to the backdrop fade out.
	dist = np.linalg.norm(out - bg, axis=2)
	halo = (alpha > 0.0) & (alpha < 0.97) & (dist < 34.0)
	alpha[halo] *= np.clip((dist[halo] - 10.0) / 24.0, 0.0, 1.0)
	# Drop leftover pale fringe only on the outer edge, never inside cream letters or eyes.
	edge_band = cv2.dilate((alpha < 0.05).astype(np.uint8), np.ones((5, 5), np.uint8), iterations=1).astype(bool)
	pale = edge_band & (alpha > 0.0) & (dist < 42.0) & (out.mean(axis=2) > 110.0)
	alpha[pale] = 0.0
	alpha[alpha < 0.05] = 0.0

	# Gentle denoise on flat interior, without softening the outline.
	interior = (alpha > 0.98).astype(np.uint8)
	den = cv2.bilateralFilter(np.clip(out, 0, 255).astype(np.uint8), 5, 18, 5)
	out_u8 = np.clip(out, 0, 255).astype(np.uint8)
	out_u8[interior > 0] = den[interior > 0]

	rgba = np.dstack([out_u8, (alpha * 255.0 + 0.5).astype(np.uint8)])
	return rgba


def crop_to_content(rgba: np.ndarray, pad: int = 18) -> np.ndarray:
	alpha = rgba[:, :, 3]
	ys, xs = np.where(alpha > 8)
	x0 = max(int(xs.min()) - pad, 0)
	y0 = max(int(ys.min()) - pad, 0)
	x1 = min(int(xs.max()) + pad + 1, rgba.shape[1])
	y1 = min(int(ys.max()) + pad + 1, rgba.shape[0])
	return rgba[y0:y1, x0:x1]


def make_wins_token(logo: np.ndarray, banner: tuple[int, int, int], outline: tuple[int, int, int]) -> np.ndarray:
	h, w = logo.shape[:2]
	extra = int(round(h * 0.18))
	canvas = np.zeros((h + extra, w, 4), np.uint8)
	canvas[:h] = logo

	img = Image.fromarray(canvas, "RGBA")
	draw = ImageDraw.Draw(img)
	font_size = max(int(w * 0.15), 48)
	font = ImageFont.truetype(str(FONT_PATH), font_size)
	text = "WINS"
	stroke = max(font_size // 12, 5)
	bbox = draw.textbbox((0, 0), text, font=font, stroke_width=stroke)
	tw, th = bbox[2] - bbox[0], bbox[3] - bbox[1]
	cx = w // 2
	# A matching ribbon tucked under the shield tip so WINS belongs to the token.
	ribbon_top = h - int(h * 0.085)
	ribbon_bot = min(h + extra - 8, ribbon_top + int(h * 0.155))
	ribbon_left = int(w * 0.20)
	ribbon_right = w - ribbon_left
	outline_w = max(w // 85, 7)
	draw.rounded_rectangle(
		[ribbon_left, ribbon_top, ribbon_right, ribbon_bot],
		radius=int((ribbon_bot - ribbon_top) * 0.38),
		fill=outline + (255,),
	)
	inset = outline_w
	draw.rounded_rectangle(
		[ribbon_left + inset, ribbon_top + inset, ribbon_right - inset, ribbon_bot - inset],
		radius=int((ribbon_bot - ribbon_top) * 0.32),
		fill=banner + (255,),
	)
	tx = cx - tw // 2 - bbox[0]
	ty = (ribbon_top + ribbon_bot) // 2 - th // 2 - bbox[1]
	draw.text(
		(tx, ty),
		text,
		font=font,
		fill=CREAM + (255,),
		stroke_width=stroke,
		stroke_fill=outline + (255,),
	)
	return np.array(img)


def upscale_rgba(rgba: np.ndarray, upsampler) -> np.ndarray:
	rgb = rgba[:, :, :3]
	alpha = rgba[:, :, 3]
	if upsampler is None:
		scale = 4
		rgb_up = cv2.resize(rgb, (rgb.shape[1] * scale, rgb.shape[0] * scale), interpolation=cv2.INTER_LANCZOS4)
		alpha_up = cv2.resize(alpha, (alpha.shape[1] * scale, alpha.shape[0] * scale), interpolation=cv2.INTER_LANCZOS4)
	else:
		bgr = cv2.cvtColor(rgb, cv2.COLOR_RGB2BGR)
		out_bgr, _ = upsampler.enhance(bgr, outscale=4)
		rgb_up = cv2.cvtColor(out_bgr, cv2.COLOR_BGR2RGB)
		alpha_up = cv2.resize(alpha, (rgb_up.shape[1], rgb_up.shape[0]), interpolation=cv2.INTER_LANCZOS4)
	# Keep fully transparent pixels clean.
	alpha_up = np.where(alpha_up < 6, 0, alpha_up)
	rgb_up[alpha_up == 0] = 0
	return np.dstack([rgb_up, alpha_up])


def try_make_upsampler():
	if not ESRGAN_WEIGHTS.exists():
		print("Real-ESRGAN weights missing; falling back to Lanczos")
		return None
	try:
		from basicsr.archs.rrdbnet_arch import RRDBNet
		from realesrgan import RealESRGANer

		model = RRDBNet(num_in_ch=3, num_out_ch=3, num_feat=64, num_block=6, num_grow_ch=32, scale=4)
		return RealESRGANer(
			scale=4,
			model_path=str(ESRGAN_WEIGHTS),
			model=model,
			tile=200,
			tile_pad=10,
			pre_pad=0,
			half=False,
			device="cpu",
		)
	except Exception as exc:
		print("Real-ESRGAN unavailable (%s); falling back to Lanczos" % exc)
		return None


def save_png(path: Path, rgba: np.ndarray) -> None:
	path.parent.mkdir(parents=True, exist_ok=True)
	Image.fromarray(rgba, "RGBA").save(path, optimize=True)
	print("wrote", path, rgba.shape[1], "x", rgba.shape[0])


def inspect_composite(rgba: np.ndarray, path: Path, color: tuple[int, int, int]) -> None:
	a = rgba[:, :, 3:4].astype(np.float32) / 255.0
	bg = np.array(color, np.float32)
	rgb = rgba[:, :, :3].astype(np.float32) * a + bg * (1.0 - a)
	Image.fromarray(rgb.astype(np.uint8)).save(path)


def main() -> None:
	parser = argparse.ArgumentParser()
	parser.add_argument("--skip-upscale", action="store_true")
	args = parser.parse_args()

	upsampler = None if args.skip_upscale else try_make_upsampler()
	jobs = [
		("champion", SOURCE_DIR / "champion.jpg", CHAMPION_BANNER, CHAMPION_OUTLINE),
		("overlord", SOURCE_DIR / "overlord.jpg", OVERLORD_BANNER, OVERLORD_OUTLINE),
	]
	inspect_dir = Path("/tmp/assets_dl/inspect")
	inspect_dir.mkdir(parents=True, exist_ok=True)

	for name, src, banner, outline in jobs:
		cut = crop_to_content(cut_logo(load_rgb(src)))
		token = make_wins_token(cut, banner, outline)
		inspect_composite(cut, inspect_dir / f"{name}_cut_dark.png", (16, 20, 28))
		inspect_composite(cut, inspect_dir / f"{name}_cut_magenta.png", (255, 0, 255))
		inspect_composite(token, inspect_dir / f"{name}_wins_dark.png", (16, 20, 28))
		logo_hi = cut if args.skip_upscale else upscale_rgba(cut, upsampler)
		token_hi = token if args.skip_upscale else upscale_rgba(token, upsampler)
		save_png(OUT_DIR / f"{name}.png", logo_hi)
		save_png(OUT_DIR / f"{name}_wins.png", token_hi)
		inspect_composite(logo_hi, inspect_dir / f"{name}_hi_dark.png", (16, 20, 28))
		inspect_composite(token_hi, inspect_dir / f"{name}_wins_hi_dark.png", (16, 20, 28))


if __name__ == "__main__":
	main()
