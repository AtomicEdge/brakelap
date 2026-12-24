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

The Player is the Male adventurer, the fast enemy is the Zombie, and the slow enemy is the Robot. Only the HD poses the game uses are committed. Frames are scaled, flipped, bobbed, tilted, and squashed in-game; they are not redrawn. Dance poses added for the maraca routine are `jump`, `duck`, `hold`, `cheer0`, `cheer1`, and `show` from the same pack.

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

The lasting marks in [`assets/splats/`](assets/splats/) are original smooth cartoon art made for this project, not third-party sprites. They are baked at 3× so they stay sharp at 4K, then drawn at the same world size in the 1280×720 arena. Zombie kills use bright green blood with a dark rim so the mark stays readable on grass. Robot kills use near-black oil with a cool sheen so it is not mistaken for blood or for the brown mud floor. Player hits use red blood. The death pool is a wider irregular red drawing with long splashes and separate droplets, baked larger so it stays sharp at 4K. Rebuild them with [`tools/generate_toon_art.py`](tools/generate_toon_art.py).

Kenney floor and tile packs that were checked, including New Platformer Pack backgrounds, Top-down Tanks Remastered tiles, and Top-down Shooter / RPG / Tower Defense ground tiles, were either side-view, visibly tiled, or a different drawing style, so they were not used.

## Original ability art and sounds

The freeze, flame, lightning, and horde icons, plus the flame blob, warning ring, ice overlay, and spark, are original smooth cartoon drawings in [`assets/abilities/`](assets/abilities/). Rebuild them with [`tools/generate_ability_art.py`](tools/generate_ability_art.py). Ice and sparks are drawn over the supplied Kenney character poses; those poses are not redrawn.

The D-pad pop-up uses Kenney Input Prompts art already in [`assets/input_prompts/xbox/xbox_dpad.png`](assets/input_prompts/xbox/xbox_dpad.png).

The ready chime and the four ability sounds in [`assets/sfx/`](assets/sfx/) are original WAV tones made for this project. Rebuild them with [`tools/generate_ability_sfx.py`](tools/generate_ability_sfx.py).
