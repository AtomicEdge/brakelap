# Assets

Third-party art used by this project.

## Kenney Input Prompts

- **Pack:** Kenney Input Prompts
- **Licence:** CC0 1.0 Public Domain
- **Source:** https://kenney.nl/assets/input-prompts
- **Original licence file:** [`assets/input_prompts/License.txt`](assets/input_prompts/License.txt)

This repository keeps the PNG icons needed for a Windows PC + Xbox controller game. Face buttons, shoulder buttons, D-pad arrows, and keyboard arrows used on screen are the pack’s Double (128×128) files so they stay readable at 1080p and 4K. Other platforms, remaining Default files, vector files, fonts, and sprite sheets from the pack are omitted.

| Folder | Contents |
| --- | --- |
| [`assets/input_prompts/xbox/`](assets/input_prompts/xbox/) | Xbox Series Default PNG icons |
| [`assets/input_prompts/keyboard/`](assets/input_prompts/keyboard/) | Keyboard & Mouse Default PNG icons |
| [`assets/input_prompts/flairs/`](assets/input_prompts/flairs/) | Flairs Default PNG icons (overlays, connection, and battery marks) |

Credit Kenney (`www.kenney.nl`) is appreciated and not required under CC0.

## Kenney Toon Characters

- **Pack:** Toon Characters
- **Author:** Kenney
- **Licence:** CC0 1.0 Public Domain
- **Source:** https://kenney.nl/assets/toon-characters
- **Licence file:** [`assets/characters/License.txt`](assets/characters/License.txt)

The Champion is the Male adventurer, the fast enemy is the Zombie, and the slow enemy is the Robot. Only the HD poses the game uses are committed. Frames are scaled, flipped, bobbed, tilted, and squashed in-game; they are not redrawn. Dance poses added for the maraca routine are `jump`, `duck`, `hold`, `cheer0`, `cheer1`, and `show` from the same pack.

| Folder | Character |
| --- | --- |
| [`assets/characters/player/`](assets/characters/player/) | Male adventurer |
| [`assets/characters/zombie/`](assets/characters/zombie/) | Zombie |
| [`assets/characters/robot/`](assets/characters/robot/) | Robot |

## Objective pickup

- **Pack:** New Platformer Pack
- **Author:** Kenney
- **Licence:** CC0 1.0 Public Domain
- **Source:** https://kenney.nl/assets/new-platformer-pack
- **Licence file:** [`assets/pickups/License_NewPlatformerPack.txt`](assets/pickups/License_NewPlatformerPack.txt)
- **Used for:** [`assets/pickups/objective.png`](assets/pickups/objective.png) (`gem_yellow`, Double size)

Kenney packs checked for this project did not include a matching fire-rate badge, maraca, shot, cartoon spawn puff, or lasting blood / oil splat, so those arena sprites are original.

## Original cartoon floors and arena sprites

The grass, mud, and sand floors in [`assets/floors/`](assets/floors/) are original smooth cartoon paintings made for this project. Each is a single 3840×2160 image with gentle ground variation: tufts and pale flowers on grass, soft puddles and stones on mud, and ripples and pebbles on sand. They are background only and are scaled to the 1280×720 arena.

The fire-rate power-up, bullets, and spawn puffs in [`assets/sprites/`](assets/sprites/) are original smooth cartoon art in the same style, baked at 3× so they hold up at 4K. Rebuild them with [`tools/generate_toon_art.py`](tools/generate_toon_art.py).

The maraca in [`assets/sprites/maraca.png`](assets/sprites/maraca.png) is original cartoon art made for this project, baked at 3× so it holds up at 4K. Rebuild it with [`tools/generate_maraca_art.py`](tools/generate_maraca_art.py).

## Original maraca audio

These clips are original synthesised audio made for this project. They are not sampled from a recording, and the tune is not a traditional or copyrighted song. Rebuild them with [`tools/generate_maraca_audio.py`](tools/generate_maraca_audio.py). Licence: original work, free to use with this project (treat as CC0).

| File | Use |
| --- | --- |
| [`assets/audio/maraca_fiesta.wav`](assets/audio/maraca_fiesta.wav) | Short Mexican-style fiesta tune during the dance, with a closing flourish |
| [`assets/audio/maraca_shake.wav`](assets/audio/maraca_shake.wav) | Looping maraca shake locked to the same beat |
| [`assets/audio/overlord_surge.wav`](assets/audio/overlord_surge.wav) | Ominous sting when the dance ends and the surge begins |

## Original ground splats

The lasting marks in [`assets/splats/`](assets/splats/) are original smooth cartoon art made for this project, not third-party sprites. They are baked at 3× so they stay sharp at 4K, then drawn at the same world size in the 1280×720 arena. Zombie kills use bright green blood with a dark rim so the mark stays readable on grass. Robot kills use near-black oil with a cool sheen so it is not mistaken for blood or for the brown mud floor. Champion hits use red blood. The death pool is a wider irregular red drawing with long splashes and separate droplets, baked larger so it stays sharp at 4K. Rebuild them with [`tools/generate_toon_art.py`](tools/generate_toon_art.py).

Kenney floor and tile packs that were checked, including New Platformer Pack backgrounds, Top-down Tanks Remastered tiles, and Top-down Shooter / RPG / Tower Defense ground tiles, were either side-view, visibly tiled, or a different drawing style, so they were not used.

## Champion and Overlord logos

- **Source:** owner-approved 1024×1024 JPEG badges supplied for this change
- **Champion:** gold winged helmet on an emerald shield, cream `CHAMPION` lettering
- **Overlord:** dark purple horned helmet with yellow eyes on a crimson shield, cream `OVERLORD` lettering
- **Licence:** original approved art for this project
- **Files:** [`assets/logos/champion.png`](assets/logos/champion.png), [`assets/logos/overlord.png`](assets/logos/overlord.png), [`assets/logos/champion_wins.png`](assets/logos/champion_wins.png), [`assets/logos/overlord_wins.png`](assets/logos/overlord_wins.png)

The JPEGs sat on a light grey field. [`tools/prepare_role_logos.py`](tools/prepare_role_logos.py) flood-fills that backdrop, keeps the enclosed cream letters and eyes, chokes the JPEG fringe, and writes transparent PNGs. The approved drawings themselves are not redesigned.

The win tokens keep the approved badge and add `WINS` underneath the name on a matching ribbon in the same cream lettering and the badge colours. `WINS` is rasterized with Lilita One, SIL Open Font License 1.1 ([`tools/fonts/OFL.txt`](tools/fonts/OFL.txt)). The font file is kept only so the tokens can be rebuilt.

The cleaned badges are upscaled 4× with Real-ESRGAN `RealESRGAN_x4plus_anime_6B` so they stay sharp when the 1280×720 design is drawn at 3840×2160. Real-ESRGAN is BSD-3-Clause and is used only as a build tool.

## Win-screen audio

| File | What it is | Source | Licence |
| --- | --- | --- | --- |
| [`assets/audio/token_thud.wav`](assets/audio/token_thud.wav) | Heavy token impact | Mix of Kenney Impact Sounds `impactSoft_heavy_002` and `impactWood_heavy_001` | CC0 1.0 |
| [`assets/audio/crowd_cheer.wav`](assets/audio/crowd_cheer.wav) | Crowd cheer that swells after the thud | FoolBoyMedia, “Crowd Cheer”, https://freesound.org/people/FoolBoyMedia/sounds/397434/ | CC0 1.0 |
| [`assets/audio/champion_wins.wav`](assets/audio/champion_wins.wav) | Announcer: “Champion wins!” | Kokoro-82M voice `am_fenrir`, then arena processing | Kokoro-82M Apache-2.0; baked audio shipped with the game |
| [`assets/audio/overlord_wins.wav`](assets/audio/overlord_wins.wav) | Announcer: “Overlord wins!” | Same Kokoro voice, darkened slightly | Kokoro-82M Apache-2.0; baked audio shipped with the game |

Kenney Impact Sounds: https://kenney.nl/assets/impact-sounds. Licence file: [`assets/audio/License_Kenney_Impact_Sounds.txt`](assets/audio/License_Kenney_Impact_Sounds.txt). Credit Kenney is appreciated and not required under CC0.

The cheer recording is Creative Commons 0. A short excerpt is faded in, kept quieter than the announcer, and faded out. Credit FoolBoyMedia is appreciated and not required under CC0.

Kokoro-82M: https://huggingface.co/hexgrad/Kokoro-82M, Apache License 2.0. The `am_fenrir` voice is a built-in model voice, not a clone of a real person. Inference used the Apache-licensed `kokoro-onnx` runtime only to bake the WAVs. Players do not need Kokoro, Python, or a network connection. Rebuild the WAVs with [`tools/prepare_win_audio.py`](tools/prepare_win_audio.py).

## Original ability art and sounds

The freeze, flame, lightning, and horde icons, plus the flame blob, warning ring, ice overlay, and spark, are original smooth cartoon drawings in [`assets/abilities/`](assets/abilities/). Rebuild them with [`tools/generate_ability_art.py`](tools/generate_ability_art.py). Ice and sparks are drawn over the supplied Kenney character poses; those poses are not redrawn.

The D-pad pop-up uses Kenney Input Prompts art already in [`assets/input_prompts/xbox/xbox_dpad.png`](assets/input_prompts/xbox/xbox_dpad.png).

The ready chime and the four ability sounds in [`assets/sfx/`](assets/sfx/) are original WAV tones made for this project. Rebuild them with [`tools/generate_ability_sfx.py`](tools/generate_ability_sfx.py).
