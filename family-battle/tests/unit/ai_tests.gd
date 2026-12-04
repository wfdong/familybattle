extends RefCounted

const P := GameSession.Player
const Levels := AiDifficulty.Level
const HC := preload("res://games/air_hockey/air_hockey_config.gd")
const SC := preload("res://games/sumo_battle/sumo_config.gd")


static func run(check: Callable) -> void:
	var first := AiSchedule.new(77)
	var second := AiSchedule.new(77)
	var gameplay := RandomNumberGenerator.new()
	var gameplay_copy := RandomNumberGenerator.new()
	gameplay.seed = 997
	gameplay_copy.seed = gameplay.seed
	var equivalent := true
	for cycle in 40:
		first.arm(cycle, Vector2i(1000, 3000))
		second.arm(cycle, Vector2i(1000, 3000))
		equivalent = equivalent and first.deadline == second.deadline and gameplay.randi() == gameplay_copy.randi()
	check.call("Seeded CPU scheduling is reproducible and independent of the gameplay RNG", equivalent)
	check.call("One-shot CPU schedule accepts the exact deadline once",
		first.take(first.deadline - 1) == AiSchedule.NONE and first.take(first.deadline) >= 0
		and first.take(20000) == AiSchedule.NONE)
	second.clear()
	check.call("Clearing a pending decision leaves no future action", second.take(20000) == AiSchedule.NONE)

	var tap := TapBattleAI.new(Levels.HARD, 123)
	var due := tap.schedule.deadline
	check.call("Tap CPU refuses early actions and discards a frame backlog without a burst",
		not tap.tap_due(due - 1) and tap.tap_due(due + 3_000_000) and not tap.tap_due(due + 3_000_000))
	var common_refresh_rates := true
	for level in 3:
		var counts: Array[int] = []
		for hz in [30, 60, 120]:
			var paced := TapBattleAI.new(level, 81)
			var taps := 0
			for frame in range(1, hz * 10):
				taps += int(paced.tap_due(roundi(frame * 1_000_000.0 / hz)))
			counts.append(taps)
		common_refresh_rates = common_refresh_rates and counts.max() - counts.min() <= 1
	check.call("Tap CPU pacing stays within one tap across 30, 60 and 120 Hz", common_refresh_rates)

	var reaction := ReactionBattleAI.new(Levels.HARD, 9)
	check.call("Reaction CPU has no scheduled response before green", reaction.take_response(99_000_000) == AiSchedule.NONE)
	reaction.see_green(1000)
	var chosen := reaction.schedule.deadline
	check.call("Reaction CPU keeps the timestamp chosen on green even when called later",
		reaction.take_response(chosen - 1) == AiSchedule.NONE and reaction.take_response(chosen + 40_000) == chosen)
	reaction.see_green(5_000_000)
	reaction.clear()
	check.call("An interrupted Reaction round discards its CPU response", reaction.take_response(20_000_000) == AiSchedule.NONE)

	_tic_tac_toe(check)
	_hockey(check)
	_sumo(check)
	_fishing(check)


static func _tic_tac_toe(check: Callable) -> void:
	var cpu := TicTacToeAI.new(Levels.NORMAL, 40)
	var immediate := PackedInt32Array([2, 2, 0, 1, 1, 0, 0, 0, 0])
	check.call("Normal Tic Tac Toe takes its own immediate win before blocking", cpu.choose(immediate) == 2)
	immediate = PackedInt32Array([1, 1, 0, 0, 2, 0, 0, 0, 0])
	check.call("Normal Tic Tac Toe blocks an immediate threat", cpu.choose(immediate) == 2)
	check.call("Tic Tac Toe AI rejects terminal and no-legal-move positions",
		cpu.choose(PackedInt32Array([1, 1, 1, 2, 2, 0, 0, 0, 0])) == TicTacToeAI.NO_CELL
		and cpu.choose(PackedInt32Array([1, 2, 1, 2, 2, 1, 1, 1, 2])) == TicTacToeAI.NO_CELL)
	var easy := TicTacToeAI.new(Levels.EASY, 71)
	var random_cells := {}
	for decision in 50:
		var cell := easy.choose(immediate)
		random_cells[cell] = true
	check.call("Easy Tic Tac Toe selects varied legal empty cells",
		random_cells.size() >= 3 and random_cells.keys().all(func(cell: int) -> bool:
			return cell >= 0 and immediate[cell] == P.NONE))


static func _hockey(check: Callable) -> void:
	var previous := 0.0
	var stronger := true
	for level in 3:
		var cpu := AirHockeyAI.new(level, 44)
		var start := Vector2(HC.CENTER.x, 226)
		var target := cpu.target(start, Vector2(230, 355), Vector2.ZERO)
		var travel := start.distance_to(target)
		stronger = stronger and travel > previous and travel <= HC.MAX_PADDLE_SPEED * HC.STEP * AirHockeyAI.SPEED_FRACTION[level] + 0.001
		previous = travel
		check.call("Hockey difficulty %d attacks a stationary puck using a legal target" % level,
			cpu.tactic == AirHockeyAI.Tactic.ATTACK and target.is_equal_approx(HC.clamp_paddle(P.TWO, target)))
	check.call("Hockey difficulty increases the controller movement limit", stronger)
	var easy := AirHockeyAI.new(Levels.EASY, 113)
	var hard := AirHockeyAI.new(Levels.HARD, 113)
	var near_wall := Vector2(145, 520)
	var rush := Vector2(-1250, -960)
	var easy_target := easy.target(HC.TWO_START, near_wall, rush)
	var hard_target := hard.target(HC.TWO_START, near_wall, rush)
	check.call("Hard Hockey reflects a plausible side-wall rebound for a fast interception",
		hard.tactic == AirHockeyAI.Tactic.INTERCEPT and hard_target.x > HC.TWO_START.x and easy_target.x <= HC.TWO_START.x)
	hard.reset()
	hard.target(HC.TWO_START, Vector2(380, 700), Vector2(110, 200))
	check.call("Hockey returns to defence when the puck moves away", hard.tactic == AirHockeyAI.Tactic.DEFEND)


static func _sumo(check: Callable) -> void:
	for level in 3:
		var cpu := SumoAI.new(level, 12)
		var move := cpu.movement(Vector2(0, -130), Vector2(0, 95), Vector2(20, 80), SC.ARENA_RADIUS)
		check.call("Sumo difficulty %d chases with bounded analog movement" % level,
			move.is_finite() and move.y > 0 and is_equal_approx(move.length(), SumoAI.STRENGTH[level]))
	var hard := SumoAI.new(Levels.HARD, 3)
	hard.movement(Vector2(110, 0), Vector2(75, 225), Vector2.ZERO, SC.ARENA_RADIUS)
	check.call("Sumo Hard uses the current ring radius before seeking a flank", hard.tactic == SumoAI.Tactic.CHASE)
	hard.reset()
	var inward := hard.movement(Vector2(110, 0), Vector2(75, 225), Vector2.ZERO, SC.MIN_RADIUS)
	check.call("A shrinking Sumo arena prompts an inward recovery",
		hard.tactic == SumoAI.Tactic.RECOVER and inward.x < -0.8)
	hard.reset()
	hard.movement(Vector2(0, 15), Vector2(100, 15), Vector2.ZERO, SC.ARENA_RADIUS)
	check.call("Sumo uses existing contact to push an outward opponent", hard.tactic == SumoAI.Tactic.PUSH)


static func _fishing(check: Callable) -> void:
	const State := FishingPlayer.State
	var cpu := FishingAI.new(Levels.HARD, 22)
	var elapsed := 100_000
	cpu.action_due(State.READY_TO_CAST, elapsed)
	var cast := cpu.schedule.deadline
	check.call("Fishing schedules one deliberate cast inside its difficulty interval",
		cast - elapsed >= FishingAI.CAST[Levels.HARD].x and cast - elapsed <= FishingAI.CAST[Levels.HARD].y
		and not cpu.action_due(State.READY_TO_CAST, cast - 1) and cpu.action_due(State.READY_TO_CAST, cast)
		and not cpu.action_due(State.READY_TO_CAST, cast))
	cpu.action_due(State.BITE, cast + 1_000_000)
	var reel := cpu.schedule.deadline
	check.call("Fishing reacts only to a visible bite and clears the reel on feedback",
		reel - cast - 1_000_000 >= FishingAI.REEL[Levels.HARD].x
		and reel - cast - 1_000_000 <= FishingAI.REEL[Levels.HARD].y
		and not cpu.action_due(State.FEEDBACK, reel) and cpu.schedule.deadline == AiSchedule.NONE)
	check.call("Fishing has no CPU action when the match is finished",
		not cpu.action_due(State.FINISHED, reel + 2_000_000))
