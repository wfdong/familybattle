extends RefCounted

const C := preload("res://games/sumo_battle/sumo_config.gd")
const State := SumoRules.State
const Outcome := SumoRules.Outcome
const Player := GameSession.Player
const Touch := preload("res://tests/unit/touch_tests.gd")
const ONE := Rect2(0, 700, 600, 120)
const TWO := Rect2(0, 40, 600, 120)
const ONE_POINT := Vector2(300, 760)
const TWO_POINT := Vector2(300, 100)


static func run(check: Callable) -> void:
	var rules := SumoRules.new()
	check.call("Sumo begins ready with no result and cannot resume", rules.state == State.READY
		and rules.result() == null and not rules.resume() and not rules.pause())
	check.call("Sumo Start opens a three-second countdown", rules.start() and not rules.start()
		and rules.remaining == 3 * C.HZ and rules.state == State.COUNTDOWN)
	for tick in C.START_TICKS - 1:
		rules.advance_intermission()
	rules.step(Vector2(300, 0), Vector2.ZERO)
	check.call("Sumo countdown rejects eliminations and lasts until its last step",
		rules.state == State.COUNTDOWN and rules.remaining == 1 and rules.two_score == 0)
	rules.advance_intermission()
	rules.step(Vector2(C.ARENA_RADIUS, 0), Vector2.ZERO)
	check.call("Sumo treats a centre exactly on the boundary as in play",
		rules.state == State.PLAYING and rules.two_score == 0)
	rules.step(Vector2(C.ARENA_RADIUS + 0.01, 0), Vector2.ZERO)
	rules.step(Vector2(C.ARENA_RADIUS + 1, 0), Vector2.ZERO)
	check.call("Sumo credits Player 2 exactly once for Player 1 leaving",
		rules.state == State.ROUND_RESULT and rules.two_score == 1 and rules.outcome == Outcome.TWO_WINS)
	_next_round(rules)
	check.call("Sumo next round uses a two-second countdown and resets active time",
		rules.remaining == 2 * C.HZ and rules.active_ticks == 0)

	rules = _playing()
	rules.step(Vector2(C.ARENA_RADIUS + 1, 0), Vector2(-C.ARENA_RADIUS - 1, 0))
	check.call("Sumo double exit in one step draws and awards neither player",
		rules.outcome == Outcome.DOUBLE_EXIT and rules.one_score == 0 and rules.two_score == 0)
	rules = _playing()
	for tick in C.ROUND_TICKS - 1:
		rules.step(Vector2(60, 0), Vector2(-60, 0))
	check.call("Sumo stays live one step before the 30-second timeout",
		rules.state == State.PLAYING and rules.active_ticks == C.ROUND_TICKS - 1)
	rules.step(Vector2(60, 0), Vector2(-60, 0))
	check.call("Sumo timeout at 30 seconds draws on the minimum boundary",
		rules.outcome == Outcome.TIMEOUT and rules.one_score == 0 and rules.two_score == 0
		and is_equal_approx(C.radius_at(rules.active_ticks), C.MIN_RADIUS)
		and 2.0 * C.BODY_RADIUS < C.MIN_RADIUS)
	check.call("Sumo shrink is continuous and begins only after ten active seconds",
		C.radius_at(C.SHRINK_START) == C.ARENA_RADIUS
		and C.radius_at(C.SHRINK_START + C.HZ) < C.ARENA_RADIUS
		and C.radius_at(20 * C.HZ) > C.radius_at(25 * C.HZ)
		and C.radius_at(C.ROUND_TICKS + 100) == C.MIN_RADIUS)

	rules = _playing()
	rules.active_ticks = 20 * C.HZ
	var radius := C.radius_at(rules.active_ticks)
	check.call("Sumo pause freezes the shrinking boundary and rejects scoring",
		rules.pause() and not rules.pause())
	rules.step(Vector2(400, 0), Vector2.ZERO)
	rules.advance_intermission()
	check.call("Sumo resume retains active time, radius and score", rules.active_ticks == 20 * C.HZ
		and C.radius_at(rules.active_ticks) == radius and rules.two_score == 0 and rules.resume())
	rules.step(Vector2(radius, 0), Vector2(-radius, 0))
	check.call("Sumo shrinking through both stationary centres is a double exit draw",
		rules.outcome == Outcome.DOUBLE_EXIT and rules.two_score == 0 and rules.one_score == 0)

	rules = _playing()
	rules.active_ticks = C.SHRINK_START
	# These Vector2 coordinates lie on opposite sides of the exact radius by
	# less than one single-precision squared-distance increment.
	rules.step(Vector2(284.8263244628906, 9.946353912353516), Vector2.ZERO)
	check.call("Sumo eliminates a stored centre just outside the shrinking circle at an oblique angle",
		rules.outcome == Outcome.TWO_WINS and rules.two_score == 1)
	rules = _playing()
	rules.active_ticks = C.SHRINK_START + 1
	rules.step(Vector2.ZERO, -Vector2(282.22613525390625, 39.6642951965332))
	check.call("Sumo keeps a stored centre just inside the shrinking circle at an oblique angle",
		rules.state == State.PLAYING and rules.one_score == 0)

	rules = _playing()
	for point in 3:
		rules.step(Vector2.ZERO, Vector2(C.ARENA_RADIUS + 1, 0))
		check.call("Sumo credits Player 1 for round %d" % (point + 1), rules.one_score == point + 1)
		_next_round(rules)
		while rules.state == State.COUNTDOWN:
			rules.advance_intermission()
	rules.step(Vector2.ZERO, Vector2(C.ARENA_RADIUS + 1, 0))
	check.call("Sumo third point ends the match and locks further scores",
		rules.state == State.MATCH_RESULT and rules.result().winner == GameResult.Winner.PLAYER_ONE
		and rules.one_score == 3 and not rules.pause() and not rules.start())
	_input(check)


static func _playing() -> SumoRules:
	var s := SumoRules.new()
	s.start()
	for tick in C.START_TICKS:
		s.advance_intermission()
	return s


static func _next_round(rules: SumoRules) -> void:
	for tick in C.FEEDBACK_TICKS + 1:
		if rules.state != State.ROUND_RESULT:
			break
		rules.advance_intermission()


static func _input(check: Callable) -> void:
	var input := SumoInput.new()
	input.route(Touch.touch(0, ONE_POINT + Vector2(240, 0)), ONE, TWO, true)
	input.route(Touch.touch(1, TWO_POINT), ONE, TWO, true)
	check.call("Sumo both forgiving joystick regions acquire without initial movement",
		input.router.controller_of(0) == Player.ONE and input.router.controller_of(1) == Player.TWO
		and input.movement(Player.ONE) == Vector2.ZERO and input.movement(Player.TWO) == Vector2.ZERO)
	input.route(_drag(0, ONE_POINT + Vector2(245, 0)), ONE, TWO, true)
	check.call("Sumo dead zone rejects joystick jitter", input.movement(Player.ONE) == Vector2.ZERO)
	input.route(_drag(0, ONE_POINT + Vector2(276, 0)), ONE, TWO, true)
	input.route(_drag(1, TWO_POINT + Vector2(-100, -100)), ONE, TWO, true)
	check.call("Sumo sub-range and diagonal simultaneous input use independent analog magnitudes",
		input.movement(Player.ONE).length() > 0.3 and input.movement(Player.ONE).length() < 0.5
		and is_equal_approx(input.movement(Player.TWO).length(), 1.0))
	input.route(_drag(0, TWO_POINT), ONE, TWO, true)
	input.route(Touch.touch(2, ONE_POINT), ONE, TWO, true)
	input.route(Touch.touch(0, TWO_POINT, false), ONE, TWO, true)
	input.route(_drag(2, TWO_POINT), ONE, TWO, true)
	check.call("Sumo centre crossing retains origin and releasing cannot promote a secondary finger",
		input.router.controller_of(2) == Player.NONE and input.movement(Player.ONE) == Vector2.ZERO
		and input.router.controller_of(1) == Player.TWO)
	var cancelled := Touch.touch(1, TWO_POINT)
	cancelled.canceled = true
	input.route(cancelled, ONE, TWO, true)
	input.route(Touch.touch(1, ONE_POINT), ONE, TWO, true)
	check.call("Sumo cancellation releases the original stick and index reuse can acquire anew",
		input.router.controller_of(1) == Player.ONE and input.movement(Player.TWO) == Vector2.ZERO)
	input.clear()
	input.route(Touch.key(KEY_W), ONE, TWO, true)
	input.route(Touch.key(KEY_D), ONE, TWO, true)
	input.route(Touch.touch(1, ONE_POINT), ONE, TWO, true)
	var emulated := InputEventMouseButton.new()
	emulated.device = InputEvent.DEVICE_ID_EMULATION
	emulated.button_index = MOUSE_BUTTON_LEFT
	emulated.pressed = true
	emulated.position = TWO_POINT
	input.route(emulated, ONE, TWO, true)
	check.call("Sumo diagonal keyboard movement is capped and blocks pointer or emulated conflicts",
		is_equal_approx(input.movement(Player.ONE).length(), 1.0)
		and input.router.controller_of(1) == Player.NONE and input.movement(Player.TWO) == Vector2.ZERO)
	input.clear()
	input.route(Touch.touch(3, ONE_POINT), ONE, TWO, false)
	input.route(Touch.touch(3, ONE_POINT), ONE, TWO, true)
	check.call("Sumo a hold from countdown remains inactive after play begins",
		input.router.controller_of(3) == Player.NONE and input.movement(Player.ONE) == Vector2.ZERO)


static func _drag(index: int, at: Vector2) -> InputEventScreenDrag:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = at
	return event
