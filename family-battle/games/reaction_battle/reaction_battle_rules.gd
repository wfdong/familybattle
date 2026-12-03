class_name ReactionBattleRules
extends RefCounted

enum State { READY, WAIT, ARMED, GO, RESOLVING, ROUND_RESULT, MATCH_RESULT, PAUSED }
enum Outcome { NONE, REACTION, FALSE_START, DRAW, FALSE_START_DRAW, TIMEOUT }

const Player := GameSession.Player
const WAIT_USEC := 500_000
const MIN_ARMED_USEC := 1_000_000
const MAX_ARMED_USEC := 4_500_000
const DRAW_USEC := 10_000
const TIMEOUT_USEC := 5_000_000
const WIN_POINTS := 3
const NO_PRESS := -1

var state := State.READY
var outcome := Outcome.NONE
var round_winner := Player.NONE
var player_one_score := 0
var player_two_score := 0
var signal_state: State:
	get:
		return _reaction_phase if state == State.RESOLVING else state

var _round_started_at := 0
var _phase_deadline := 0
var _armed_usec := 0
var _go_at := 0
var _reaction_phase := State.READY
var _presses := PackedInt64Array([NO_PRESS, NO_PRESS])


func start_round(now: int, armed_usec: int) -> bool:
	if state != State.READY and state != State.ROUND_RESULT and state != State.PAUSED:
		return false
	if armed_usec < MIN_ARMED_USEC or armed_usec > MAX_ARMED_USEC:
		return false
	_clear_round()
	_round_started_at = now
	_armed_usec = armed_usec
	_phase_deadline = now + WAIT_USEC
	state = State.WAIT
	return true


func advance(now: int) -> void:
	match state:
		State.WAIT:
			if now >= _phase_deadline:
				state = State.ARMED
				_phase_deadline = now + _armed_usec
		State.ARMED:
			if now >= _phase_deadline:
				state = State.GO
				_go_at = now
		State.GO:
			if now >= _go_at + TIMEOUT_USEC:
				_resolve(Outcome.TIMEOUT, Player.NONE)
		State.RESOLVING:
			# Allow arrivals exactly on the boundary. A subsequent update settles it.
			if now > _earliest_press() + DRAW_USEC:
				_resolve_presses()


func press(player: GameSession.Player, at: int) -> bool:
	if player != Player.ONE and player != Player.TWO:
		return false
	var phase := signal_state
	if phase != State.WAIT and phase != State.ARMED and phase != State.GO:
		return false
	if at < _round_started_at or _presses[player - 1] != NO_PRESS:
		return false
	if phase == State.GO and (at < _go_at or at >= _go_at + TIMEOUT_USEC):
		return false
	# A delayed update can leave resolution pending past its input deadline.
	if state == State.RESOLVING and at > _earliest_press() + DRAW_USEC:
		return false
	_presses[player - 1] = at
	_reaction_phase = phase
	state = State.RESOLVING
	return true


func interrupt() -> bool:
	if state != State.WAIT and state != State.ARMED and state != State.GO and state != State.RESOLVING:
		return false
	_clear_round()
	state = State.PAUSED
	return true


func reaction_usec(player: GameSession.Player) -> int:
	if player != Player.ONE and player != Player.TWO:
		return NO_PRESS
	if outcome != Outcome.REACTION and outcome != Outcome.DRAW:
		return NO_PRESS
	var at := _presses[player - 1]
	# An earlier callback stamp can move the window before a saved later press.
	if at == NO_PRESS or at > _earliest_press() + DRAW_USEC:
		return NO_PRESS
	return at - _go_at


func result() -> GameResult:
	if state != State.MATCH_RESULT:
		return null
	return GameResult.new(player_one_score, player_two_score)


func _clear_round() -> void:
	outcome = Outcome.NONE
	round_winner = Player.NONE
	_presses.fill(NO_PRESS)
	_reaction_phase = State.READY


func _earliest_press() -> int:
	if _presses[0] == NO_PRESS:
		return _presses[1]
	if _presses[1] == NO_PRESS:
		return _presses[0]
	return mini(_presses[0], _presses[1])


func _resolve_presses() -> void:
	var early := _reaction_phase != State.GO
	if _presses[0] != NO_PRESS and _presses[1] != NO_PRESS and absi(_presses[0] - _presses[1]) <= DRAW_USEC:
		_resolve(Outcome.FALSE_START_DRAW if early else Outcome.DRAW, Player.NONE)
		return
	var first_player := Player.ONE if _earliest_press() == _presses[0] else Player.TWO
	if early:
		_resolve(Outcome.FALSE_START, Player.TWO if first_player == Player.ONE else Player.ONE)
	else:
		_resolve(Outcome.REACTION, first_player)


func _resolve(kind: Outcome, winner: GameSession.Player) -> void:
	outcome = kind
	round_winner = winner
	if winner == Player.ONE:
		player_one_score += 1
	elif winner == Player.TWO:
		player_two_score += 1
	state = State.MATCH_RESULT if maxi(player_one_score, player_two_score) >= WIN_POINTS else State.ROUND_RESULT
