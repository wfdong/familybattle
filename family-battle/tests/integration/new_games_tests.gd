extends RefCounted

const InputFixtures := preload("res://tests/unit/touch_tests.gd")
const ReactionState := ReactionBattleRules.State
const Player := GameSession.Player


static func run(tree: SceneTree, check: Callable) -> void:
	var connections := tree.root.size_changed.get_connections().size()
	var orphans := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	await _reaction_flow(tree, check)
	await _tic_tac_toe_flow(tree, check)
	await _buffered_drag_regression(tree, check)
	await _navigation_stress(tree, check)
	await tree.process_frame
	check.call("New game navigation restores screen connections and leaves no orphan nodes",
		tree.root.size_changed.get_connections().size() == connections
		and Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT) <= orphans)


static func _reaction_flow(tree: SceneTree, check: Callable) -> void:
	if not await _open(tree, &"reaction_battle", check):
		return
	var battle := tree.current_scene as ReactionBattle
	check.call("Reaction mode opens the Reaction Battle scene", battle != null)
	if battle == null:
		return
	var clock := FakeClock.new()
	battle.clock = clock.read
	battle.draw_ready_delay = func() -> int: return ReactionBattleRules.MIN_ARMED_USEC
	battle.set_process(false)
	var bottom := _control(tree, &"Player1Zone").get_global_rect().get_center()
	var top := _control(tree, &"Player2Zone").get_global_rect().get_center()
	tree.root.push_input(InputFixtures.touch(0, bottom), true)
	_button(tree, &"RoundAction").pressed.emit()
	clock.advance(battle, ReactionBattleRules.WAIT_USEC)
	clock.advance(battle, ReactionBattleRules.MIN_ARMED_USEC)

	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = top
	tree.root.push_input(drag, true)
	tree.root.push_input(InputFixtures.touch(0, bottom), true)
	var echo := InputFixtures.key(KEY_L)
	echo.echo = true
	tree.root.push_input(echo, true)
	check.call("Reaction rejects a pre-round hold, drag and keyboard auto-repeat after green",
		battle.rules.state == ReactionState.GO)
	tree.root.push_input(InputFixtures.touch(0, bottom, false), true)

	clock.advance(battle, 123_000)
	tree.root.push_input(InputFixtures.touch(0, bottom), true)
	clock.advance(battle, 4_000)
	tree.root.push_input(InputFixtures.key(KEY_A), true)
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.pressed = true
	mouse.position = top
	mouse.device = InputEvent.DEVICE_ID_EMULATION
	tree.root.push_input(mouse, true)
	clock.advance(battle, 5_000)
	tree.root.push_input(InputFixtures.touch(1, top), true)
	tree.root.push_input(InputFixtures.touch(0, bottom, false), true)
	tree.root.push_input(InputFixtures.touch(1, top, false), true)
	clock.advance(battle, 2_000)
	check.call("Reaction independent touch indices draw with real callback stamps and ignore mixed duplicates",
		battle.rules.state == ReactionState.ROUND_RESULT
		and battle.rules.outcome == ReactionBattleRules.Outcome.DRAW
		and battle.rules.reaction_usec(Player.ONE) == 123_000
		and battle.rules.reaction_usec(Player.TWO) == 132_000)

	_button(tree, &"RoundAction").pressed.emit()
	await tree.process_frame
	await tree.process_frame
	top = _control(tree, &"Player2Zone").get_global_rect().get_center()
	tree.root.push_input(InputFixtures.touch(1, top), true)
	battle.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	clock.advance(battle, 16_000_000)
	battle.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	check.call("Reaction backgrounding clears owned contacts and cancels pending resolution",
		battle.rules.state == ReactionState.PAUSED and battle.rules.player_one_score == 0
		and battle.touch_router.owner_of(1) == Player.NONE
		and _button(tree, &"RoundAction").text == "Restart Round")

	for round_index in 3:
		_button(tree, &"RoundAction").pressed.emit()
		var early := InputFixtures.key(KEY_L)
		tree.root.push_input(early, true)
		early.pressed = false
		tree.root.push_input(early, true)
		clock.advance(battle, 11_000)
		check.call("Reaction advances through round %d with one false-start point" % (round_index + 1),
			battle.rules.player_one_score == round_index + 1)

	await tree.scene_changed
	check.call("Reaction match populates shared Results, including the last false-start explanation",
		tree.current_scene.scene_file_path == SceneRouter.RESULTS and AppState.result != null
		and AppState.result.winner == GameResult.Winner.PLAYER_ONE and AppState.result.detail.contains("tapped before green"))
	if not await _press(tree, &"PlayAgain", check):
		return
	battle = tree.current_scene as ReactionBattle
	if battle == null:
		check.call("Reaction replay opens the correct scene", false)
		return
	check.call("Reaction match replay resets all points and returns to Start",
		battle.rules.state == ReactionState.READY and battle.rules.player_one_score == 0
		and battle.rules.player_two_score == 0 and AppState.result == null)
	var old_id := battle.get_instance_id()
	check.call("Reaction uses no Timer nodes for round deadlines", battle.find_children("*", "Timer", true, false).is_empty())
	battle.clock = clock.read
	battle.set_process(false)
	_button(tree, &"RoundAction").pressed.emit()
	var pending_input := _control(tree, &"Player1Zone").get_global_rect().get_center()
	tree.root.push_input(InputFixtures.touch(0, pending_input), true)
	check.call("Reaction exit test starts with unresolved scoring",
		battle.rules.state == ReactionState.RESOLVING and battle.rules.player_two_score == 0)
	var old_router := battle.touch_router
	if SceneRouter.show_main_menu() == OK:
		await tree.scene_changed
		await tree.process_frame
		check.call("Exiting a running Reaction round frees the scene and clears its session",
			not is_instance_id_valid(old_id) and AppState.session == null
			and AppState.result == null and old_router.owner_of(0) == Player.NONE
			and tree.current_scene.scene_file_path == SceneRouter.MENU)
	else:
		check.call("Exit active Reaction round", false)


static func _tic_tac_toe_flow(tree: SceneTree, check: Callable) -> void:
	if not await _open(tree, &"tic_tac_toe", check):
		return
	var game := tree.current_scene as TicTacToe
	var session := AppState.session
	check.call("Tic Tac Toe opens with a square live board and first-turn indicator",
		game != null and game.rules.turn == Player.ONE and _square_board(tree))
	if game == null:
		return
	var first := _cell_center(tree, 0)
	var second := _cell_center(tree, 3)
	tree.root.push_input(InputFixtures.touch(0, first), true)
	tree.root.push_input(InputFixtures.touch(1, second), true)
	tree.root.push_input(InputFixtures.touch(0, first, false), true)
	tree.root.push_input(InputFixtures.touch(1, second, false), true)
	check.call("Tic Tac Toe simultaneous live touches place neither X nor O",
		game.rules.board.count(Player.NONE) == 9 and game.rules.turn == Player.ONE)

	_tap_cell(tree, 0)
	_tap_cell(tree, 3)
	check.call("Tic Tac Toe live input accepts only one move per processing cycle",
		game.rules.board[0] == Player.ONE and game.rules.board[3] == Player.NONE
		and game.rules.turn == Player.TWO)
	await tree.process_frame

	tree.root.push_input(InputFixtures.touch(1, second), true)
	game.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	game.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	tree.root.push_input(InputFixtures.touch(1, second, false), true)
	check.call("Tic Tac Toe foreground restoration keeps board and turn, with Resume required",
		_button(tree, &"Resume").visible and game.rules.board[0] == Player.ONE
		and game.rules.board[3] == Player.NONE and game.rules.turn == Player.TWO)
	_button(tree, &"Resume").pressed.emit()
	tree.root.push_input(InputFixtures.touch(1, second, false), true)
	check.call("Tic Tac Toe Resume discards a release that has no new down event",
		not _button(tree, &"Resume").visible and game.rules.board[3] == Player.NONE)

	await _play_cells(tree, [3, 1, 4, 2])
	await tree.scene_changed
	var result := AppState.result as TicTacToeResult
	check.call("Tic Tac Toe Results displays the winning board and records the X win once",
		tree.current_scene.scene_file_path == SceneRouter.RESULTS
		and _control(tree, &"FinalBoard") is TicTacToeBoard and result != null
		and result.winning_cells == PackedInt32Array([0, 1, 2]) and session.player_one_wins == 1)
	var result_board := _control(tree, &"FinalBoard") as TicTacToeBoard
	if result_board != null:
		var started := result_board.is_processing()
		result_board._process(TicTacToeBoard.LINE_DURATION * 0.5)
		var animated := result_board._line_progress > 0.0 and result_board._line_progress < 1.0
		result_board._process(TicTacToeBoard.LINE_DURATION)
		check.call("The winning line animates and stops processing at completion", started and animated
			and result_board._line_progress == 1.0 and not result_board.is_processing())
	if not await _press(tree, &"PlayAgain", check):
		return
	game = tree.current_scene as TicTacToe
	check.call("Tic Tac Toe replay starts O with an empty board and retains the same session",
		game != null and game.rules.turn == Player.TWO and game.rules.board.count(Player.NONE) == 9
		and AppState.session == session and AppState.result == null)
	await _layout(tree)
	await _play_cells(tree, [0, 3, 1, 4, 2])
	await tree.scene_changed
	check.call("Tic Tac Toe completed O replay updates only the O counter",
		session.player_one_wins == 1 and session.player_two_wins == 1 and session.draws == 0)
	if not await _press(tree, &"PlayAgain", check):
		return
	game = tree.current_scene as TicTacToe
	check.call("Repeated Tic Tac Toe replay alternates the starter back to X", game.rules.turn == Player.ONE)
	await _layout(tree)
	await _play_cells(tree, [0, 1, 2, 4, 3, 5, 7, 6, 8])
	await tree.scene_changed
	check.call("Tic Tac Toe Results records the draw and retains both wins",
		AppState.result.winner == GameResult.Winner.DRAW
		and session.player_one_wins == 1 and session.player_two_wins == 1 and session.draws == 1)
	if not await _press(tree, &"ResetMatch", check):
		return
	game = tree.current_scene as TicTacToe
	check.call("Tic Tac Toe Reset Match clears all counters and resets the starter",
		game.rules.turn == Player.ONE and game.rules.board.count(Player.NONE) == 9
		and AppState.session != session and AppState.session.player_one_wins == 0
		and AppState.session.player_two_wins == 0 and AppState.session.draws == 0)
	if not await _press(tree, &"MainMenu", check):
		return
	if not await _open(tree, &"tic_tac_toe", check):
		return
	game = tree.current_scene as TicTacToe
	check.call("Tic Tac Toe returning through the menu creates a fresh local session",
		game.rules.turn == Player.ONE and AppState.session != session)
	await _press(tree, &"MainMenu", check)


static func _buffered_drag_regression(tree: SceneTree, check: Callable) -> void:
	var previous_accumulation := Input.use_accumulated_input
	if not await _open(tree, &"tic_tac_toe", check):
		return
	var game := tree.current_scene as TicTacToe
	var to_window := tree.root.get_final_transform()
	var start := to_window * _cell_center(tree, 0)
	var end := to_window * _cell_center(tree, 3)
	Input.parse_input_event(InputFixtures.touch(15, start))
	Input.parse_input_event(_drag_event(15, end, end - start))
	Input.parse_input_event(_drag_event(15, start, start - end))
	Input.parse_input_event(InputFixtures.touch(15, start, false))
	Input.flush_buffered_events()
	check.call("Tic Tac Toe rejects an out-and-back drag through Godot's input queue",
		game.rules.board.count(Player.NONE) == 9 and game.rules.turn == Player.ONE)
	await tree.process_frame
	Input.parse_input_event(InputFixtures.touch(15, end))
	Input.parse_input_event(InputFixtures.touch(15, end, false))
	Input.flush_buffered_events()
	check.call("The same input pipeline accepts a subsequent clean tap",
		game.rules.board[3] == Player.ONE and game.rules.board.count(Player.NONE) == 8)
	await _press(tree, &"MainMenu", check)
	check.call("Leaving Tic Tac Toe restores the previous Godot input accumulation setting",
		Input.use_accumulated_input == previous_accumulation)


static func _drag_event(index: int, position: Vector2, relative: Vector2) -> InputEventScreenDrag:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = position
	event.relative = relative
	event.screen_relative = relative
	return event


static func _navigation_stress(tree: SceneTree, check: Callable) -> void:
	for id: StringName in [&"tap_battle", &"reaction_battle", &"tic_tac_toe"]:
		var stable := true
		for iteration in 5:
			if not await _open(tree, id, check):
				return
			var completed_id := tree.current_scene.get_instance_id()
			await _complete_current_game(tree)
			await _layout(tree)
			if tree.current_scene.scene_file_path != SceneRouter.RESULTS or AppState.result == null:
				stable = false
				break

			var replay := _button(tree, &"PlayAgain")
			if replay == null:
				stable = false
				break
			var result_id := tree.current_scene.get_instance_id()
			var single_connection := replay.pressed.get_connections().size() == 1
			replay.pressed.emit()
			var chosen_session := AppState.session
			replay.pressed.emit()
			if tree.current_scene != null or chosen_session == null:
				stable = false
				break
			await _layout(tree)
			stable = stable and single_connection and AppState.session == chosen_session 				and AppState.session.game_id == id and AppState.result == null 				and tree.current_scene.scene_file_path == AppState.registry.find(id).scene_path 				and not is_instance_id_valid(completed_id) and not is_instance_id_valid(result_id) 				and tree.current_scene.find_children("*", "Timer", true, false).is_empty()

			var replay_id := tree.current_scene.get_instance_id()
			if not await _press(tree, &"MainMenu", check):
				return
			await _layout(tree)
			stable = stable and not is_instance_id_valid(replay_id) 				and AppState.session == null and AppState.result == null
		check.call("Five %s menu-to-result cycles tolerate double replay and clean up old scenes" % id, stable)


static func _complete_current_game(tree: SceneTree) -> void:
	var game := tree.current_scene
	if game is TapBattle:
		game.set_process(false)
		_button(tree, &"Start").pressed.emit()
		game._advance_round(13.0)
	elif game is ReactionBattle:
		var clock := FakeClock.new()
		game.clock = clock.read
		game.set_process(false)
		for point in 3:
			_button(tree, &"RoundAction").pressed.emit()
			var early := InputFixtures.key(KEY_A)
			tree.root.push_input(early, true)
			early.pressed = false
			tree.root.push_input(early, true)
			clock.advance(game, ReactionBattleRules.DRAW_USEC + 1)
	elif game is TicTacToe:
		await _play_cells(tree, [0, 3, 1, 4, 2])


static func _play_cells(tree: SceneTree, cells: Array[int]) -> void:
	for cell in cells:
		await tree.process_frame
		_tap_cell(tree, cell)


static func _tap_cell(tree: SceneTree, cell: int) -> void:
	var point := _cell_center(tree, cell)
	tree.root.push_input(InputFixtures.touch(0, point), true)
	tree.root.push_input(InputFixtures.touch(0, point, false), true)


static func _cell_center(tree: SceneTree, cell: int) -> Vector2:
	var board := _control(tree, &"Board") as TicTacToeBoard
	return board.get_global_transform_with_canvas() * board.cell_rect(cell).get_center()


static func _square_board(tree: SceneTree) -> bool:
	var board := _control(tree, &"Board") as TicTacToeBoard
	var shape := board.square()
	return shape.size.x > 0.0 and is_equal_approx(shape.size.x, shape.size.y)


static func _control(tree: SceneTree, name: StringName) -> Control:
	return tree.current_scene.find_child(name, true, false) as Control


static func _button(tree: SceneTree, name: StringName) -> Button:
	return _control(tree, name) as Button


static func _press(tree: SceneTree, name: StringName, check: Callable) -> bool:
	var button := _button(tree, name)
	if button == null or not button.is_visible_in_tree() or button.disabled:
		check.call("%s is available for scene navigation" % name, false)
		return false
	button.pressed.emit()
	if tree.current_scene != null:
		check.call("%s starts the scene transition" % name, false)
		return false
	await tree.scene_changed
	return true


static func _open(tree: SceneTree, game_id: StringName, check: Callable) -> bool:
	if tree.current_scene.scene_file_path != SceneRouter.MENU:
		if SceneRouter.show_main_menu() != OK:
			check.call("Return to menu before launching %s" % game_id, false)
			return false
		await tree.scene_changed
	if not await _press(tree, game_id, check) or not await _press(tree, &"LocalTwoPlayer", check):
		return false
	await _layout(tree)
	return true


static func _layout(tree: SceneTree) -> void:
	await tree.process_frame
	await tree.process_frame


class FakeClock extends RefCounted:
	var now := 100_000_000

	func read() -> int:
		return now

	func advance(scene: ReactionBattle, usec: int) -> void:
		now += usec
		scene._process(0.0)
