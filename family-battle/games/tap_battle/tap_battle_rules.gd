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

var player_one_taps := 0
var player_two_taps := 0

var _family: FamilyModeConfig
var _paused_state := State.READY


func _init(family: FamilyModeConfig = null) -> void:
	_family = family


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
			player_one_taps += 1
			player_one_score = _points(player, player_one_taps)
		GameSession.Player.TWO:
			player_two_taps += 1
			player_two_score = _points(player, player_two_taps)
		_:
			return false
	return true


@warning_ignore("integer_division")
func _points(player: GameSession.Player, taps: int) -> int:
	if _family == null or not _family.applies_to(player):
		return taps
	return (taps * FamilyModeConfig.TAP[_family.level] + 50) / 100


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
	var final := GameResult.new(player_one_score, player_two_score)
	if _family != null:
		final.detail = "Player 1 · %d taps → %d points\nPlayer 2 · %d taps → %d points" % [
			player_one_taps, player_one_score, player_two_taps, player_two_score,
		]
	return final
