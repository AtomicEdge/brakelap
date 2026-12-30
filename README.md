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
5. The Champion wins by collecting all **5** gold objective pickups. Gems usually appear **one at a time**, with a **2-second** gap after a collect before the next one. Sometimes two gems appear together. Gems stay still. New gems prefer the far side of the arena, or a spot across a wall from the Champion. Each gem shows a **12–15 second** countdown ring. If the ring runs out before the Champion collects it, the Champion loses 1 heart (with a blood splat, unless the round is already won) and the gem moves to a new valid spot. One rapid-fire orb also appears. Each round also picks a lava, cave, or cathedral area, never the same area twice in a row, and one of the symmetrical wall layouts built from that area's wall tiles, including denser mazes. The Overlord wins if the Champion loses all **5** lives. The moment the Champion collects the last gem, the Champion is invulnerable and cannot lose a heart. Killed Zombies leave green blood, killed Demons leave dark ember blood, and Champion hits leave red blood. Those marks stay at full strength for 3 seconds, then fade out over 0.6 seconds, drawn a little more see-through so overlaps stay readable.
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
| Pulse | B, once per round |

The Champion has 5 lives and a short invulnerability flash after a hit. **B** fires a Pulse: a golden blast that instantly kills every Zombie within 200 px. Demons, fireballs, and Overlord abilities are unaffected. While the Pulse is charged, a gold ankh floats above the Champion. The charge returns at the start of the next round. On the result screen, **B** still goes back to the title. A hit leaves a small red splat, including a heart lost to flames; losing the last life leaves a wide pool that spreads out with long splashes and droplets. A rapid-fire orb raises fire rate for a few seconds.

### Overlord

| Action | Xbox controller |
| --- | --- |
| Aim the edge marker | Left stick, or D-pad as an 8-way alternative |
| Spawn three small Zombies at the marker | A |
| Spawn a Demon at the marker | B |
| Fireball | LB |
| Horde | RB |

A marker travels smoothly around the whole arena edge, corners included. Straight up puts it at the top centre, right at the right centre, and so on. When the stick is released, the marker stays put. Spawns appear where the marker is. During play the D-pad aims the same marker and never triggers a power. Mana is shown as **5 blocks**. A Zombie cluster costs 1 block and a Demon costs 3. The Overlord starts with 2 blocks and refills about one block every 2 seconds, with the filling block showing its progress. If there is not enough mana, the spawn is refused and the HUD flashes. Mana is the only limit on A/B spawns.

The Overlord also has a separate **ultimate** bar. It starts empty each round and fills by itself in 28 seconds. Mana does not fill it, and spending mana does not empty it. When the bar is full, a small LB/RB prompt appears in the bottom-right corner. Using Fireball or Horde empties the bar, hides the prompt, and starts the 28 seconds again. The bar stores only one use. Normal spawning still works while the prompt is showing.

| Ability | Xbox | Effect |
| --- | --- | --- |
| Fireball | LB | Marks one round rune about 230 px across for 2 seconds, then a meteor hits and burns that circle for 6 seconds. Touching the fire costs a heart under the normal hit rules. Enemies are unharmed. |
| Horde | RB | Spawns exactly 30 small Zombies from the aim marker position at the moment of activation, spread out and staggered so they do not stack. Moving the marker afterwards does not move the remaining Horde spawns. |

Only the Overlord’s own controller can use a power. The Champion’s D-pad still moves the Champion. Title-screen D-pad left / right still changes resolution only, and only while the title screen is showing.

The ultimate bar pauses with the game and resets on a win, loss, replay, or return to the title screen.

Enemy types in this build:

- **Zombie** — fast, fragile, chases the Champion. Each A press drops three Zombies, half the original size, for one mana block. Horde Zombies are the same size.
- **Demon** — slow and tough. Walks onto an uncollected objective or cuts off the Champion’s path. A grey armour bar sits above a halved health bar. Shots remove armour first, then health. When a Demon reaches a gem, its armour goes see-through and stops protecting it, so shots hit health directly; if it leaves the gem with armour left, the armour works again. While a Demon is overlapping a gem, it holds the gem and shoots a small fireball toward the Champion once every 1 second. Those shots cost a heart and leave a red blood splat, using the normal invulnerability frames. Kills leave dark demon blood.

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
| Champion Pulse | Q |
| Overlord aim the edge marker | I top, L right, K bottom, J left, and the diagonals |
| Overlord spawn Zombies / Demon | Z / C |
| Overlord Fireball / Horde | F / G |
| Change resolution on the title screen | Left / Right |

## Tuning values

All gameplay numbers live in [`scripts/game_config.gd`](scripts/game_config.gd):

- Champion speed, lives, invulnerability, fire rate, powered fire rate
- Bullet speed and lifetime
- Mana blocks, starting blocks, refill rate, costs, and fail-feedback time
- Overlord ultimate fill time, flame size / warning / burn time, and horde count
- Glow colours, radii, and strengths, plus the arena darkening colour
- Wall-light range, energy, and the zombie eye-light cap
- Pulse radius, duration, colour, light, flash, shake, hit-stop, and sparks
- Arena decor counts, sizes, wall-stamp density, and wall-stamp opacity
- Zombie and Demon speed, health, armour, and mana cost, plus Zombie size, A-press group count, and group spread
- Splat opacity, gem ping clips and pitch, the round-start Begin clip list, title music level and fade, and match music level and fade
- Gem countdown range, wall layouts, and far-side gem spawn bias
- Character draw scales and animation frame timings
- Power-up duration and respawn time
- Pickup placement: `PICKUP_EDGE_CHANCE` (how often a pickup prefers the edge), `PICKUP_EDGE_BAND`, minimum spacing, Champion-start clearance, and inset from the screen / HUD
- Areas: `FLOOR_KINDS` (`lava`, `cave`, `cathedral`). Each round picks one at random and skips the area just played. Floors are tiled from each area's 512×512 tile. Arena art uses smooth linear filtering.
- Walls: `WALL_LAYOUTS` (`pillars`, `l_corridors`, `central_block`, `cross_halls`, `ring_maze`, `offset_lanes`). Each round picks one at random alongside the area. Maze walls are drawn from the area's 9-slice tiles. Gem countdown rings stay solid colour.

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
| `scripts/match_music.gd` | Quiet looping match music during arena play; fades out for round end and the title screen |
| `assets/input_prompts/` | Kenney Xbox / keyboard prompt icons |
| `assets/abilities/` | Original flame blob and warning ring |
| `assets/sfx/` | Original ultimate and ability sounds |
| `assets/characters/` | Champion, Zombie, and Demon animation frames, plus leftover Kenney poses |
| `assets/logos/` | Maze of Mayhem title logo, Champion and Overlord shields, plus WINS tokens |
| `assets/audio/` | Win-screen thud, crowd cheer, announcer lines, Champion hurt clips, Champion crossbow shots, Zombie/Demon spawn clips, Overlord power clips, gem pings, round-start Begin voices, title music, match music, and Maze of Mayhem introductions |
| `assets/floors/` | Previous cartoon grass, mud, and sand floors, kept in place |
| `assets/areas/` | Lava, cave, and cathedral floor tiles and wall tiles |
| `assets/decor/` | Floor props and wall stamps for each arena |
| `assets/pickups/` | Previous Kenney objective gem, kept in place |
| `assets/sprites/` | Gem, bolt, fireball, rapid-fire orb, and spawn puffs. The unused maraca sprite stays here too. |
| `assets/splats/` | Gritty blood marks that stay on the floor, including demon blood |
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
