extends RefCounted

const C := preload("res://games/air_hockey/air_hockey_config.gd")
const HOCKEY := "res://games/air_hockey/air_hockey.tscn"
const State := AirHockeyRules.State
const Player := GameSession.Player
const Fixtures := preload("res://tests/unit/touch_tests.gd")


static func run(tree: SceneTree, check: Callable) -> void:
	if tree.current_scene.scene_file_path != SceneRouter.MENU:
		if SceneRouter.show_main_menu() != OK:
			check.call("Hockey test opens Main Menu", false)
			return
		await tree.scene_changed
	var input_before := Input.use_accumulated_input
	var connections := tree.root.size_changed.get_connections().size()
	var orphans := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	var game := await _open(tree)
	check.call("Hockey card and local mode route to the correct ready scene", game != null)
	if game == null:
		return
	check.call("Hockey enables uncoalesced motion while in its scene",
		not Input.use_accumulated_input and game.rules.state == State.READY)
	var rink := tree.current_scene.find_child("Rink", true, false) as HockeyArena
	var transform := rink.rink_transform()
	check.call("Hockey goal graphics contain the complete scored puck and preserve circular scaling",
		C.GOAL_DEPTH >= 2.0 * C.PUCK_RADIUS
		and is_equal_approx(transform.x.length(), transform.y.length()))
	await _input_and_pause(tree, game, check)

	_background_before_goal(tree, game, check)
	check.call("Hockey real top crossing awards Player 1 and shows goal feedback",
		game.rules.state == State.GOAL_SCORED and game.rules.player_one_score == 1
		and game.rules.player_two_score == 0)
	var goal_hold := game.rules.remaining
	_button(tree, &"Pause").pressed.emit()
	game._physics_process(1.0)
	_button(tree, &"RoundAction").pressed.emit()
	check.call("Hockey pause during goal feedback preserves hold and score",
		game.rules.state == State.GOAL_SCORED and game.rules.remaining == goal_hold
		and game.rules.player_one_score == 1)
	game.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	game._physics_process(1.0)
	game.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	check.call("Hockey backgrounding during goal feedback freezes the hold and rejects scoring",
		game.rules.state == State.PAUSED and game.rules.remaining == goal_hold
		and game.rules.player_one_score == 1 and not game.rules.score(Player.TWO))
	_button(tree, &"RoundAction").pressed.emit()
	_advance(game, State.GOAL_SCORED)
	check.call("Hockey completed goal resets both paddles and puck before the next serve",
		game.rules.state == State.COUNTDOWN and game.rules.remaining == C.NEXT_COUNTDOWN
		and game.physics.one == C.ONE_START and game.physics.two == C.TWO_START
		and game.physics.puck == C.CENTER and game.physics.velocity == Vector2.ZERO)
	_advance(game, State.COUNTDOWN)
	_shoot_goal(game, Player.TWO)
	check.call("Hockey real bottom crossing awards Player 2", game.rules.player_two_score == 1)

	_advance(game, State.GOAL_SCORED)
	_advance(game, State.COUNTDOWN)
	game.physics.puck = game.physics.one
	game._step()
	check.call("Hockey scene resets an invalid overlap with neutral countdown and no score",
		game.rules.state == State.COUNTDOWN and game.rules.countdown == AirHockeyRules.Countdown.RECOVERY
		and game.physics.puck == C.CENTER and game.rules.player_one_score == 1 and game.rules.player_two_score == 1)
	_advance(game, State.COUNTDOWN)
	check.call("Hockey scene launches recovery horizontally",
		game.rules.state == State.PLAYING and game.physics.velocity.y == 0.0)

	for match_number in 3:
		for attempt in C.GOALS_TO_WIN:
			if game.rules.state != State.PLAYING:
				break
			_shoot_goal(game, Player.ONE)
			_advance(game, State.GOAL_SCORED)
			_advance(game, State.COUNTDOWN)
		await _layout(tree)
		check.call("Hockey match %d opens shared Results at five goals" % (match_number + 1),
			tree.current_scene.scene_file_path == SceneRouter.RESULTS and AppState.result != null
			and AppState.result.player_one_score == C.GOALS_TO_WIN
			and AppState.result.player_two_score == (1 if match_number == 0 else 0)
			and AppState.result.winner == GameResult.Winner.PLAYER_ONE)
		if tree.current_scene.scene_file_path != SceneRouter.RESULTS:
			return
		var replay := _button(tree, &"PlayAgain")
		replay.pressed.emit()
		var fresh := AppState.session
		replay.pressed.emit()
		await _layout(tree)
		game = tree.current_scene as AirHockey
		check.call("Hockey replay %d restores the entire ready match and accepts one replay request" % (match_number + 1),
			game != null and AppState.session == fresh and AppState.result == null
			and game.rules.state == State.READY and game.rules.serve_toward == Player.NONE
			and game.rules.remaining == 0.0 and game.rules.player_one_score == 0 and game.rules.player_two_score == 0
			and game.physics.one == C.ONE_START and game.physics.two == C.TWO_START
			and game.physics.puck == C.CENTER and game.physics.velocity == Vector2.ZERO
			and game.physics.goal == Player.NONE and game.controls.router.controller_of(0) == Player.NONE)
		if game == null:
			return
		game.set_physics_process(false)
		if match_number < 2:
			_button(tree, &"RoundAction").pressed.emit()
			_advance(game, State.COUNTDOWN)

	_button(tree, &"RoundAction").pressed.emit()
	var id := game.get_instance_id()
	var controller := game.controls
	var contact := _rink_point(tree, C.ONE_START)
	tree.root.push_input(Fixtures.touch(14, contact), true)
	check.call("Hockey leaving countdown test starts with a tracked non-controlling touch",
		game.rules.state == State.COUNTDOWN and controller.router.owner_of(14) == Player.ONE
		and controller.router.controller_of(14) == Player.NONE)
	if not await _exit_to_menu(tree):
		check.call("Hockey can leave during countdown", false)
		return
	check.call("Hockey exits countdown without stale touches or scene nodes",
		not is_instance_id_valid(id) and controller.router.owner_of(14) == Player.NONE)
	check.call("Hockey restores the previous global input setting after exit",
		Input.use_accumulated_input == input_before)

	# A scene must restore either initial global input mode.
	Input.use_accumulated_input = false
	game = await _open(tree)
	if game != null:
		_button(tree, &"RoundAction").pressed.emit()
		_advance(game, State.COUNTDOWN)
		_shoot_goal(game, Player.TWO)
		id = game.get_instance_id()
		var resolving := game.rules.state == State.GOAL_SCORED
		var returned := await _exit_to_menu(tree)
		check.call("Hockey exits goal resolution without late results or orphan nodes",
			resolving and returned and not is_instance_id_valid(id) and AppState.result == null
			and AppState.session == null and not Input.use_accumulated_input)
	else:
		check.call("Hockey can reopen for the goal-resolution exit check", false)
	Input.use_accumulated_input = input_before
	await _scheduled_collision_and_exit(tree, check)
	await tree.process_frame
	check.call("Repeated Hockey navigation restores resize connections and leaves no orphan nodes",
		tree.root.size_changed.get_connections().size() == connections
		and Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT) <= orphans)


static func _input_and_pause(tree: SceneTree, game: AirHockey, check: Callable) -> void:
	_button(tree, &"RoundAction").pressed.emit()
	var initial_time := game.rules.remaining
	game.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	game._physics_process(0.5)
	check.call("Hockey backgrounding during the initial serve freezes its timer",
		game.rules.state == State.PAUSED and game.rules.remaining == initial_time)
	game.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	_button(tree, &"RoundAction").pressed.emit()
	var start_one := _rink_point(tree, C.ONE_START)
	var start_two := _rink_point(tree, C.TWO_START)
	tree.root.push_input(Fixtures.touch(0, start_one), true)
	_advance(game, State.COUNTDOWN)
	tree.root.push_input(Fixtures.touch(0, start_one), true)
	check.call("Hockey scene blocks input held from countdown",
		game.rules.state == State.PLAYING and game.controls.router.controller_of(0) == Player.NONE)
	tree.root.push_input(Fixtures.touch(0, start_one, false), true)
	tree.root.push_input(Fixtures.touch(0, start_one), true)
	tree.root.push_input(Fixtures.touch(1, start_two), true)
	_drag(tree, 0, _rink_point(tree, Vector2(560, 690)))
	_drag(tree, 1, _rink_point(tree, Vector2(100, 310)))
	for tick in 5:
		game._step()
	check.call("Hockey scene maps simultaneous viewport drags into moving physical paddles",
		game.physics.one.x > C.ONE_START.x and game.physics.two.x < C.TWO_START.x
		and game.controls.router.controller_of(0) == Player.ONE
		and game.controls.router.controller_of(1) == Player.TWO)
	var held_one := game.physics.one
	var held_two := game.physics.two
	var puck := game.physics.puck
	var velocity := game.physics.velocity
	game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	game._physics_process(0.25)
	game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	check.call("Hockey focus interruption freezes the entire pose and clears both touches",
		game.rules.state == State.PAUSED and game.physics.puck == puck and game.physics.velocity == velocity
		and game.physics.one == held_one and game.physics.two == held_two
		and not game.controls.controlled(Player.ONE) and not game.controls.controlled(Player.TWO))
	_button(tree, &"RoundAction").pressed.emit()
	_drag(tree, 0, start_two)
	_advance(game, State.COUNTDOWN)
	check.call("Hockey resume preserves puck state through countdown and ignores stale drag",
		game.rules.state == State.PLAYING and game.physics.puck == puck and game.physics.velocity == velocity
		and game.physics.one == held_one and game.physics.two == held_two
		and not game.controls.controlled(Player.ONE))


static func _background_before_goal(tree: SceneTree, game: AirHockey, check: Callable) -> void:
	game.physics.puck = Vector2(C.CENTER.x, -18.0)
	game.physics.velocity = Vector2(0, -C.MAX_PUCK_SPEED)
	game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	game.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	_button(tree, &"RoundAction").pressed.emit()
	game.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	_button(tree, &"RoundAction").pressed.emit()
	for tick in 12:
		game._physics_process(0.1)
	var held := game.rules.state == State.PAUSED and game.rules.player_one_score == 0 		and game.physics.puck == Vector2(C.CENTER.x, -18.0)
	check.call("Hockey queued Resume cannot advance a high-speed goal while suspended or unfocused", held)
	game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	if game.rules.state == State.PAUSED:
		_button(tree, &"RoundAction").pressed.emit()
		_advance(game, State.COUNTDOWN)
		game._physics_process(C.STEP)


static func _scheduled_collision_and_exit(tree: SceneTree, check: Callable) -> void:
	var original_input_mode := Input.use_accumulated_input
	var original_tick_rate := Engine.physics_ticks_per_second
	var game := await _open(tree)
	if game == null:
		check.call("Hockey reopens for scheduled collision", false)
		return
	_button(tree, &"RoundAction").pressed.emit()
	_advance(game, State.COUNTDOWN)
	var pending := Vector2(C.PUCK_RADIUS + 4.0, C.CENTER.y)
	game.physics.puck = pending
	game.physics.velocity = Vector2.LEFT * C.MAX_PUCK_SPEED
	game.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	game.set_physics_process(true)
	for tick in 3:
		await tree.physics_frame
	check.call("Godot physics ticks cannot advance a paused, imminent high-speed rail impact",
		game.physics.puck == pending and game.physics.velocity == Vector2.LEFT * C.MAX_PUCK_SPEED
		and game.rules.player_one_score == 0 and game.rules.player_two_score == 0)

	game.set_physics_process(false)
	game.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	_button(tree, &"RoundAction").pressed.emit()
	_advance(game, State.COUNTDOWN)
	game.set_physics_process(true)
	for tick in 3:
		await tree.physics_frame
	check.call("Godot's live physics callback resumes and resolves the pending rail impact",
		game.rules.state == State.PLAYING and game.physics.velocity.x > 0.0
		and game.physics.is_valid_pose() and Engine.physics_ticks_per_second == original_tick_rate)

	tree.root.push_input(Fixtures.touch(8, _rink_point(tree, game.physics.one)), true)
	var controls := game.controls
	var id := game.get_instance_id()
	var held := controls.router.controller_of(8) == Player.ONE
	var exited := await _exit_to_menu(tree)
	check.call("Hockey active exit clears ownership, frees the rink and restores global input mode",
		held and exited and not is_instance_id_valid(id) and controls.router.owner_of(8) == Player.NONE
		and Input.use_accumulated_input == original_input_mode and AppState.session == null)

	if SceneRouter.show_modes(&"tic_tac_toe") != OK:
		check.call("Tic Tac Toe can open after Air Hockey", false)
		return
	await _layout(tree)
	_button(tree, &"LocalTwoPlayer").pressed.emit()
	await _layout(tree)
	var tic_ready := tree.current_scene is TicTacToe and not Input.use_accumulated_input
	var tic_exit := await _exit_to_menu(tree)
	check.call("Tic Tac Toe retains its own input setting and restores it after Air Hockey",
		tic_ready and tic_exit and Input.use_accumulated_input == original_input_mode)


static func _open(tree: SceneTree) -> AirHockey:
	var card := _button(tree, &"air_hockey")
	if card == null or card.disabled:
		return null
	card.pressed.emit()
	await _layout(tree)
	if tree.current_scene.scene_file_path != SceneRouter.MODES:
		return null
	_button(tree, &"LocalTwoPlayer").pressed.emit()
	await _layout(tree)
	if tree.current_scene.scene_file_path != HOCKEY:
		return null
	var game := tree.current_scene as AirHockey
	if game != null:
		game.set_physics_process(false)
	return game


static func _exit_to_menu(tree: SceneTree) -> bool:
	if SceneRouter.show_main_menu() != OK:
		return false
	await _layout(tree)
	return tree.current_scene.scene_file_path == SceneRouter.MENU


static func _layout(tree: SceneTree) -> void:
	await tree.process_frame
	await tree.process_frame


static func _advance(game: AirHockey, state: AirHockeyRules.State) -> void:
	for tick in 420:
		if game.rules.state != state:
			break
		game._step()


static func _shoot_goal(game: AirHockey, player: GameSession.Player) -> void:
	var top := player == Player.ONE
	game.physics.puck = Vector2(C.CENTER.x, -18.0 if top else C.SIZE.y + 18.0)
	game.physics.velocity = Vector2(0, -C.MAX_PUCK_SPEED if top else C.MAX_PUCK_SPEED)
	game._step()


static func _rink_point(tree: SceneTree, point: Vector2) -> Vector2:
	var rink := tree.current_scene.find_child("Rink", true, false) as HockeyArena
	return rink.get_global_transform_with_canvas() * rink.rink_transform() * point


static func _drag(tree: SceneTree, index: int, point: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = point
	tree.root.push_input(event, true)


static func _button(tree: SceneTree, name: StringName) -> Button:
	return tree.current_scene.find_child(String(name), true, false) as Button
