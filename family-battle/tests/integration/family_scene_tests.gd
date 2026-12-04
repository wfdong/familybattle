extends RefCounted

const P := GameSession.Player
const Touch := preload("res://tests/unit/touch_tests.gd")
const F := preload("res://games/fishing_battle/fishing_config.gd")
const H := preload("res://games/air_hockey/air_hockey_config.gd")
const R := preload("res://games/reaction_battle/reaction_battle_rules.gd")
const S := preload("res://games/sumo_battle/sumo_config.gd")
const IDs := [&"tap_battle", &"reaction_battle", &"tic_tac_toe", &"air_hockey", &"sumo_battle", &"fishing_battle"]


class TestClock extends RefCounted:
	var now := 1_000_000

	func read() -> int:
		return now


class CutoffCpu extends FishingAI:
	var calls := 0

	func action_due(state: FishingPlayer.State, elapsed: int) -> bool:
		calls += 1
		return super.action_due(state, elapsed)


static func run(tree: SceneTree, check: Callable) -> void:
	SceneRouter.show_main_menu()
	await _layout(tree)
	var orphans := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	var resize := tree.root.size_changed.get_connections().size()
	var accumulated := Input.use_accumulated_input
	var menu := tree.current_scene
	var invalid := SceneRouter.show_modes(&"air_hockey", FamilyModeConfig.new(P.ONE, 3))
	check.call("Family setup routing rejects an invalid prefill before detaching the current scene",
		invalid == ERR_INVALID_PARAMETER and tree.current_scene == menu and AppState.family_setup == null)
	if invalid == OK:
		await _layout(tree)
		SceneRouter.show_main_menu()
		await _layout(tree)
	for id: StringName in IDs:
		if not await _family_flow(tree, id, check):
			return
	await _fishing_cpu_cutoff(tree, check)
	await _fishing_cpu_cast_cutoff(tree, check)
	check.call("Family navigation restores input accumulation, sessions and resize connections without orphans",
		Input.use_accumulated_input == accumulated and AppState.session == null and AppState.family_setup == null
		and tree.root.size_changed.get_connections().size() == resize
		and Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT) == orphans)


static func _family_flow(tree: SceneTree, id: StringName, check: Callable) -> bool:
	_button(tree, id).pressed.emit()
	await _layout(tree)
	var solo := _button(tree, &"SinglePlayer")
	var local := _button(tree, &"LocalTwoPlayer")
	var family := _button(tree, &"FamilyMode")
	if solo == null or local == null or family == null:
		check.call("%s has three selectable modes" % id, false)
		return false
	check.call("%s mode names and accessible description use 1 Player, 2 Players and Computer" % id,
		solo.text == "1 Player" and local.text == "2 Players" and family.text == "Family Mode"
		and "Play against the computer." in solo.accessibility_name and _no_cpu_text(tree))
	family.pressed.emit()
	await _layout(tree)
	var start := _button(tree, &"StartFamily")
	check.call("%s Family setup defaults to More and requires a player and explicit Start" % id,
		start.disabled and _button(tree, &"HelpLevel1").button_pressed and AppState.session == null)
	if id == &"tap_battle":
		check.call("Family route rejects invalid assist player and level",
			SceneRouter.start_family(P.NONE, 1) == ERR_INVALID_PARAMETER
			and SceneRouter.start_family(P.ONE, 5) == ERR_INVALID_PARAMETER)
	var preview := tree.current_scene.find_child("AssistancePreview", true, false) as Label
	for player in [1, 2]:
		var player_choice := _button(tree, StringName("AssistPlayer%d" % player))
		player_choice.pressed.emit()
		check.call("%s marks selected Player %d with a check and retains its accessible name" % [id, player],
			player_choice.button_pressed and player_choice.text.begins_with("✓")
			and player_choice.accessibility_name == "Player %d" % player)
		for level in 3:
			var button := _button(tree, StringName("HelpLevel%d" % level))
			button.pressed.emit()
			var expected := FamilyModeConfig.new(player, level)
			check.call("%s setup previews P%d at level %d without starting gameplay" % [id, player, level],
				button.button_pressed and not start.disabled and preview.text == expected.preview(id)
				and AppState.session == null)
	var assist := 1 if id in [&"tap_battle", &"tic_tac_toe", &"air_hockey"] else 2
	_button(tree, StringName("AssistPlayer%d" % assist)).pressed.emit()
	start.pressed.emit()
	await _layout(tree)
	var game := tree.current_scene as SafeScreen
	var config := AppState.session.family
	check.call("%s Family match shows the configured assistance and rejects mid-match changes" % id,
		game != null and game.session == AppState.session and config.assisted_player == assist and config.level == 2
		and _label(tree, config.badge(id)) and SceneRouter.start_family(3 - assist, 0) == ERR_UNAVAILABLE)
	await _complete(tree, id, check)
	await _layout(tree)
	if tree.current_scene.scene_file_path != SceneRouter.RESULTS:
		check.call("%s Family match reaches Results" % id, false)
		return false
	check.call("%s Family results display the immutable help selection" % id,
		_label(tree, "Family Mode") and _label(tree, config.title()) and _label(tree, config.badge(id)))
	var old_game := weakref(game) as WeakRef
	var replay := _button(tree, &"PlayAgain")
	replay.pressed.emit()
	var replacement := AppState.session
	replay.pressed.emit()
	await _layout(tree)
	var new_game := tree.current_scene as SafeScreen
	check.call("%s rapid Family replay creates one fresh game with the same profile" % id,
		old_game.get_ref() == null and AppState.session == replacement and AppState.result == null
		and AppState.session.mode == GameMode.Kind.FAMILY and AppState.session.family == config
		and new_game != null and new_game != game)
	if new_game is TicTacToe:
		check.call("Family Tic Tac Toe replay preserves series, alternates starter, and hides the opposing hint",
			new_game.rules.turn == P.TWO and replacement.player_one_wins == 1 and new_game._board._hint == -1)
	SceneRouter.show_results(GameResult.new(0, 0))
	await _layout(tree)
	_button(tree, &"ChangeAssistance").pressed.emit()
	await _layout(tree)
	check.call("%s Results reopens the same setup with the previous help selection" % id,
		tree.current_scene.scene_file_path == SceneRouter.MODES and _button(tree, &"StartFamily").is_visible_in_tree()
		and _button(tree, StringName("AssistPlayer%d" % assist)).button_pressed and _button(tree, &"HelpLevel2").button_pressed)
	SceneRouter.start_game(GameMode.Kind.LOCAL_TWO_PLAYER)
	await _layout(tree)
	check.call("%s standard local play has no carried-over help" % id,
		AppState.session.family == null and AppState.session.mode == GameMode.Kind.LOCAL_TWO_PLAYER
		and not _label(tree, "★"))
	SceneRouter.show_main_menu()
	await _layout(tree)
	return true


static func _complete(tree: SceneTree, id: StringName, check: Callable) -> void:
	match id:
		&"tap_battle":
			var game := tree.current_scene as TapBattle
			game.set_process(false)
			var clock := TestClock.new()
			game.clock = clock.read
			_button(tree, &"Start").pressed.emit()
			game._advance_round(3.0)
			var a := _point(tree, &"Player1Zone")
			var b := _point(tree, &"Player2Zone")
			tree.root.push_input(Touch.touch(0, a), true)
			tree.root.push_input(Touch.touch(1, b), true)
			tree.root.push_input(Touch.touch(0, a), true)
			game.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
			game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
			game.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
			_button(tree, &"Resume").pressed.emit()
			game._advance_round(10.0)
			check.call("Family Tap simultaneous owners score once and inactive Resume cannot advance play",
				game.rules.player_one_score == 2 and game.rules.player_two_score == 1
				and game.rules.state == TapBattleRules.State.PAUSED and game.rules.round_left == 10.0)
			game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
			_button(tree, &"Resume").pressed.emit()
			game._advance_round(10.0)
		&"reaction_battle":
			var game := tree.current_scene as ReactionBattle
			game.set_process(false)
			var clock := TestClock.new()
			game.clock = clock.read
			game.draw_ready_delay = func() -> int: return R.MIN_ARMED_USEC
			for round_index in R.WIN_POINTS:
				_button(tree, &"RoundAction").pressed.emit()
				clock.now += R.WAIT_USEC
				game._process(0.0)
				clock.now += R.MIN_ARMED_USEC
				game._process(0.0)
				clock.now += 280_000
				_tap(tree, 0, _point(tree, &"Player1Zone"))
				clock.now += 240_000
				_tap(tree, 1, _point(tree, &"Player2Zone"))
				game._process(0.0)
			check.call("Family Reaction viewport presses resolve through effective time at the match threshold",
				game.rules.player_two_score == 3 and game.rules.player_one_score == 0
				and game.rules.reaction_usec(P.TWO) == 520_000 and game.rules.effective_usec(P.TWO) == 20_000)
		&"tic_tac_toe":
			var game := tree.current_scene as TicTacToe
			check.call("Family Tic Tac Toe displays a hint on the assisted player's opening turn without placing a mark",
				game._board._hint >= 0 and game.rules.board.count(P.NONE) == 9 and game.cpu == null)
			for cell in [0, 3, 1, 4, 2]:
				await _layout(tree)
				_tap(tree, 3, game._board.get_global_transform_with_canvas() * game._board.cell_rect(cell).get_center())
				if cell == 0:
					check.call("Family Tic Tac Toe clears the hint when the unassisted player is next",
						game.rules.turn == P.TWO and game._board._hint == -1)
		&"air_hockey":
			var game := tree.current_scene as AirHockey
			game.set_physics_process(false)
			# A portrait viewport has at least 720 design units, with 16-unit margins on each side.
			check.call("The Family Hockey Super Help banner fits the narrow portrait reference width",
				game._one_score.get_combined_minimum_size().x <= 720.0 - 2.0 * 16.0)
			_button(tree, &"RoundAction").pressed.emit()
			_hockey_serve(game)
			game.physics.puck = Vector2(H.CENTER.x, H.SIZE.y + 18)
			game.physics.velocity = Vector2(0, 1700)
			var position := game.physics.puck
			var geometry := game.physics.geometry
			_button(tree, &"Pause").pressed.emit()
			game._physics_process(0.08)
			check.call("Family Hockey pause freezes an imminent goal with the same geometry in the arena",
				game.physics.puck == position and game.rules.player_two_score == 0 and game._arena.physics.geometry == geometry)
			_button(tree, &"RoundAction").pressed.emit()
			for goal in H.GOALS_TO_WIN:
				_hockey_serve(game)
				game.physics.puck = Vector2(H.CENTER.x, H.SIZE.y + H.PUCK_RADIUS - 2)
				game.physics.velocity = Vector2(0, 680)
				game._step()
			check.call("Family Hockey resumes and concludes first-to-five through the asymmetric solver",
				game.rules.state == AirHockeyRules.State.FINISHED and game.rules.player_two_score == 5)
		&"sumo_battle":
			var game := tree.current_scene as SumoBattle
			game.set_physics_process(false)
			_button(tree, &"RoundAction").pressed.emit()
			for tick in S.START_TICKS:
				game._step()
			game._physics_process(S.STEP * 0.5)
			var before := game.rules.active_ticks
			_button(tree, &"Pause").pressed.emit()
			game._physics_process(0.08)
			_button(tree, &"RoundAction").pressed.emit()
			game._physics_process(S.STEP * 0.5)
			check.call("Family Sumo pause preserves the fractional physics step and assisted mass",
				game.rules.active_ticks == before + 1 and game.physics.mass(P.TWO) > 1.34)
			for round_index in S.WINS:
				game.physics.two = Vector2(0, -S.ARENA_RADIUS - 4)
				game._step()
				if round_index < S.WINS - 1:
					for tick in S.FEEDBACK_TICKS + S.NEXT_TICKS:
						game._step()
		&"fishing_battle":
			var game := tree.current_scene as FishingBattle
			game.set_process(false)
			var clock := TestClock.new()
			game.clock = clock.read
			game.match_seed = func() -> int: return 781
			_button(tree, &"RoundAction").pressed.emit()
			clock.now += F.START_USEC
			game._sync()
			_tap(tree, 0, _point(tree, &"PondOne"))
			_tap(tree, 1, _point(tree, &"PondTwo"))
			var bite := game.rules.two.deadline
			var fish := game.rules.two.fish
			clock.now += bite + int(F.WINDOWS[fish]) + 1
			_tap(tree, 1, _point(tree, &"PondTwo"))
			check.call("Family Fishing viewport reel scores only for the player inside the extended bite window",
				game.rules.one.missed == 1 and game.rules.one.score == 0
				and game.rules.two.caught == 1 and game.rules.two.score == F.POINTS[fish])
			clock.now += F.MATCH_USEC
			game._sync()


static func _fishing_cpu_cutoff(tree: SceneTree, check: Callable) -> void:
	for offset in [-1, 0, 1]:
		SceneRouter.show_modes(&"fishing_battle")
		await _layout(tree)
		SceneRouter.start_game(GameMode.Kind.SINGLE_PLAYER, AiDifficulty.Level.HARD)
		await _layout(tree)
		var game := tree.current_scene as FishingBattle
		game.set_process(false)
		var clock := TestClock.new()
		game.clock = clock.read
		game.match_seed = func() -> int: return 781
		var cpu := CutoffCpu.new(AiDifficulty.Level.HARD, 221)
		game.cpu = cpu
		_button(tree, &"RoundAction").pressed.emit()
		var fixture := FishingPlayer.new(781)
		fixture.act(0)
		var bite := F.MATCH_USEC - 250_000
		clock.now += F.START_USEC + bite - fixture.deadline
		game._sync()
		var cast := game.rules.act(P.TWO)
		clock.now += fixture.deadline
		game._sync()
		var open := game.rules.two.state == FishingPlayer.State.BITE
		cpu.schedule.deadline = F.MATCH_USEC + offset
		var before := cpu.calls
		clock.now += F.MATCH_USEC + offset - bite
		game._sync()
		var counted := int(offset < 0)
		var at_boundary := game.rules.two.caught == counted and cpu.calls == before + counted
		if counted:
			clock.now += 1
			game._sync()
		var final_score := game.rules.two.score
		var final_calls := cpu.calls
		clock.now += 500_000
		game._sync()
		var ended := game.rules.state == FishingRules.State.FINISHED and game.rules.elapsed == F.MATCH_USEC 			and game.rules.two.score == final_score and final_calls == cpu.calls and not game.rules.act(P.TWO)
		await _layout(tree)
		check.call("Solo Fishing CPU at offset %d µs uses the exclusive cutoff with no Family assistance leak" % offset,
			cast and open and at_boundary and ended and AppState.session.family == null
			and AppState.result.player_two_score == final_score and _label(tree, "Computer") and _no_cpu_text(tree))
		SceneRouter.show_main_menu()
		await _layout(tree)


static func _fishing_cpu_cast_cutoff(tree: SceneTree, check: Callable) -> void:
	for offset in [-1, 0, 1]:
		SceneRouter.show_modes(&"fishing_battle")
		await _layout(tree)
		SceneRouter.start_game(GameMode.Kind.SINGLE_PLAYER, AiDifficulty.Level.HARD)
		await _layout(tree)
		var game := tree.current_scene as FishingBattle
		game.set_process(false)
		var clock := TestClock.new()
		game.clock = clock.read
		game.match_seed = func() -> int: return 781
		var cpu := CutoffCpu.new(AiDifficulty.Level.HARD, 819)
		game.cpu = cpu
		_button(tree, &"RoundAction").pressed.emit()
		clock.now += F.START_USEC
		game._sync()
		cpu.schedule.deadline = F.MATCH_USEC + offset
		var before := cpu.calls
		clock.now += F.MATCH_USEC + offset
		game._sync()
		var expected := int(offset < 0)
		var dispatched := cpu.calls == before + expected and game.rules.two.attempts == expected
		if offset < 0:
			clock.now += 1
			game._sync()
		var final_calls := cpu.calls
		clock.now += 2_000_000
		game._sync()
		check.call("Solo Fishing cast at offset %d µs respects cutoff and freezes attempt and score" % offset,
			dispatched and game.rules.state == FishingRules.State.FINISHED and cpu.calls == final_calls
			and not game.rules.act(P.TWO) and game.rules.two.attempts == expected
			and game.rules.two.score == 0 and game.rules.two.caught == 0)
		await _layout(tree)
		SceneRouter.show_main_menu()
		await _layout(tree)


static func _hockey_serve(game: AirHockey) -> void:
	for step in 375:
		if game.rules.state == AirHockeyRules.State.PLAYING:
			return
		game._step()


static func _tap(tree: SceneTree, index: int, point: Vector2) -> void:
	tree.root.push_input(Touch.touch(index, point), true)
	tree.root.push_input(Touch.touch(index, point, false), true)


static func _layout(tree: SceneTree) -> void:
	await tree.process_frame
	await tree.process_frame


static func _button(tree: SceneTree, key: StringName) -> Button:
	return tree.current_scene.find_child(key, true, false) as Button


static func _point(tree: SceneTree, key: StringName) -> Vector2:
	var control := tree.current_scene.find_child(key, true, false) as Control
	return control.get_global_rect().get_center()


static func _label(tree: SceneTree, value: String) -> bool:
	for label: Label in tree.current_scene.find_children("*", "Label", true, false):
		if label.is_visible_in_tree() and value in label.text:
			return true
	return false


static func _no_cpu_text(tree: SceneTree) -> bool:
	for control: Control in tree.current_scene.find_children("*", "Control", true, false):
		if not control.is_visible_in_tree():
			continue
		if "CPU" in control.accessibility_name:
			return false
		if (control is Label or control is Button) and "CPU" in control.text:
			return false
	return true
