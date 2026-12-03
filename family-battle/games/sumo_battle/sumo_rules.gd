class_name SumoRules
extends RefCounted

enum State { READY, COUNTDOWN, PLAYING, ROUND_RESULT, PAUSED, MATCH_RESULT }
enum Outcome { NONE, ONE_WINS, TWO_WINS, DOUBLE_EXIT, TIMEOUT }

const C := preload("res://games/sumo_battle/sumo_config.gd")

var state := State.READY
var outcome := Outcome.NONE
var active_ticks := 0
var remaining := 0
var one_score := 0
var two_score := 0
var _paused_state := State.READY


func start() -> bool:
	if state != State.READY:
		return false
	_countdown(C.START_TICKS)
	return true


func advance_intermission() -> void:
	if state != State.COUNTDOWN and state != State.ROUND_RESULT:
		return
	remaining -= 1
	if remaining != 0:
		return
	if state == State.ROUND_RESULT:
		_countdown(C.NEXT_TICKS)
	else:
		state = State.PLAYING


func step(one: Vector2, two: Vector2) -> void:
	if state != State.PLAYING:
		return
	active_ticks += 1
	var radius := C.radius_at(active_ticks)
	var radius_squared := radius * radius
	var one_out := _is_outside(one, radius_squared)
	var two_out := _is_outside(two, radius_squared)
	if one_out and two_out:
		outcome = Outcome.DOUBLE_EXIT
	elif one_out:
		outcome = Outcome.TWO_WINS
		two_score += 1
	elif two_out:
		outcome = Outcome.ONE_WINS
		one_score += 1
	elif active_ticks >= C.ROUND_TICKS:
		outcome = Outcome.TIMEOUT
	else:
		return

	if maxi(one_score, two_score) >= C.WINS:
		state = State.MATCH_RESULT
	else:
		state = State.ROUND_RESULT
		remaining = C.FEEDBACK_TICKS


func pause() -> bool:
	if state != State.COUNTDOWN and state != State.PLAYING and state != State.ROUND_RESULT:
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
	return GameResult.new(one_score, two_score) if state == State.MATCH_RESULT else null


static func _is_outside(center: Vector2, radius_squared: float) -> bool:
	# Use scalar GDScript floats so the distance and the radius use the same
	# precision. Vector2.length_squared() rounds the result to the vector precision.
	var x := center.x
	var y := center.y
	return x * x + y * y > radius_squared


func _countdown(ticks: int) -> void:
	state = State.COUNTDOWN
	outcome = Outcome.NONE
	active_ticks = 0
	remaining = ticks
