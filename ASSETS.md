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

## Original ground splats

The lasting marks in [`assets/splats/`](assets/splats/) are original smooth cartoon art made for this project, not third-party sprites. They are baked at 3× so they stay sharp at 4K, then drawn at the same world size in the 1280×720 arena. Zombie kills use bright green blood with a dark rim so the mark stays readable on grass. Robot kills use near-black oil with a cool sheen so it is not mistaken for blood or for the brown mud floor. Champion hits use red blood. The death pool is a wider irregular red drawing with long splashes and separate droplets, baked larger so it stays sharp at 4K. The whole splat layer, including flying droplets, draws at `SPLAT_OPACITY` (0.7) so overlapping marks stay readable without stacking back to solid. Rebuild them with [`tools/generate_toon_art.py`](tools/generate_toon_art.py).

Kenney floor and tile packs that were checked, including New Platformer Pack backgrounds, Top-down Tanks Remastered tiles, and Top-down Shooter / RPG / Tower Defense ground tiles, were either side-view, visibly tiled, or a different drawing style, so they were not used.

## Maze of Mayhem title logo

- **Source:** title logo artwork provided by the project owner
- **File:** [`assets/logos/maze_of_mayhem_logo.png`](assets/logos/maze_of_mayhem_logo.png)
- **Format:** 1024×682 RGBA PNG with a transparent outer background
- **Use:** main title screen, in place of the plain text game title

The title screen draws the logo with a `TextureRect` using `expand_mode = IGNORE_SIZE` and `stretch_mode = KEEP_ASPECT_CENTERED`, sized to sit above the Champion and Overlord join panels without overlapping the resolution selector or Start prompt.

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
| [`assets/audio/champion_wins.wav`](assets/audio/champion_wins.wav) | Announcer: “Champion wins!” | Original voice recording by the project owner | Original work, shipped with the game |
| [`assets/audio/overlord_wins.wav`](assets/audio/overlord_wins.wav) | Announcer: “Overlord wins!” | Original voice recording by the project owner | Original work, shipped with the game |

Kenney Impact Sounds: https://kenney.nl/assets/impact-sounds. Licence file: [`assets/audio/License_Kenney_Impact_Sounds.txt`](assets/audio/License_Kenney_Impact_Sounds.txt). Credit Kenney is appreciated and not required under CC0.

The cheer recording is Creative Commons 0. A short excerpt is faded in, kept quieter than the announcer, and faded out. Credit FoolBoyMedia is appreciated and not required under CC0.

The Champion and Overlord win lines are the project owner's own voice recordings, already trimmed and normalised as 44.1 kHz 16-bit mono WAV. They replace the earlier synthesised announcer takes. [`tools/prepare_win_audio.py`](tools/prepare_win_audio.py) still bakes the thud and crowd cheer; it is not the source of the shipped announcer WAVs.

## Champion hurt sounds

These clips are original voice recordings by the project owner, already trimmed and normalised as 44.1 kHz 16-bit mono WAV. When the Champion loses a heart, the game plays one clip at random and avoids repeating the same clip twice in a row.

| File | Use |
| --- | --- |
| [`assets/audio/champion_hurt_01.wav`](assets/audio/champion_hurt_01.wav) | Champion hurt take 1 |
| [`assets/audio/champion_hurt_02.wav`](assets/audio/champion_hurt_02.wav) | Champion hurt take 2 |
| [`assets/audio/champion_hurt_03.wav`](assets/audio/champion_hurt_03.wav) | Champion hurt take 3 |
| [`assets/audio/champion_hurt_04.wav`](assets/audio/champion_hurt_04.wav) | Champion hurt take 4 |
| [`assets/audio/champion_hurt_05.wav`](assets/audio/champion_hurt_05.wav) | Champion hurt take 5 |

## Champion shot sounds

These clips are original voice recordings by the project owner, already trimmed and peak-normalised to -3.5 dB as 44.1 kHz 16-bit mono WAV. Each Champion shot plays one clip at random, avoids repeating the same clip twice in a row, and uses a small pool of players so rapid-fire shots can overlap.

| File | Use |
| --- | --- |
| [`assets/audio/champion_shot_01.wav`](assets/audio/champion_shot_01.wav) | Champion shot take 1 |
| [`assets/audio/champion_shot_02.wav`](assets/audio/champion_shot_02.wav) | Champion shot take 2 |
| [`assets/audio/champion_shot_03.wav`](assets/audio/champion_shot_03.wav) | Champion shot take 3 |
| [`assets/audio/champion_shot_04.wav`](assets/audio/champion_shot_04.wav) | Champion shot take 4 |
| [`assets/audio/champion_shot_05.wav`](assets/audio/champion_shot_05.wav) | Champion shot take 5 |
| [`assets/audio/champion_shot_06.wav`](assets/audio/champion_shot_06.wav) | Champion shot take 6 |
| [`assets/audio/champion_shot_07.wav`](assets/audio/champion_shot_07.wav) | Champion shot take 7 |
| [`assets/audio/champion_shot_08.wav`](assets/audio/champion_shot_08.wav) | Champion shot take 8 |

## Zombie spawn sounds

These clips are original voice recordings by the project owner, already trimmed and peak-normalised to -3.0 dB as 44.1 kHz 16-bit mono WAV. A normal Zombie spawn plays one clip at random and avoids repeating the same clip twice in a row, even though that press drops three small Zombies. The D-pad horde plays 5 or 6 staggered clips, chosen at random each use, so ten voices do not stack on the same frame. The spawn player pool is large enough that those overlapping clips do not cut each other off.

| File | Use |
| --- | --- |
| [`assets/audio/zombie_spawn_01.wav`](assets/audio/zombie_spawn_01.wav) | Zombie spawn take 1 |
| [`assets/audio/zombie_spawn_02.wav`](assets/audio/zombie_spawn_02.wav) | Zombie spawn take 2 |
| [`assets/audio/zombie_spawn_03.wav`](assets/audio/zombie_spawn_03.wav) | Zombie spawn take 3 |
| [`assets/audio/zombie_spawn_04.wav`](assets/audio/zombie_spawn_04.wav) | Zombie spawn take 4 |
| [`assets/audio/zombie_spawn_05.wav`](assets/audio/zombie_spawn_05.wav) | Zombie spawn take 5 |
| [`assets/audio/zombie_spawn_06.wav`](assets/audio/zombie_spawn_06.wav) | Zombie spawn take 6 |

## Robot spawn sounds

These clips are original voice recordings by the project owner, already trimmed and peak-normalised to -3.0 dB as 44.1 kHz 16-bit mono WAV. Each Robot spawn plays one clip at random, avoids repeating the same clip twice in a row, and uses a small pool of players so overlapping spawns do not cut each other off.

| File | Use |
| --- | --- |
| [`assets/audio/robot_spawn_01.wav`](assets/audio/robot_spawn_01.wav) | Robot spawn take 1 |
| [`assets/audio/robot_spawn_02.wav`](assets/audio/robot_spawn_02.wav) | Robot spawn take 2 |
| [`assets/audio/robot_spawn_03.wav`](assets/audio/robot_spawn_03.wav) | Robot spawn take 3 |
| [`assets/audio/robot_spawn_04.wav`](assets/audio/robot_spawn_04.wav) | Robot spawn take 4 |
| [`assets/audio/robot_spawn_05.wav`](assets/audio/robot_spawn_05.wav) | Robot spawn take 5 |
| [`assets/audio/robot_spawn_06.wav`](assets/audio/robot_spawn_06.wav) | Robot spawn take 6 |

## Overlord power sounds

These clips are original voice recordings by the project owner, already trimmed and peak-normalised to -2.0 dB as 44.1 kHz 16-bit mono WAV. They play when the matching Overlord power or barrier activates, replacing the earlier synthesised ability tones.

| File | Use |
| --- | --- |
| [`assets/audio/power_freeze.wav`](assets/audio/power_freeze.wav) | Currently unused. Kept as the owner's Freeze recording. |
| [`assets/audio/power_fire.wav`](assets/audio/power_fire.wav) | Fireball, LB |
| [`assets/audio/power_lightning.wav`](assets/audio/power_lightning.wav) | Currently unused. Kept as the owner's Lightning recording. |
| [`assets/audio/power_horde.wav`](assets/audio/power_horde.wav) | Zombie horde, RB |
| [`assets/audio/power_barrier.wav`](assets/audio/power_barrier.wav) | Temporary barrier, X button |

## Gem collect sounds

These clips are original recordings by the project owner, already trimmed and peak-normalised to -3.0 dB as 44.1 kHz 16-bit mono WAV. They were pitched up 3 semitones from the original recording. Each Champion gem collect, including the last gem, plays one clip at random and avoids repeating the same clip twice in a row. A small player pool lets quick pickups overlap. An expired gem does not play a ping. `GEM_PING_PITCH` in [`scripts/game_config.gd`](scripts/game_config.gd) defaults to 1.0 so the shipped pitch stays as recorded.

| File | Use |
| --- | --- |
| [`assets/audio/gem_ping_01.wav`](assets/audio/gem_ping_01.wav) | Gem collect take 1 |
| [`assets/audio/gem_ping_02.wav`](assets/audio/gem_ping_02.wav) | Gem collect take 2 |
| [`assets/audio/gem_ping_03.wav`](assets/audio/gem_ping_03.wav) | Gem collect take 3 |

## Round-start Begin voices

These clips are original recordings by the project owner, already trimmed and peak-normalised to -1.5 dB as 44.1 kHz 16-bit mono WAV. One take of "Begin" plays at random as play begins in every round, in both five-round and 1v1 mode. The same clip is not chosen twice in a row. The title intro is stopped first, and the clip waits if a previous win announcement is still playing.

| File | Use |
| --- | --- |
| [`assets/audio/round_begin_01.wav`](assets/audio/round_begin_01.wav) | Round-start Begin take 1 |
| [`assets/audio/round_begin_02.wav`](assets/audio/round_begin_02.wav) | Round-start Begin take 2 |
| [`assets/audio/round_begin_03.wav`](assets/audio/round_begin_03.wav) | Round-start Begin take 3 |

## Title music

[`assets/audio/title_music.mp3`](assets/audio/title_music.mp3) is "Maze of Mayhem" by atomicedge, the project owner. It was made with Suno and supplied by the project owner. The file is 30 seconds, stereo, 48 kHz. On the title screen the random voice intro plays first, then this track plays once and stops. Looping is off. Leaving the title screen fades it out over about 0.3 seconds so it does not overlap the round-start Begin voice. It starts at `TITLE_MUSIC_DB` in [`scripts/game_config.gd`](scripts/game_config.gd).

## Match music

[`assets/audio/match_music.mp3`](assets/audio/match_music.mp3) is "Four-Square Pulse" by atomicedge, the project owner. It was made with Suno and supplied by the project owner. The file is 173.9 seconds, stereo, 48 kHz. It plays as quiet background during arena play in both five-round and 1v1 mode, looping if play outlasts the track. It starts at `MATCH_MUSIC_DB` in [`scripts/game_config.gd`](scripts/game_config.gd) so Begin and the other sound effects stay clearly audible. A new match starts from the beginning of the track. In five-round mode the next round continues from where the track left off. Round end, the result screen, the between-rounds screen, the maraca dance, and the title screen keep it silent.

## Maze of Mayhem introductions

These clips are original voice recordings by the project owner, already trimmed and peak-normalised to -1.5 dB as 44.1 kHz 16-bit mono WAV. One clip plays at random on the main title screen only. Leaving the title screen stops any intro that is still running, and the same clip is not chosen twice in a row.

| File | Use |
| --- | --- |
| [`assets/audio/intro_01.wav`](assets/audio/intro_01.wav) | Maze of Mayhem introduction take 1 |
| [`assets/audio/intro_02.wav`](assets/audio/intro_02.wav) | Maze of Mayhem introduction take 2 |
| [`assets/audio/intro_03.wav`](assets/audio/intro_03.wav) | Maze of Mayhem introduction take 3 |
| [`assets/audio/intro_04.wav`](assets/audio/intro_04.wav) | Maze of Mayhem introduction take 4 |

## Original ability art and sounds

The flame blob and warning ring are original smooth cartoon drawings in [`assets/abilities/`](assets/abilities/). Rebuild them with [`tools/generate_ability_art.py`](tools/generate_ability_art.py).

The LB/RB ready prompt uses Kenney Input Prompts art already in [`assets/input_prompts/`](assets/input_prompts/).

The ready chime in [`assets/sfx/`](assets/sfx/) is an original WAV tone made for this project. The earlier synthesised ability tones in that folder are kept as drafts; live Fireball and Horde play the owner recordings in [`assets/audio/`](assets/audio/). Rebuild the synthesised tones with [`tools/generate_ability_sfx.py`](tools/generate_ability_sfx.py).
