# Maze of Mayhem

**Maze of Mayhem** is a local two-player asymmetric arena game for Godot 4.8 (standard GDScript, not .NET). One person is the **Champion**, the other is the **Overlord**. Each role uses its own Xbox controller.

## Clone and run

1. Clone the repository:

```bash
git clone https://github.com/AtomicEdge/brakelap.git
cd brakelap
```

2. Open **Godot 4.8** (standard engine, not .NET).
3. In the Project Manager, choose **Import**, select this folder’s `project.godot`, then **Import & Edit**.
4. Press **F5** (or the Play button) to run the title screen.

## Resolution

The title screen shows the current output resolution. Switch among **1280×720**, **1920×1080**, and **3840×2160** with **D-pad left / right** or the keyboard **Left / Right** arrows. Five-round mode is the default. The **1v1 mode** button, keyboard **3**, or **Y** switches to a single round where players choose Champion and Overlord. The change applies immediately and is saved for the next launch. A missing or invalid save falls back to 1280×720.

The arena is designed at 1280×720. Raising the resolution makes the window and the drawing sharper; it does not change arena size, visible area, sprite size relative to the screen, speeds, collisions, spawn positions, pickup layout, or HUD layout.

If the chosen resolution plus the window title bar cannot fit on the monitor, the game uses borderless fullscreen and fits the 16:9 picture inside the screen. The picture is not cropped or stretched. On a 1080p monitor, choosing 4K still draws the game at 3840×2160, then scales that picture down to the 1080p screen, so you get a 1080p-sized image with extra sharpness from the higher internal draw, not a 4K-sized window.

## How to play

1. The title screen starts in **5-Round Match**. Use the **1v1 mode** button, keyboard **3**, or **Y** to switch to a single round.
2. In 5-round mode, each player presses **A** or **B** on a different controller to join as Player 1 or Player 2. In 1v1 mode, **A** joins as Champion and **B** joins as Overlord.
3. The two players must use different pads. **X** leaves a slot.
4. When both players are in, press **Start** (Menu) to begin.
5. The Champion wins by collecting all **7** gold objective pickups. Gems usually appear **one at a time**, with a **2-second** gap after a collect before the next one. Sometimes two gems appear together, and sometimes a gem travels and bounces around the arena, including off corridor walls. New gems prefer the far side of the arena, or a spot across a wall from the Champion. Each gem shows a **12–15 second** countdown ring. If the ring runs out before the Champion collects it, the Champion loses 1 heart (with a blood splat, unless the round is already won) and the gem moves to a new valid spot. One power-up also appears. Most power-ups are the blue rapid-fire badge. About **1 in 6** is a rare maraca. Each round also picks a grass, mud, or sand cartoon floor, never the same floor twice in a row, and one of the symmetrical wall layouts drawn as solid colour blocks, including denser mazes. The Overlord wins if the Champion loses all **5** lives. The moment the Champion collects the last gem, the Champion is invulnerable and cannot lose a heart. Killed Zombies leave green blood, killed Robots leave oil, and Champion hits leave red blood. Those marks stay on the floor until the next round, drawn a little more see-through so overlaps stay readable.
6. After a 1v1 round, **A** plays again with the same roles, **B** returns to the title screen. The winner's token slams onto the screen.
7. In **5-Round Match**, round 1 picks Champion and Overlord at random, then the roles alternate. The round start banner names each player's role. After every round the winner's token slams down with the thud, crowd cheer, and announcement. Then a screen shows five circles stamped P1 or P2, who has which role next, and after round 5 the match winner. A or B continues from the slam to that screen, which also appears on its own once the slam has landed and the announcement has finished.

If a controller disconnects mid-round, the game pauses with a message. Reconnect that pad to resume, or press Start / Esc to return to the title screen.

## Controls

Each role reads only its own controller device ID. One pad never drives the other role.

### Champion

| Action | Xbox controller |
| --- | --- |
| Move | Left stick (D-pad also works) |
| Aim and fire | Right stick (twin-stick; firing while the stick is held out) |

The Champion has 5 lives and a short invulnerability flash after a hit. A hit leaves a small red splat, including a heart lost to flames; losing the last life leaves a wide pool that spreads out with long splashes and droplets. A blue lightning pickup raises fire rate for a few seconds. A maraca pickup starts a 5-second dance: the Champion keeps moving and shooting, shakes the maraca, and every Zombie and Robot freezes in a shared routine on the beat. Dancing enemies can still be shot, and they still leave green blood or oil. A horde spawned during the dance joins the routine. When the dance ends they attack again. Rapid fire and the maraca can be active together. The dance does not fill or spend the Overlord ultimate bar, and spawning still costs normal mana.

### Overlord

| Action | Xbox controller |
| --- | --- |
| Aim the edge marker | Left stick, or D-pad as an 8-way alternative |
| Spawn three small Zombies at the marker | A |
| Spawn a Robot at the marker | B |
| Place the previewed temporary wall | X |
| Fireball | LB |
| Horde | RB |

A marker travels smoothly around the whole arena edge, corners included. Straight up puts it at the top centre, right at the right centre, and so on. When the stick is released, the marker stays put. Spawns appear where the marker is. During play the D-pad aims the same marker and never triggers a power. Mana is shown as **5 blocks**. A Zombie cluster costs 1 block, a Robot costs 3, and a wall costs 2. The Overlord starts with 2 blocks and refills about one block every 2 seconds, with the filling block showing its progress. If there is not enough mana, the spawn is refused and the HUD flashes. Mana is the only limit on A/B spawns. A maraca dance does not change spawn cost.

**X** shows a dotted outline of the wall that will be built, following the current aim, and fills it in solid when pressed. The preview turns unavailable when there is not enough mana, there is no room, or two walls are already up. A built wall lasts a few seconds. It never appears on top of the Champion. It blocks the Champion's movement and shots, then fades so both players can see it drop.

The Overlord also has a separate **ultimate** bar. It starts empty each round and fills by itself in 28 seconds. Mana does not fill it, and spending mana does not empty it. When the bar is full, a small LB/RB prompt appears in the bottom-right corner. Using Fireball or Horde empties the bar, hides the prompt, and starts the 28 seconds again. The bar stores only one use. Normal spawning still works while the prompt is showing.

| Ability | Xbox | Effect |
| --- | --- | --- |
| Fireball | LB | Marks a strip of spots for 1 second, then burns a line of the existing flame blobs across part of the arena for 6 seconds. Each blob is about 4.5 Champion widths across. Touching the fire costs a heart under the normal hit rules. Enemies are unharmed. |
| Horde | RB | Spawns exactly 30 small Zombies from the aim marker, spread out and staggered so they do not stack. |

Only the Overlord’s own controller can use a power. The Champion’s D-pad still moves the Champion. Title-screen D-pad left / right still changes resolution only, and only while the title screen is showing.

The ultimate bar pauses with the game and resets on a win, loss, replay, or return to the title screen.

Enemy types in this build:

- **Zombie** — fast, fragile, chases the Champion. Each A press drops three small Zombies, one third of the original size, for one mana block. Horde Zombies are the same small size.
- **Robot** — slow and tough. Walks onto an uncollected objective or cuts off the Champion’s path. A grey armour bar sits above a halved health bar. Shots remove armour first, then health. When a Robot reaches a gem, its armour goes see-through and stops protecting it, so shots hit health directly; if it leaves the gem with armour left, the armour works again. While a Robot is overlapping a gem, it shoots toward the Champion once every 1 second. Those shots cost a heart and leave a red blood splat, using the normal invulnerability frames.

### Keyboard fallback (testing)

This stays unused unless you opt in on the title screen:

| Action | Keyboard |
| --- | --- |
| Join | 1 / 2 |
| Start, play again | Enter |
| Clear roles / title screen | Backspace / Esc |
| Switch 5-round and 1v1 mode | 3 |
| Champion move | WASD |
| Champion aim and fire | Arrow keys |
| Overlord aim the edge marker | I top, L right, K bottom, J left, and the diagonals |
| Overlord spawn Zombies / Robot | Z / C |
| Overlord wall | X |
| Overlord Fireball / Horde | F / G |
| Change resolution on the title screen | Left / Right |

## Tuning values

All gameplay numbers live in [`scripts/game_config.gd`](scripts/game_config.gd):

- Champion speed, lives, invulnerability, fire rate, powered fire rate
- Bullet speed and lifetime
- Mana blocks, starting blocks, refill rate, costs, and fail-feedback time
- Overlord wall cost, duration, fade, and maximum active count
- Overlord ultimate fill time, flame size / warning / burn time, and horde count
- Zombie and Robot speed, health, armour, and mana cost, plus Zombie size, A-press group count, and group spread
- Splat opacity, gem ping clips and pitch, the round-start Begin clip list, title music level and fade, and match music level and fade
- Gem countdown range, wall layouts, and far-side gem spawn bias
- Character draw scales and animation frame lists / speeds
- Power-up duration and respawn time
- Maraca chance, dance duration, beat, cue, and resume grace
- Pickup placement: `PICKUP_EDGE_CHANCE` (how often a pickup prefers the edge), `PICKUP_EDGE_BAND`, minimum spacing, Champion-start clearance, and inset from the screen / HUD
- Floors: `FLOOR_KINDS` (`grass`, `mud`, `sand`). Each round picks one at random and skips the floor just played. Arena art uses smooth linear filtering.
- Walls: `WALL_LAYOUTS` (`pillars`, `l_corridors`, `central_block`, `cross_halls`, `ring_maze`, `offset_lanes`). Each round picks one at random alongside the floor. Walls, barriers, and gem countdown rings are solid colour blocks, not new sprites.

Enemy type names, scenes, and costs are listed in [`scripts/enemy_catalog.gd`](scripts/enemy_catalog.gd). Add a new type by creating a scene/script, adding tuning constants, and appending one catalog entry.

Headless checks:

```bash
godot --headless --path . res://tests/gameplay_test.tscn
godot --headless --path . res://tests/layout_test.tscn
godot --headless --path . res://tests/resolution_test.tscn
godot --headless --path . res://tests/maraca_test.tscn
godot --headless --path . res://tests/ability_test.tscn
godot --headless --path . res://tests/updates_test.tscn
godot --headless --path . res://tests/tactics_test.tscn
godot --headless --path . res://tests/match_music_test.tscn
```

## Project layout

| Path | Role |
| --- | --- |
| `scenes/game_root.tscn` | Persistent root; F5 starts here and shows the title |
| `scenes/title.tscn` | Role assignment and start |
| `scenes/arena.tscn` | Round, HUD, pause-on-disconnect |
| `scenes/result.tscn` | Win / lose |
| `scripts/pad_input.gd` | Per-device controller reads |
| `scripts/session.gd` | Assigned roles and round flow |
| `scripts/pickup_placer.gd` | Random edge-biased pickup layouts |
| `scripts/game_config.gd` | Tuning values, including pickup edge bias |
| `scripts/resolution_settings.gd` | Saved 720p / 1080p / 4K output resolution |
| `scripts/overlord_abilities.gd` | Ultimate bar, Fireball, and Horde |
| `scripts/wall_layout.gd` | Corridor wall layouts, collision queries, and enemy steering |
| `scripts/intro_audio.gd` | Title-screen voice intro, then title music once; both stop when leaving the title |
| `scripts/match_music.gd` | Quiet looping match music during arena play; fades out for round end, the maraca dance, and the title screen |
| `assets/input_prompts/` | Kenney Xbox / keyboard prompt icons |
| `assets/abilities/` | Original flame blob and warning ring |
| `assets/sfx/` | Original ultimate and ability sounds |
| `assets/characters/` | Kenney Toon Characters poses for Champion, Zombie, and Robot |
| `assets/logos/` | Maze of Mayhem title logo, Champion and Overlord badges, plus WINS tokens |
| `assets/audio/` | Win-screen thud, crowd cheer, announcer lines, Champion hurt/shot clips, Zombie/Robot spawn clips, Overlord power clips, gem pings, round-start Begin voices, title music, match music, and Maze of Mayhem introductions |
| `assets/floors/` | Original cartoon grass, mud, and sand arena floors |
| `assets/pickups/` | Kenney objective gem |
| `assets/sprites/` | Original cartoon power-up, maraca, bullets, and spawn puffs |
| `assets/splats/` | Original cartoon blood and oil marks that stay on the floor |
| `assets/audio/` | Original maraca shake and fiesta tune |
| `tools/generate_toon_art.py` | Rebuilds the original floors, arena sprites, and ground splats |
| `tools/generate_maraca_art.py` | Rebuilds the maraca sprite |
| `tools/generate_maraca_audio.py` | Rebuilds the maraca tune and shake |
| `tools/prepare_role_logos.py` | Cuts the approved role logos and bakes the WINS tokens |
| `tools/prepare_win_audio.py` | Bakes the thud and cheer WAVs |

## Pull future updates

From the cloned folder:

```bash
git pull
```

If Godot is already open, it will reload changed scripts and scenes. If the editor asks to reload the project, accept it, then press **F5** again.
