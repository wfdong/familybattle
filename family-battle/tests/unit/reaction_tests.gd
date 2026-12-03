extends RefCounted

const State := ReactionBattleRules.State
const Outcome := ReactionBattleRules.Outcome
const Player := GameSession.Player
const DrawWindow := ReactionBattleRules.DRAW_USEC
const MinDelay := ReactionBattleRules.MIN_ARMED_USEC
const MaxDelay := ReactionBattleRules.MAX_ARMED_USEC
const Wait := ReactionBattleRules.WAIT_USEC
const Go := Wait + MinDelay


static func run(check: Callable) -> void:
	var rules := ReactionBattleRules.new()
	check.call("Reaction initial state and scores", rules.state == State.READY
		and rules.player_one_score == 0 and rules.player_two_score == 0 and rules.result() == null)
	check.call("Reaction rejects input, pause and out-of-range delays while idle",
		not rules.press(Player.ONE, 0) and not rules.interrupt()
		and not rules.start_round(0, MinDelay - 1) and not rules.start_round(0, MaxDelay + 1))
	for delay: int in [MinDelay, MaxDelay]:
		rules = ReactionBattleRules.new()
		check.call("Reaction starts WAIT for armed delay %d" % delay,
			rules.start_round(0, delay) and rules.state == State.WAIT and not rules.start_round(1, delay))
		rules.advance(Wait - 1)
		check.call("Reaction WAIT lasts half a second for delay %d" % delay, rules.state == State.WAIT)
		rules.advance(Wait)
		check.call("Reaction enters yellow READY for delay %d" % delay, rules.state == State.ARMED)
		rules.advance(Wait + delay - 1)
		check.call("Reaction holds yellow until its deadline for delay %d" % delay, rules.state == State.ARMED)
		rules.advance(Wait + delay)
		check.call("Reaction turns green at the scheduled boundary for delay %d" % delay, rules.state == State.GO)

	for player: GameSession.Player in [Player.ONE, Player.TWO]:
		rules = _green()
		var at := Go + 128_421
		var other := Player.TWO if player == Player.ONE else Player.ONE
		check.call("Player %d starts one reaction resolution" % player,
			rules.press(player, at) and rules.state == State.RESOLVING
			and not rules.press(player, at + 1) and not rules.start_round(at, MinDelay))
		rules.advance(at + DrawWindow)
		check.call("Player %d resolution stays open at 10 ms" % player,
			rules.state == State.RESOLVING and rules.round_winner == Player.NONE)
		rules.advance(at + DrawWindow + 1)
		check.call("Player %d wins with measured time; absent opponent has no time" % player,
			rules.round_winner == player and rules.outcome == Outcome.REACTION
			and rules.reaction_usec(player) == 128_421 and rules.reaction_usec(other) == -1)

		rules = ReactionBattleRules.new()
		rules.start_round(0, MinDelay)
		if player == Player.TWO:
			rules.advance(Wait)
		var early_at := 900_000 if player == Player.TWO else 120_000
		rules.press(player, early_at)
		rules.advance(early_at + DrawWindow + 1)
		check.call("Player %d false start awards the opponent and has no reaction time" % player,
			rules.round_winner == other and rules.outcome == Outcome.FALSE_START
			and rules.reaction_usec(player) == -1)

	for gap in [9_999, DrawWindow, DrawWindow + 1]:
		rules = _green()
		# Delivery order differs from the monotonic stamps.
		rules.press(Player.TWO, Go + 200_000 + gap)
		rules.press(Player.ONE, Go + 200_000)
		rules.advance(Go + 200_000 + DrawWindow + 2)
		check.call("Reaction draw boundary and timestamp ordering at %d µs" % gap,
			rules.round_winner == (Player.NONE if gap <= DrawWindow else Player.ONE)
			and rules.player_one_score == (0 if gap <= DrawWindow else 1)
			and rules.player_two_score == 0
			and rules.outcome == (Outcome.DRAW if gap <= DrawWindow else Outcome.REACTION))

	rules = ReactionBattleRules.new()
	rules.start_round(0, MinDelay)
	rules.advance(Wait)
	rules.press(Player.ONE, Go - 5_000)
	rules.advance(Go)
	rules.press(Player.TWO, Go + 5_000)
	rules.advance(Go + 5_001)
	check.call("Two false starts exactly 10 ms apart draw without showing green",
		rules.outcome == Outcome.FALSE_START_DRAW and rules.player_one_score == 0
		and rules.player_two_score == 0 and rules.reaction_usec(Player.TWO) == -1)

	rules = _green()
	var cutoff := Go + ReactionBattleRules.TIMEOUT_USEC
	check.call("Reaction rejects pre-green stamps and taps at the timeout", not rules.press(Player.ONE, Go - 1)
		and not rules.press(Player.TWO, cutoff))
	rules.advance(cutoff - 1)
	check.call("Reaction accepts waiting until the five-second limit", rules.state == State.GO)
	rules.advance(cutoff)
	check.call("Reaction inactivity times out with no points", rules.state == State.ROUND_RESULT
		and rules.outcome == Outcome.TIMEOUT and rules.player_one_score == 0 and rules.player_two_score == 0)
	check.call("Reaction timeout can replay from WAIT", rules.start_round(cutoff + 1, MaxDelay)
		and rules.state == State.WAIT and rules.outcome == Outcome.NONE)

	for interruption in [State.WAIT, State.ARMED, State.GO, State.RESOLVING]:
		rules = ReactionBattleRules.new()
		rules.start_round(0, MinDelay)
		if interruption >= State.ARMED:
			rules.advance(Wait)
		if interruption >= State.GO:
			rules.advance(Go)
		if interruption == State.RESOLVING:
			rules.press(Player.ONE, Go + 10_000)
		check.call("Reaction interrupts %s" % State.keys()[interruption], rules.state == interruption
			and rules.interrupt() and rules.state == State.PAUSED)
		rules.advance(50_000_000)
		check.call("Reaction pause in %s cancels scoring and requires restart" % State.keys()[interruption],
			not rules.press(Player.TWO, 50_000_001) and not rules.interrupt()
			and rules.state == State.PAUSED and rules.player_one_score == 0 and rules.player_two_score == 0
			and rules.start_round(50_000_002, MinDelay) and rules.state == State.WAIT)

	rules = ReactionBattleRules.new()
	for point in 3:
		var start := point * 10_000_000
		rules.start_round(start, MinDelay)
		rules.press(Player.TWO, start + 100_000)
		rules.advance(start + 120_000)
		rules.advance(start + 130_000)
		check.call("Reaction awards exactly one point in round %d" % (point + 1),
			rules.player_one_score == point + 1 and not rules.press(Player.ONE, start + 140_000))
		if point == 0:
			check.call("Reaction preserves completed points when restarting an interrupted round",
				rules.start_round(start + 150_000, MinDelay) and rules.interrupt()
				and rules.player_one_score == 1)
	check.call("Reaction match finishes on the third point and rejects further starts",
		rules.state == State.MATCH_RESULT and rules.result().winner == GameResult.Winner.PLAYER_ONE
		and not rules.start_round(99_000_000, MinDelay) and not rules.press(Player.TWO, 99_000_000))
	var fresh := ReactionBattleRules.new()
	check.call("A new Reaction match clears points and pending stamps",
		fresh.state == State.READY and fresh.player_one_score == 0 and fresh.player_two_score == 0
		and fresh.reaction_usec(Player.ONE) == -1)


	_window_regressions(check)


static func _window_regressions(check: Callable) -> void:
	var first_at := Go + 100_000
	var late_at := first_at + DrawWindow + 1
	var fast := _green()
	fast.press(Player.ONE, first_at)
	fast.advance(late_at)
	fast.press(Player.TWO, late_at)

	var slow := _green()
	slow.press(Player.ONE, first_at)
	var accepted_after_window := slow.press(Player.TWO, late_at)
	slow.advance(late_at + 40_000)
	check.call("Reaction late presses have the same outcome and displayed times at slow and fast frame rates",
		not accepted_after_window and fast.round_winner == Player.ONE
		and slow.round_winner == fast.round_winner
		and slow.reaction_usec(Player.ONE) == fast.reaction_usec(Player.ONE)
		and slow.reaction_usec(Player.TWO) == fast.reaction_usec(Player.TWO))

	var reversed := _green()
	reversed.press(Player.TWO, late_at)
	reversed.press(Player.ONE, first_at)
	reversed.advance(late_at + 1)
	check.call("Reaction earlier timestamps establish the window even when received second",
		reversed.round_winner == Player.ONE and reversed.reaction_usec(Player.ONE) == 100_000
		and reversed.reaction_usec(Player.TWO) == ReactionBattleRules.NO_PRESS)

	var early := ReactionBattleRules.new()
	early.start_round(0, MaxDelay)
	early.press(Player.ONE, 200_000)
	var second_false_start := early.press(Player.TWO, 200_000 + DrawWindow + 1)
	early.advance(250_000)
	check.call("A second false start outside the window cannot affect or join the round",
		not second_false_start and early.outcome == Outcome.FALSE_START
		and early.round_winner == Player.TWO and early.player_two_score == 1)

	var cutoff := Go + ReactionBattleRules.TIMEOUT_USEC
	var near_timeout := _green()
	var admitted := near_timeout.press(Player.ONE, cutoff - 1)
	var at_cutoff := near_timeout.press(Player.TWO, cutoff)
	near_timeout.advance(cutoff)
	var resolving_at_cutoff := near_timeout.state == State.RESOLVING
	near_timeout.advance(cutoff + DrawWindow)
	check.call("A valid final-microsecond press survives timeout and a press exactly at cutoff is ignored",
		admitted and not at_cutoff and resolving_at_cutoff and near_timeout.outcome == Outcome.REACTION
		and near_timeout.reaction_usec(Player.ONE) == ReactionBattleRules.TIMEOUT_USEC - 1)

	var at_boundary := _green()
	at_boundary.press(Player.ONE, cutoff - DrawWindow - 1)
	at_boundary.advance(cutoff - 1)
	at_boundary.press(Player.TWO, cutoff - 1)
	at_boundary.advance(cutoff)
	check.call("Both reactions can draw on the inclusive 10 ms boundary just before timeout",
		at_boundary.outcome == Outcome.DRAW and at_boundary.player_one_score == 0
		and at_boundary.player_two_score == 0)


static func _green() -> ReactionBattleRules:
	var rules := ReactionBattleRules.new()
	rules.start_round(0, MinDelay)
	rules.advance(Wait)
	rules.advance(Go)
	return rules
