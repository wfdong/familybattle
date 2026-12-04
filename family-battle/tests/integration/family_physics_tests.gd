extends RefCounted

const H := preload("res://games/air_hockey/air_hockey_config.gd")
const S := preload("res://games/sumo_battle/sumo_config.gd")
const Touch := preload("res://tests/unit/touch_tests.gd")
const P := GameSession.Player
const HS := AirHockeyRules.State
const SS := SumoRules.State
const SO := SumoRules.Outcome
const N := 200


static func run(check: Callable) -> void:
	_hockey_profiles(check)
	_hockey_stress(check)
	_hockey_bidirectional_stress(check)
	_hockey_narrow_goal_effect(check)
	_sumo_profiles(check)
	_sumo_stress(check)


static func _hockey_profiles(check: Callable) -> void:
	for player: GameSession.Player in [P.ONE, P.TWO]:
		var other := P.TWO if player == P.ONE else P.ONE
		var end := 0 if player == P.TWO else 1
		for level in 3:
			var geom := HockeyGeometry.new(FamilyModeConfig.new(player, level))
			var radius := geom.paddle_radius(player)
			var mouth := geom.mouth_right(end) - geom.mouth_left(end)
			var original := H.GOAL_RIGHT - H.GOAL_LEFT - 2.0 * H.POST_RADIUS
			var inner := geom.clamp_paddle(player, Vector2(-500, H.CENTER.y))
			var expected_y := H.CENTER.y + radius if player == P.ONE else H.CENTER.y - radius
			check.call("Air Hockey P%d help %d shares full paddle and defended opening constraints" % [player, level],
				is_equal_approx(radius, H.PADDLE_RADIUS * FamilyModeConfig.HOCKEY_PADDLE[level] / 100.0)
				and is_equal_approx(mouth, original * FamilyModeConfig.HOCKEY_GOAL[level] / 100.0)
				and geom.goal_clear(end, H.CENTER.x)
				and geom.goal_left(1 - end) == H.GOAL_LEFT and geom.paddle_radius(other) == H.PADDLE_RADIUS
				and geom.posts()[2 * end].x == geom.goal_left(end)
				and is_equal_approx(inner.x, radius) and is_equal_approx(inner.y, expected_y))
			var controller := HockeyInput.new(geom)
			var base := H.ONE_START if player == P.ONE else H.TWO_START
			controller.route(Touch.touch(0, base + Vector2(H.GRAB_RADIUS + 2.0, 0)), H.ONE_START, H.TWO_START, true)
			check.call("Air Hockey P%d help %d expands acquisition with the visible paddle" % [player, level],
				controller.controlled(player) and not controller.controlled(other))


static func _hockey_narrow_goal_effect(check: Callable) -> void:
	for player: GameSession.Player in [P.ONE, P.TWO]:
		var goal_end := 1 if player == P.ONE else 0
		var direction := 1.0 if goal_end == 1 else -1.0
		var goal_y := H.SIZE.y if goal_end == 1 else 0.0
		for level in 3:
			var family := AirHockeyPhysics.new(HockeyGeometry.new(FamilyModeConfig.new(player, level)))
			var standard := AirHockeyPhysics.new()
			var x := (H.THROAT_LEFT + family.geometry.throat_left(goal_end)) * 0.5
			var outcomes: Array[GameSession.Player] = []
			var deflected := false
			for solver: AirHockeyPhysics in [standard, family]:
				solver.puck = Vector2(x, goal_y - direction * 70.0)
				solver.velocity = Vector2(0, 1550.0 * direction)
				for step in 20:
					solver.step(solver.one, solver.two)
					if solver.goal != P.NONE or solver.recovery != AirHockeyPhysics.Recovery.NONE or solver.wall_hit:
						break
				outcomes.append(solver.goal)
				if solver == family:
					deflected = solver.wall_hit and solver.recovery == AirHockeyPhysics.Recovery.NONE
			var scorer := P.TWO if player == P.ONE else P.ONE
			check.call("Family Hockey P%d level %d deflects a straight shot that scores through the standard opening" % [player, level],
				outcomes == [scorer, P.NONE] and deflected)


static func _hockey_bidirectional_stress(check: Callable) -> void:
	const COUNT := 3_600
	var random := RandomNumberGenerator.new()
	random.seed = 670_128
	var goals := 0
	var neutral := 0
	var continued := 0
	var faults := {"fixture": 0, "pose": 0, "speed": 0, "goal": 0, "duplicate": 0}
	for index in COUNT:
		var solver := AirHockeyPhysics.new(HockeyGeometry.new(FamilyModeConfig.new(1 + index % 2, index % 3)))
		for attempt in 20:
			solver.one = solver.geometry.clamp_paddle(P.ONE,
				Vector2(random.randf_range(20, 640), random.randf_range(500, 980)))
			solver.two = solver.geometry.clamp_paddle(P.TWO,
				Vector2(random.randf_range(20, 640), random.randf_range(10, 490)))
			solver.puck = Vector2(random.randf_range(25, 635), random.randf_range(25, 965))
			if solver.is_valid_pose():
				break
		if not solver.is_valid_pose():
			faults.fixture += 1
			continue
		solver.velocity = Vector2.from_angle(random.randf_range(-PI, PI)) * random.randf_range(500, 1795)
		for step in 125:
			var one_before := solver.one
			var two_before := solver.two
			var one := solver.puck + Vector2(0, 9.0)
			var two := solver.puck - Vector2(0, 9.0)
			solver.step(one, two)
			var pace := H.MAX_PADDLE_SPEED * H.STEP + 0.07
			if solver.velocity.length() > H.MAX_PUCK_SPEED + 0.06 or (
					one_before.distance_to(solver.one) > pace or two_before.distance_to(solver.two) > pace):
				faults.speed += 1
			if solver.goal != P.NONE:
				goals += 1
				var rules := AirHockeyRules.new()
				rules.start(P.ONE)
				rules.advance(H.START_COUNTDOWN)
				_hockey_score(solver, rules, faults)
				break
			if solver.recovery == AirHockeyPhysics.Recovery.INVALID or not solver.is_valid_pose():
				faults.pose += 1
				break
			if solver.recovery != AirHockeyPhysics.Recovery.NONE:
				neutral += 1
				solver.reset()
				if solver.puck != H.CENTER or solver.one != H.ONE_START or solver.two != H.TWO_START or not solver.is_valid_pose():
					faults.pose += 1
				break
			if step == 124:
				continued += 1
	print("FAMILY HOCKEY REVIEW BOTH PADDLES: %d scenarios, %d goals, %d neutral recoveries, %d live at limit; %s" % [
		COUNT, goals, neutral, continued, str(faults),
	])
	check.call("Family Hockey two-paddle pursuit has only legal goals or recoveries and no unsafe states",
		goals + neutral + continued == COUNT and neutral > 0 and faults.values().all(func(n: int) -> bool: return n == 0))


static func _hockey_stress(check: Callable) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 60_460
	var events := {"wall": 0, "paddle": 0, "post": 0, "goal": 0, "recover": 0, "reject": 0}
	var faults := {"nonfinite": 0, "pose": 0, "speed": 0, "escape": 0, "goal": 0, "duplicate": 0,
		"unresolved": 0, "mirror": 0, "unpowered_energy_gain": 0}
	for player: GameSession.Player in [P.ONE, P.TWO]:
		for level in 3:
			var other := P.TWO if player == P.ONE else P.ONE
			var solver := AirHockeyPhysics.new(HockeyGeometry.new(FamilyModeConfig.new(player, level)))
			var mirror := AirHockeyPhysics.new(HockeyGeometry.new(FamilyModeConfig.new(other, level)))
			var end := 0 if player == P.TWO else 1
			var sign_y := -1.0 if end == 0 else 1.0
			var goal_y := 0.0 if end == 0 else H.SIZE.y
			for index in N:
				solver.reset()
				mirror.reset()
				var kind := index % 6
				var target_one := H.ONE_START
				var target_two := H.TWO_START
				var window := 34
				var repeats := 1
				match kind:
					0:
						solver.puck = Vector2(H.PUCK_RADIUS + 2, H.CENTER.y + random.randf_range(-70, 70))
						solver.velocity = Vector2(-random.randf_range(1500, 1795), 0)
					1:
						var paddle := H.ONE_START if player == P.ONE else H.TWO_START
						var reach := solver.geometry.paddle_radius(player) + H.PUCK_RADIUS
						solver.puck = paddle - Vector2(random.randf_range(-6, 6), sign_y * (reach + 6))
						solver.velocity = Vector2(0, sign_y * random.randf_range(1300, 1770))
						if player == P.ONE:
							target_one = H.ONE_START - Vector2(0, sign_y * 93)
						else:
							target_two = H.TWO_START - Vector2(0, sign_y * 93)
					2:
						solver.puck = Vector2(solver.geometry.throat_left(end) - random.randf_range(3, 18), goal_y - sign_y * 69)
						solver.velocity = Vector2(0, sign_y * random.randf_range(1450, 1790))
					3:
						solver.one.x = 100
						solver.two.x = 100
						target_one = solver.one
						target_two = solver.two
						solver.puck = Vector2(H.CENTER.x + random.randf_range(-24, 24), goal_y - sign_y * 76)
						solver.velocity = Vector2(0, sign_y * random.randf_range(1400, 1770))
						repeats = H.GOALS_TO_WIN
					4:
						solver.puck = Vector2(H.PUCK_RADIUS + random.randf_range(1, 12), goal_y - sign_y * (H.PUCK_RADIUS + 6))
						window = 245
					5:
						# A tolerated pose just outside the throat is still no goal.
						solver.puck = Vector2(solver.geometry.throat_left(end) - 0.04, goal_y + sign_y * 18.0)
						solver.velocity = Vector2(0, sign_y * 1620)
				var start_puck := solver.puck
				var start_velocity := solver.velocity
				var rules := AirHockeyRules.new()
				rules.start(P.ONE)
				rules.advance(H.START_COUNTDOWN)
				for repeat in repeats:
					mirror.one = _hockey_flip(solver.two)
					mirror.two = _hockey_flip(solver.one)
					mirror.puck = _hockey_flip(solver.puck)
					mirror.velocity = _flip(solver.velocity)
					var hit := false
					for tick in window:
						var previous_one := solver.one
						var previous_two := solver.two
						var previous_speed := solver.velocity.length()
						solver.step(target_one, target_two)
						mirror.step(_hockey_flip(target_two), _hockey_flip(target_one))
						_hockey_scan(solver, mirror, previous_one, previous_two, faults)
						if not solver.paddle_hit and solver.velocity.length() > previous_speed + 0.06:
							faults.unpowered_energy_gain += 1
						if solver.goal != P.NONE:
							hit = kind == 3 and solver.goal == other
							events.goal += 1
							_hockey_score(solver, rules, faults)
							break
						if solver.recovery != AirHockeyPhysics.Recovery.NONE:
							hit = ((kind == 4 and solver.recovery == AirHockeyPhysics.Recovery.SLOW)
								or (kind == 5 and solver.recovery == AirHockeyPhysics.Recovery.INVALID))
							if kind == 4 and rules.recover():
								events.recover += 1
								solver.reset()
								if solver.puck != H.CENTER or not solver.is_valid_pose():
									faults.pose += 1
							elif kind == 5 and hit:
								events.reject += 1
							else:
								faults.pose += 1
							break
						if kind in [0, 2] and solver.wall_hit:
							hit = true
							events["wall" if kind == 0 else "post"] += 1
							break
						if kind == 1 and solver.paddle_hit:
							hit = true
							events.paddle += 1
							break
					if not hit:
						faults.unresolved += 1
					if kind == 3 and repeat < repeats - 1:
						rules.advance(H.GOAL_HOLD)
						rules.advance(H.NEXT_COUNTDOWN)
						solver.reset()
						mirror.reset()
						solver.one = target_one
						solver.two = target_two
						solver.puck = start_puck
						solver.velocity = start_velocity
				if kind == 3 and (rules.state != HS.FINISHED or rules.last_scorer != other):
					faults.goal += 1
	print("FAMILY HOCKEY STRESS: %d deterministic scenarios with mirrored counterparts; %s; %s" % [N * 6, str(events), str(faults)])
	check.call("Family Hockey stress exercises wall and paddle impacts, post grazing, repeat scoring, neutral recovery and strict rejection",
		events.values().all(func(count: int) -> bool: return count > 100))
	for fault: String in faults:
		check.call("Family Hockey stress has zero " + fault, faults[fault] == 0)


static func _hockey_scan(a: AirHockeyPhysics, b: AirHockeyPhysics, one: Vector2, two: Vector2, faults: Dictionary) -> void:
	if not a.puck.is_finite() or not a.velocity.is_finite() or not a.one.is_finite() or not a.two.is_finite():
		faults.nonfinite += 1
	var pace := H.MAX_PADDLE_SPEED * H.STEP + 0.07
	if a.velocity.length() > H.MAX_PUCK_SPEED + 0.06 or a.one.distance_to(one) > pace or a.two.distance_to(two) > pace:
		faults.speed += 1
	if not a.one.is_equal_approx(a.geometry.clamp_paddle(P.ONE, a.one)) or not a.two.is_equal_approx(a.geometry.clamp_paddle(P.TWO, a.two)):
		faults.pose += 1
	if not a.is_valid_pose() and a.recovery == AirHockeyPhysics.Recovery.NONE:
		faults.pose += 1
	if a.puck.x < H.PUCK_RADIUS - H.POSITION_TOLERANCE or a.puck.x > H.SIZE.x - H.PUCK_RADIUS + H.POSITION_TOLERANCE:
		faults.escape += 1
	if a.puck.y < -H.PUCK_RADIUS - H.POSITION_TOLERANCE or a.puck.y > H.SIZE.y + H.PUCK_RADIUS + H.POSITION_TOLERANCE:
		faults.escape += 1
	var other_goal := P.NONE if a.goal == P.NONE else (P.ONE if a.goal == P.TWO else P.TWO)
	if b.goal != other_goal or a.recovery != b.recovery or _hockey_flip(a.puck).distance_to(b.puck) > 0.085 \
			or _flip(a.velocity).distance_to(b.velocity) > 0.12 or _hockey_flip(a.one).distance_to(b.two) > 0.065 \
			or _hockey_flip(a.two).distance_to(b.one) > 0.065:
		faults.mirror += 1


static func _hockey_score(solver: AirHockeyPhysics, rules: AirHockeyRules, faults: Dictionary) -> void:
	var end := 0 if solver.goal == P.ONE else 1
	var crossed := solver.puck.y <= -H.PUCK_RADIUS + 0.001 if end == 0 else solver.puck.y >= H.SIZE.y + H.PUCK_RADIUS - 0.001
	if not crossed or not solver.geometry.goal_clear(end, solver.puck.x) or not rules.score(solver.goal):
		faults.goal += 1
	if rules.score(solver.goal):
		faults.duplicate += 1


static func _hockey_flip(point: Vector2) -> Vector2:
	return Vector2(point.x, H.SIZE.y - point.y)


static func _flip(vector: Vector2) -> Vector2:
	return Vector2(vector.x, -vector.y)


static func _sumo_profiles(check: Callable) -> void:
	for player: GameSession.Player in [P.ONE, P.TWO]:
		var other := P.TWO if player == P.ONE else P.ONE
		for level in 3:
			var solver := SumoPhysics.new(FamilyModeConfig.new(player, level))
			solver.step(Vector2.RIGHT, Vector2.RIGHT)
			var assisted := solver.one_velocity if player == P.ONE else solver.two_velocity
			var standard := solver.two_velocity if player == P.ONE else solver.one_velocity
			check.call("Sumo P%d help %d increases first-step acceleration without changing the other fighter" % [player, level],
				is_equal_approx(assisted.length(), S.ACCELERATION * S.STEP * FamilyModeConfig.SUMO_ACCEL[level] / 100.0)
				and is_equal_approx(standard.length(), S.ACCELERATION * S.STEP) and solver.mass(other) == 1.0)
			solver.one = Vector2(-49.5, 0)
			solver.two = Vector2(49.5, 0)
			solver.one_velocity = Vector2.RIGHT * 300
			solver.two_velocity = Vector2.LEFT * 300
			var before := (solver.mass(P.ONE) - solver.mass(P.TWO)) * (300 - S.BRAKE * S.STEP)
			solver.step(Vector2.ZERO, Vector2.ZERO)
			var after := solver.mass(P.ONE) * solver.one_velocity.x + solver.mass(P.TWO) * solver.two_velocity.x
			check.call("Sumo P%d help %d contact conserves the unequal-mass normal momentum below the cap" % [player, level],
				solver.collided and absf(before - after) < 0.002 and _sumo_energy(solver) < 90_000 * (solver.mass(P.ONE) + solver.mass(P.TWO)))


static func _sumo_stress(check: Callable) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 60_411
	var events := {"contacts": 0, "double_exits": 0, "resets": 0, "pauses": 0, "single_exits": 0}
	var faults := {"nonfinite": 0, "speed": 0, "overlap": 0, "tunnelling": 0, "energy": 0,
		"mirror": 0, "elimination": 0, "duplicate": 0}
	for player: GameSession.Player in [P.ONE, P.TWO]:
		for level in 3:
			var a := SumoPhysics.new(FamilyModeConfig.new(player, level))
			var b := SumoPhysics.new(FamilyModeConfig.new(P.TWO if player == P.ONE else P.ONE, level))
			for index in N:
				a.reset()
				b.reset()
				var kind := index % 6
				var rules := _sumo_live()
				var mirror_rules := _sumo_live()
				var axis := Vector2.from_angle(random.randf_range(-PI, PI))
				var distance := random.randf_range(100, 134)
				var center := Vector2.ZERO
				if kind == 2:
					distance = random.randf_range(95, 97.95)
				elif kind == 4:
					center = axis * random.randf_range(206, 223)
				a.one = center - axis * distance * 0.5
				a.two = center + axis * distance * 0.5
				if kind in [0, 1, 4]:
					a.one_velocity = axis * 373.0
					var tilt := 0.67 if kind == 1 else 0.0
					a.two_velocity = -axis.rotated(tilt) * 358.0
				if kind == 3:
					rules.active_ticks = S.HZ * 22
					mirror_rules.active_ticks = rules.active_ticks
					var radius := S.radius_at(rules.active_ticks)
					a.one = axis * radius
					a.two = -a.one
					rules.pause()
					mirror_rules.pause()
					rules.step(Vector2(500, 0), Vector2.ZERO)
					mirror_rules.step(Vector2.ZERO, Vector2(-500, 0))
					if rules.active_ticks != S.HZ * 22 or rules.one_score != 0 or rules.two_score != 0:
						faults.elimination += 1
					rules.resume()
					mirror_rules.resume()
					events.pauses += 1
				b.one = _flip(a.two)
				b.two = _flip(a.one)
				b.one_velocity = _flip(a.two_velocity)
				b.two_velocity = _flip(a.one_velocity)
				for tick in 58:
					var one_move := Vector2.ZERO
					var two_move := Vector2.ZERO
					if kind == 5:
						var direction := random.randf_range(-PI, PI)
						one_move = Vector2.from_angle(direction)
						two_move = Vector2.from_angle(direction * 2.0)
					elif kind == 4:
						one_move = axis
						two_move = axis
					var energy := _sumo_energy(a)
					var before := a.two - a.one
					a.step(one_move, two_move)
					b.step(_flip(two_move), _flip(one_move))
					_sumo_scan(a, b, before, faults)
					events.contacts += int(a.collided)
					if one_move == Vector2.ZERO and two_move == Vector2.ZERO and _sumo_energy(a) > energy + 0.18:
						faults.energy += 1
					var radius := S.radius_at(rules.active_ticks + 1)
					var one_out := _distance(a.one) > radius
					var two_out := _distance(a.two) > radius
					rules.step(a.one, a.two)
					mirror_rules.step(b.one, b.two)
					if rules.state != mirror_rules.state or rules.one_score != mirror_rules.two_score or rules.two_score != mirror_rules.one_score:
						faults.mirror += 1
					if one_out or two_out:
						var outcome := SO.DOUBLE_EXIT if one_out and two_out else (SO.TWO_WINS if one_out else SO.ONE_WINS)
						if rules.outcome != outcome:
							faults.elimination += 1
						events.double_exits += int(outcome == SO.DOUBLE_EXIT)
						events.single_exits += int(outcome != SO.DOUBLE_EXIT)
						var score_before := Vector2i(rules.one_score, rules.two_score)
						rules.step(Vector2(499, 0), Vector2.ZERO)
						if Vector2i(rules.one_score, rules.two_score) != score_before:
							faults.duplicate += 1
						for advance in S.FEEDBACK_TICKS + S.NEXT_TICKS:
							rules.advance_intermission()
						a.reset()
						if rules.state != SS.PLAYING or a.one_velocity != Vector2.ZERO or a.mass(player) <= 1.0:
							faults.elimination += 1
						events.resets += 1
						break
	print("FAMILY SUMO STRESS: %d deterministic scenarios with mirrored counterparts; %s; %s" % [N * 6, str(events), str(faults)])
	check.call("Family Sumo stress exercises unequal-mass impacts, double and single exits, pause and round resets",
		events.values().all(func(count: int) -> bool: return count > 100))
	for fault: String in faults:
		check.call("Family Sumo stress has zero " + fault, faults[fault] == 0)


static func _sumo_live() -> SumoRules:
	var rules := SumoRules.new()
	rules.start()
	for tick in S.START_TICKS:
		rules.advance_intermission()
	return rules


static func _distance(point: Vector2) -> float:
	return sqrt(point.x * point.x + point.y * point.y)


static func _sumo_energy(solver: SumoPhysics) -> float:
	return solver.one_velocity.length_squared() * solver.mass(P.ONE) + solver.two_velocity.length_squared() * solver.mass(P.TWO)


static func _sumo_scan(a: SumoPhysics, b: SumoPhysics, before: Vector2, faults: Dictionary) -> void:
	for value: Vector2 in [a.one, a.two, b.one, b.two, a.one_velocity, a.two_velocity, b.one_velocity, b.two_velocity]:
		if not value.is_finite():
			faults.nonfinite += 1
	for velocity: Vector2 in [a.one_velocity, a.two_velocity, b.one_velocity, b.two_velocity]:
		if velocity.length() > S.MAX_SPEED + 0.025:
			faults.speed += 1
	if minf(a.one.distance_to(a.two), b.one.distance_to(b.two)) < 2 * S.BODY_RADIUS - 0.035:
		faults.overlap += 1
	if before.dot(a.two - a.one) < 0.0:
		faults.tunnelling += 1
	if _flip(a.one).distance_to(b.two) > 0.035 or _flip(a.two).distance_to(b.one) > 0.035 \
			or _flip(a.one_velocity).distance_to(b.two_velocity) > 0.025 or _flip(a.two_velocity).distance_to(b.one_velocity) > 0.025:
		faults.mirror += 1
