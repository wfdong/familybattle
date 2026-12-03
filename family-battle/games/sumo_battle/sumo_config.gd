class_name SumoConfig
extends RefCounted

const HZ := 120
const STEP := 1.0 / HZ
const ROUND_TICKS := 30 * HZ
const SHRINK_START := 10 * HZ
const START_TICKS := 3 * HZ
const NEXT_TICKS := 2 * HZ
const FEEDBACK_TICKS := HZ
const WINS := 3

const ARENA_RADIUS := 285.0
const MIN_RADIUS := ARENA_RADIUS * 0.55
const BODY_RADIUS := 49.0
const SPAWN_DISTANCE := 130.0
const MAX_SPEED := 380.0
const ACCELERATION := 1440.0
const BRAKE := 880.0
const RESTITUTION := 0.12
const JOYSTICK_RADIUS := 72.0
const DEAD_ZONE := 0.16


static func radius_at(ticks: int) -> float:
	var progress := clampf(float(ticks - SHRINK_START) / (ROUND_TICKS - SHRINK_START), 0.0, 1.0)
	return lerpf(ARENA_RADIUS, MIN_RADIUS, smoothstep(0.0, 1.0, progress))
