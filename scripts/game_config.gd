extends Node

## Tuning values for Brakelap.
## Change numbers here; gameplay scripts read these constants.

# --- Arena (viewport is 1280x720) ---
const ARENA_SIZE := Vector2(1280, 720)
const ARENA_MARGIN := 36.0
const HUD_TOP := 78.0

# --- Pickup placement ---
# Each round, 5 objectives and the fire-rate power-up are placed at random.
# PICKUP_EDGE_CHANCE is the chance a pickup lands in the edge band rather than
# further in. Raise it to hug the walls more; lower it to allow more inner spots.
const OBJECTIVE_COUNT := 5
const OBJECTIVE_RADIUS := 14.0
const OBJECTIVE_COLLECT_RADIUS := 22.0
const POWERUP_RADIUS := 14.0
const FLOOR_KINDS: PackedStringArray = ["grass", "mud", "sand"]

# --- Toon character drawing and animation ---
# Scales fit the HD Kenney poses to readable arena sizes. Robot stays the big one.
const PLAYER_DRAW_SCALE := 0.30
const ZOMBIE_DRAW_SCALE := 0.30
const ROBOT_DRAW_SCALE := 0.44
const PLAYER_MOVE_FPS := 12.0
const ZOMBIE_MOVE_FPS := 14.0
const ROBOT_MOVE_FPS := 6.0
const RUN_FRAMES: PackedStringArray = ["run0", "run1", "run2"]
const ROBOT_WALK_FRAMES: PackedStringArray = ["walk0", "walk1", "walk2", "walk3", "walk4", "walk5", "walk6", "walk7"]
const CLIMB_FRAMES: PackedStringArray = ["climb0", "climb1"]
const DOWN_MOVE_FRAMES: PackedStringArray = ["idle", "wide"]
const ROUND_END_HOLD := 0.55
const ENEMY_DEFEAT_HOLD := 0.34
const PICKUP_DRAW_SCALE := 0.34
const POWERUP_DRAW_SCALE := 0.42
const BULLET_DRAW_SCALE := 0.55
const SPAWN_DRAW_SCALE := 0.62
const POWERUP_SOURCE_SIZE := 96.0
const BULLET_SOURCE_SIZE := 48.0
const SPAWN_SOURCE_SIZE := 128.0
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


static func draw_scale_for_texture(texture: Texture2D, base_scale: float, source_size: float) -> float:
	if texture == null or texture.get_width() <= 0:
		return base_scale
	return base_scale * source_size / float(texture.get_width())

const POWERUP_DURATION := 8.0
const POWERUP_RESPAWN := 9.0
const PICKUP_EDGE_CHANCE := 0.82
const PICKUP_EDGE_BAND := 108.0
const PICKUP_INSET := 54.0
const PICKUP_MIN_SEPARATION := 118.0
const PICKUP_PLAYER_CLEARANCE := 92.0
const PICKUP_PLACE_ATTEMPTS := 80

# --- Player ---
const PLAYER_SPEED := 255.0
const PLAYER_LIVES := 3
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
const MANA_MAX := 100.0
const MANA_START := 58.0
const MANA_RECHARGE_PER_SEC := 13.0
const MANA_FAIL_FEEDBACK_TIME := 0.85
const SPAWN_EDGE_INSET := 34.0
const SPAWN_EDGE_PADDING := 90.0

# --- Zombie (fast chaser; catalog id remains goblin) ---
const GOBLIN_SPEED := 198.0
const GOBLIN_HEALTH := 1
const GOBLIN_MANA_COST := 12.0
const GOBLIN_RADIUS := 16.0

# --- Robot (slow blocker; catalog id remains tank) ---
const TANK_SPEED := 74.0
const TANK_HEALTH := 8
const TANK_MANA_COST := 36.0
const TANK_RADIUS := 30.0
const TANK_SIT_DISTANCE := 8.0
const TANK_BLOCK_LOOKAHEAD := 96.0

# Shared enemy contact
const ENEMY_CONTACT_DAMAGE := 1
const ENEMY_HIT_FLASH := 0.12

# --- Input ---
const STICK_DEADZONE := 0.22
const JOYPAD_DEVICE_MAX := 8
## Virtual device IDs used only by the keyboard fallback.
const KEYBOARD_PLAYER_DEVICE := -2
const KEYBOARD_DIRECTOR_DEVICE := -3
