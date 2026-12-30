extends Node

## Tuning values for Maze of Mayhem.
## Change numbers here; gameplay scripts read these constants.

# --- Arena (viewport is 1280x720) ---
const ARENA_SIZE := Vector2(1280, 720)
const ARENA_MARGIN := 36.0
const HUD_TOP := 112.0
## Small LB/RB ready prompt sits in the bottom-right corner. Pickups stay out of this box.
const ABILITY_POPUP_RECT := Rect2(1048.0, 628.0, 216.0, 80.0)

# --- Pickup placement ---
# Each round, 5 objectives and the fire-rate power-up are placed at random.
# New gems prefer the far side of the arena, or a spot across a wall from the Champion.
const OBJECTIVE_COUNT := 5
const OBJECTIVE_RADIUS := 14.0
const OBJECTIVE_COLLECT_RADIUS := 22.0
const POWERUP_RADIUS := 14.0
const FLOOR_KINDS: PackedStringArray = ["lava", "cave", "cathedral"]
const AREA_KINDS: PackedStringArray = ["lava", "cave", "cathedral"]
const WALL_LAYOUTS: PackedStringArray = [
	"pillars", "l_corridors", "central_block",
	"cross_halls", "ring_maze", "offset_lanes",
]
const MATCH_ROUNDS := 5
const GEM_RESPAWN_GAP := 2.0
const GEM_MULTI_CHANCE := 0.28
const GEM_MOVE_CHANCE := 0.0
const GEM_MOVE_SPEED := 96.0
const GEM_COUNTDOWN_MIN := 12.0
const GEM_COUNTDOWN_MAX := 15.0
const GEM_RING_RADIUS := 26.0
const ROLE_BANNER_TIME := 2.4
const WALL_THICKNESS := 36.0
const WALL_BORDER := 4.0
const WALL_CLEARANCE := 10.0
const WALL_FILL := Color(0.18, 0.22, 0.30, 1.0)
const WALL_BORDER_COLOR := Color(0.93, 0.90, 0.78, 1.0)
const BARRIER_FILL := Color(0.72, 0.28, 0.62, 0.92)
const BARRIER_BORDER_COLOR := Color(1.0, 0.86, 0.42, 1.0)

# --- Scene darkening and additive glows ---
# CanvasModulate darkens the arena only. HUD and menus sit on CanvasLayers.
const ARENA_MODULATE := Color(0.70, 0.70, 0.73, 1.0)

# Champion
const GLOW_CHAMPION_COLOR := Color(1.0, 0.97, 0.82, 1.0)
const GLOW_CHAMPION_RADIUS := 69.0
const GLOW_CHAMPION_ENERGY := 0.84

# Crossbow bolt
const GLOW_BOLT_COLOR := Color(1.0, 0.97, 0.82, 1.0)
const GLOW_BOLT_RADIUS := 24.0
const GLOW_BOLT_ENERGY := 1.10

# Zombie eyes
const GLOW_ZOMBIE_COLOR := Color(0.42, 1.0, 0.38, 1.0)
const GLOW_ZOMBIE_RADIUS := 21.0
const GLOW_ZOMBIE_ENERGY := 0.96

# Demon body
const GLOW_DEMON_COLOR := Color(1.0, 0.38, 0.12, 1.0)
const GLOW_DEMON_RADIUS := 57.0
const GLOW_DEMON_ENERGY := 0.80

# Demon turret fireball
const GLOW_DEMON_SHOT_COLOR := Color(1.0, 0.28, 0.08, 1.0)
const GLOW_DEMON_SHOT_RADIUS := 33.0
const GLOW_DEMON_SHOT_ENERGY := 1.24

# Overlord Fireball ability
const GLOW_OVERLORD_FIRE_COLOR := Color(1.0, 0.26, 0.06, 1.0)
const GLOW_OVERLORD_FIRE_RADIUS := 51.0
const GLOW_OVERLORD_FIRE_ENERGY := 1.16
const GLOW_FLAME_PATCH_RADIUS := 105.0
const GLOW_FLAME_PATCH_ENERGY := 0.56

# Gem
const GLOW_GEM_COLOR := Color(0.28, 0.62, 1.0, 1.0)
const GLOW_GEM_RADIUS := 42.0
const GLOW_GEM_ENERGY := 1.24

# Attack-speed orb. Paler and softer than the gem glow.
const GLOW_ORB_COLOR := Color(0.624, 0.847, 1.0, 1.0)
const GLOW_ORB_RADIUS := 39.0
const GLOW_ORB_ENERGY := 0.68

# Overlord perimeter aim marker
const GLOW_AIM_COLOR := Color(1.0, 0.18, 0.10, 1.0)
const GLOW_AIM_RADIUS := 36.0
const GLOW_AIM_ENERGY := 1.16
const PORTAL_LENGTH := 110.0
const PORTAL_DEPTH := 52.0
const PORTAL_TAIL := 78.0
const PORTAL_PULSE_TIME := 1.2
const PORTAL_PULSE_AMOUNT := 0.15
const PORTAL_BURST_TIME := 0.30
const PORTAL_BURST_GAP := 0.15
const PORTAL_BURST_ENERGY := 2.0
const PORTAL_BURST_CAP := 2.15

# PointLight2D sources that brighten floor and wall tiles. Glow sprites stay
# at the current hotfix look. MIX blend restores brightness under CanvasModulate.
const LIGHT_RANGE_MULT := 2.15
const LIGHT_ENERGY_MULT := 0.92
const LIGHT_TEXTURE_SIZE := 128
## Horde rounds can field 30+ zombies. Only the nearest eye lights stay on.
const LIGHT_ZOMBIE_MAX := 12

# Champion Pulse. One charge per round. Keyboard fallback is Q.
const PULSE_RADIUS := 200.0
## Visual blast length. The kill itself is instant.
const PULSE_DURATION := 0.60
const PULSE_COLOR := Color(1.0, 0.86, 0.38, 1.0)
const PULSE_FLASH_ENERGY := 8.4
const PULSE_FLASH_RADIUS := 236.0
const PULSE_RING_WIDTH := 16.0
## Ring reaches the kill edge and a little beyond.
const PULSE_VISUAL_RADIUS := 224.0
const PULSE_TRAIL_WIDTH := 9.0
const PULSE_TRAIL_DELAY := 0.08
const PULSE_TRAIL_TIME := 0.46
const PULSE_LIGHT_ENERGY := 11.5
const PULSE_LIGHT_RADIUS := 268.0
const PULSE_TINT_COLOR := Color(1.0, 0.82, 0.32, 0.35)
const PULSE_TINT_TIME := 0.15
const PULSE_SPARK_COUNT := 24
const PULSE_SPARK_TIME := 0.42
const PULSE_SPARK_SPEED := 460.0
const PULSE_SHAKE_TIME := 0.20
const PULSE_SHAKE_AMP := 5.5
const PULSE_HITSTOP_TIME := 0.07
const PULSE_HITSTOP_SCALE := 0.08
const PULSE_ZOMBIE_FLASH := 0.20
const PULSE_ZOMBIE_FLASH_COLOR := Color(1.55, 1.28, 0.38, 1.0)
const PULSE_ANKH_TEXTURE := "res://assets/sprites/pulse_ankh.png"
const PULSE_ANKH_HEIGHT := 18.0
const PULSE_ANKH_BOB := 2.0
const PULSE_ANKH_FADE := 0.2
## Local Y of the ankh centre, just above the Champion head.
const PULSE_ANKH_HEAD_Y := -74.0
const PULSE_ANKH_GLOW_RADIUS := 16.0
const PULSE_ANKH_GLOW_ENERGY := 0.95
const HUD_GEM_TEXTURE := "res://assets/ui/topbar/gem_blue_128.png"
const HUD_GEM_SLOT := 44.0
const HUD_GEM_GAP := 24.0
const HUD_GEM_POP := 0.18
const HUD_BAR_TEXTURE := "res://assets/ui/topbar/topbar_stone_tile.png"
const HUD_BAR_TEXTURE_2X := "res://assets/ui/topbar/topbar_stone_tile_2x.png"
const HUD_DIVIDER_LEFT := "res://assets/ui/topbar/topbar_divider_left.png"
const HUD_DIVIDER_RIGHT := "res://assets/ui/topbar/topbar_divider_right.png"
const HUD_DIVIDER_LEFT_2X := "res://assets/ui/topbar/topbar_divider_left_2x.png"
const HUD_DIVIDER_RIGHT_2X := "res://assets/ui/topbar/topbar_divider_right_2x.png"
const HUD_FONT := "res://assets/fonts/Cinzel.ttf"
const HUD_MARGIN := 16.0
const HUD_CENTER_LEFT := 440.0
const HUD_CENTER_RIGHT := 840.0
const HUD_SCORE_LEFT := 864.0
const HUD_SCORE_RIGHT := 1264.0
const HUD_GEMS_RIGHT := 416.0
const HUD_PLAYER_BOX := Vector2(92.0, 60.0)
const HUD_SCORE_PIP := 14.0
const HUD_SCORE_PIP_GAP := 10.0
const HUD_P1_COLOR := Color(0.420, 0.780, 1.0, 1.0)
const HUD_P2_COLOR := Color(1.0, 0.580, 0.322, 1.0)
const HUD_LEAD_COLOR := Color(1.0, 0.86, 0.38, 1.0)
const HUD_TIED_COLOR := Color(0.86, 0.90, 0.94, 1.0)
const HUD_PIP_EMPTY := Color(0.22, 0.25, 0.30, 1.0)
const MATCH_WIN_P1_TEXTURE := "res://assets/sprites/match_win_p1.png"
const MATCH_WIN_P2_TEXTURE := "res://assets/sprites/match_win_p2.png"
const DUNGEON_DIR := "res://assets/ui/dungeon/"
const DUNGEON_TITLE_BG := "res://assets/ui/dungeon/title_bg.png"
const DUNGEON_VICTORY_BG := "res://assets/ui/dungeon/victory_bg.png"
const DUNGEON_FLAME_PREFIX := "torch_flame_"
const DUNGEON_PLATE_SIZE := Vector2(1920.0, 1080.0)
const DUNGEON_TORCH_LEFT_PLATE := Vector2(189.0, 431.0)
const DUNGEON_TORCH_RIGHT_PLATE := Vector2(1729.0, 431.0)
const DUNGEON_FLAME_FRAME := Vector2(96.0, 168.0)
const DUNGEON_FLAME_BASE := Vector2(48.0, 162.0)
const DUNGEON_VICTORY_TABLET_PLATE := Rect2(484.0, 228.0, 956.0, 422.0)
const DUNGEON_TITLE_TABLET_PLATE := Rect2(500.0, 508.0, 920.0, 365.0)
const DUNGEON_TABLET_SIDE_PAD := 30.0
const DUNGEON_LIGHT_ENERGY := 0.78
const DUNGEON_LIGHT_RADIUS := 168.0
const DUNGEON_FLAME_FPS := 12.0
const MATCH_WIN_P1_CLIPS: PackedStringArray = [
	"res://assets/sfx/match_win_p1_01.wav",
	"res://assets/sfx/match_win_p1_02.wav",
]
const MATCH_WIN_P2_CLIPS: PackedStringArray = [
	"res://assets/sfx/match_win_p2_01.wav",
	"res://assets/sfx/match_win_p2_02.wav",
]
const MATCH_WIN_STING := "res://assets/sfx/match_win_sting.ogg"
const TOTAL_VICTORY_CLIPS: PackedStringArray = [
	"res://assets/sfx/total_victory_01.wav",
	"res://assets/sfx/total_victory_02.wav",
]
const MATCH_WIN_VO_DELAY := 0.3
const TOTAL_VICTORY_GAP := 0.25
const MATCH_WIN_STING_FADE := 0.45
const MATCH_WIN_INTRO := 0.48
const MATCH_WIN_HOLD := 2.4
const HEART_SIZE := 9.0
const HEART_GAP := 2.0
const HEART_FEET_Y := 22.0
const HEART_FLASH := 0.22
const HEART_FILL := Color(0.92, 0.18, 0.22, 1.0)
const HEART_EMPTY := Color(0.28, 0.16, 0.18, 0.55)
const HEART_OUTLINE := Color(0.06, 0.04, 0.05, 0.92)

# Arena decorations. Visual only: no collision, seeded per round.
const DECOR_FLOOR_COUNT_MIN := 4
const DECOR_FLOOR_COUNT_MAX := 7
const DECOR_FLOOR_SIZE_MIN := 48.0
const DECOR_FLOOR_SIZE_MAX := 64.0
const DECOR_FLOOR_WALL_CLEARANCE := 20.0
const DECOR_FLOOR_SPAWN_CLEARANCE := 64.0
const DECOR_FLOOR_SEPARATION := 56.0
const DECOR_FLOOR_EDGE_INSET := 48.0
const DECOR_FLOOR_ROTATION_MAX := 0.32
const DECOR_FLOOR_Z := -16
const DECOR_WALL_TILES_PER_STAMP := 7.0
const DECOR_WALL_STAMP_MAX := 6
const DECOR_WALL_STAMP_SIZE_MIN := 40.0
const DECOR_WALL_STAMP_SIZE_MAX := 72.0
const DECOR_WALL_PATCH_SIZE_MIN := 28.0
const DECOR_WALL_PATCH_SIZE_MAX := 50.0
const DECOR_WALL_STAMP_OPACITY := 0.85
const DECOR_WALL_Z := -3
const DECOR_WALL_TILE := 32.0
const DECOR_WALL_SINGLE_TILE_CHANCE := 0.15
const DECOR_WALL_SMALL_PIECE_TILES := 3
const DECOR_WALL_SMALL_PIECE_MAX := 1
## Moss, soot, and lichen patches draw smaller than the linear stamps.
const DECOR_WALL_PATCH_STAMPS: PackedStringArray = [
	"res://assets/decor/wall/wall_lava_1.png",
	"res://assets/decor/wall/wall_lava_2.png",
	"res://assets/decor/wall/wall_cave_1.png",
	"res://assets/decor/wall/wall_cave_3.png",
	"res://assets/decor/wall/wall_cathedral_2.png",
	"res://assets/decor/wall/wall_cathedral_3.png",
]

# --- Character drawing and animation ---
# Champion, Zombie, and Demon frames are 128x128. Champion keeps the old 76.8 px
# canvas height. Zombies are 1.5x the previous one-third size. Demon is 1.3x the Champion.
const PLAYER_DRAW_SCALE := 0.60
const ZOMBIE_SIZE_SCALE := 0.5
const ZOMBIE_DRAW_SCALE := 0.60 * ZOMBIE_SIZE_SCALE
const ZOMBIE_EYE_GLOW_LIFT := 9.0
const DEMON_DRAW_SCALE := 0.78
const ROBOT_DRAW_SCALE := DEMON_DRAW_SCALE
const CHAMPION_FRAME_MS := 90.0
const ZOMBIE_FRAME_MS := 60.0
const DEMON_FRAME_MS := 90.0
const PLAYER_MOVE_FPS := 1000.0 / CHAMPION_FRAME_MS
const ZOMBIE_MOVE_FPS := 1000.0 / ZOMBIE_FRAME_MS
const ROBOT_MOVE_FPS := 1000.0 / DEMON_FRAME_MS
const CHAMPION_CANVAS := 128.0
const ZOMBIE_CANVAS := 128.0
const DEMON_CANVAS := 128.0
const CHAMPION_DIRS: PackedStringArray = ["down", "up", "right", "left", "up_right", "up_left"]
const CHAMPION_FRAME_COUNT := 10
const ZOMBIE_FRAME_COUNT := 10
const DEMON_FRAME_COUNT := 10
const HELD_GEM_DRAW_HEIGHT := 15.0
const DEMON_SHOT_DRAW_SCALE := 0.078
const RUN_FRAMES: PackedStringArray = ["run0", "run1", "run2"]
const ROBOT_WALK_FRAMES: PackedStringArray = ["walk0", "walk1", "walk2", "walk3", "walk4", "walk5", "walk6", "walk7"]
const CLIMB_FRAMES: PackedStringArray = ["climb0", "climb1"]
const DOWN_MOVE_FRAMES: PackedStringArray = ["idle", "wide"]
const ROUND_END_HOLD := 1.15
const ENEMY_DEFEAT_HOLD := 0.34
const PICKUP_DRAW_SCALE := 0.040
const POWERUP_DRAW_SCALE := 0.42
const BULLET_DRAW_SCALE := 0.090
const FIREBALL_DRAW_SCALE := 0.145
const SPAWN_DRAW_SCALE := 0.62
const POWERUP_SOURCE_SIZE := 96.0
const BULLET_SOURCE_SIZE := 378.0
const GEM_SOURCE_SIZE := 864.0
const FIREBALL_SOURCE_SIZE := 362.0
const SPAWN_SOURCE_SIZE := 128.0
const GEM_TEXTURE := "res://assets/sprites/gem_blue.png"
const BOLT_TEXTURE := "res://assets/sprites/bolt.png"
const FIREBALL_TEXTURE := "res://assets/sprites/fireball.png"
const FIREBALL_FLIGHT_TIME := 0.55
# Ground marks are world-sized in the 1280x720 design space, so they stay put
# when the internal viewport draws at 720p, 1080p, or 4K.
const SPLAT_HIT_SIZE := 58.0
const SPLAT_KILL_SIZE := 70.0
const SPLAT_OIL_SIZE := 82.0
# Previous death mark was 196 wide. The pool is now about three times that,
# with long splashes and droplets reaching the edge of this drawing.
const SPLAT_DEATH_SIZE := 600.0
const SPLAT_DEATH_SPREAD_TIME := 0.28
const SPLAT_DEATH_SPREAD_START := 0.20
const SPLAT_SIZE_JITTER := 0.16
const SPLAT_SPLASH_TIME := 0.20
const SPLAT_DEATH_SPLASH_TIME := 0.34
const SPLAT_LAYER_Z := -10
## Whole splat layer, including droplets, draws at 70% of the previous opacity.
const SPLAT_OPACITY := 0.7
const SPLAT_LIFETIME := 3.0
const SPLAT_FADE_TIME := 0.6
## New splat art fills its canvas. This keeps the visible mark near the old padded size.
const SPLAT_VISIBLE_FILL := 0.58
const SPLAT_DROPLET_FILL := 0.61


static func draw_scale_for_texture(texture: Texture2D, base_scale: float, source_size: float) -> float:
	if texture == null or texture.get_width() <= 0:
		return base_scale
	return base_scale * source_size / float(texture.get_width())


const POWERUP_DURATION := 8.0
const POWERUP_RESPAWN := 9.0

const PICKUP_EDGE_CHANCE := 0.30
## Edge samples are measured from the playable rect, so this band still sits
## inside the larger inset. Scaled down from 108 so the strip stays a rim band
## after the inset grew from 54 to 100.
const PICKUP_EDGE_BAND := 80.0
const PICKUP_INSET := 100.0
const PICKUP_MIN_SEPARATION := 118.0
const PICKUP_PLAYER_CLEARANCE := 92.0
const PICKUP_PLACE_ATTEMPTS := 80
const PICKUP_FAR_DISTANCE := 280.0
const PICKUP_FAR_SAMPLE_COUNT := 28

# --- Player ---
const PLAYER_SPEED := 255.0
const PLAYER_LIVES := 5
const PLAYER_INVULN_TIME := 1.4
const PLAYER_RADIUS := 16.0
const PLAYER_SPAWN := Vector2(640, 400)
const PLAYER_FIRE_RATE := 4.0
const PLAYER_FIRE_RATE_POWERED := 9.0
const PLAYER_MOVE_DEADZONE := 0.22
const PLAYER_AIM_DEADZONE := 0.38
const PLAYER_HIT_KNOCKBACK := 220.0

# --- Projectiles ---
const BULLET_SPEED := 560.0
const BULLET_LIFETIME := 1.15
const BULLET_DAMAGE := 1
const BULLET_RADIUS := 6.0

# --- Director mana ---
# Five discrete blocks. A Zombie cluster costs 1, a Robot 3, a wall 2.
# Start with 2 blocks and refill about one block every 2 seconds.
const MANA_BLOCKS := 5
const MANA_MAX := 5.0
const MANA_START := 2.0
const MANA_RECHARGE_PER_SEC := 0.5
const MANA_FAIL_FEEDBACK_TIME := 0.85
const SPAWN_EDGE_INSET := 34.0
## Marker path sits just below the HUD bar so the top edge stays fully visible.
const SPAWN_MARKER_TOP := 124.0
const SPAWN_EDGE_PADDING := 90.0
## Extra horizontal pull so the four corner spawns sit more evenly on the 16:9 rim.
const SPAWN_CORNER_INSET_X := 210.0
const OVERLORD_STICK_DEADZONE := 0.38

# --- Zombie (fast chaser; catalog id remains goblin) ---
# A-button spawns drop a group of small Zombies for one mana charge.
# Horde Zombies use the same small size and arrive as 30 singles.
const GOBLIN_SPEED := 158.4
const GOBLIN_HEALTH := 1
const GOBLIN_MANA_COST := 1.0
const GOBLIN_RADIUS := 16.0 * ZOMBIE_SIZE_SCALE
const ZOMBIE_GROUP_COUNT := 3
const ZOMBIE_GROUP_SPREAD := 18.0

# --- Robot (slow blocker; catalog id remains tank) ---
const TANK_SPEED := 74.0
const TANK_HEALTH := 4
const TANK_ARMOUR := 8
const TANK_MANA_COST := 3.0
const TANK_RADIUS := 30.0
const TANK_SIT_DISTANCE := 8.0
const TANK_BLOCK_LOOKAHEAD := 96.0
const ROBOT_SHOT_INTERVAL := 1.0
const ROBOT_SHOT_SPEED := 340.0
const ROBOT_SHOT_LIFETIME := 2.2
const ROBOT_SHOT_RADIUS := 7.0

# Shared enemy contact
const ENEMY_CONTACT_DAMAGE := 1
const ENEMY_HIT_FLASH := 0.12

# --- Input ---
const STICK_DEADZONE := 0.22
const JOYPAD_DEVICE_MAX := 8
## Virtual device IDs used only by the keyboard fallback.
const KEYBOARD_PLAYER_DEVICE := -2
const KEYBOARD_DIRECTOR_DEVICE := -3

# --- Overlord ultimate ---
# Separate from mana. Fills steadily from empty to full, then waits for LB or RB.
# Using an available ability empties the bar. Unavailable picks do not spend it.
const ULTIMATE_MAX := 100.0
const ULTIMATE_FILL_TIME := 28.0
const ULTIMATE_READY_EPSILON := 0.05

# Fireball (LB): warning, then a burning blob about 4.5 Champion widths across.
const CHAMPION_DRAWN_SIZE := 64.0
const FLAME_SIZE_MULT := 4.5
const FLAME_WARNING_TIME := 1.0
const FLAME_BURN_TIME := 6.0
const FLAME_EDGE_PAD := 8.0
const FLAME_STRIP_COUNT := 5
const FLAME_STRIP_SPACING_MULT := 0.50
## Meteor ultimate. One circle replaces the old five-patch strip.
const FLAME_ULT_DIAMETER := 230.0
const FLAME_ULT_WARNING := 2.0
const FLAME_ULT_METEOR_TIME := 0.45
const FLAME_ULT_FADE := 0.5
const FLAME_ULT_RING_TEXTURE := "res://assets/abilities/ult_target_ring.png"
const FLAME_ULT_METEOR_TEXTURE := "res://assets/abilities/ult_meteor.png"
const FLAME_ULT_FIRE_TEXTURE := "res://assets/abilities/ult_ground_fire.png"
const FLAME_ULT_METEOR_SIZE := 108.0
const FLAME_ULT_LIGHT_RADIUS_MULT := 1.9
const FLAME_ULT_LIGHT_ENERGY := 3.4
const FLAME_ULT_WARN_LIGHT_ENERGY := 0.85
const FLAME_ULT_SHAKE_TIME := 0.18
const FLAME_ULT_SHAKE_AMP := 4.5
const FLAME_ULT_EMBER_COUNT := 14

# Horde (RB): exactly this many small Zombies from the aim marker, spread and staggered.
const HORDE_COUNT := 30
const HORDE_ARRIVAL_TIME := 1.8
const HORDE_SPREAD := 18.0

# Temporary Overlord barrier (X). Funnel tool, not a spawn.
const BARRIER_MANA_COST := 2.0
const BARRIER_DURATION := 4.5
const BARRIER_MAX_ACTIVE := 2
const BARRIER_FADE_TIME := 1.2
const BARRIER_LENGTH := 148.0
const BARRIER_THICKNESS := 28.0
const BARRIER_CHAMPION_CLEARANCE := 56.0

# Champion hurt voice clips. One is chosen at random on each successful hit.
const CHAMPION_HURT_CLIPS: PackedStringArray = [
	"res://assets/audio/champion_hurt_01.wav",
	"res://assets/audio/champion_hurt_02.wav",
	"res://assets/audio/champion_hurt_03.wav",
	"res://assets/audio/champion_hurt_04.wav",
	"res://assets/audio/champion_hurt_05.wav",
]
# Champion crossbow takes. One plays at random, never twice in a row.
const CHAMPION_SHOT_CLIPS: PackedStringArray = [
	"res://assets/audio/crossbow_01.wav",
	"res://assets/audio/crossbow_02.wav",
	"res://assets/audio/crossbow_03.wav",
	"res://assets/audio/crossbow_04.wav",
	"res://assets/audio/crossbow_05.wav",
	"res://assets/audio/crossbow_06.wav",
	"res://assets/audio/crossbow_07.wav",
]
const CHAMPION_SHOT_PLAYER_COUNT := 2
const CHAMPION_SHOT_DB := -8.0
const CHAMPION_SHOT_PITCH := 0.04
const CHAMPION_SHOT_COOLDOWN := 0.08

# Zombie spawn voice clips. A regular spawn plays one voice. Horde bursts play
# 5 or 6 staggered voices, chosen at random each use. The player pool is large
# enough that those clips can overlap without cutting each other off.
const ZOMBIE_SPAWN_CLIPS: PackedStringArray = [
	"res://assets/audio/zombie_spawn_01.wav",
	"res://assets/audio/zombie_spawn_02.wav",
	"res://assets/audio/zombie_spawn_03.wav",
	"res://assets/audio/zombie_spawn_04.wav",
	"res://assets/audio/zombie_spawn_05.wav",
	"res://assets/audio/zombie_spawn_06.wav",
]
const ZOMBIE_SPAWN_PLAYER_COUNT := 6
const HORDE_SPAWN_SFX_COUNT_MIN := 5
const HORDE_SPAWN_SFX_COUNT_MAX := 6
const HORDE_SPAWN_SFX_GAP := 0.16

# Demon spawn voice clips.
const DEMON_SPAWN_CLIPS: PackedStringArray = [
	"res://assets/audio/demon_spawn_01.wav",
	"res://assets/audio/demon_spawn_02.wav",
	"res://assets/audio/demon_spawn_03.wav",
	"res://assets/audio/demon_spawn_04.wav",
]
const DEMON_SPAWN_PLAYER_COUNT := 3

# Demon gem-turret fireball clips. Same bus and volume as the Champion crossbow.
const DEMON_FIREBALL_CLIPS: PackedStringArray = [
	"res://assets/audio/demon_fireball_01.wav",
	"res://assets/audio/demon_fireball_02.wav",
	"res://assets/audio/demon_fireball_03.wav",
	"res://assets/audio/demon_fireball_04.wav",
]
const DEMON_FIREBALL_PLAYER_COUNT := 3

# Overlord power voice clips. These replace the earlier synthesised ability tones.
const POWER_FIRE_SFX := "res://assets/audio/power_fire.wav"
const POWER_HORDE_SFX := "res://assets/audio/power_horde.wav"
const POWER_BARRIER_SFX := "res://assets/audio/power_barrier.wav"
## Owner-recorded ultimate-ready takes. One plays at random, never twice in a row.
const ULTIMATE_READY_CLIPS: PackedStringArray = [
	"res://assets/sfx/ultimate_ready_01.wav",
	"res://assets/sfx/ultimate_ready_02.wav",
	"res://assets/sfx/ultimate_ready_03.wav",
	"res://assets/sfx/ultimate_ready_04.wav",
]
## Owner-recorded gem collect clips. One plays at random, never twice in a row.
const GEM_PING_CLIPS: PackedStringArray = [
	"res://assets/audio/gem_ping_01.wav",
	"res://assets/audio/gem_ping_02.wav",
	"res://assets/audio/gem_ping_03.wav",
]
const GEM_PING_PITCH := 1.0
const GEM_PING_PLAYER_COUNT := 3
## Owner-recorded 'Begin' takes. One plays at random at the start of every round.
const ROUND_START_CLIPS: PackedStringArray = [
	"res://assets/audio/round_begin_01.wav",
	"res://assets/audio/round_begin_02.wav",
	"res://assets/audio/round_begin_03.wav",
]
const TITLE_MUSIC_PATH := "res://assets/audio/title_music.mp3"
const TITLE_MUSIC_DB := -5.0
const TITLE_MUSIC_FADE := 0.3
const MATCH_MUSIC_PATH := "res://assets/audio/match_music.mp3"
const MATCH_MUSIC_DB := -20.0
const MATCH_MUSIC_FADE := 0.4
const SPAWN_MARKER_RADIUS := 11.0
const AIM_DPAD_STEP := 0.0


static func flame_radius() -> float:
	return CHAMPION_DRAWN_SIZE * FLAME_SIZE_MULT * 0.5


static func flame_ult_radius() -> float:
	return FLAME_ULT_DIAMETER * 0.5


static func ultimate_fill_per_sec() -> float:
	return ULTIMATE_MAX / ULTIMATE_FILL_TIME
