extends RefCounted

const C := preload("res://games/air_hockey/air_hockey_config.gd")
const Player := GameSession.Player
const Recovery := AirHockeyPhysics.Recovery
const SCENARIOS := 1200
const TICKS_PER_SCENARIO := 256


static func run(check: Callable) -> void:
	var physics := AirHockeyPhysics.new()
	physics.puck = Vector2(C.PUCK_RADIUS + 2.0, 310)
	physics.velocity = Vector2(-430, 0)
	_idle(physics)
	check.call("Hockey puck rebounds from a side wall with bounded energy",
		physics.wall_hit and physics.velocity.x > 0.0 and physics.velocity.length() < 430.0
		and physics.is_valid_pose())
	physics.puck = Vector2(C.SIZE.x - C.PUCK_RADIUS - 4, 600)
	physics.velocity = Vector2(4500, 0)
	_idle(physics)
	check.call("Hockey high-speed side wall collision cannot tunnel or exceed the cap",
		physics.wall_hit and physics.velocity.x < 0.0
		and physics.velocity.length() <= C.MAX_PUCK_SPEED and physics.is_valid_pose())

	for player: GameSession.Player in [Player.ONE, Player.TWO]:
		physics.reset()
		var direction := 1.0 if player == Player.ONE else -1.0
		var position := physics.one if player == Player.ONE else physics.two
		physics.puck = position - Vector2(0, direction * (C.PUCK_RADIUS + C.PADDLE_RADIUS + 3))
		physics.velocity = Vector2(0, direction * C.MAX_PUCK_SPEED)
		_idle(physics)
		check.call("Hockey high-speed puck rebounds from Player %d paddle" % player,
			physics.paddle_hit and physics.velocity.y * direction < 0.0 and physics.is_valid_pose())
		physics.reset()
		physics.puck = position - Vector2(0, direction * (C.PUCK_RADIUS + C.PADDLE_RADIUS + 3))
		physics.velocity = Vector2.ZERO
		physics.step(physics.one - Vector2(0, 300), physics.two + Vector2(0, 300))
		check.call("Hockey fast moving Player %d paddle strikes instead of crossing the puck" % player,
			physics.paddle_hit and physics.velocity.y * direction < 0.0
			and physics.velocity.length() <= C.MAX_PUCK_SPEED and physics.is_valid_pose())

	physics.reset()
	physics.puck = Vector2(C.GOAL_LEFT, C.PUCK_RADIUS + C.POST_RADIUS + 3)
	physics.velocity = Vector2(0, -C.MAX_PUCK_SPEED)
	_idle(physics)
	check.call("Hockey high-speed goal-post contact reflects without scoring",
		physics.wall_hit and physics.goal == Player.NONE and physics.velocity.y > 0.0 and physics.is_valid_pose())

	physics.reset()
	physics.puck = Vector2(C.THROAT_LEFT + 2, -10)
	physics.velocity = Vector2(-C.MAX_PUCK_SPEED, -150)
	_idle(physics)
	check.call("Hockey goal pocket side rebounds a fast oblique shot before crossing",
		physics.wall_hit and physics.goal == Player.NONE and physics.velocity.x > 0.0 and physics.is_valid_pose())

	for scorer: GameSession.Player in [Player.ONE, Player.TWO]:
		physics.reset()
		var top := scorer == Player.ONE
		var end := 0.0 if top else C.SIZE.y
		var direction := -1.0 if top else 1.0
		physics.puck = Vector2(C.CENTER.x, end)
		physics.velocity = Vector2(0, direction * C.MAX_PUCK_SPEED)
		_idle(physics)
		check.call("Hockey goal does not count when the puck center crosses the line for Player %d" % scorer,
			physics.goal == Player.NONE and absf(physics.puck.y - end) < C.PUCK_RADIUS)
		_idle(physics)
		check.call("Hockey full goal line crossing credits Player %d" % scorer,
			physics.goal == scorer and is_equal_approx(absf(physics.puck.y - end), C.PUCK_RADIUS))
		_idle(physics)
		check.call("Hockey puck left on goal line cannot trigger a second event for Player %d" % scorer,
			physics.goal == Player.NONE)

	physics.reset()
	var old_one := physics.one
	var old_two := physics.two
	physics.step(Vector2(-900, -900), Vector2(2000, 2000))
	check.call("Hockey paddle motion respects the step speed cap",
		physics.one.distance_to(old_one) <= C.MAX_PADDLE_SPEED * C.STEP + C.POSITION_TOLERANCE
		and physics.two.distance_to(old_two) <= C.MAX_PADDLE_SPEED * C.STEP + C.POSITION_TOLERANCE)
	for tick in 50:
		physics.step(Vector2(-900, -900), Vector2(2000, 2000))
	check.call("Hockey both paddles stay within their complete legal half",
		physics.one.is_equal_approx(Vector2(C.PADDLE_RADIUS, C.CENTER.y + C.PADDLE_RADIUS))
		and physics.two.is_equal_approx(Vector2(C.SIZE.x - C.PADDLE_RADIUS, C.CENTER.y - C.PADDLE_RADIUS)))

	physics.reset()
	physics.puck = Vector2(C.PUCK_RADIUS + 4, C.PUCK_RADIUS + 4)
	physics.velocity = Vector2(-1, -1).normalized() * C.MAX_PUCK_SPEED
	_idle(physics)
	check.call("Hockey high-speed corner rebound remains inside both rails",
		physics.wall_hit and physics.velocity.x > 0.0 and physics.velocity.y > 0.0 and physics.is_valid_pose())

	physics.reset()
	for tick in 239:
		_idle(physics)
	check.call("Hockey low speed recovery waits for two seconds", physics.recovery == Recovery.NONE)
	_idle(physics)
	check.call("Hockey recovery detects a stationary puck without awarding a goal",
		physics.recovery == Recovery.SLOW and physics.goal == Player.NONE)
	physics.puck = physics.one
	_idle(physics)
	check.call("Hockey invalid paddle overlap triggers recovery without scoring",
		physics.recovery == Recovery.INVALID and physics.goal == Player.NONE)
	physics.puck = Vector2(C.PUCK_RADIUS, -C.PUCK_RADIUS)
	_idle(physics)
	check.call("Hockey a bad corner pocket position recovers rather than producing a goal",
		physics.recovery == Recovery.INVALID and physics.goal == Player.NONE)

	physics.reset()
	physics.puck = Vector2(C.PUCK_RADIUS, 700)
	physics.one = physics.puck + Vector2(C.PUCK_RADIUS + C.PADDLE_RADIUS, 0)
	for tick in 100:
		physics.step(Vector2(C.PADDLE_RADIUS, 700), physics.two)
		if physics.recovery != Recovery.NONE:
			break
	check.call("Hockey persistent puck pin against side rail recovers without overlap or scoring",
		physics.recovery in [Recovery.TRAPPED, Recovery.SLOW]
		and physics.goal == Player.NONE and physics.is_valid_pose())

	_contact_band(check)
	_stress(check)
	_grazing_stress(check)


static func _contact_band(check: Callable) -> void:
	var physics := AirHockeyPhysics.new()
	var inset := C.POSITION_TOLERANCE * 0.5
	for side: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]:
		physics.reset()
		if side.x != 0.0:
			var x := C.PUCK_RADIUS if side.x > 0.0 else C.SIZE.x - C.PUCK_RADIUS
			physics.puck = Vector2(x, C.CENTER.y) - side * inset
		else:
			var y := C.PUCK_RADIUS if side.y > 0.0 else C.SIZE.y - C.PUCK_RADIUS
			physics.puck = Vector2(90, y) - side * inset
		physics.velocity = -side * C.MAX_PUCK_SPEED
		_idle(physics)
		check.call("Hockey resolves a high-speed rail contact in the accepted tolerance band %s" % side,
			physics.wall_hit and physics.velocity.dot(side) > 0 and physics.is_valid_pose()
			and physics.recovery == Recovery.NONE and physics.goal == Player.NONE)

	physics.reset()
	physics.puck = Vector2(C.THROAT_LEFT - inset, -C.PUCK_RADIUS + 0.5)
	physics.velocity = Vector2(-600, -1200)
	_idle(physics)
	check.call("Hockey pocket-side overlap reflects before a nearby goal",
		physics.wall_hit and physics.goal == Player.ONE and C.goal_clear(physics.puck.x))

	physics.reset()
	physics.puck = Vector2(C.THROAT_LEFT - inset, -C.PUCK_RADIUS + 0.5)
	physics.velocity = Vector2(0, -1200)
	_idle(physics)
	check.call("Hockey goal geometry excludes a puck clipping the pocket side",
		physics.goal == Player.NONE and physics.recovery == Recovery.INVALID)


static func _idle(physics: AirHockeyPhysics) -> void:
	physics.step(physics.one, physics.two)


static func _stress(check: Callable) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 73103
	var simulator := AirHockeyPhysics.new()
	var goals := 0
	var recoveries := 0
	var collisions := 0
	var consecutive_goals := 0
	var failures := {
		"escapes": 0, "invalid_goals": 0, "duplicate_goals": 0, "nonfinite": 0,
		"over_speed": 0, "invalid_pose": 0, "unresolved_stuck": 0,
	}
	for scenario in SCENARIOS:
		simulator.reset()
		_seed_pose(simulator, scenario, rng)
		var rules := AirHockeyRules.new()
		rules.start(Player.ONE)
		rules.advance(C.START_COUNTDOWN)
		var one_target := simulator.one
		var two_target := simulator.two
		var scored_this_scenario := 0
		var category := scenario % 8
		var stopped_ticks := 0
		for tick in TICKS_PER_SCENARIO:
			if category == 6:
				one_target = Vector2(C.PADDLE_RADIUS, 700)
			elif category != 3 and category != 5 and tick % 29 == 0:
				one_target = _random_paddle(Player.ONE, rng)
				two_target = _random_paddle(Player.TWO, rng)
			var previous := simulator.puck
			simulator.step(one_target, two_target)
			if simulator.wall_hit or simulator.paddle_hit:
				collisions += 1
			_scan_pose(simulator, failures)
			stopped_ticks = stopped_ticks + 1 if simulator.puck.is_equal_approx(previous) else 0
			if simulator.goal != Player.NONE:
				var expected := Player.ONE if simulator.puck.y < 0.0 else Player.TWO
				var line := -C.PUCK_RADIUS if expected == Player.ONE else C.SIZE.y + C.PUCK_RADIUS
				var approached := previous.y > line if expected == Player.ONE else previous.y < line
				if not is_equal_approx(simulator.puck.y, line) or not C.goal_clear(simulator.puck.x) \
						or expected != simulator.goal or not approached or not rules.score(simulator.goal):
					failures.invalid_goals += 1
				goals += 1
				scored_this_scenario += 1
				if scored_this_scenario > 1:
					consecutive_goals += 1
				var scored_total := rules.player_one_score + rules.player_two_score
				if rules.score(simulator.goal) or scored_total != rules.player_one_score + rules.player_two_score:
					failures.duplicate_goals += 1
				if rules.state == AirHockeyRules.State.FINISHED:
					break
				simulator.reset()
				rules.advance(C.GOAL_HOLD)
				rules.advance(C.NEXT_COUNTDOWN)
				simulator.velocity = rules.serve_velocity()
				if category == 3:
					_seed_pose(simulator, scenario, rng)
					one_target = simulator.one
					two_target = simulator.two
			elif simulator.recovery != Recovery.NONE:
				recoveries += 1
				simulator.reset()
				rules.recover()
				rules.advance(C.RECOVERY_COUNTDOWN)
				simulator.velocity = rules.serve_velocity()
				stopped_ticks = 0
			if stopped_ticks > ceili(C.LOW_SPEED_SECONDS / C.STEP) + 2:
				failures.unresolved_stuck += 1
				break

	print("HOCKEY STRESS: %d seeded scenarios, %d impact steps, %d goals (%d after reset), %d recoveries; %s" % [
		SCENARIOS, collisions, goals, consecutive_goals, recoveries, str(failures),
	])
	check.call("Hockey stress exercises collisions, recoveries and repeated goals",
		collisions > SCENARIOS and goals > 100 and consecutive_goals > 100 and recoveries > 100)
	for failure: String in failures:
		check.call("Hockey stress has zero %s" % failure, failures[failure] == 0)


static func _scan_pose(simulator: AirHockeyPhysics, failures: Dictionary) -> void:
	if not simulator.puck.is_finite() or not simulator.velocity.is_finite():
		failures.nonfinite += 1
	if simulator.velocity.length() > C.MAX_PUCK_SPEED + C.POSITION_TOLERANCE:
		failures.over_speed += 1
	var puck := simulator.puck
	var escaped := puck.x < C.PUCK_RADIUS - C.POSITION_TOLERANCE \
		or puck.x > C.SIZE.x - C.PUCK_RADIUS + C.POSITION_TOLERANCE \
		or puck.y < -C.PUCK_RADIUS - C.POSITION_TOLERANCE \
		or puck.y > C.SIZE.y + C.PUCK_RADIUS + C.POSITION_TOLERANCE
	if escaped:
		failures.escapes += 1
	if not simulator.is_valid_pose():
		failures.invalid_pose += 1


static func _seed_pose(simulator: AirHockeyPhysics, scenario: int, rng: RandomNumberGenerator) -> void:
	var category := scenario % 8
	match category:
		0:
			simulator.puck = Vector2(C.PUCK_RADIUS + 9, rng.randf_range(240, 740))
			simulator.velocity = Vector2(-1, rng.randf_range(-0.8, 0.8)).normalized() * C.MAX_PUCK_SPEED
		1:
			simulator.puck = Vector2(C.GOAL_LEFT + rng.randf_range(-14, 14), 88)
			simulator.velocity = Vector2(0, -C.MAX_PUCK_SPEED)
		2:
			simulator.puck = Vector2(C.SIZE.x - C.PUCK_RADIUS - 8, C.SIZE.y - C.PUCK_RADIUS - 9)
			simulator.velocity = Vector2(1, 0.8).normalized() * C.MAX_PUCK_SPEED
		3:
			simulator.one.x = 120
			simulator.two.x = C.SIZE.x - 120
			simulator.puck = Vector2(C.CENTER.x + rng.randf_range(-26, 26), 86)
			simulator.velocity = Vector2(0, -C.MAX_PUCK_SPEED)
			if scenario % 16 >= 8:
				simulator.puck.y = C.SIZE.y - simulator.puck.y
				simulator.velocity.y *= -1.0
		4:
			simulator.puck = Vector2(C.CENTER.x + 20, C.CENTER.y + 100)
			simulator.velocity = Vector2(0.1, 1.0).normalized() * C.MAX_PUCK_SPEED
		5:
			simulator.velocity = Vector2.ZERO
		6:
			simulator.puck = Vector2(C.PUCK_RADIUS, 700)
			simulator.one = simulator.puck + Vector2(C.PUCK_RADIUS + C.PADDLE_RADIUS, 0)
		7:
			simulator.one = _random_paddle(Player.ONE, rng)
			simulator.two = _random_paddle(Player.TWO, rng)
			simulator.puck = Vector2(rng.randf_range(40, C.SIZE.x - 40), rng.randf_range(40, C.SIZE.y - 40))
			simulator.velocity = Vector2.from_angle(rng.randf_range(0, TAU)) * rng.randf_range(46, C.MAX_PUCK_SPEED)
			if not simulator.is_valid_pose():
				simulator.reset()
				simulator.velocity = Vector2.RIGHT * C.SERVE_SPEED
	if scenario % 16 >= 8 and category in [0, 1, 2, 4, 7]:
		simulator.puck.x = C.SIZE.x - simulator.puck.x
		simulator.one.x = C.SIZE.x - simulator.one.x
		simulator.two.x = C.SIZE.x - simulator.two.x
		simulator.velocity.x *= -1.0


static func _random_paddle(player: GameSession.Player, rng: RandomNumberGenerator) -> Vector2:
	var region := C.ONE_REGION if player == Player.ONE else C.TWO_REGION
	return C.clamp_paddle(player, Vector2(rng.randf_range(0, C.SIZE.x), rng.randf_range(region.position.y, region.end.y)))


static func _grazing_stress(check: Callable) -> void:
	const CASES := 256
	var failures := {
		"escapes": 0, "invalid_goals": 0, "duplicate_goals": 0, "nonfinite": 0,
		"over_speed": 0, "invalid_pose": 0, "unresolved_stuck": 0, "paddle_limits": 0,
	}
	var contacts := 0
	var goals := 0
	var recoveries := 0
	for scenario in CASES:
		var physics := AirHockeyPhysics.new()
		var rules := AirHockeyRules.new()
		rules.start(Player.ONE)
		rules.advance(C.START_COUNTDOWN)
		var left := scenario % 2 == 0
		var top := scenario % 4 < 2
		var throat := C.THROAT_LEFT if left else C.THROAT_RIGHT
		var sample := floori(scenario / 4.0)
		var sign_x := 1.0 if left else -1.0
		var sign_y := 1.0 if top else -1.0
		var y := 98.0 if top else C.SIZE.y - 98.0
		var slope := lerpf(-0.85, 0.85, (sample % 8) / 7.0)
		var offset := lerpf(-23.5, 23.5, floorf(sample / 8.0) / 7.0)
		physics.puck = Vector2(throat + sign_x * (offset - slope * 98.0), y)
		physics.velocity = Vector2(sign_x * slope, -sign_y).normalized() * C.MAX_PUCK_SPEED
		physics.one.x = C.SIZE.x - 100.0 if left else 100.0
		physics.two.x = physics.one.x
		for tick in 100:
			var previous_one := physics.one
			var previous_two := physics.two
			var way := -1.0 if tick < 20 else 1.0
			physics.step(
				physics.one + Vector2(way * 250, -300),
				physics.two + Vector2(way * 250, 300)
			)
			_scan_pose(physics, failures)
			if not C.clamp_paddle(Player.ONE, physics.one).is_equal_approx(physics.one) 					or not C.clamp_paddle(Player.TWO, physics.two).is_equal_approx(physics.two) 					or physics.one.distance_to(previous_one) > C.MAX_PADDLE_SPEED * C.STEP + C.POSITION_TOLERANCE 					or physics.two.distance_to(previous_two) > C.MAX_PADDLE_SPEED * C.STEP + C.POSITION_TOLERANCE:
				failures.paddle_limits += 1
			if physics.wall_hit:
				contacts += 1
			if physics.goal != Player.NONE:
				goals += 1
				var line := -C.PUCK_RADIUS if physics.goal == Player.ONE else C.SIZE.y + C.PUCK_RADIUS
				if not is_equal_approx(physics.puck.y, line) or not C.goal_clear(physics.puck.x):
					failures.invalid_goals += 1
				_idle(physics)
				if physics.goal != Player.NONE:
					failures.duplicate_goals += 1
				break
			if physics.recovery != Recovery.NONE:
				recoveries += 1
				var valid_recovery := physics.recovery != Recovery.INVALID and rules.recover()
				physics.reset()
				rules.advance(C.RECOVERY_COUNTDOWN)
				physics.velocity = rules.serve_velocity()
				if not valid_recovery or not physics.is_valid_pose() or rules.state != AirHockeyRules.State.PLAYING 						or rules.player_one_score != 0 or rules.player_two_score != 0:
					failures.unresolved_stuck += 1
					break
	print("HOCKEY GRAZING STRESS: %d deterministic scenarios, %d wall-impact steps, %d goals, %d recoveries; %s" % [
		CASES, contacts, goals, recoveries, str(failures),
	])
	check.call("Hockey grazing stress exercises both post rebounds and goal crossings",
		contacts > 32 and goals > 32)
	check.call("Hockey grazing stress exercises neutral recovery after a fast pinch", recoveries > 0)
	for failure: String in failures:
		check.call("Hockey grazing stress has zero %s" % failure, failures[failure] == 0)
