class_name AirHockeyRules
extends RefCounted

enum State { READY, COUNTDOWN, PLAYING, GOAL_SCORED, PAUSED, FINISHED }
enum Countdown { SERVE, RECOVERY, RESUME }

const Config := preload("res://games/air_hockey/air_hockey_config.gd")
const Player := GameSession.Player

var state := State.READY
var countdown := Countdown.SERVE
var remaining := 0.0
var player_one_score := 0
var player_two_score := 0
var last_scorer := Player.NONE
var serve_toward := Player.NONE
var recovery_side := 1

var _paused_state := State.READY


func start(first_serve: GameSession.Player) -> bool:
	if state != State.READY or (first_serve != Player.ONE and first_serve != Player.TWO):
		return false
	serve_toward = first_serve
	recovery_side = 1 if first_serve == Player.ONE else -1
	_begin_countdown(Countdown.SERVE, Config.START_COUNTDOWN)
	return true


func advance(delta: float) -> void:
	if delta <= 0.0 or not is_finite(delta):
		return
	if state != State.COUNTDOWN and state != State.GOAL_SCORED:
		return
	remaining = maxf(remaining - delta, 0.0)
	if remaining > 0.000001:
		return
	if state == State.GOAL_SCORED:
		serve_toward = Player.TWO if serve_toward == Player.ONE else Player.ONE
		_begin_countdown(Countdown.SERVE, Config.NEXT_COUNTDOWN)
	else:
		remaining = 0.0
		state = State.PLAYING


func score(player: GameSession.Player) -> bool:
	if state != State.PLAYING:
		return false
	match player:
		Player.ONE:
			player_one_score += 1
		Player.TWO:
			player_two_score += 1
		_:
			return false
	last_scorer = player
	var won := maxi(player_one_score, player_two_score) >= Config.GOALS_TO_WIN
	state = State.FINISHED if won else State.GOAL_SCORED
	remaining = 0.0 if won else Config.GOAL_HOLD
	return true


func recover() -> bool:
	if state != State.PLAYING:
		return false
	recovery_side *= -1
	_begin_countdown(Countdown.RECOVERY, Config.RECOVERY_COUNTDOWN)
	return true


func pause() -> bool:
	if state != State.COUNTDOWN and state != State.PLAYING and state != State.GOAL_SCORED:
		return false
	_paused_state = state
	state = State.PAUSED
	return true


func resume() -> bool:
	if state != State.PAUSED:
		return false
	if _paused_state == State.PLAYING:
		_begin_countdown(Countdown.RESUME, Config.RESUME_COUNTDOWN)
	else:
		state = _paused_state
	_paused_state = State.READY
	return true


func serve_velocity() -> Vector2:
	if countdown == Countdown.RECOVERY:
		return Vector2(recovery_side * Config.SERVE_SPEED, 0)
	var direction := 1.0 if serve_toward == Player.ONE else -1.0
	return Vector2(Config.SERVE_SLOPE, 1.0).normalized() * direction * Config.SERVE_SPEED


func result() -> GameResult:
	if state == State.FINISHED:
		return GameResult.new(player_one_score, player_two_score)
	return null


func _begin_countdown(kind: Countdown, seconds: float) -> void:
	countdown = kind
	remaining = seconds
	state = State.COUNTDOWN
