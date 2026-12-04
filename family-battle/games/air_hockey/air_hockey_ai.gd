class_name AirHockeyAI
extends RefCounted

enum Tactic { DEFEND, INTERCEPT, ATTACK, RECOVER }

const C := preload("res://games/air_hockey/air_hockey_config.gd")
const Player := GameSession.Player
const INTERVAL_TICKS := [36, 18, 9]
const SPEED_FRACTION := [0.45, 0.70, 0.95]
const AIM_ERROR := [82.0, 38.0, 15.0]
const MISSES := [0.18, 0.05, 0.0]
const DEFENCE_Y := 125.0
const REACH := C.PADDLE_RADIUS + C.PUCK_RADIUS

var tactic := Tactic.DEFEND
var _level: int
var _rng: RandomNumberGenerator
var _steps_left := 0
var _destination := C.TWO_START


func _init(level: int, seed_value: Variant = null) -> void:
	_level = level
	_rng = AiSchedule.make_rng(seed_value)


func reset() -> void:
	_steps_left = 0
	_destination = C.TWO_START
	tactic = Tactic.DEFEND


func target(paddle: Vector2, puck: Vector2, velocity: Vector2) -> Vector2:
	if _steps_left <= 0:
		_decide(paddle, puck, velocity)
		_steps_left = INTERVAL_TICKS[_level]
	_steps_left -= 1
	return paddle.move_toward(_destination, C.MAX_PADDLE_SPEED * C.STEP * SPEED_FRACTION[_level])


func _decide(paddle: Vector2, puck: Vector2, velocity: Vector2) -> void:
	var error := _rng.randf_range(-AIM_ERROR[_level], AIM_ERROR[_level])
	var destination := Vector2(lerpf(C.CENTER.x, puck.x, 0.33), DEFENCE_Y)
	tactic = Tactic.DEFEND
	# Moving behind a puck close to the goal is unsafe. Meet it from the side.
	if puck.y < DEFENCE_Y + REACH and paddle.y > puck.y and velocity.y < 100.0:
		tactic = Tactic.RECOVER
		if puck.y < C.PADDLE_RADIUS and paddle.y <= C.PADDLE_RADIUS + 1.0:
			# The paddle cannot get goal-side of a puck on this rail.
			# Once it reaches the rail, sweep the puck sideways.
			destination = Vector2(puck.x, C.PADDLE_RADIUS)
		else:
			var side := -1.0 if puck.x > C.CENTER.x else 1.0
			var escape_x := clampf(puck.x + side * (REACH + 18), REACH, C.SIZE.x - REACH)
			destination = Vector2(escape_x, C.PADDLE_RADIUS if absf(paddle.x - puck.x) > REACH else paddle.y)
	elif puck.y < C.CENTER.y + C.PUCK_RADIUS and velocity.y > -330.0:
		tactic = Tactic.ATTACK
		var attack_x := puck.x + velocity.x * (0.06 if _level == AiDifficulty.Level.EASY else 0.12)
		# On hard, contact the puck slightly off-centre towards the opposite goal.
		if _level == AiDifficulty.Level.HARD:
			attack_x += clampf((puck.x - C.CENTER.x) * 0.14, -34.0, 34.0)
		destination = Vector2(attack_x + error * 0.35, puck.y + REACH * 0.75)
	elif velocity.y < -80.0 and _rng.randf() >= MISSES[_level]:
		var arrival := clampf((puck.y - DEFENCE_Y) / -velocity.y, 0.0, 1.1)
		var intercept_x := puck.x
		if _level >= AiDifficulty.Level.NORMAL:
			intercept_x += velocity.x * arrival
		if _level == AiDifficulty.Level.HARD:
			var width := C.SIZE.x - 2 * C.PUCK_RADIUS
			var reflected := fposmod(intercept_x - C.PUCK_RADIUS, 2 * width)
			intercept_x = C.PUCK_RADIUS + minf(reflected, 2 * width - reflected)
		intercept_x = clampf(intercept_x, C.PADDLE_RADIUS, C.SIZE.x - C.PADDLE_RADIUS)
		if absf(intercept_x - paddle.x) <= C.MAX_PADDLE_SPEED * SPEED_FRACTION[_level] * arrival + REACH:
			tactic = Tactic.INTERCEPT
			destination.x = intercept_x + error
	_destination = C.clamp_paddle(Player.TWO, destination)
