extends RefCounted

const P := GameSession.Player
const L := FamilyModeConfig.Level
const R := preload("res://games/reaction_battle/reaction_battle_rules.gd")
const F := preload("res://games/fishing_battle/fishing_config.gd")
const OTHER := [P.NONE, P.TWO, P.ONE]
const GREEN := R.WAIT_USEC + R.MIN_ARMED_USEC


static func run(check: Callable) -> void:
	check.call("Family selection validates all six combinations and rejects invalid players and levels",
		FamilyModeConfig.valid(P.ONE, L.LITTLE) and FamilyModeConfig.valid(P.TWO, L.SUPER)
		and not FamilyModeConfig.valid(P.NONE, L.MORE) and not FamilyModeConfig.valid(9, L.MORE)
		and not FamilyModeConfig.valid(P.ONE, -1) and not FamilyModeConfig.valid(P.TWO, 3))
	for player: GameSession.Player in [P.ONE, P.TWO]:
		for level in 3:
			var help := FamilyModeConfig.new(player, level)
			_tap(help, check)
			_reaction(help, check)
			_fishing(help, check)
		_hints(player, check)
	_reaction_edges(check)
	_reaction_zero_and_missing(check)
	_fishing_edges(check)


static func _tap(help: FamilyModeConfig, check: Callable) -> void:
	var rules := TapBattleRules.new(help)
	var player := help.assisted_player
	var other: GameSession.Player = OTHER[player]
	rules.start()
	var rejected := not rules.score(player)
	rules.advance(TapBattleRules.COUNTDOWN_SECONDS)
	for tap in 10:
		rules.score(player)
	var effective: int = [13, 15, 20][help.level]
	for tap in effective:
		rules.score(other)
	rules.advance(TapBattleRules.ROUND_SECONDS)
	var result := rules.result()
	var raw := rules.player_one_taps if player == P.ONE else rules.player_two_taps
	check.call("Family Tap P%d help %d retains raw taps, rounds half up and draws on equal visible totals" % [player, help.level],
		rejected and raw == 10 and result.player_one_score == effective and result.player_two_score == effective
		and result.winner == GameResult.Winner.DRAW and "10 taps" in result.detail and not rules.score(player))


static func _reaction(help: FamilyModeConfig, check: Callable) -> void:
	var player := help.assisted_player
	var other: GameSession.Player = OTHER[player]
	var rules := _green(help)
	var allowance: int = [150_000, 300_000, 500_000][help.level]
	var other_at := GREEN + 280_000
	var player_at := other_at + allowance - 60_000
	rules.press(other, other_at)
	rules.advance(other_at + R.DRAW_USEC + 1)
	var waited := rules.state == R.State.RESOLVING
	var accepted := rules.press(player, player_at)
	var duplicate := rules.press(player, player_at)
	rules.advance(player_at + 1)
	check.call("Family Reaction P%d help %d awards a later raw but faster effective response" % [player, help.level],
		waited and accepted and not duplicate and rules.round_winner == player
		and rules.reaction_usec(player) == player_at - GREEN and rules.allowance_usec(player) == allowance
		and rules.effective_usec(player) == 220_000 and rules.reaction_usec(other) == 280_000)


static func _reaction_edges(check: Callable) -> void:
	var help := FamilyModeConfig.new(P.ONE, L.MORE)
	for difference: int in [-10_001, -10_000, 0, 10_000, 10_001]:
		var rules := _green(help)
		var first := GREEN + 280_000
		rules.press(P.TWO, first)
		var assisted_at := first + 300_000 + difference
		var recorded := rules.press(P.ONE, assisted_at)
		rules.advance(GREEN + R.TIMEOUT_USEC + 1)
		var winner := P.NONE
		if difference < -10_000:
			winner = P.ONE
		elif difference > 10_000:
			winner = P.TWO
		check.call("Family Reaction applies the inclusive effective draw boundary at %+d µs" % difference,
			rules.round_winner == winner and recorded == (difference <= 10_000))
	var rules := _green(help)
	rules.press(P.ONE, GREEN + 150_000)
	rules.advance(GREEN + 150_001)
	check.call("Family Reaction clamps to zero and settles without an unnecessary wait when the first reaction is unbeatable",
		rules.state == R.State.ROUND_RESULT and rules.effective_usec(P.ONE) == 0)
	rules = _green(help)
	rules.press(P.ONE, GREEN + 270_000)
	rules.press(P.TWO, GREEN + 9_999)
	rules.advance(GREEN + 280_000)
	check.call("Family Reaction handles out-of-order callback stamps and draws near zero",
		rules.outcome == R.Outcome.DRAW and rules.reaction_usec(P.TWO) == 9_999)
	rules = _green(help)
	rules.press(P.TWO, GREEN + R.TIMEOUT_USEC - 100_000)
	var late := rules.press(P.ONE, GREEN + R.TIMEOUT_USEC)
	var legal := rules.press(P.ONE, GREEN + R.TIMEOUT_USEC - 1)
	rules.advance(GREEN + R.TIMEOUT_USEC)
	check.call("Family Reaction caps the allowance window at the exclusive response deadline",
		not late and legal and rules.round_winner == P.ONE)
	rules = _green(help)
	rules.press(P.TWO, GREEN + 250_000)
	var interrupted := rules.interrupt()
	rules.advance(GREEN + R.TIMEOUT_USEC)
	check.call("Family Reaction interruption cancels a pending extended response window",
		interrupted and rules.state == R.State.PAUSED and rules.player_two_score == 0 and not rules.press(P.ONE, GREEN + 450_000))
	for delay: int in [10_000, 10_001]:
		rules = ReactionBattleRules.new(help)
		rules.start_round(0, R.MIN_ARMED_USEC)
		rules.press(P.ONE, 30_000)
		var second := rules.press(P.TWO, 30_000 + delay)
		rules.advance(1_000_000)
		var expected := R.Outcome.FALSE_START_DRAW if delay == 10_000 else R.Outcome.FALSE_START
		check.call("Family Reaction keeps the original false-start edge at %d µs" % delay,
			rules.outcome == expected and second == (delay == 10_000))


static func _green(help: FamilyModeConfig) -> ReactionBattleRules:
	var rules := ReactionBattleRules.new(help)
	rules.start_round(0, R.MIN_ARMED_USEC)
	rules.advance(R.WAIT_USEC)
	rules.advance(GREEN)
	return rules


static func _reaction_zero_and_missing(check: Callable) -> void:
	for assisted: GameSession.Player in [P.ONE, P.TWO]:
		for level in 3:
			var other: GameSession.Player = OTHER[assisted]
			var rules := _green(FamilyModeConfig.new(assisted, level))
			var boundary: int = GREEN + FamilyModeConfig.REACTION_MS[level] * 1000 + R.DRAW_USEC
			var exact_green := rules.press(other, GREEN)
			rules.advance(boundary)
			var open := rules.state == R.State.RESOLVING
			var accepted := rules.press(assisted, boundary)
			rules.advance(boundary + 1)
			var draw := rules.outcome == R.Outcome.DRAW and rules.reaction_usec(other) == 0 \
				and rules.effective_usec(assisted) == R.DRAW_USEC
			check.call("Family Reaction P%d level %d accepts green at zero and the last eligible raw tie" % [assisted, level],
				exact_green and open and accepted and draw)
	var rules := _green(FamilyModeConfig.new(P.TWO, L.SUPER))
	rules.advance(GREEN + R.TIMEOUT_USEC)
	check.call("Family Reaction with neither response times out without points at exactly five seconds",
		rules.outcome == R.Outcome.TIMEOUT and rules.round_winner == P.NONE
		and rules.player_one_score == 0 and rules.player_two_score == 0
		and not rules.press(P.TWO, GREEN + R.TIMEOUT_USEC))


static func _hints(player: GameSession.Player, check: Callable) -> void:
	var hint := TicTacToeAI.new(AiDifficulty.Level.HARD, 1)
	var opponent: GameSession.Player = OTHER[player]
	var win := PackedInt32Array([player, player, P.NONE, opponent, opponent, P.NONE, P.NONE, P.NONE, P.NONE])
	var threat := PackedInt32Array([opponent, opponent, P.NONE, P.NONE, player, P.NONE, P.NONE, P.NONE, P.NONE])
	var empty := PackedInt32Array([0, 0, 0, 0, 0, 0, 0, 0, 0])
	check.call("Family Tic Tac Toe P%d hints only the winning move on Little and block on More" % player,
		hint.suggest(win, player, L.LITTLE) == 2 and hint.suggest(threat, player, L.LITTLE) == -1
		and hint.suggest(threat, player, L.MORE) == 2)
	check.call("Family Tic Tac Toe P%d Super suggests a legal optimal move with a stable tie break" % player,
		hint.suggest(threat, player, L.SUPER) == 2 and hint.suggest(empty, player, L.SUPER) == 0
		and empty.count(P.NONE) == 9)


static func _fishing(help: FamilyModeConfig, check: Callable) -> void:
	var rules := FishingRules.new(help)
	rules.start(391)
	rules.advance(F.START_USEC)
	rules.act(P.ONE)
	rules.act(P.TWO)
	var assisted_fisher := rules.one if help.assisted_player == P.ONE else rules.two
	var other := rules.two if help.assisted_player == P.ONE else rules.one
	var same := assisted_fisher.fish == other.fish and assisted_fisher.deadline == other.deadline
	rules.advance(assisted_fisher.deadline)
	var base: int = F.WINDOWS[assisted_fisher.fish]
	var extended := roundi(base * [1.25, 1.60, 2.0][help.level])
	var expected := rules.elapsed + extended
	var windows := assisted_fisher.deadline == expected and other.deadline == rules.elapsed + base
	rules.advance(extended - 1)
	var caught := rules.act(help.assisted_player)
	check.call("Family Fishing P%d help %d preserves the opportunity and accepts a reel at the last eligible microsecond" % [help.assisted_player, help.level],
		same and windows and caught and assisted_fisher.caught == 1 and other.missed == 1
		and assisted_fisher.score == F.POINTS[assisted_fisher.fish] and not rules.act(help.assisted_player))


static func _fishing_edges(check: Callable) -> void:
	var setup := FamilyModeConfig.new(P.TWO, L.SUPER)
	var rules := FishingRules.new(setup)
	rules.start(545)
	rules.advance(F.START_USEC)
	rules.act(P.TWO)
	rules.advance(rules.two.deadline)
	rules.advance(rules.two.deadline - rules.elapsed)
	check.call("Family Fishing rejects reeling exactly at the extended bite deadline",
		rules.two.missed == 1 and rules.two.score == 0 and not rules.act(P.TWO))
	rules = FishingRules.new(setup)
	rules.start(545)
	rules.advance(F.START_USEC + F.MATCH_USEC - 1_000_000)
	rules.act(P.TWO)
	rules.two.deadline = F.MATCH_USEC - 100_000
	rules.advance(1_000_000)
	check.call("Family Fishing closes an extended bite exactly at the 45-second match cutoff",
		rules.elapsed == F.MATCH_USEC and rules.state == FishingRules.State.FINISHED and not rules.act(P.TWO)
		and rules.two.caught == 0 and rules.two.score == 0)
	rules = FishingRules.new(setup)
	rules.start(545)
	rules.advance(F.START_USEC)
	rules.act(P.TWO)
	rules.advance(rules.two.deadline)
	rules.pause()
	rules.advance(1_000_000)
	var at := rules.elapsed
	rules.resume()
	check.call("Family Fishing interrupted extended bites count once as a miss and consume no new opportunity",
		rules.elapsed == at and rules.two.outcome == FishingPlayer.Outcome.INTERRUPTED and rules.two.missed == 1
		and rules.two.attempts == 1 and not rules.act(P.TWO))
