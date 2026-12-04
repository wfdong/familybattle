extends RefCounted

const P := GameSession.Player
const Solo := GameMode.Kind.SINGLE_PLAYER
const L := AiDifficulty.Level
const HC := preload("res://games/air_hockey/air_hockey_config.gd")
const SC := preload("res://games/sumo_battle/sumo_config.gd")
const FC := preload("res://games/fishing_battle/fishing_config.gd")
const RC := preload("res://games/reaction_battle/reaction_battle_rules.gd")
const Touch := preload("res://tests/unit/touch_tests.gd")


class Clock extends RefCounted:
	var now := 1_000_000

	func read() -> int:
		return now


static func run(tree: SceneTree, check: Callable) -> void:
	SceneRouter.show_main_menu()
	await _layout(tree)
	var initial_orphans := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	var initial_resize := tree.root.size_changed.get_connections().size()
	var accumulation := Input.use_accumulated_input
	await _tap(tree, check)
	await _tap_stall_on_pause(tree, check)
	await _reaction(tree, check)
	await _reaction_delayed_callbacks(tree, check)
	await _reaction_exit(tree, check)
	await _tic(tree, check)
	await _hockey(tree, check)
	await _sumo(tree, check)
	await _fish(tree, check)
	await _fish_skipped_attempt(tree, check)
	check.call("Single-player navigation releases scenes, signals and input mode and clears the session",
		tree.current_scene.scene_file_path == SceneRouter.MENU and AppState.session == null
		and tree.root.size_changed.get_connections().size() == initial_resize
		and Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT) == initial_orphans
		and Input.use_accumulated_input == accumulation)


static func _tap(tree: SceneTree, check: Callable) -> void:
	var game := await _open(tree, &"tap_battle", L.EASY, check) as TapBattle
	if game == null:
		return
	game.set_process(false)
	var clock := Clock.new()
	game.clock = clock.read
	game.cpu = TapBattleAI.new(L.EASY, 441)
	_button(tree, &"Start").pressed.emit()
	game._advance_round(2.9)
	check.call("Tap CPU cannot score during countdown", game.rules.player_two_score == 0)
	game._advance_round(0.1)
	_touch(tree, 2, _point(tree, &"Player2Zone"))
	_key(tree, KEY_L)
	_touch(tree, 1, _point(tree, &"Player1Zone"))
	check.call("Tap solo rejects human top touch and L while accepting the bottom touch",
		game.rules.player_two_score == 0 and game.rules.player_one_score == 1)
	game._advance_round(0.55)
	var points := game.rules.player_two_score
	game.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	game.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	_button(tree, &"Resume").pressed.emit()
	clock.now += 50_000_000
	game._sync_clock()
	check.call("Tap CPU freezes while unfocused even after the app resumes",
		points == 1 and game.rules.player_two_score == points and game.rules.state == TapBattleRules.State.PAUSED)
	game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	_button(tree, &"Resume").pressed.emit()
	game._advance_round(0.001)
	check.call("Tap CPU resumes without queued taps", game.rules.player_two_score == points)
	game._advance_round(10.0)
	await _layout(tree)
	check.call("Tap cutoff scores no extra CPU taps and opens a solo draw result",
		AppState.result != null and AppState.result.player_two_score == points and _label(tree, "Draw!"))
	if not await _replay(tree, &"tap_battle", L.EASY, check):
		return
	var fresh := tree.current_scene as TapBattle
	check.call("Tap solo replay discards the previous CPU schedule",
		fresh != null and fresh.rules.player_two_score == 0 and fresh.cpu.schedule.deadline < 500_000)
	await _menu(tree)


static func _reaction(tree: SceneTree, check: Callable) -> void:
	var game := await _open(tree, &"reaction_battle", L.HARD, check) as ReactionBattle
	if game == null:
		return
	game.set_process(false)
	var clock := Clock.new()
	game.clock = clock.read
	game.draw_ready_delay = func() -> int: return RC.MIN_ARMED_USEC
	game.cpu = ReactionBattleAI.new(L.HARD, 887)
	_button(tree, &"RoundAction").pressed.emit()
	_touch(tree, 1, _point(tree, &"Player2Zone"))
	_key(tree, KEY_L)
	_reaction_advance(game, clock, RC.WAIT_USEC)
	check.call("Reaction CPU neither false-starts nor reacts to the non-green cue",
		game.rules.state == RC.State.ARMED and game.cpu.schedule.deadline == AiSchedule.NONE)
	_reaction_advance(game, clock, RC.MIN_ARMED_USEC)
	var due := game.cpu.schedule.deadline
	game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_reaction_advance(game, clock, 5_000_000)
	_button(tree, &"RoundAction").pressed.emit()
	check.call("Reaction focus loss cancels the scheduled CPU response and rejects queued restart",
		game.rules.state == RC.State.PAUSED and game.cpu.schedule.deadline == AiSchedule.NONE
		and game.rules.player_two_score == 0 and due > 0)
	game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	_button(tree, &"RoundAction").pressed.emit()
	_reaction_advance(game, clock, RC.WAIT_USEC)
	_reaction_advance(game, clock, RC.MIN_ARMED_USEC)
	clock.now = game.cpu.schedule.deadline - RC.DRAW_USEC
	_touch(tree, 2, _point(tree, &"Player1Zone"))
	_reaction_advance(game, clock, RC.DRAW_USEC + 1)
	check.call("Reaction solo awards an inclusive 10 ms draw using the scheduled CPU timestamp",
		game.rules.outcome == RC.Outcome.DRAW and game.rules.reaction_usec(P.TWO) - game.rules.reaction_usec(P.ONE) == RC.DRAW_USEC)
	for point in RC.WIN_POINTS:
		_button(tree, &"RoundAction").pressed.emit()
		_reaction_advance(game, clock, RC.WAIT_USEC)
		_reaction_advance(game, clock, RC.MIN_ARMED_USEC)
		clock.now = game.cpu.schedule.deadline + RC.DRAW_USEC + 1
		game._process(0.0)
	await _layout(tree)
	check.call("Reaction solo resolves exactly three CPU points and uses the CPU result label",
		AppState.result != null and AppState.result.player_two_score == 3 and _label(tree, "Computer Wins!"))
	var result := tree.current_scene
	var change := result.find_child("ChangeMode", true, false) as Button
	if change != null:
		change.pressed.emit()
		await _layout(tree)
	check.call("Solo Results can return to the same game's mode selection",
		tree.current_scene.scene_file_path == SceneRouter.MODES and AppState.selected_game.id == &"reaction_battle")
	await _menu(tree)


static func _tap_stall_on_pause(tree: SceneTree, check: Callable) -> void:
	var game := await _open(tree, &"tap_battle", L.HARD, check) as TapBattle
	if game == null:
		return
	game.set_process(false)
	var clock := Clock.new()
	game.clock = clock.read
	game.cpu = TapBattleAI.new(L.HARD, 441)
	_button(tree, &"Start").pressed.emit()
	clock.now += 3_000_000 + game.cpu.schedule.deadline + 25_000
	game.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	var frozen := game.rules.round_left
	clock.now += 8_000_000
	game.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	_button(tree, &"Resume").pressed.emit()
	game._sync_clock()
	check.call("Tap resume discards an overdue CPU tap from an interrupted frame",
		game.rules.round_left == frozen and game.rules.player_two_score == 0)
	clock.now += 150_000
	game._sync_clock()
	check.call("Tap CPU resumes with exactly one fresh action at the usual cadence",
		game.rules.player_two_score == 1)
	await _menu(tree)


static func _reaction_delayed_callbacks(tree: SceneTree, check: Callable) -> void:
	var game := await _open(tree, &"reaction_battle", L.NORMAL, check) as ReactionBattle
	if game == null:
		return
	game.set_process(false)
	var clock := Clock.new()
	game.clock = clock.read
	game.draw_ready_delay = func() -> int: return RC.MIN_ARMED_USEC
	game.cpu = ReactionBattleAI.new(L.NORMAL, 171)
	var all_correct := true
	for difference: int in [-10_001, -10_000, 10_000, 10_001]:
		_button(tree, &"RoundAction").pressed.emit()
		_reaction_advance(game, clock, RC.WAIT_USEC)
		_reaction_advance(game, clock, RC.MIN_ARMED_USEC + 210_000)
		var issued_at := clock.now
		var cpu_at := game.cpu.schedule.deadline
		clock.now = cpu_at + difference
		_touch(tree, 4, _point(tree, &"Player1Zone"))
		_reaction_advance(game, clock, 200_000)
		var expected := P.NONE
		if absi(difference) > RC.DRAW_USEC:
			expected = P.ONE if difference < 0 else P.TWO
		all_correct = (all_correct and game.rules.round_winner == expected
			and (game.rules.outcome == RC.Outcome.DRAW) == (expected == P.NONE))
		if expected != P.ONE:
			all_correct = all_correct and game.rules.reaction_usec(P.TWO) == cpu_at - issued_at
		_reaction_advance(game, clock, 200_000)
	check.call("Reaction delayed frames preserve both inclusive draw edges and the CPU's original green-relative timestamp",
		all_correct and game.rules.player_one_score == 1 and game.rules.player_two_score == 1)
	await _menu(tree)


static func _fish_skipped_attempt(tree: SceneTree, check: Callable) -> void:
	var game := await _open(tree, &"fishing_battle", L.HARD, check) as FishingBattle
	if game == null:
		return
	game.set_process(false)
	var clock := Clock.new()
	game.clock = clock.read
	game.cpu = FishingAI.new(L.HARD, 1078)
	var seeds: Array[int] = []
	game.match_seed = func() -> int:
		seeds.append(781)
		return 781
	_button(tree, &"RoundAction").pressed.emit()
	clock.now += FC.START_USEC
	game._sync()
	clock.now += game.cpu.schedule.deadline
	game._sync()
	var cast_time := game.rules.elapsed
	clock.now += FC.MAX_BITE_USEC + FC.WINDOWS[0] + FC.FEEDBACK_USEC + 1
	game._sync()
	check.call("Fishing schedules another cast after a frame skips all stages of the previous cast",
		game.rules.two.attempts == 1 and game.rules.two.missed == 1
		and game.cpu.schedule.deadline > game.rules.elapsed)
	var next_cast := game.cpu.schedule.deadline
	game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	clock.now += 9_000_000
	game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	_button(tree, &"RoundAction").pressed.emit()
	check.call("Fishing resume preserves the pending cast and draws no new gameplay seed",
		seeds.size() == 1 and game.cpu.schedule.deadline == next_cast and game.rules.two.attempts == 1)
	clock.now += FC.MAX_BITE_USEC
	game._sync()
	var human_reference := FishingPlayer.new(seeds[0])
	human_reference.act(cast_time)
	human_reference.advance(cast_time + 5_000_000)
	human_reference.act(game.rules.elapsed)
	check.call("Fishing CPU's first cast after a skipped attempt uses the second matching opportunity",
		game.rules.two.attempts == 2 and game.rules.two.fish == human_reference.fish
		and game.rules.two.deadline == human_reference.deadline and game.rules.two.score == 0)
	await _menu(tree)


static func _tic(tree: SceneTree, check: Callable) -> void:
	var game := await _open(tree, &"tic_tac_toe", L.HARD, check) as TicTacToe
	if game == null:
		return
	game.set_process(false)
	_tap_cell(tree, game, 0)
	await _layout(tree)
	_tap_cell(tree, game, 1)
	game._process(0.20)
	var remaining := game.cpu.schedule.deadline - game._cpu_elapsed
	game.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	_button(tree, &"Resume").pressed.emit()
	game._process(1.0)
	check.call("Tic Tac Toe blocks human play on the CPU turn and freezes the thinking delay until foreground",
		game.rules.board.count(P.ONE) == 1 and game.rules.board.count(P.TWO) == 0 and game._suspended
		and game.cpu.schedule.deadline - game._cpu_elapsed == remaining)
	game.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	_button(tree, &"Resume").pressed.emit()
	game._process(0.8)
	check.call("Tic Tac Toe resumes and plays exactly one legal CPU mark",
		game.rules.board.count(P.TWO) == 1 and game.rules.turn == P.ONE)
	for cycle in 9:
		if game.rules.finished:
			break
		await _layout(tree)
		if game.rules.turn == P.ONE:
			_tap_cell(tree, game, game.rules.board.find(P.NONE))
		game._process(0.8)
	await _layout(tree)
	var series := AppState.session
	check.call("Solo Tic Tac Toe records the completed game in the existing series",
		series.player_two_wins + series.draws == 1 and series.player_one_wins == 0)
	AppState.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	AppState.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	var replayed := await _replay(tree, &"tic_tac_toe", L.HARD, check)
	AppState.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	AppState.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	if not replayed:
		return
	var fresh := tree.current_scene as TicTacToe
	fresh.set_process(false)
	var clear := fresh.rules.board.count(P.NONE) == 9 and fresh.rules.turn == P.TWO
	fresh._process(1.0)
	fresh.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	_button(tree, &"Resume").pressed.emit()
	check.call("A replay loaded during interruption inherits both OS gates and cannot make the opening move",
		fresh._suspended and fresh.rules.board.count(P.NONE) == 9 and fresh.cpu.schedule.deadline == AiSchedule.NONE)
	fresh.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	_button(tree, &"Resume").pressed.emit()
	fresh._process(0.16)
	_tap_cell(tree, fresh, 4)
	fresh._process(0.65)
	check.call("Solo Tic Tac Toe replay alternates to CPU and keeps the series and a fresh delay",
		clear and fresh.rules.board.count(P.ONE) == 0 and fresh.rules.board.count(P.TWO) == 1
		and AppState.session == series and fresh.rules.turn == P.ONE)
	await _menu(tree)


static func _reaction_exit(tree: SceneTree, check: Callable) -> void:
	var game := await _open(tree, &"reaction_battle", L.EASY, check) as ReactionBattle
	if game == null:
		return
	game.set_process(false)
	var clock := Clock.new()
	game.clock = clock.read
	game.draw_ready_delay = func() -> int: return RC.MIN_ARMED_USEC
	_button(tree, &"RoundAction").pressed.emit()
	_reaction_advance(game, clock, RC.WAIT_USEC)
	_reaction_advance(game, clock, RC.MIN_ARMED_USEC)
	var cpu := game.cpu
	var pending := cpu.schedule.deadline
	var old := weakref(game) as WeakRef
	await _menu(tree)
	check.call("Leaving a green Reaction round frees the scene and cancels its pending solo response",
		pending > clock.now and old.get_ref() == null and cpu.take_response(pending + RC.TIMEOUT_USEC) == AiSchedule.NONE)


static func _hockey(tree: SceneTree, check: Callable) -> void:
	var game := await _open(tree, &"air_hockey", L.NORMAL, check) as AirHockey
	if game == null:
		return
	game.set_physics_process(false)
	_button(tree, &"RoundAction").pressed.emit()
	for tick in 365:
		if game.rules.state == AirHockeyRules.State.PLAYING:
			break
		game._step()
	var rink := _control(tree, &"Rink") as HockeyArena
	var matrix := rink.get_global_transform_with_canvas() * rink.rink_transform()
	tree.root.push_input(Touch.touch(2, matrix * game.physics.two), true)
	_key(tree, KEY_DOWN)
	tree.root.push_input(Touch.touch(1, matrix * game.physics.one), true)
	check.call("Air Hockey solo accepts the human paddle and rejects CPU-side touch and keys",
		game.controls.controlled(P.ONE) and not game.controls.controlled(P.TWO))
	game.physics.puck = Vector2(480, 360)
	game.physics.velocity = Vector2.ZERO
	var original := game.physics.two
	game._step()
	check.call("Air Hockey solo moves the CPU through the production paddle step",
		game.physics.two != original and game.physics.two.distance_to(original) <= HC.MAX_PADDLE_SPEED * HC.STEP * 0.70 + 0.01)
	game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	var stopped := game.physics.two
	game._physics_process(1.0)
	_button(tree, &"RoundAction").pressed.emit()
	check.call("Air Hockey pause holds CPU position and clears its prior destination",
		game.physics.two == stopped and game.rules.state == AirHockeyRules.State.PAUSED
		and game.cpu.tactic == AirHockeyAI.Tactic.DEFEND)
	game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	for round_index in 2:
		_button(tree, &"RoundAction").pressed.emit()
		for goal in HC.GOALS_TO_WIN:
			for tick in 400:
				if game.rules.state == AirHockeyRules.State.PLAYING:
					break
				game._step()
			game.physics.puck = Vector2(HC.CENTER.x, HC.SIZE.y + HC.PUCK_RADIUS - 1)
			game.physics.velocity = Vector2(0, 380)
			game._step()
		await _layout(tree)
		if not await _replay(tree, &"air_hockey", L.NORMAL, check):
			break
		game = tree.current_scene as AirHockey
		game.set_physics_process(false)
		check.call("Air Hockey solo replay %d resets goals, CPU position and decisions" % (round_index + 1),
			game.rules.player_two_score == 0 and game.physics.two == HC.TWO_START and game.cpu.tactic == AirHockeyAI.Tactic.DEFEND)
	await _menu(tree)


static func _sumo(tree: SceneTree, check: Callable) -> void:
	var game := await _open(tree, &"sumo_battle", L.HARD, check) as SumoBattle
	if game == null:
		return
	game.set_physics_process(false)
	_button(tree, &"RoundAction").pressed.emit()
	var original := game.physics.two
	for tick in SC.START_TICKS:
		game._step()
	check.call("Sumo CPU is stationary throughout the round countdown", game.physics.two == original)
	_touch(tree, 2, _point(tree, &"StickTwo"))
	_key(tree, KEY_DOWN)
	var human := _point(tree, &"StickOne")
	tree.root.push_input(Touch.touch(1, human), true)
	var drag := InputEventScreenDrag.new()
	drag.index = 1
	drag.position = human + Vector2(65, 0)
	tree.root.push_input(drag, true)
	game._step()
	check.call("Sumo solo rejects human CPU controls and both legal inputs reach the solver",
		game.controls.movement(P.TWO) == Vector2.ZERO and game.physics.two != original
		and game.controls.movement(P.ONE).x > 0.5 and game.physics.one_velocity.x > 0.0
		and game._stick_two.controller == null)
	game.physics.two = Vector2(390, 0)
	game._step()
	for tick in SC.FEEDBACK_TICKS:
		game._step()
	check.call("Sumo round reset restores the CPU fighter and clears its previous movement",
		game.rules.state == SumoRules.State.COUNTDOWN and game.physics.two == original
		and game.physics.two_velocity == Vector2.ZERO and game.cpu.tactic == SumoAI.Tactic.CHASE)
	for points in range(1, SC.WINS):
		for tick in SC.NEXT_TICKS:
			game._step()
		game.physics.two = Vector2(390, 0)
		game._step()
		if points < SC.WINS - 1:
			for tick in SC.FEEDBACK_TICKS:
				game._step()
	await _layout(tree)
	if await _replay(tree, &"sumo_battle", L.HARD, check):
		var fresh := tree.current_scene as SumoBattle
		check.call("Sumo solo replay has a full ring, zero scores and no retained motion",
			fresh.rules.active_ticks == 0 and fresh.rules.one_score == 0 and fresh.physics.two_velocity == Vector2.ZERO)
	await _menu(tree)


static func _fish(tree: SceneTree, check: Callable) -> void:
	var game := await _open(tree, &"fishing_battle", L.NORMAL, check) as FishingBattle
	if game == null:
		return
	game.set_process(false)
	var clock := Clock.new()
	game.clock = clock.read
	game.match_seed = func() -> int: return 781
	game.cpu = FishingAI.new(L.NORMAL, 443)
	_button(tree, &"RoundAction").pressed.emit()
	clock.now += FC.START_USEC
	game._sync()
	_touch(tree, 2, _point(tree, &"PondTwo"))
	_key(tree, KEY_L)
	_touch(tree, 1, _point(tree, &"PondOne"))
	check.call("Fishing solo rejects top touch and L while keeping the human cast",
		game.rules.one.attempts == 1 and game.rules.two.attempts == 0)
	var cast := game.cpu.schedule.deadline
	clock.now += cast
	game._sync()
	check.call("Fishing CPU casts through the same rules and receives the same first opportunity",
		game.rules.two.attempts == 1 and game.rules.one.fish == game.rules.two.fish
		and game.rules.one.deadline == game.rules.two.deadline - cast)
	var wait := game.rules.two.deadline - game.rules.elapsed
	clock.now += wait
	game.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	clock.now += 20_000_000
	game._sync()
	check.call("Fishing CPU receives no new action as an interrupted bite becomes due",
		game.rules.state == FishingRules.State.PAUSED and game.rules.two.state == FishingPlayer.State.BITE
		and game.rules.two.score == 0)
	game.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	_button(tree, &"RoundAction").pressed.emit()
	clock.now += FC.MATCH_USEC
	game._sync()
	await _layout(tree)
	check.call("Fishing solo reports the interrupted CPU attempt once and no points at cutoff",
		AppState.result != null and AppState.result.player_two_score == 0 and "Computer · 0 caught · 1 missed" in AppState.result.detail)
	if await _replay(tree, &"fishing_battle", L.NORMAL, check):
		var fresh := tree.current_scene as FishingBattle
		check.call("Fishing solo replay starts a clean opportunity stream and unscheduled CPU",
			fresh.rules.two.attempts == 0 and fresh.cpu.schedule.deadline == AiSchedule.NONE)
	await _menu(tree)


static func _open(tree: SceneTree, id: StringName, level: int, check: Callable) -> Node:
	_button(tree, id).pressed.emit()
	await _layout(tree)
	var mode := _button(tree, &"SinglePlayer")
	if mode == null:
		check.call("%s offers single-player mode" % id, false)
		return null
	var local := _button(tree, &"LocalTwoPlayer")
	var both := local != null and local.is_visible_in_tree() and mode.is_visible_in_tree()
	mode.pressed.emit()
	await _layout(tree)
	var appropriate := both
	for difficulty: String in AiDifficulty.LABELS:
		var choice := _button(tree, StringName(difficulty))
		appropriate = appropriate and choice != null and choice.is_visible_in_tree() and not choice.disabled
	check.call("%s offers both modes and all three selectable difficulties" % id, appropriate)
	if id == &"tap_battle":
		check.call("The scene router rejects a missing or invalid single-player difficulty",
			SceneRouter.start_game(Solo) == ERR_INVALID_PARAMETER
			and SceneRouter.start_game(Solo, 16) == ERR_INVALID_PARAMETER and AppState.session == null)
	if SceneRouter.start_game(Solo, level) != OK:
		check.call("%s opens single-player" % id, false)
		return null
	await _layout(tree)
	check.call("%s propagates solo mode, difficulty and CPU label without a Timer node" % id,
		AppState.session != null and AppState.session.is_solo() and AppState.session.difficulty == level
		and _label(tree, "Computer · " + AiDifficulty.display_name(level), true)
		and tree.current_scene.find_children("*", "Timer", true, false).is_empty())
	return tree.current_scene


static func _replay(tree: SceneTree, id: StringName, level: int, check: Callable) -> bool:
	var again := _button(tree, &"PlayAgain")
	if again == null:
		check.call("%s opens solo Results with Play Again" % id, false)
		return false
	var old := weakref(tree.current_scene) as WeakRef
	again.pressed.emit()
	var session := AppState.session
	again.pressed.emit()
	await _layout(tree)
	var valid := old.get_ref() == null and AppState.result == null and AppState.session == session \
		and session.game_id == id and session.is_solo() and session.difficulty == level
	check.call("%s replay preserves mode and difficulty and frees old Results" % id, valid)
	return valid


static func _tap_cell(tree: SceneTree, game: TicTacToe, cell: int) -> void:
	var board := game._board
	_touch(tree, 0, board.get_global_transform_with_canvas() * board.cell_rect(cell).get_center())


static func _touch(tree: SceneTree, index: int, point: Vector2) -> void:
	tree.root.push_input(Touch.touch(index, point), true)
	tree.root.push_input(Touch.touch(index, point, false), true)


static func _key(tree: SceneTree, code: Key) -> void:
	var event := Touch.key(code)
	tree.root.push_input(event, true)
	event.pressed = false
	tree.root.push_input(event, true)


static func _reaction_advance(game: ReactionBattle, clock: Clock, delta: int) -> void:
	clock.now += delta
	game._process(0.0)


static func _menu(tree: SceneTree) -> void:
	SceneRouter.show_main_menu()
	await _layout(tree)


static func _layout(tree: SceneTree) -> void:
	await tree.process_frame
	await tree.process_frame


static func _point(tree: SceneTree, name: StringName) -> Vector2:
	return _control(tree, name).get_global_rect().get_center()


static func _label(tree: SceneTree, caption: String, partial: bool = false) -> bool:
	for label: Label in tree.current_scene.find_children("*", "Label", true, false):
		if label.text == caption or (partial and caption in label.text):
			return true
	return false


static func _control(tree: SceneTree, name: StringName) -> Control:
	return tree.current_scene.find_child(name, true, false) as Control


static func _button(tree: SceneTree, name: StringName) -> Button:
	return _control(tree, name) as Button
