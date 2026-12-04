class_name AirHockeyConfig
extends RefCounted

const SIZE := Vector2(660, 990)
const CENTER := SIZE * 0.5
const PUCK_RADIUS := 24.0
const PADDLE_RADIUS := 54.0
const GRAB_RADIUS := 90.0
const POST_RADIUS := 9.0
const GOAL_DEPTH := 2.0 * PUCK_RADIUS + 4.0
const GOAL_LEFT := SIZE.x * 0.325
const GOAL_RIGHT := SIZE.x - GOAL_LEFT
const THROAT_LEFT := GOAL_LEFT + POST_RADIUS + PUCK_RADIUS
const THROAT_RIGHT := GOAL_RIGHT - POST_RADIUS - PUCK_RADIUS
const POSTS := [
	Vector2(GOAL_LEFT, 0), Vector2(GOAL_RIGHT, 0),
	Vector2(GOAL_LEFT, SIZE.y), Vector2(GOAL_RIGHT, SIZE.y),
]

const GOALS_TO_WIN := 5
const START_COUNTDOWN := 3.0
const NEXT_COUNTDOWN := 2.0
const RESUME_COUNTDOWN := 1.0
const GOAL_HOLD := 0.7
const RECOVERY_COUNTDOWN := 1.25

const STEP := 1.0 / 120.0
const SERVE_SPEED := 430.0
const SERVE_SLOPE := 0.18
const MAX_PUCK_SPEED := 1800.0
const MAX_PADDLE_SPEED := 2400.0
const WALL_RESTITUTION := 0.95
const PADDLE_RESTITUTION := 0.94
const DRAG_RATE := 0.13
const LOW_SPEED := 45.0
const LOW_SPEED_SECONDS := 2.0
const TRAP_SECONDS := 0.25
const MAX_IMPACTS_PER_STEP := 12
const POSITION_TOLERANCE := 0.08

const ONE_REGION := Rect2(0, CENTER.y, SIZE.x, CENTER.y)
const TWO_REGION := Rect2(0, 0, SIZE.x, CENTER.y)
const ONE_START := Vector2(CENTER.x, SIZE.y - 138.0)
const TWO_START := Vector2(CENTER.x, 138.0)


static func clamp_paddle(player: GameSession.Player, point: Vector2, radius: float = PADDLE_RADIUS) -> Vector2:
	var top := CENTER.y if player == GameSession.Player.ONE else 0.0
	return Vector2(
		clampf(point.x, radius, SIZE.x - radius),
		clampf(point.y, top + radius, top + CENTER.y - radius)
	)


static func goal_clear(x: float, tolerance := 0.0) -> bool:
	return x >= THROAT_LEFT - tolerance and x <= THROAT_RIGHT + tolerance
