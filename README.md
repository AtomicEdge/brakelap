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

The title screen shows the current output resolution. Switch among **1280×720**, **1920×1080**, and **3840×2160** with **D-pad left / right** or the keyboard **Left / Right** arrows. **D-pad Up / Down** chooses Single Round or 5-Round Match. The change applies immediately and is saved for the next launch. A missing or invalid save falls back to 1280×720.

The arena is designed at 1280×720. Raising the resolution makes the window and the drawing sharper; it does not change arena size, visible area, sprite size relative to the screen, speeds, collisions, spawn positions, pickup layout, or HUD layout.

If the chosen resolution plus the window title bar cannot fit on the monitor, the game uses borderless fullscreen and fits the 16:9 picture inside the screen. The picture is not cropped or stretched. On a 1080p monitor, choosing 4K still draws the game at 3840×2160, then scales that picture down to the 1080p screen, so you get a 1080p-sized image with extra sharpness from the higher internal draw, not a 4K-sized window.

## How to play

1. On the title screen, choose **Single Round** or **5-Round Match** with **D-pad Up / Down**, or the keyboard **Up / Down** arrows or **3**.
2. Press **A** on one controller to join as the Champion.
3. Press **B** on the other controller to join as the Overlord.
4. The two roles must be on different pads. Press **A** or **B** again to swap or re-pick, or **X** to leave a role.
5. When both roles are filled, press **Start** (Menu) to begin.
6. The Champion wins by collecting all **7** gold objective pickups. Gems usually appear **one at a time**, with a **2-second** gap after a collect before the next one. Sometimes two gems appear together, and sometimes a gem travels and bounces around the arena, including off corridor walls. New gems prefer the far side of the arena, or a spot across a wall from the Champion. Each gem shows a **12–15 second** countdown ring. If the ring runs out before the Champion collects it, the Champion loses 1 heart (with a blood splat, unless the round is already won) and the gem moves to a new valid spot. One power-up also appears. Most power-ups are the blue rapid-fire badge. About **1 in 6** is a rare maraca. Each round also picks a grass, mud, or sand cartoon floor, never the same floor twice in a row, and one of three symmetrical corridor wall layouts drawn as solid colour blocks. The Overlord wins if the Champion loses all **5** lives. The moment the Champion collects the last gem, the Champion is invulnerable and cannot lose a heart. Killed Zombies leave green blood, killed Robots leave oil, and Champion hits leave red blood. Those marks stay on the floor until the next round.
7. After a single round, **A** plays again with the same roles, **B** returns to the title screen. The winner's token slams onto the screen.
8. In **5-Round Match**, each round randomly assigns which of the two joined players is Champion and which is Overlord. The round start banner names each player's role. Round wins are tracked as Player 1 vs Player 2. After round 5 the match winner is shown, with play again or title screen.

If a controller disconnects mid-round, the game pauses with a message. Reconnect that pad to resume, or press Start / Esc to return to the title screen.

## Controls

Each role reads only its own controller device ID. One pad never drives the other role.

### Champion

| Action | Xbox controller |
| --- | --- |
| Move | Left stick (D-pad also works) |
| Aim and fire | Right stick (twin-stick; firing while the stick is held out) |

The Champion has 5 lives and a short invulnerability flash after a hit. A hit leaves a small red splat, including a heart lost to flames or to an enemy while the Champion is frozen; losing the last life leaves a wide pool that spreads out with long splashes and droplets. A blue lightning pickup raises fire rate for a few seconds. A maraca pickup starts a 5-second dance: the Champion keeps moving and shooting, shakes the maraca, and every Zombie and Robot freezes in a shared routine on the beat. Dancing enemies can still be shot, they still leave green blood or oil, and they stay in place even if Overlord lightning hits them. A horde spawned during the dance joins the routine. When the dance ends they attack again. Rapid fire and the maraca can be active together. The dance does not fill or spend the Overlord ultimate bar, and spawning still costs normal mana.

### Overlord

| Action | Xbox controller |
| --- | --- |
| Point at one of 8 edge spawns, or a barrier lane | Left stick |
| Spawn three small Zombies at the pointed spawn | A |
| Spawn a Robot at the pointed spawn | B |
| Place a temporary barrier in the pointed lane | X |

The eight spawns sit around the arena rim: top, top-right, right, bottom-right, bottom, bottom-left, left, and top-left. The four corner spawns are pulled slightly inward so the points are more evenly spread on the 16:9 edge. Nothing on screen marks where the Overlord is pointing. If the stick is neutral, the last pointed direction stays, starting at the top. Spawning spends mana. Mana recharges over time. If there is not enough mana, the spawn is refused and the HUD flashes. Mana is the only limit on A/B spawns. A maraca dance does not change spawn cost or cooldown.

**X** places a temporary colour-block barrier in the lane chosen by the left stick. It costs mana, lasts a few seconds, and at most two barriers can be up at once. The barrier never appears on top of the Champion. It blocks the Champion's movement and shots, then fades so both players can see it drop.

The Overlord also has a separate **ultimate** bar. It starts empty each round and fills by itself in 28 seconds. Mana does not fill it, and spending mana does not empty it. When the bar is full, a smaller semi-transparent Xbox D-pad pops up in the bottom-right corner and stays until an available ability is chosen. Using one empties the bar, hides the pop-up, and starts the 28 seconds again. The bar stores only one use. Normal spawning still works while the pop-up is showing.

| Ability | Xbox D-pad | Effect |
| --- | --- | --- |
| Freeze | Left | Freezes the Champion for 1.5 seconds. The Champion cannot move or shoot, but can still be hurt. After thaw, freeze is unavailable for 3 seconds. |
| Flames | Right | Marks a strip of spots for 1 second, then burns a line of the existing flame blobs across part of the arena for 6 seconds. Each blob is about 4.5 Champion widths across. Touching the fire costs a heart under the normal hit rules. Enemies are unharmed. |
| Lightning | Up | Strikes every living enemy. They move at 1.5 times normal speed for 5 seconds, with crackling sparks. A second strike restarts the timer and does not stack. Unavailable when no enemies are on screen. |
| Horde | Down | Spawns exactly 10 small Zombies from one random side, spaced out over about 1 second. |

An unavailable ability does not spend the ultimate bar. Only the Overlord’s own controller can pick an ability. The Champion’s D-pad still moves the Champion. Title-screen D-pad left / right still changes resolution only, and only while the title screen is showing.

The ultimate bar pauses with the game and resets on a win, loss, replay, or return to the title screen.

Enemy types in this build:

- **Zombie** — fast, fragile, chases the Champion. Each A press drops three small Zombies, one third of the original size, for one 18-mana charge. Horde Zombies are the same small size.
- **Robot** — slow and tough. Walks onto an uncollected objective or cuts off the Champion’s path. While a Robot is overlapping a gem, it shoots toward the Champion once every 1 second. Those shots cost a heart and leave a red blood splat, using the normal invulnerability frames. Robots can be shot, so sitting on a pickup is an obstacle, not a dead end.

### Keyboard fallback (testing)

This stays unused unless you opt in on the title screen:

| Action | Keyboard |
| --- | --- |
| Join as Champion / Overlord | 1 / 2 |
| Start, play again | Enter |
| Clear roles / title screen | Backspace / Esc |
| Choose Single Round or 5-Round Match | 3, or Up / Down |
| Champion move | WASD |
| Champion aim and fire | Arrow keys |
| Overlord point at the 8 spawns | I top, O top-right, L right, . bottom-right, K bottom, , bottom-left, J left, U top-left |
| Overlord spawn Zombie / Robot | Z / C |
| Overlord barrier | X |
| Overlord abilities: lightning / freeze / horde / flames | T / F / G / H |
| Change resolution on the title screen | Left / Right |

## Tuning values

All gameplay numbers live in [`scripts/game_config.gd`](scripts/game_config.gd):

- Champion speed, lives, invulnerability, fire rate, powered fire rate
- Bullet speed and lifetime
- Mana maximum, starting mana, recharge rate, and fail-feedback time
- Overlord barrier cost, duration, fade, and maximum active count
- Overlord ultimate fill time, freeze duration and immunity, flame size / warning / burn time, lightning speed and duration, and horde count
- Zombie and Robot speed, health, and mana cost, plus Zombie size, A-press group count, and group spread
- Gem countdown range, wall layouts, and far-side gem spawn bias
- Character draw scales and animation frame lists / speeds
- Power-up duration and respawn time
- Maraca chance, dance duration, beat, cue, and resume grace
- Pickup placement: `PICKUP_EDGE_CHANCE` (how often a pickup prefers the edge), `PICKUP_EDGE_BAND`, minimum spacing, Champion-start clearance, and inset from the screen / HUD
- Floors: `FLOOR_KINDS` (`grass`, `mud`, `sand`). Each round picks one at random and skips the floor just played. Arena art uses smooth linear filtering.
- Walls: `WALL_LAYOUTS` (`pillars`, `l_corridors`, `central_block`). Each round picks one at random alongside the floor. Walls, barriers, and gem countdown rings are solid colour blocks, not new sprites.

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
| `scripts/overlord_abilities.gd` | Ultimate bar and the four D-pad abilities |
| `scripts/wall_layout.gd` | Corridor wall layouts, collision queries, and enemy steering |
| `scripts/intro_audio.gd` | Random Maze of Mayhem intro playback at launch and match start |
| `assets/input_prompts/` | Kenney Xbox / keyboard prompt icons |
| `assets/abilities/` | Original ice, flame, lightning, and ability icons |
| `assets/sfx/` | Original ultimate and ability sounds |
| `assets/characters/` | Kenney Toon Characters poses for Champion, Zombie, and Robot |
| `assets/logos/` | Maze of Mayhem title logo, Champion and Overlord badges, plus WINS tokens |
| `assets/audio/` | Win-screen thud, crowd cheer, announcer lines, Champion hurt/shot clips, Zombie/Robot spawn clips, Overlord power clips, and Maze of Mayhem introductions |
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
