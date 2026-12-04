class_name SumoAI
extends RefCounted

enum Tactic { CHASE, PUSH, RECOVER, REPOSITION }

const C := preload("res://games/sumo_battle/sumo_config.gd")
const INTERVAL_TICKS := [31, 16, 8]
const STRENGTH := [0.55, 0.80, 1.00]
const ERROR_RADIANS := [0.44, 0.22, 0.085]
const EDGE_MARGIN := [38.0, 63.0, 74.0]

var tactic := Tactic.CHASE
var _level: int
var _rng: RandomNumberGenerator
var _steps_left := 0
var _last_move := Vector2.ZERO
var _contact_updates := 0
var _flank := 1.0


func _init(level: int, seed_value: Variant = null) -> void:
	_level = level
	_rng = AiSchedule.make_rng(seed_value)


func reset() -> void:
	_steps_left = 0
	_last_move = Vector2.ZERO
	_contact_updates = 0
	tactic = Tactic.CHASE


func movement(cpu: Vector2, human: Vector2, human_velocity: Vector2, radius: float) -> Vector2:
	if _steps_left <= 0:
		_decide(cpu, human, human_velocity, radius)
		_steps_left = INTERVAL_TICKS[_level]
	_steps_left -= 1
	return _last_move


func _decide(cpu: Vector2, human: Vector2, human_velocity: Vector2, radius: float) -> void:
	var distance := cpu.distance_to(human)
	var in_contact := distance < C.BODY_RADIUS * 2.0 + 14.0
	var toward := cpu.direction_to(human)
	var stalled := in_contact and human_velocity.dot(toward) < 22.0
	_contact_updates = _contact_updates + 1 if stalled else 0
	var escape := cpu.direction_to(Vector2.ZERO)
	var error := _rng.randf_range(-ERROR_RADIANS[_level], ERROR_RADIANS[_level])
	tactic = Tactic.CHASE
	if radius - cpu.length() < EDGE_MARGIN[_level]:
		tactic = Tactic.RECOVER
		# When blocked, use the safe inward tangent to get around the human.
		if in_contact and toward.dot(escape) > 0.6:
			var tangent := toward.orthogonal() * _flank
			if tangent.dot(escape) < 0.0:
				tangent = -tangent
			escape = (escape * 0.7 + tangent).normalized()
		toward = escape
	elif _level == AiDifficulty.Level.EASY:
		if in_contact:
			tactic = Tactic.PUSH
	else:
		var forecast := human
		if _level == AiDifficulty.Level.HARD:
			forecast += human_velocity * 0.12
		var outward := forecast.normalized()
		if outward.is_zero_approx():
			outward = toward
		var behind := forecast - outward * (2.0 * C.BODY_RADIUS + 18.0)
		var flank := toward.orthogonal() * _flank
		if flank.dot(escape) < -0.12:
			flank = -flank
		var stalled_updates := 11 if _level == AiDifficulty.Level.HARD else 6
		if in_contact and (_contact_updates >= stalled_updates or toward.dot(outward) < -0.25):
			tactic = Tactic.REPOSITION
			toward = (flank + escape * 0.95 - toward * 0.25).normalized()
		elif in_contact:
			tactic = Tactic.PUSH
			toward = (toward + outward * 0.30).normalized()
		else:
			var line := cpu.direction_to(behind)
			var steering := 0.28 if _level == AiDifficulty.Level.HARD else 0.18
			toward = toward.lerp(line, steering).normalized()
			if toward.dot(flank) < -0.35:
				_flank = -_flank
	_last_move = toward.rotated(error) * STRENGTH[_level]
