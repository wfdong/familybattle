extends RefCounted

const P := GameSession.Player
const LEVELS := AiDifficulty.LABELS
const COUNT := 100
const SAMPLES := 1000
const HC := preload("res://games/air_hockey/air_hockey_config.gd")
const SC := preload("res://games/sumo_battle/sumo_config.gd")
const FC := preload("res://games/fishing_battle/fishing_config.gd")


static func run(check: Callable) -> void:
	var start := Time.get_ticks_usec()
	var tap_means: Array[float] = []
	var fishing_means: Array[float] = []
	for level in LEVELS.size():
		tap_means.append(_tap(level, check))
		_reaction(level, check)
		fishing_means.append(_fish(level, check))
		_hockey(level, check)
		_sumo(level, check)
	check.call("Tap difficulty means increase across the seeded cohort",
		tap_means[0] < tap_means[1] and tap_means[1] < tap_means[2])
	check.call("Fishing difficulty means increase across the seeded cohort",
		fishing_means[0] < fishing_means[1] and fishing_means[1] < fishing_means[2])
	_tic_tac_toe(check)
	_hockey_top_rail(check)
	_sumo_shrinking_edge(check)
	print("AI simulation batch elapsed %.3f s" % ((Time.get_ticks_usec() - start) / 1_000_000.0))


static func _tap(level: int, check: Callable) -> float:
	const State := TapBattleRules.State
	var stats := {"total": 0, "min": 1000, "max": 0, "invalid": 0}
	for seed_value in COUNT:
		var cpu := TapBattleAI.new(level, seed_value)
		var rules := TapBattleRules.new()
		rules.start()
		rules.advance(2.999)
		if rules.score(P.TWO):
			stats.invalid += 1
		rules.advance(0.001)
		for update in range(1, 601):
			rules.advance(1.0 / 60.0)
			if rules.state == State.PLAYING and cpu.tap_due(roundi(update * 1_000_000.0 / 60.0)):
				if not rules.score(P.TWO):
					stats.invalid += 1
		if rules.state != State.FINISHED or rules.score(P.TWO):
			stats.invalid += 1
		var score := rules.player_two_score
		stats.total += score
		stats.min = mini(stats.min, score)
		stats.max = maxi(stats.max, score)
	var mean: float = float(stats.total) / COUNT
	print("AI TAP %s: %d matches, mean %.2f, min %d, max %d, invalid %d" % [
		LEVELS[level], COUNT, mean, stats.min, stats.max, stats.invalid])
	check.call("Tap %s cohort scores only during live ten-second matches" % LEVELS[level],
		stats.invalid == 0 and stats.min > 0)
	return mean


static func _reaction(level: int, check: Callable) -> void:
	const R := preload("res://games/reaction_battle/reaction_battle_rules.gd")
	var cpu := ReactionBattleAI.new(level, 414)
	var invalid := 0
	var min_usec := 2_000_000
	var max_usec := 0
	var sum_usec := 0
	var draws := 0
	var timeouts := 0
	for index in SAMPLES:
		var rules := ReactionBattleRules.new()
		rules.start_round(0, R.MIN_ARMED_USEC)
		rules.advance(R.WAIT_USEC)
		var green := R.WAIT_USEC + R.MIN_ARMED_USEC
		if cpu.take_response(green - 1) != AiSchedule.NONE:
			invalid += 1
		rules.advance(green)
		cpu.see_green(green)
		var planned := cpu.schedule.deadline
		var delay := planned - green
		min_usec = mini(min_usec, delay)
		max_usec = maxi(max_usec, delay)
		sum_usec += delay
		if index % 100 == 0:
			# Simulate interruption and a restarted round with no response.
			cpu.clear()
			rules.interrupt()
			rules.start_round(green, R.MIN_ARMED_USEC)
			rules.advance(green + R.WAIT_USEC)
			rules.advance(2 * green)
			rules.advance(2 * green + R.TIMEOUT_USEC)
			timeouts += int(rules.outcome == R.Outcome.TIMEOUT and cpu.take_response(2 * green) == AiSchedule.NONE)
			continue
		if index % 2 == 0:
			rules.press(P.ONE, planned - R.DRAW_USEC)
		var stamp := cpu.take_response(planned + 1)
		if not rules.press(P.TWO, stamp) or rules.press(P.TWO, stamp):
			invalid += 1
		rules.advance(planned + R.DRAW_USEC + 1)
		if rules.reaction_usec(P.TWO) != delay:
			invalid += 1
		draws += int(rules.outcome == R.Outcome.DRAW)
		cpu.clear()
	print("AI REACTION %s: %d decisions, min/mean/max %.3f/%.3f/%.3f ms, %d inclusive draws, %d timeout probes, invalid %d" % [
		LEVELS[level], SAMPLES, min_usec / 1000.0, float(sum_usec) / SAMPLES / 1000.0, max_usec / 1000.0,
		draws, timeouts, invalid])
	var bounds: Vector2i = ReactionBattleAI.DELAYS[level]
	check.call("Reaction %s cohort uses only bounded preset timestamps and existing draw/timeout rules" % LEVELS[level],
		invalid == 0 and min_usec >= bounds.x and max_usec <= bounds.y and draws == 490 and timeouts == 10)


static func _fish(level: int, check: Callable) -> float:
	const State := FishingPlayer.State
	var stats := {"total": 0, "min": 100000, "max": 0, "missed": 0, "caught": 0, "attempts": 0, "invalid": 0, "unfair": 0}
	for seed_value in COUNT:
		var cpu := FishingAI.new(level, 42_100 + seed_value)
		var rules := FishingRules.new()
		rules.start(seed_value)
		rules.advance(FC.START_USEC)
		var equivalent := FishingPlayer.new(seed_value)
		while rules.state == FishingRules.State.PLAYING:
			var player := rules.two
			var state := player.state
			if cpu.action_due(state, rules.elapsed):
				if not rules.act(P.TWO):
					stats.invalid += 1
				cpu.observe(player.state, rules.elapsed)
				if state == State.READY_TO_CAST:
					var reference_time := equivalent.attempts * 5_000_000
					equivalent.act(reference_time)
					if equivalent.fish != player.fish or equivalent.deadline - reference_time != player.deadline - rules.elapsed:
						stats.unfair += 1
					equivalent.advance(reference_time + 5_000_000)
			rules.advance(20_000)
		if rules.act(P.TWO) or rules.one.attempts != 0:
			stats.invalid += 1
		var score := rules.two.score
		stats.total += score
		stats.min = mini(stats.min, score)
		stats.max = maxi(stats.max, score)
		stats.missed += rules.two.missed
		stats.caught += rules.two.caught
		stats.attempts += rules.two.attempts
	var mean: float = float(stats.total) / COUNT
	print("AI FISHING %s: %d matches, mean %.2f, min %d, max %d, %d/%d catches (%.1f%%), %d misses, invalid %d, unfair %d" % [
		LEVELS[level], COUNT, mean, stats.min, stats.max, stats.caught, stats.attempts,
		100.0 * stats.caught / stats.attempts, stats.missed, stats.invalid, stats.unfair])
	check.call("Fishing %s cohort uses legal actions and the unmodified nth opportunity sequence" % LEVELS[level],
		stats.invalid == 0 and stats.unfair == 0 and stats.missed > 0 and stats.caught > 0)
	return mean


static func _hockey(level: int, check: Callable) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8_395
	var stats := {"cpu_goals": 0, "benchmark_goals": 0, "no_goal": 0, "recoveries": 0, "invalid": 0}
	for trial in COUNT:
		var cpu := AirHockeyAI.new(level, trial)
		var solver := AirHockeyPhysics.new()
		var rules := AirHockeyRules.new()
		rules.start(P.TWO if trial % 2 == 0 else P.ONE)
		rules.advance(HC.START_COUNTDOWN)
		solver.puck = HC.CENTER + Vector2(rng.randf_range(-175, 175), rng.randf_range(-120, 120))
		solver.velocity = Vector2(rng.randf_range(-390, 390), rng.randf_range(230, 840) * (1 if trial % 2 == 0 else -1))
		if trial % 4 == 0:
			solver.puck.y = 330.0 + rng.randf_range(-50, 50)
			solver.velocity *= 0.12
		var destination := HC.ONE_START
		for step in 18 * 120:
			if step % (18 + 8 * (trial % 3)) == 0:
				var defense := Vector2(lerpf(HC.CENTER.x, solver.puck.x, 0.50), HC.SIZE.y - 154.0)
				var aim := Vector2(solver.puck.x + 47.0 * sin(float(trial)), solver.puck.y + 61.0)
				destination = HC.clamp_paddle(P.ONE, aim if solver.puck.y > HC.CENTER.y - 8 else defense)
			var human := solver.one.move_toward(destination, HC.MAX_PADDLE_SPEED * HC.STEP * 0.62)
			var target := cpu.target(solver.two, solver.puck, solver.velocity)
			var previous := solver.two
			if not target.is_finite() or not target.is_equal_approx(HC.clamp_paddle(P.TWO, target)):
				stats.invalid += 1
			solver.step(human, target)
			if previous.distance_to(solver.two) > HC.MAX_PADDLE_SPEED * HC.STEP * AirHockeyAI.SPEED_FRACTION[level] + 0.05:
				stats.invalid += 1
			if not solver.velocity.is_finite() or solver.velocity.length() > HC.MAX_PUCK_SPEED + 0.05:
				stats.invalid += 1
			if solver.goal != P.NONE:
				var crossing := solver.puck.y <= -HC.PUCK_RADIUS + 0.05 if solver.goal == P.ONE else solver.puck.y >= HC.SIZE.y + HC.PUCK_RADIUS - 0.05
				if not crossing or not HC.goal_clear(solver.puck.x, 0.05) or not rules.score(solver.goal) or rules.score(solver.goal):
					stats.invalid += 1
				var key := "cpu_goals" if solver.goal == P.TWO else "benchmark_goals"
				stats[key] += 1
				break
			if not solver.is_valid_pose() or solver.recovery == AirHockeyPhysics.Recovery.INVALID:
				stats.invalid += 1
			if solver.recovery != AirHockeyPhysics.Recovery.NONE:
				if not rules.recover():
					stats.invalid += 1
				rules.advance(HC.RECOVERY_COUNTDOWN)
				solver.reset()
				solver.velocity = rules.serve_velocity()
				cpu.reset()
				stats.recoveries += 1
		if rules.state == AirHockeyRules.State.PLAYING:
			stats.no_goal += 1
	print("AI HOCKEY %s: %d rounds, %s" % [LEVELS[level], COUNT, str(stats)])
	check.call("Hockey %s production cohort respects paddle and puck limits and scores legal goals once" % LEVELS[level],
		stats.invalid == 0 and stats.cpu_goals + stats.benchmark_goals + stats.no_goal == COUNT
		and stats.cpu_goals + stats.benchmark_goals > 15)


static func _sumo(level: int, check: Callable) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7_988
	var stats := {"cpu_wins": 0, "benchmark_wins": 0, "draws": 0, "double_exits": 0, "timeouts": 0, "invalid": 0}
	for trial in COUNT:
		var cpu := SumoAI.new(level, trial)
		var solver := SumoPhysics.new()
		var rules := SumoRules.new()
		rules.start()
		for tick in SC.START_TICKS:
			rules.advance_intermission()
		var axis := Vector2.from_angle(rng.randf_range(-PI, PI))
		solver.one = axis * rng.randf_range(80, 164)
		solver.two = -axis * rng.randf_range(80, 164)
		var human := Vector2.ZERO
		var benchmark := trial % 4
		var strengths := [0.68, 0.54, 0.64, 0.72]
		for step in SC.ROUND_TICKS:
			var radius := SC.radius_at(rules.active_ticks)
			if benchmark == 0 or step % (14 + benchmark * 7) == 0:
				var heading := solver.one.direction_to(solver.two)
				if radius - solver.one.length() < 36.0:
					heading = solver.one.direction_to(Vector2.ZERO)
				var amount: float = strengths[benchmark]
				if benchmark == 2 and step % 152 > 97:
					amount *= 0.26
				var error := (0.22 + 0.11 * benchmark) * sin(float(trial) + step * 0.026)
				human = heading.rotated(error) * amount
			var move := cpu.movement(solver.two, solver.one, solver.one_velocity, radius)
			solver.step(human, move)
			if not solver.one.is_finite() or not solver.two.is_finite() or not move.is_finite() \
					or move.length() > SumoAI.STRENGTH[level] + 0.0001 \
					or maxf(solver.one_velocity.length(), solver.two_velocity.length()) > SC.MAX_SPEED + 0.05 \
					or solver.one.distance_to(solver.two) < 2.0 * SC.BODY_RADIUS - 0.035:
				stats.invalid += 1
			rules.step(solver.one, solver.two)
			if rules.state != SumoRules.State.PLAYING:
				var edge := SC.radius_at(rules.active_ticks)
				var one_out := _sumo_distance(solver.one) > edge
				var two_out := _sumo_distance(solver.two) > edge
				var expected := (int(two_out and not one_out) + int(one_out and not two_out))
				rules.step(Vector2.ZERO, Vector2(1000, 0))
				if rules.one_score != int(two_out and not one_out) or rules.two_score != int(one_out and not two_out):
					stats.invalid += 1
				stats.cpu_wins += rules.two_score
				stats.benchmark_wins += rules.one_score
				stats.draws += 1 - expected
				stats.double_exits += int(one_out and two_out)
				stats.timeouts += int(rules.outcome == SumoRules.Outcome.TIMEOUT)
				break
	print("AI SUMO %s: %d rounds, %s" % [LEVELS[level], COUNT, str(stats)])
	check.call("Sumo %s production cohort respects movement limits and resolves its round once" % LEVELS[level],
		stats.invalid == 0 and stats.cpu_wins + stats.benchmark_wins + stats.draws == COUNT)


static func _sumo_distance(point: Vector2) -> float:
	return sqrt(point.x * point.x + point.y * point.y)


static func _hockey_top_rail(check: Callable) -> void:
	var touched := 0
	var neutral := 0
	var invalid := 0
	const POSITIONS := [70.0, 108.0, 155.0, 350.0, 505.0, 590.0]
	for level in LEVELS.size():
		for puck_x: float in POSITIONS:
			for start_x: float in [330.0, puck_x]:
				var solver := AirHockeyPhysics.new()
				solver.puck = Vector2(puck_x, HC.PUCK_RADIUS)
				solver.two = Vector2(start_x, HC.TWO_START.y)
				var cpu := AirHockeyAI.new(level, roundi(start_x))
				for tick in ceili(HC.LOW_SPEED_SECONDS / HC.STEP) + 1:
					var before := solver.two
					var aim := cpu.target(before, solver.puck, solver.velocity)
					solver.step(solver.one, aim)
					if not solver.is_valid_pose() or solver.goal != P.NONE or (
							before.distance_to(solver.two) > HC.MAX_PADDLE_SPEED * HC.STEP * AirHockeyAI.SPEED_FRACTION[level] + 0.05):
						invalid += 1
						break
					if solver.paddle_hit:
						touched += 1
						break
					if solver.recovery != AirHockeyPhysics.Recovery.NONE:
						neutral += 1
						break
	print("AI REVIEW HOCKEY RAIL: %d scenarios, %d paddle contacts, %d neutral recoveries, %d invalid" % [
		POSITIONS.size() * 2 * LEVELS.size(), touched, neutral, invalid])
	check.call("Hockey CPU clears stationary top-rail pucks using legal lateral paddle motion",
		touched == POSITIONS.size() * 2 * LEVELS.size() and neutral == 0 and invalid == 0)


static func _sumo_shrinking_edge(check: Callable) -> void:
	const ROTATIONS := 16
	var outward_recoveries := 0
	var cpu_exits := 0
	var invalid := 0
	for level in LEVELS.size():
		for rotation in ROTATIONS:
			var rules := SumoRules.new()
			rules.start()
			for tick in SC.START_TICKS:
				rules.advance_intermission()
			rules.active_ticks = 24 * SC.HZ
			var boundary := SC.radius_at(rules.active_ticks)
			var angle := TAU * rotation / ROTATIONS
			var solver := SumoPhysics.new()
			solver.two = Vector2(boundary - 7, 0).rotated(angle)
			# An oblique blocker permits lateral escape on either side.
			var toward := Vector2(-0.65, 0.76 if rotation % 2 == 0 else -0.76).normalized().rotated(angle)
			solver.one = solver.two + toward * (2.0 * SC.BODY_RADIUS + 6)
			var cpu := SumoAI.new(level, 1700 + rotation)
			for tick in 52:
				var move := cpu.movement(solver.two, solver.one, solver.one_velocity, SC.radius_at(rules.active_ticks))
				if tick == 0 and (cpu.tactic != SumoAI.Tactic.RECOVER or move.dot(solver.two) >= 0.0):
					outward_recoveries += 1
				solver.step(Vector2.ZERO, move)
				if (not solver.two.is_finite() or move.length() > SumoAI.STRENGTH[level] + 0.0001
						or solver.one.distance_to(solver.two) < 2.0 * SC.BODY_RADIUS - 0.035):
					invalid += 1
				rules.step(solver.one, solver.two)
				if rules.state != SumoRules.State.PLAYING:
					cpu_exits += int(rules.outcome in [SumoRules.Outcome.ONE_WINS, SumoRules.Outcome.DOUBLE_EXIT])
					break
	print("AI REVIEW SUMO EDGE: %d scenarios, %d outward recoveries, %d CPU ring-outs, %d invalid" % [
		ROTATIONS * LEVELS.size(), outward_recoveries, cpu_exits, invalid])
	check.call("Sumo CPU near the shrinking boundary steers inward past either side of an oblique blocker",
		outward_recoveries == 0 and cpu_exits == 0 and invalid == 0)


static func _tic_tac_toe(check: Callable) -> void:
	var cpu := TicTacToeAI.new(AiDifficulty.Level.HARD, 9)
	for starter: int in [P.ONE, P.TWO]:
		var board := PackedInt32Array([0, 0, 0, 0, 0, 0, 0, 0, 0])
		var stats := {"positions": 0, "cpu_wins": 0, "draws": 0, "cpu_losses": 0, "invalid": 0}
		_walk(board, starter, cpu, stats)
		print("AI TIC TAC TOE Hard, %s starts: %s" % ["human" if starter == P.ONE else "CPU", str(stats)])
		check.call("Hard Tic Tac Toe cannot lose with %s starting, including all optimal ties" % (
			"human" if starter == P.ONE else "CPU"),
			stats.invalid == 0 and stats.cpu_losses == 0 and stats.draws > 0 and stats.cpu_wins > 0)


static func _walk(board: PackedInt32Array, turn: int, cpu: TicTacToeAI, stats: Dictionary) -> void:
	stats.positions += 1
	# Independent traversal visits every legal human response and every CPU tie.
	for line in TicTacToeRules.WINNING_LINES:
		var mark: int = board[line[0]]
		if mark != P.NONE and mark == board[line[1]] and mark == board[line[2]]:
			stats["cpu_wins" if mark == P.TWO else "cpu_losses"] += 1
			return
	if not board.has(P.NONE):
		stats.draws += 1
		return
	var choices := PackedInt32Array()
	if turn == P.TWO:
		choices = cpu.optimal_moves(board)
		if choices.is_empty() or not choices.has(cpu.choose(board)):
			stats.invalid += 1
	else:
		for cell in 9:
			if board[cell] == P.NONE:
				choices.append(cell)
	for cell in choices:
		if cell < 0 or cell >= board.size() or board[cell] != P.NONE:
			stats.invalid += 1
			continue
		board[cell] = turn
		_walk(board, P.ONE if turn == P.TWO else P.TWO, cpu, stats)
		board[cell] = P.NONE
