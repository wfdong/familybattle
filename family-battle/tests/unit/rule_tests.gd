extends RefCounted

const State := TapBattleRules.State
const Player := GameSession.Player
const Winner := GameResult.Winner


static func run(check: Callable) -> void:
	var rules := TapBattleRules.new()
	check.call("Initial state, timers and scores", rules.state == State.READY
		and rules.countdown_left == 3.0 and rules.round_left == 10.0
		and rules.player_one_score == 0 and rules.player_two_score == 0)
	check.call("Invalid ready transitions rejected", not rules.pause() and not rules.resume()
		and rules.result() == null)
	check.call("Ready scoring rejected", not rules.score(Player.ONE))
	check.call("Start enters countdown once", rules.start()
		and rules.state == State.COUNTDOWN and not rules.start())
	check.call("Countdown scoring rejected", not rules.score(Player.TWO))
	rules.advance(2.5)
	check.call("Countdown is still active before three seconds", rules.state == State.COUNTDOWN
		and rules.countdown_left == 0.5 and rules.round_left == 10.0)
	check.call("Countdown can pause", rules.pause() and rules.state == State.PAUSED
		and not rules.pause() and not rules.score(Player.ONE))
	rules.advance(60.0)
	check.call("Paused countdown freezes and resumes in place", rules.countdown_left == 0.5
		and rules.resume() and rules.state == State.COUNTDOWN and not rules.resume())
	rules.advance(0.5)
	check.call("Three seconds opens play with ten seconds remaining", rules.state == State.PLAYING
		and rules.countdown_left == 0.0 and rules.round_left == 10.0)
	check.call("Invalid active transitions and unknown player rejected", not rules.start()
		and not rules.score(Player.NONE) and rules.result() == null)
	check.call("Player 1 scores independently", rules.score(Player.ONE)
		and rules.player_one_score == 1 and rules.player_two_score == 0)
	check.call("Player 2 scores independently", rules.score(Player.TWO)
		and rules.player_one_score == 1 and rules.player_two_score == 1)
	rules.score(Player.ONE)
	rules.advance(4.0)
	check.call("Active round can pause", rules.pause() and rules.state == State.PAUSED)
	rules.advance(30.0)
	check.call("Paused round freezes timer and scores", rules.round_left == 6.0
		and not rules.score(Player.TWO) and rules.player_two_score == 1)
	check.call("Active round resumes in place", rules.resume()
		and rules.state == State.PLAYING and rules.round_left == 6.0)
	rules.advance(5.75)
	check.call("Round stays open just before ten active seconds", rules.state == State.PLAYING)
	rules.advance(0.25)
	check.call("Round finishes at ten active seconds", rules.state == State.FINISHED
		and rules.round_left == 0.0)
	check.call("Finished round rejects scoring and invalid transitions", not rules.score(Player.TWO)
		and not rules.start() and not rules.pause() and not rules.resume())
	var result := rules.result()
	check.call("Player 1 wins with scores 2 to 1", result != null and result.winner == Winner.PLAYER_ONE
		and result.player_one_score == 2 and result.player_two_score == 1)
	rules = TapBattleRules.new()
	rules.start()
	rules.advance(3.25)
	check.call("Frame time crossing countdown is applied to the active round",
		rules.state == State.PLAYING and rules.round_left == 9.75)
	rules.score(Player.TWO)
	rules.advance(20.0)
	result = rules.result()
	check.call("Player 2 wins with scores 0 to 1", result != null and result.winner == Winner.PLAYER_TWO)
	rules = TapBattleRules.new()
	rules.start()
	rules.advance(13.0)
	result = rules.result()
	check.call("Equal scores produce a draw", result != null and result.winner == Winner.DRAW)

	rules = TapBattleRules.new()
	rules.start()
	rules.advance(60.0)
	check.call("One large delta crosses both deadlines and clamps both timers",
		rules.state == State.FINISHED and rules.countdown_left == 0.0 and rules.round_left == 0.0)
	var rejected := not rules.score(Player.ONE) and not rules.score(Player.TWO) and not rules.score(Player.NONE)
	rules.advance(60.0)
	result = rules.result()
	check.call("Late actions cannot change a finished result",
		rejected and result.player_one_score == 0 and result.player_two_score == 0
		and result.winner == Winner.DRAW)
	rules = TapBattleRules.new()
	rules.start()
	for invalid_delta in [NAN, INF, -1.0, 0.0]:
		rules.advance(invalid_delta)
	check.call("Invalid deltas leave the countdown unchanged",
		rules.state == State.COUNTDOWN and rules.countdown_left == 3.0)
