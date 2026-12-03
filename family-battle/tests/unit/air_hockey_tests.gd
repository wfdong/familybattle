extends RefCounted

const C := preload("res://games/air_hockey/air_hockey_config.gd")
const State := AirHockeyRules.State
const Countdown := AirHockeyRules.Countdown
const Player := GameSession.Player
const InputFixtures := preload("res://tests/unit/touch_tests.gd")


static func run(check: Callable) -> void:
	_rules(check)
	_input(check)


static func _rules(check: Callable) -> void:
	var rules := AirHockeyRules.new()
	check.call("Hockey starts ready with empty scores and no result",
		rules.state == State.READY and rules.player_one_score == 0
		and rules.player_two_score == 0 and rules.result() == null)
	check.call("Hockey rejects invalid ready transitions",
		not rules.start(Player.NONE) and not rules.pause() and not rules.resume()
		and not rules.recover() and not rules.score(Player.ONE))
	check.call("Hockey Start opens a three-second countdown and scores stay locked",
		rules.start(Player.ONE) and rules.state == State.COUNTDOWN
		and rules.remaining == 3.0 and not rules.start(Player.TWO) and not rules.score(Player.TWO))
	rules.advance(2.99)
	check.call("Hockey does not launch before three seconds",
		rules.state == State.COUNTDOWN and is_equal_approx(rules.remaining, 0.01))
	var countdown := rules.remaining
	var paused := rules.pause()
	rules.advance(60.0)
	check.call("Hockey countdown stays frozen on pause and resumes at the same time",
		paused and rules.remaining == countdown and rules.resume() and rules.state == State.COUNTDOWN)
	rules.advance(0.01)
	var first_serve := rules.serve_velocity()
	var mirror := AirHockeyRules.new()
	mirror.start(Player.TWO)
	check.call("Hockey first-serve choices are opposite and have the same speed",
		rules.state == State.PLAYING and first_serve == -mirror.serve_velocity()
		and first_serve.y > 0.0 and is_equal_approx(first_serve.length(), C.SERVE_SPEED))
	check.call("Hockey credits Player 1 once and enters goal feedback",
		rules.score(Player.ONE) and rules.state == State.GOAL_SCORED
		and not rules.score(Player.ONE) and not rules.score(Player.TWO)
		and rules.player_one_score == 1 and rules.player_two_score == 0)
	rules.advance(0.2)
	var hold := rules.remaining
	rules.pause()
	rules.advance(90.0)
	check.call("Hockey goal feedback survives interruption without awarding a duplicate",
		rules.remaining == hold and rules.resume() and rules.state == State.GOAL_SCORED
		and rules.player_one_score == 1 and not rules.score(Player.TWO))
	rules.advance(hold)
	check.call("Hockey next serve waits two seconds and reverses the previous direction",
		rules.state == State.COUNTDOWN and rules.remaining == 2.0 and rules.serve_velocity() == -first_serve)
	rules.advance(2.0)
	check.call("Hockey bottom goal can award Player 2 independently",
		rules.score(Player.TWO) and rules.player_two_score == 1 and rules.last_scorer == Player.TWO)
	rules.advance(C.GOAL_HOLD)
	rules.advance(C.NEXT_COUNTDOWN)
	check.call("Hockey pause during play requires a one-second resume countdown",
		rules.pause() and rules.resume() and rules.remaining == C.RESUME_COUNTDOWN
		and rules.countdown == Countdown.RESUME and not rules.score(Player.ONE))
	rules.advance(C.RESUME_COUNTDOWN)
	check.call("Hockey neutral resets keep both scores and serve across the rink",
		rules.recover() and rules.remaining == C.RECOVERY_COUNTDOWN and rules.serve_velocity().y == 0.0
		and rules.player_one_score == 1 and rules.player_two_score == 1 and not rules.score(Player.ONE))
	var recovery_velocity := rules.serve_velocity()
	rules.advance(C.RECOVERY_COUNTDOWN)
	rules.recover()
	check.call("Hockey neutral recovery direction alternates", rules.serve_velocity() == -recovery_velocity)
	rules.advance(C.RECOVERY_COUNTDOWN)

	for goal_number in range(2, 6):
		check.call("Hockey accepts Player 1 goal %d once" % goal_number,
			rules.score(Player.ONE) and rules.player_one_score == goal_number and not rules.score(Player.ONE))
		rules.advance(C.GOAL_HOLD)
		rules.advance(C.NEXT_COUNTDOWN)
	check.call("Hockey ends at five with a result and no further serve",
		rules.state == State.FINISHED and rules.result().winner == GameResult.Winner.PLAYER_ONE
		and rules.remaining == 0.0 and not rules.score(Player.TWO)
		and not rules.pause() and not rules.recover() and not rules.start(Player.TWO))


static func _input(check: Callable) -> void:
	var input := HockeyInput.new()
	var one := C.ONE_START
	var two := C.TWO_START
	var initial := Vector2(70, 0)
	input.route(InputFixtures.touch(1, one + initial), one, two, true)
	input.route(InputFixtures.touch(2, two), one, two, true)
	check.call("Hockey independently acquires both paddles with a forgiving grip radius",
		input.router.controller_of(1) == Player.ONE and input.router.controller_of(2) == Player.TWO)
	check.call("Hockey acquisition preserves the initial offset without jumping",
		input.target(Player.ONE, one) == one and input.target(Player.TWO, two) == two)
	var one_drag := one + Vector2(170, -45)
	var two_drag := two + Vector2(-110, 80)
	input.route(_drag(1, one_drag), one, two, true)
	input.route(_drag(2, two_drag), one, two, true)
	check.call("Hockey updates both drag targets independently with the original grab offset",
		input.target(Player.ONE, one) == one_drag - initial and input.target(Player.TWO, two) == two_drag)
	input.route(_drag(1, two), one, two, true)
	check.call("Hockey a drag crossing center keeps the original owner",
		input.router.controller_of(1) == Player.ONE and input.target(Player.TWO, two) == two_drag)
	input.route(InputFixtures.touch(3, one), one, two, true)
	input.route(InputFixtures.touch(1, one, false), one, two, true)
	input.route(_drag(3, one_drag), one, two, true)
	check.call("Hockey secondary touch cannot inherit the paddle after the primary releases",
		input.router.controller_of(3) == Player.NONE and input.target(Player.ONE, one) == one)
	var cancellation := InputFixtures.touch(2, two)
	cancellation.canceled = true
	input.route(cancellation, one, two, true)
	check.call("Hockey cancelled touch releases its paddle and stops movement",
		not input.controlled(Player.TWO) and input.target(Player.TWO, two) == two)
	input.route(InputFixtures.touch(1, two), one, two, true)
	check.call("Hockey released index can acquire the other paddle on a new touch",
		input.router.controller_of(1) == Player.TWO)
	input.clear()

	input.route(InputFixtures.touch(4, one), one, two, false)
	input.route(_drag(4, one_drag), one, two, true)
	input.route(InputFixtures.touch(5, Vector2(C.CENTER.x, C.CENTER.y - 1)), one, two, true)
	input.route(_drag(5, one), one, two, true)
	check.call("Hockey countdown-held and far-from-paddle touches cannot acquire",
		not input.controlled(Player.ONE) and not input.controlled(Player.TWO))
	input.route(InputFixtures.touch(6, Vector2(-10, one.y)), one, two, true)
	input.route(_drag(6, one), one, two, true)
	check.call("Hockey contacts that start outside the rink cannot acquire later",
		input.router.controller_of(6) == Player.NONE)
	input.clear()

	input.route(InputFixtures.key(KEY_W), one, two, true)
	input.route(InputFixtures.touch(1, one), one, two, true)
	input.route(_mouse(two, InputEvent.DEVICE_ID_EMULATION), one, two, true)
	check.call("Hockey active keyboard blocks pointer theft and emulated mouse is filtered",
		input.target(Player.ONE, one).y < one.y and input.router.controller_of(1) == Player.NONE
		and not input.controlled(Player.TWO))
	input.route(_mouse(two, 0), one, two, true)
	var arrow := InputFixtures.key(KEY_UP)
	input.route(arrow, one, two, true)
	input.route(_mouse(two, 0, false), one, two, true)
	check.call("Hockey mouse drag ownership blocks a key until a fresh key press",
		not input.controlled(Player.TWO) and input.target(Player.TWO, two) == two)
	input.clear()
	check.call("Hockey reset clears both types of ownership", not input.controlled(Player.ONE)
		and not input.controlled(Player.TWO) and input.router.controller_of(1) == Player.NONE)

	input.route(_mouse(one, 0), one, two, true)
	var motion := InputEventMouseMotion.new()
	motion.position = one_drag
	input.route(motion, one, two, true)
	check.call("Hockey drops a mouse control when native motion reports the button is up",
		not input.controlled(Player.ONE) and input.target(Player.ONE, one) == one)
	input.route(_mouse(one, 0), one, two, true)
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	input.route(motion, one, two, true)
	check.call("Hockey accepts a fresh mouse drag with the left button down",
		input.controlled(Player.ONE) and input.target(Player.ONE, one) == one_drag)


static func _drag(index: int, point: Vector2) -> InputEventScreenDrag:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = point
	return event


static func _mouse(point: Vector2, device: int, pressed := true) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = point
	event.device = device
	event.pressed = pressed
	return event
