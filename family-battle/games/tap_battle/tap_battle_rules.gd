class_name TapBattleRules
extends RefCounted

enum State { READY, COUNTDOWN, PLAYING, PAUSED, FINISHED }

const COUNTDOWN_SECONDS := 3.0
const ROUND_SECONDS := 10.0
const TIME_EPSILON := 0.000000001

var state := State.READY
var countdown_left := COUNTDOWN_SECONDS
var round_left := ROUND_SECONDS
var player_one_score := 0
var player_two_score := 0

var _paused_state := State.READY


func start() -> bool:
	if state != State.READY:
		return false
	state = State.COUNTDOWN
	return true


func advance(delta: float) -> void:
	if delta <= 0.0 or not is_finite(delta):
		return
	if state == State.COUNTDOWN:
		if delta + TIME_EPSILON < countdown_left:
			countdown_left -= delta
			return
		delta = maxf(delta - countdown_left, 0.0)
		countdown_left = 0.0
		state = State.PLAYING
	if state == State.PLAYING:
		round_left = maxf(round_left - delta, 0.0)
		if round_left <= TIME_EPSILON:
			round_left = 0.0
			state = State.FINISHED


func score(player: GameSession.Player) -> bool:
	if state != State.PLAYING:
		return false
	match player:
		GameSession.Player.ONE:
			player_one_score += 1
		GameSession.Player.TWO:
			player_two_score += 1
		_:
			return false
	return true


func pause() -> bool:
	if state != State.COUNTDOWN and state != State.PLAYING:
		return false
	_paused_state = state
	state = State.PAUSED
	return true


func resume() -> bool:
	if state != State.PAUSED:
		return false
	state = _paused_state
	_paused_state = State.READY
	return true


func result() -> GameResult:
	if state != State.FINISHED:
		return null
	return GameResult.new(player_one_score, player_two_score)
