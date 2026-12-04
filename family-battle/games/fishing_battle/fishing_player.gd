class_name FishingPlayer
extends RefCounted

enum State { READY_TO_CAST, WAITING, BITE, FEEDBACK, FINISHED }
enum Outcome { NONE, CAUGHT, EARLY, ESCAPED, INTERRUPTED }

const C := preload("res://games/fishing_battle/fishing_config.gd")

var state := State.READY_TO_CAST
var outcome := Outcome.NONE
var score := 0
var caught := 0
var missed := 0
var best := -1
var caught_types: Dictionary[int, int] = {}
var attempts := 0
var fish := -1
var deadline := 0
var _rng := RandomNumberGenerator.new()
var _window_percent: int


func _init(match_seed: int = 0, window_percent: int = 100) -> void:
	_rng.seed = match_seed
	_window_percent = window_percent


@warning_ignore("integer_division")
func _window_usec() -> int:
	return int(C.WINDOWS[fish]) * _window_percent / 100


func act(now: int) -> bool:
	advance(now)
	match state:
		State.READY_TO_CAST:
			fish = C.fish_for_roll(_rng.randi_range(1, 100))
			deadline = now + _rng.randi_range(C.MIN_BITE_USEC, C.MAX_BITE_USEC)
			attempts += 1
			outcome = Outcome.NONE
			state = State.WAITING
		State.WAITING:
			_feedback(Outcome.EARLY, now)
		State.BITE:
			score += C.POINTS[fish]
			caught += 1
			if best < 0 or C.POINTS[fish] > C.POINTS[best]:
				best = fish
			caught_types[fish] = caught_types.get(fish, 0) + 1
			_feedback(Outcome.CAUGHT, now)
		_:
			return false
	return true


func advance(now: int) -> void:
	if now < deadline:
		return
	# Consume deadlines at their original times even if the scene skips a frame.
	if state == State.WAITING:
		state = State.BITE
		deadline += _window_usec()
	if state == State.BITE and now >= deadline:
		_feedback(Outcome.ESCAPED, deadline)
	if state == State.FEEDBACK and now >= deadline:
		state = State.READY_TO_CAST


func interrupt_bite(now: int) -> void:
	if state == State.BITE:
		_feedback(Outcome.INTERRUPTED, now)


func _feedback(kind: Outcome, now: int) -> void:
	outcome = kind
	if kind != Outcome.CAUGHT:
		missed += 1
	state = State.FEEDBACK
	deadline = now + C.FEEDBACK_USEC
