extends RefCounted

const C := preload("res://games/fishing_battle/fishing_config.gd")
const State := FishingRules.State
const Fish := FishingPlayer.State
const Outcome := FishingPlayer.Outcome
const Player := GameSession.Player


static func run(check: Callable) -> void:
	var rules := FishingRules.new()
	check.call("Fishing begins ready with empty scores and no result",
		rules.state == State.READY and rules.one.score == 0 and rules.two.score == 0
		and rules.result() == null and not rules.pause() and not rules.act(Player.ONE))
	check.call("Fishing Start opens countdown once", rules.start(770) and not rules.start(771)
		and rules.state == State.COUNTDOWN and rules.countdown == C.START_USEC)
	rules.advance(C.START_USEC - 1)
	check.call("Fishing rejects casts until the exact countdown boundary",
		rules.countdown == 1 and not rules.act(Player.ONE))
	rules.advance(1)
	check.call("Fishing both players can cast independently at the start boundary",
		rules.state == State.PLAYING and rules.elapsed == 0 and rules.act(Player.ONE) and rules.act(Player.TWO)
		and rules.one.attempts == 1 and rules.two.attempts == 1
		and rules.one.fish == rules.two.fish and rules.one.deadline == rules.two.deadline)
	var bite := rules.one.deadline
	rules.advance(bite)
	check.call("Fishing player 1 and player 2 both catch at the inclusive bite onset",
		rules.one.state == Fish.BITE and rules.two.state == Fish.BITE
		and rules.act(Player.ONE) and rules.act(Player.TWO)
		and rules.one.score == rules.two.score and rules.one.caught == 1 and rules.two.caught == 1)
	check.call("Fishing success blocks repeated reeling without changing statistics",
		not rules.act(Player.ONE) and rules.one.caught == 1 and rules.one.missed == 0
		and rules.one.best == rules.one.fish and rules.one.caught_types.get(rules.one.fish) == 1)
	rules.advance(C.MATCH_USEC - rules.elapsed)
	check.call("Fishing equal catch totals end in a draw", rules.state == State.FINISHED
		and rules.result().winner == GameResult.Winner.DRAW)

	_boundaries(check)
	_fairness(check)
	_pause(check)


static func _boundaries(check: Callable) -> void:
	var rules := _playing(200)
	rules.act(Player.ONE)
	var bite := rules.one.deadline
	rules.advance(bite - 1)
	check.call("Fishing a reel one microsecond early consumes the attempt and scores zero",
		rules.act(Player.ONE) and rules.one.outcome == Outcome.EARLY
		and rules.one.missed == 1 and rules.one.score == 0 and rules.one.attempts == 1)
	check.call("Fishing feedback rejects an immediate repeat and leaves the other player idle",
		not rules.act(Player.ONE) and rules.two.state == Fish.READY_TO_CAST)
	rules.advance(C.FEEDBACK_USEC)
	check.call("Fishing feedback ends after 0.5 seconds and a new cast consumes the next attempt",
		rules.one.state == Fish.READY_TO_CAST and rules.act(Player.ONE) and rules.one.attempts == 2)
	rules.advance(rules.one.deadline - rules.elapsed)
	rules.advance(rules.one.deadline - rules.elapsed - 1)
	check.call("Fishing a reel one microsecond before bite expiry counts",
		rules.act(Player.ONE) and rules.one.score > 0)
	rules = _playing(200)
	rules.act(Player.ONE)
	rules.advance(rules.one.deadline - rules.elapsed)
	rules.advance(rules.one.deadline - rules.elapsed)
	check.call("Fishing exact bite expiry escapes without awarding a late reel",
		rules.one.outcome == Outcome.ESCAPED and not rules.act(Player.ONE)
		and rules.one.missed == 1 and rules.one.score == 0)
	rules.advance(C.FEEDBACK_USEC + 5)
	check.call("Fishing escaped feedback permits another deliberate cast", rules.act(Player.ONE))

	for boundary in [C.MATCH_USEC - 1, C.MATCH_USEC]:
		rules = _playing(200)
		rules.advance(C.MATCH_USEC - 850_000)
		rules.act(Player.TWO)
		# Fix the bite onset to isolate the match cutoff from the random delay.
		rules.two.deadline = C.MATCH_USEC - 500_000
		rules.advance(boundary - rules.elapsed)
		var accepted := rules.act(Player.TWO)
		check.call("Fishing catch at active match timestamp %d follows the half-open cutoff" % boundary,
			accepted == (boundary < C.MATCH_USEC) and rules.two.caught == int(accepted))
		rules.advance(1)
		check.call("Fishing remains finished with frozen scores after cutoff %d" % boundary,
			rules.state == State.FINISHED and rules.elapsed == C.MATCH_USEC and not rules.act(Player.TWO)
			and rules.result().winner == (GameResult.Winner.PLAYER_TWO if accepted else GameResult.Winner.DRAW))

	var bounds := FishingPlayer.new(42)
	var deterministic := FishingPlayer.new(42)
	var minimum := C.MAX_BITE_USEC
	var maximum := 0
	var same := true
	for index in 1000:
		var start := index * 10_000_000
		bounds.act(start)
		deterministic.act(start)
		same = same and bounds.fish == deterministic.fish and bounds.deadline == deterministic.deadline
		minimum = mini(minimum, bounds.deadline - start)
		maximum = maxi(maximum, bounds.deadline - start)
		bounds.advance(start + 5_000_000)
		deterministic.advance(start + 5_000_000)
	check.call("Fishing 1,000 attempts use identical RNG seeds and bounded random delays", same
		and minimum >= C.MIN_BITE_USEC and minimum < C.MIN_BITE_USEC + 7_000
		and maximum <= C.MAX_BITE_USEC and maximum > C.MAX_BITE_USEC - 7_000)
	check.call("Fishing fish table honours all inclusive cumulative roll thresholds",
		C.fish_for_roll(35) == 0 and C.fish_for_roll(36) == 1
		and C.fish_for_roll(65) == 1 and C.fish_for_roll(66) == 2
		and C.fish_for_roll(85) == 2 and C.fish_for_roll(86) == 3
		and C.fish_for_roll(97) == 3 and C.fish_for_roll(98) == 4 and C.fish_for_roll(100) == 4)


static func _fairness(check: Callable) -> void:
	var rules := _playing(4242)
	var seen: Array[Vector2i] = []
	for attempt in 5:
		rules.act(Player.ONE)
		seen.append(Vector2i(rules.one.fish, rules.one.deadline - rules.elapsed))
		rules.act(Player.ONE)
		rules.advance(C.FEEDBACK_USEC)
	check.call("Fishing repeated early reels consume each of five attempts without changing Player 2",
		rules.one.attempts == 5 and rules.one.missed == 5 and rules.one.score == 0
		and rules.two.attempts == 0 and rules.two.state == Fish.READY_TO_CAST)
	var equal := true
	for attempt: Vector2i in seen:
		rules.act(Player.TWO)
		equal = equal and rules.two.fish == attempt.x and rules.two.deadline - rules.elapsed == attempt.y
		rules.advance(rules.two.deadline - rules.elapsed)
		rules.act(Player.TWO)
		rules.advance(C.FEEDBACK_USEC)
	check.call("Fishing equivalent nth fish and delays survive independent attempt speeds",
		equal and rules.two.caught == 5 and rules.two.best >= 0
		and not rules.two.caught_types.is_empty() and rules.one.best == -1)
	check.call("Fishing best catch is the highest configured score caught",
		rules.two.caught_types.has(rules.two.best) and rules.two.caught_types.keys().all(
			func(fish: int) -> bool: return C.POINTS[fish] <= C.POINTS[rules.two.best]))
	_interrupted_sequences(check)
	var fresh := FishingRules.new()
	check.call("Fishing new match clears clocks, attempt streams, missed counts and best catches",
		fresh.elapsed == 0 and fresh.countdown == C.START_USEC
		and fresh.one.attempts == 0 and fresh.two.missed == 0 and fresh.two.best == -1
		and fresh.two.caught_types.is_empty())


static func _interrupted_sequences(check: Callable) -> void:
	var rules := _playing(63109)
	var opportunities: Array[Vector3i] = []
	for index in 4:
		rules.act(Player.ONE)
		var delay := rules.one.deadline - rules.elapsed
		rules.advance(delay)
		opportunities.append(Vector3i(rules.one.fish, delay, rules.one.deadline - rules.elapsed))
		rules.pause()
		rules.advance(8_000_000)
		rules.resume()
		rules.advance(C.FEEDBACK_USEC)
	var identical := true
	var expected_score := 0
	for opportunity: Vector3i in opportunities:
		rules.act(Player.TWO)
		identical = identical and rules.two.fish == opportunity.x \
			and rules.two.deadline - rules.elapsed == opportunity.y
		rules.advance(opportunity.y)
		identical = identical and rules.two.deadline - rules.elapsed == opportunity.z
		rules.act(Player.TWO)
		expected_score += C.POINTS[opportunity.x]
		rules.advance(C.FEEDBACK_USEC)
	check.call("Fishing background interruptions consume attempts without shifting either player's fish, delay or window",
		identical and rules.one.missed == 4 and rules.one.attempts == 4 and rules.one.score == 0
		and rules.two.attempts == 4 and rules.two.caught == 4 and rules.two.score == expected_score)


static func _pause(check: Callable) -> void:
	var rules := _playing(1)
	rules.act(Player.ONE)
	rules.advance(10_000)
	rules.act(Player.TWO)
	rules.act(Player.TWO)
	var elapsed := rules.elapsed
	var one_deadline := rules.one.deadline
	var two_deadline := rules.two.deadline
	rules.pause()
	rules.advance(C.MATCH_USEC)
	check.call("Fishing pauses active match, bite waiting and miss feedback together",
		rules.elapsed == elapsed and rules.one.deadline == one_deadline and rules.two.deadline == two_deadline
		and rules.one.state == Fish.WAITING and rules.two.state == Fish.FEEDBACK and not rules.act(Player.ONE))
	rules.resume()
	rules.advance(one_deadline - rules.elapsed)
	rules.pause()
	rules.advance(1_000_000)
	check.call("Fishing an active bite on pause stays recorded until explicit resume",
		rules.one.state == Fish.BITE and rules.one.score == 0 and rules.one.attempts == 1)
	rules.resume()
	check.call("Fishing resuming a live bite consumes it as a miss without changing the other player",
		rules.one.state == Fish.FEEDBACK and rules.one.outcome == Outcome.INTERRUPTED
		and rules.one.missed == 1 and rules.one.attempts == 1 and rules.two.missed == 1)
	rules.advance(C.FEEDBACK_USEC)
	check.call("Fishing after interrupted bite requires a fresh cast and next opportunity",
		rules.act(Player.ONE) and rules.one.attempts == 2)


static func _playing(seed_value: int) -> FishingRules:
	var rules := FishingRules.new()
	rules.start(seed_value)
	rules.advance(C.START_USEC)
	return rules
