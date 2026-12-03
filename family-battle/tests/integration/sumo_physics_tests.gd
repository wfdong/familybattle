extends RefCounted

const C := preload("res://games/sumo_battle/sumo_config.gd")
const CASES := 1200
const TICKS := 126
const POSITION_TOLERANCE := 0.035
const SPEED_TOLERANCE := 0.025
const State := SumoRules.State
const Outcome := SumoRules.Outcome


static func run(check: Callable) -> void:
	var physics := SumoPhysics.new()
	physics.step(Vector2.UP, Vector2.DOWN)
	check.call("Sumo acceleration is equal and mirrored",
		physics.one_velocity == -physics.two_velocity
		and is_equal_approx(physics.one_velocity.length(), C.ACCELERATION * C.STEP))
	for tick in 120:
		physics.step(Vector2.DOWN, Vector2.UP)
	check.call("Sumo both free fighters cap at identical speed",
		is_equal_approx(physics.one_velocity.length(), C.MAX_SPEED)
		and is_equal_approx(physics.two_velocity.length(), C.MAX_SPEED))

	physics.one = Vector2(-50, 0)
	physics.two = Vector2(50, 0)
	physics.one_velocity = Vector2.RIGHT * C.MAX_SPEED
	physics.two_velocity = Vector2.LEFT * C.MAX_SPEED
	physics.step(Vector2.RIGHT, Vector2.LEFT)
	check.call("Sumo production sweep stops crossing on a fast head-on impact",
		physics.collided and physics.one.x < physics.two.x
		and physics.one.distance_to(physics.two) >= 2.0 * C.BODY_RADIUS - POSITION_TOLERANCE
		and physics.one_velocity.x < 0.0 and physics.two_velocity.x > 0.0)

	for tick in 240:
		physics.step(Vector2.RIGHT, Vector2.LEFT)
	check.call("Sumo sustained opposing inputs retain midpoint and legal separation",
		(physics.one + physics.two).is_zero_approx()
		and physics.one.distance_to(physics.two) >= 2.0 * C.BODY_RADIUS - POSITION_TOLERANCE)
	var old_two := physics.two
	for tick in 120:
		physics.step(Vector2.RIGHT, Vector2.ZERO)
	check.call("Sumo an unopposed sustained push moves the other fighter",
		physics.two.x - old_two.x > 45.0)

	physics.one = Vector2(1, 2)
	physics.two = physics.one
	physics.one_velocity = Vector2.ZERO
	physics.two_velocity = Vector2.ZERO
	physics.step(Vector2.ZERO, Vector2.ZERO)
	check.call("Sumo coincident recovery separates both discs without adding energy",
		physics.one.distance_to(physics.two) >= 2.0 * C.BODY_RADIUS - POSITION_TOLERANCE
		and (physics.one + physics.two).is_equal_approx(Vector2(2, 4))
		and physics.one_velocity == Vector2.ZERO and physics.two_velocity == Vector2.ZERO)
	_stress(check)
	_grazing_stress(check)


static func _stress(check: Callable) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 40_412
	var failures := {
		"non_finite": 0, "overspeed": 0, "overlaps": 0, "tunnelling": 0, "invalid_elimination": 0,
		"duplicate_scoring": 0, "symmetry": 0, "unresolved": 0,
	}
	var collisions := 0
	var completed := 0
	var draws := 0
	var resets := 0
	var pauses := 0
	for index in CASES:
		var physics := SumoPhysics.new()
		var mirror := SumoPhysics.new()
		var rules := SumoRules.new()
		var mirror_rules := SumoRules.new()
		_open_round(rules)
		_open_round(mirror_rules)
		var kind := index % 6
		var separation := random.randf_range(101.0, 140.0)
		var tilt := random.randf_range(-0.35, 0.35)
		var axis := Vector2.from_angle(tilt)
		physics.one = -axis * separation * 0.5
		physics.two = axis * separation * 0.5
		if kind == 3:
			physics.one += Vector2(216, 0)
			physics.two += Vector2(216, 0)
		if kind == 4:
			rules.active_ticks = 20 * C.HZ
			mirror_rules.active_ticks = rules.active_ticks
			var edge := C.radius_at(rules.active_ticks)
			physics.one = -axis * edge
			physics.two = axis * edge
		else:
			physics.one_velocity = axis * C.MAX_SPEED
			physics.two_velocity = (-axis if kind != 3 else axis) * C.MAX_SPEED
		mirror.one = _mirror(physics.two)
		mirror.two = _mirror(physics.one)
		mirror.one_velocity = _mirror(physics.two_velocity)
		mirror.two_velocity = _mirror(physics.one_velocity)

		for tick in TICKS:
			if tick == 36:
				var before := rules.active_ticks
				if rules.pause() and mirror_rules.pause():
					pauses += 1
					rules.step(Vector2(500, 0), Vector2.ZERO)
					mirror_rules.step(Vector2.ZERO, Vector2(-500, 0))
					if rules.active_ticks != before or rules.state != State.PAUSED:
						failures.unresolved += 1
					rules.resume()
					mirror_rules.resume()
			var one_input := axis
			var two_input := -axis
			match kind:
				1:
					two_input = -axis.rotated(0.65)
				2, 5:
					one_input = Vector2.from_angle(random.randf_range(-PI, PI))
					two_input = Vector2.from_angle(random.randf_range(-PI, PI))
				3:
					two_input = axis
				4:
					one_input = Vector2.ZERO
					two_input = Vector2.ZERO

			var old_offset := physics.two - physics.one
			physics.step(one_input, two_input)
			mirror.step(_mirror(two_input), _mirror(one_input))
			if physics.collided:
				collisions += 1
			_scan(physics, mirror, old_offset, failures)
			var boundary := C.radius_at(rules.active_ticks + 1)
			var one_out := _distance_from_center(physics.one) > boundary
			var two_out := _distance_from_center(physics.two) > boundary
			var before_score := rules.one_score + rules.two_score
			rules.step(physics.one, physics.two)
			mirror_rules.step(mirror.one, mirror.two)
			var expected_score := before_score + (1 if one_out != two_out else 0)
			if rules.one_score + rules.two_score != expected_score \
					or (one_out != two_out and rules.outcome != (Outcome.TWO_WINS if one_out else Outcome.ONE_WINS)) \
					or (one_out and two_out and rules.outcome != Outcome.DOUBLE_EXIT) \
					or ((one_out or two_out) and rules.state == State.PLAYING):
				failures.invalid_elimination += 1
			if rules.one_score != mirror_rules.two_score or rules.two_score != mirror_rules.one_score \
					or rules.state != mirror_rules.state:
				failures.symmetry += 1
			if rules.state != State.PLAYING:
				completed += 1
				draws += int(rules.outcome == Outcome.DOUBLE_EXIT or rules.outcome == Outcome.TIMEOUT)
				rules.step(Vector2.ZERO, Vector2(500, 0))
				if rules.one_score + rules.two_score != expected_score:
					failures.duplicate_scoring += 1
				if rules.state == State.MATCH_RESULT or tick > TICKS - 4:
					break
				for frame in C.FEEDBACK_TICKS + C.NEXT_TICKS:
					rules.advance_intermission()
					mirror_rules.advance_intermission()
				physics.reset()
				mirror.reset()
				mirror.one = _mirror(physics.two)
				mirror.two = _mirror(physics.one)
				resets += 1

	print("SUMO STRESS: %d seeded mirrored scenarios, %d impact steps, %d rounds resolved (%d draws), %d resets, %d pauses; %s" % [
		CASES, collisions, completed, draws, resets, pauses, str(failures),
	])
	check.call("Sumo stress exercises impacts, double exits, round resets and pauses",
		collisions > CASES and completed > 200 and draws > 100 and resets > 100 and pauses > 100)
	for failure: String in failures:
		check.call("Sumo stress has zero %s" % failure, failures[failure] == 0)


static func _grazing_stress(check: Callable) -> void:
	const GRAZES := 360
	var random := RandomNumberGenerator.new()
	random.seed = 63_109
	var failures := {"missed_contacts": 0, "false_contacts": 0, "energy_gains": 0}
	var pose_failures := {"non_finite": 0, "overspeed": 0, "overlaps": 0, "tunnelling": 0, "symmetry": 0}
	var contacts := 0
	for index in GRAZES:
		var angle := TAU * index / GRAZES
		var axis := Vector2.from_angle(angle)
		var center := Vector2.from_angle(angle * 3.0) * random.randf_range(180.0, 240.0)
		var intersects := index % 2 == 0
		var gap := random.randf_range(0.015, 0.10)
		var height := 2.0 * C.BODY_RADIUS + (-gap if intersects else gap)
		# Relative x crosses zero in one step. The perpendicular gap decides
		# whether the swept path intersects, even if its endpoints stay clear.
		var offset := Vector2(5, height).rotated(angle)
		var solver := SumoPhysics.new()
		var counterpart := SumoPhysics.new()
		solver.one = center - offset * 0.5
		solver.two = center + offset * 0.5
		var capped := index % 4 < 2
		var one_speed := C.MAX_SPEED if capped else random.randf_range(315.0, 360.0)
		var two_speed := C.MAX_SPEED if capped else random.randf_range(315.0, 375.0)
		solver.one_velocity = axis * one_speed
		solver.two_velocity = -axis * two_speed
		var one_input := axis * (one_speed / C.MAX_SPEED)
		var two_input := -axis * (two_speed / C.MAX_SPEED)
		var energy_limit := solver.one_velocity.length_squared() + solver.two_velocity.length_squared() + 1.0
		counterpart.one = _mirror(solver.two)
		counterpart.two = _mirror(solver.one)
		counterpart.one_velocity = _mirror(solver.two_velocity)
		counterpart.two_velocity = _mirror(solver.one_velocity)
		solver.step(one_input, two_input)
		counterpart.step(_mirror(two_input), _mirror(one_input))
		contacts += int(solver.collided)
		if intersects and (not solver.collided or not counterpart.collided):
			failures.missed_contacts += 1
		if not intersects and (solver.collided or counterpart.collided):
			failures.false_contacts += 1
		if solver.one_velocity.length_squared() + solver.two_velocity.length_squared() > energy_limit \
				or counterpart.one_velocity.length_squared() + counterpart.two_velocity.length_squared() > energy_limit:
			failures.energy_gains += 1
		_scan(solver, counterpart, offset, pose_failures)
	print("SUMO GRAZING STRESS: %d seeded mirrored scenarios, %d contacts; %s %s" % [
		GRAZES, contacts, str(failures), str(pose_failures),
	])
	check.call("Sumo grazing sweep resolves exactly 180 of 360 near-tangent approaches",
		contacts == GRAZES / 2 and failures.missed_contacts == 0 and failures.false_contacts == 0)
	check.call("Sumo glancing impacts at capped and unequal sub-cap velocities cannot increase kinetic energy",
		failures.energy_gains == 0)
	check.call("Sumo near-tangent edge cases remain finite, separated, bounded and mirrored",
		pose_failures.values().all(func(hits: int) -> bool: return hits == 0))


static func _scan(a: SumoPhysics, b: SumoPhysics, previous: Vector2, failures: Dictionary) -> void:
	for value: Vector2 in [a.one, a.two, a.one_velocity, a.two_velocity,
			b.one, b.two, b.one_velocity, b.two_velocity]:
		if not value.is_finite():
			failures.non_finite += 1
	if maxf(maxf(a.one_velocity.length(), a.two_velocity.length()),
			maxf(b.one_velocity.length(), b.two_velocity.length())) > C.MAX_SPEED + SPEED_TOLERANCE:
		failures.overspeed += 1
	if minf(a.one.distance_to(a.two), b.one.distance_to(b.two)) < 2.0 * C.BODY_RADIUS - POSITION_TOLERANCE:
		failures.overlaps += 1
	if previous.dot(a.two - a.one) < 0.0:
		failures.tunnelling += 1
	if _mirror(a.one).distance_to(b.two) > POSITION_TOLERANCE or _mirror(a.two).distance_to(b.one) > POSITION_TOLERANCE \
			or _mirror(a.one_velocity).distance_to(b.two_velocity) > SPEED_TOLERANCE \
			or _mirror(a.two_velocity).distance_to(b.one_velocity) > SPEED_TOLERANCE:
		failures.symmetry += 1


static func _mirror(value: Vector2) -> Vector2:
	return Vector2(-value.x, value.y)


static func _distance_from_center(center: Vector2) -> float:
	return sqrt(center.x * center.x + center.y * center.y)


static func _open_round(rules: SumoRules) -> void:
	rules.start()
	for tick in C.START_TICKS:
		rules.advance_intermission()
