extends RefCounted

const CAPTURE_ENV := "FAMILY_TOURNAMENT_CAPTURE_DIR"
const SAVE := "user://tournament-scene-test.json"
const GRAND := ["tap_battle", "reaction_battle", "tic_tac_toe",
	"air_hockey", "sumo_battle", "fishing_battle"]
const QUICK := ["tap_battle", "tic_tac_toe", "fishing_battle"]
const R := preload("res://games/reaction_battle/reaction_battle_rules.gd")
const H := preload("res://games/air_hockey/air_hockey_config.gd")
const S := preload("res://games/sumo_battle/sumo_config.gd")
const F := preload("res://games/fishing_battle/fishing_config.gd")


class TestClock extends RefCounted:
	var now := 1_000_000

	func read() -> int:
		return now


static func run(tree: SceneTree, check: Callable) -> void:
	var previous_save := TournamentManager.save_path
	TournamentManager.save_path = SAVE
	TournamentManager.abandon()
	DirAccess.remove_absolute(SAVE + ".tmp")
	var capture := OS.get_environment(CAPTURE_ENV)
	if DisplayServer.get_name() == "headless":
		capture = ""
	var original_size := tree.root.size
	if not capture.is_empty():
		DirAccess.make_dir_recursive_absolute(capture)
		tree.root.size = Vector2i(375, 700)
	await _menu(tree)
	var accumulation := Input.use_accumulated_input
	var resize_count := tree.root.size_changed.get_connections().size()
	var orphans := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	await _capture(tree, capture, "01-home-narrow")
	await _setup(tree, capture, check)
	await _grand_live(tree, capture, check)
	await _review_boundaries(tree, check)
	await _solo_and_family(tree, capture, check)
	await _joint_and_exit(tree, capture, check)
	TournamentManager.abandon()
	TournamentManager.save_path = previous_save
	TournamentManager.load_progress()
	tree.root.size = original_size
	await _menu(tree)
	check.call("Repeated cup navigation restores input accumulation, resize connections, and orphan count",
		Input.use_accumulated_input == accumulation and AppState.session == null
		and tree.root.size_changed.get_connections().size() == resize_count
		and Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT) == orphans)


static func _setup(tree: SceneTree, capture: String, check: Callable) -> void:
	_press(tree, "OpenTournament")
	await _settle(tree)
	check.call("Home opens cup setup with Quick Cup selected and accessible",
		_button(tree, "CupLength0").text.begins_with("✓") and _button(tree, "CupLength0").button_pressed)
	await _capture(tree, capture, "02-setup-narrow")
	_press(tree, "CupLength2")
	await _settle(tree)
	_press(tree, "GameplayMode2")
	await _settle(tree)
	_press(tree, "WhoGetsHelp1")
	await _settle(tree)
	_press(tree, "Assistance2")
	await _settle(tree)
	if not capture.is_empty():
		tree.root.size = Vector2i(768, 1024)
	await _capture(tree, capture, "03-family-setup-tablet")
	_press(tree, "PreviewGames")
	await _settle(tree)
	await _capture(tree, capture, "04-sequence-preview-tablet")
	_press(tree, "Reshuffle")
	check.call("Preview can reshuffle without creating persisted progress", TournamentManager.active == null)
	_press(tree, "StartTournament")
	await _settle(tree)
	check.call("Starting from the preview immediately launches its first game with selected Family settings",
		AppState.session != null and AppState.session.is_tournament() and AppState.session.family != null
		and AppState.session.family.assisted_player == 2 and AppState.session.family.level == 2
		and TournamentManager.active.games().size() == 6)
	TournamentManager.abandon()
	if not capture.is_empty():
		tree.root.size = Vector2i(430, 845)
	await _menu(tree)


static func _grand_live(tree: SceneTree, capture: String, check: Callable) -> void:
	var config := TournamentConfig.new(TournamentConfig.Cup.GRAND, GameMode.Kind.LOCAL_TWO_PLAYER)
	TournamentManager.start(config, PackedStringArray(GRAND))
	SceneRouter.open_tournament()
	await _settle(tree)
	for index in GRAND.size():
		var next := _button(tree, "NextGame")
		next.pressed.emit()
		var origin := AppState.session
		next.pressed.emit()
		await _settle(tree)
		var game := tree.current_scene as SafeScreen
		var id := StringName(GRAND[index])
		check.call("%s launches as a normal scene and rapid Next Game launches just one slot" % id,
			game != null and game.session == origin and origin.game_id == id and origin.family == null
			and origin.difficulty == AiDifficulty.Level.NONE and TournamentManager.active.index() == index)
		if index == 0:
			await _capture(tree, capture, "05-two-player-match")
			DirAccess.make_dir_absolute(SAVE + ".tmp")
		await _finish_live(tree, id, check)
		await _settle(tree)
		if index == 0:
			var retry := _button(tree, "ViewTournament")
			check.call("A live result whose write fails stays visible with Retry and cannot advance",
				retry != null and retry.text == "Retry Saving Result" and TournamentManager.result_pending()
				and TournamentManager.active.index() == 0 and SceneRouter.launch_tournament_game() == ERR_UNAVAILABLE
				and _button(tree, "PlayAgain") == null and SceneRouter.play_again() == ERR_UNAVAILABLE
				and SceneRouter.show_results(GameResult.new(0, 0), origin) == ERR_UNAVAILABLE)
			DirAccess.remove_absolute(SAVE + ".tmp")
			_press(tree, "ViewTournament")
			await _settle(tree)
			check.call("Retrying the live result commits it and opens standings once",
				TournamentManager.active.index() == 1 and SceneRouter.cup_page == SceneRouter.CupPage.STANDINGS)
			await _capture(tree, capture, "06-standings-next-game")
			continue
		check.call("%s production scene completes one result and disables standalone replay" % id,
			tree.current_scene.scene_file_path == SceneRouter.RESULTS and TournamentManager.active.index() == index + 1
			and _button(tree, "PlayAgain") == null and SceneRouter.play_again() == ERR_UNAVAILABLE
			and SceneRouter.show_results(GameResult.new(0, 0), origin) == ERR_UNAVAILABLE)
		var continue_button := _button(tree, "ViewTournament")
		continue_button.pressed.emit()
		continue_button.pressed.emit()
		await _settle(tree)
	await _capture(tree, capture, "07-championship")
	var completed := TournamentManager.active
	check.call("Grand Cup reaches championship only after all six production scene results",
		SceneRouter.cup_page == SceneRouter.CupPage.FINAL and completed.index() == 6)
	_press(tree, "ReplayCup")
	await _settle(tree)
	check.call("Championship replay uses the identical sequence and config with a fresh empty cup ID",
		TournamentManager.active.id != completed.id and TournamentManager.active.games() == completed.games()
		and TournamentManager.active.config.encode() == completed.config.encode()
		and TournamentManager.active.index() == 0 and TournamentManager.active.points() == Vector2i.ZERO)
	var attempt := TournamentManager.active.attempt
	_press(tree, "NextGame")
	await _settle(tree)
	_press(tree, "MainMenu")
	await _settle(tree)
	var popup := _dialog(tree)
	await _capture(tree, capture, "08-leave-cup-confirmation")
	popup._confirm()
	await _settle(tree)
	await _capture(tree, capture, "09-resume-entry")
	_press(tree, "OpenTournament")
	await _settle(tree)
	check.call("Save and Exit reopens the interrupted slot and communicates that the match restarts",
		_button(tree, "NextGame").text == "Restart Current Game" and TournamentManager.active.attempt == attempt + 1)
	_press(tree, "NextGame")
	await _settle(tree)
	await _capture(tree, capture, "10-restarted-game")
	check.call("Restarted match is empty and uses another attempt for the original game",
		AppState.session.game_id == &"tap_battle" and AppState.session.tournament_attempt == attempt + 2
		and TournamentManager.active.index() == 0 and TournamentManager.active.points() == Vector2i.ZERO)
	TournamentManager.abandon()
	await _menu(tree)


static func _review_boundaries(tree: SceneTree, check: Callable) -> void:
	var config := TournamentConfig.new(TournamentConfig.Cup.QUICK, GameMode.Kind.LOCAL_TWO_PLAYER)
	TournamentManager.start(config, PackedStringArray(QUICK))
	SceneRouter.open_tournament()
	await _settle(tree)
	var exit := _button(tree, "ExitTournament")
	exit.grab_focus()
	_press(tree, "ExitTournament")
	var dialog := _dialog(tree)
	check.call("Exit confirmation blocks queued Next Game actions from the standings",
		SceneRouter.launch_tournament_game() == ERR_UNAVAILABLE and TournamentManager.active.attempt == 0)
	dialog._dismiss()
	check.call("Dismissing the exit confirmation restores keyboard focus to the opener",
		tree.root.gui_get_focus_owner() == exit)
	_press(tree, "NextGame")
	await _settle(tree)
	var tap := tree.current_scene as TapBattle
	check.call("A live tournament game rejects standalone routes and direct standings bypass",
		SceneRouter.show_modes(&"tic_tac_toe") == ERR_UNAVAILABLE
		and SceneRouter.start_game(GameMode.Kind.LOCAL_TWO_PLAYER) == ERR_UNAVAILABLE
		and SceneRouter.show_settings() == ERR_UNAVAILABLE
		and SceneRouter.show_tournament(SceneRouter.CupPage.STANDINGS) == ERR_UNAVAILABLE
		and tree.current_scene == tap)
	_press(tree, "MainMenu")
	var leave := _dialog(tree)
	leave._end()
	leave._end()
	var confirmations := tree.current_scene.get_children().filter(func(node: Node) -> bool:
		return node is TournamentDialog and node.visible)
	check.call("A duplicate destructive action opens just one confirmation", confirmations.size() == 1)
	# Queue the same completion path used by Tap, then detach the scene through abandonment.
	var abandoned_game := AppState.session
	tap._show_results.call_deferred(GameResult.new(3, 0))
	_dialog(tree)._confirm()
	await _settle(tree)
	check.call("Abandoning before a queued completion detaches the caller and awards zero points",
		TournamentManager.active == null and not FileAccess.file_exists(SAVE)
		and AppState.result == null and tree.current_scene.scene_file_path == SceneRouter.MENU)

	TournamentManager.start(config, PackedStringArray(QUICK))
	for index in 2:
		var origin := TournamentManager.launch()
		TournamentManager.accept(origin, GameResult.new(0, 0))
	SceneRouter.open_tournament()
	await _settle(tree)
	_press(tree, "NextGame")
	await _settle(tree)
	var fishing := tree.current_scene
	check.call("The abandoned game can't submit to a fresh cup",
		SceneRouter.show_results(GameResult.new(2, 0), abandoned_game) == ERR_UNAVAILABLE
		and TournamentManager.active.index() == 2)
	DirAccess.make_dir_absolute(SAVE + ".tmp")
	await _finish_live(tree, &"fishing_battle", check)
	await _settle(tree)
	check.call("Failed final-result write blocks direct menu exit and leaves final slot uncommitted",
		SceneRouter.show_main_menu() == ERR_UNAVAILABLE and TournamentManager.result_pending()
		and _button(tree, "ViewTournament").text == "Retry Saving Result" and fishing != tree.current_scene)
	DirAccess.remove_absolute(SAVE + ".tmp")
	tree.root.propagate_notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	tree.root.propagate_notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	check.call("Background retry commits a final score once and refreshes the championship action",
		not TournamentManager.result_pending() and TournamentManager.active.index() == 3
		and not _button(tree, "ExitTournament").visible
		and _button(tree, "ViewTournament").text == "View Championship")
	TournamentManager.abandon()
	await _menu(tree)


static func _solo_and_family(tree: SceneTree, capture: String, check: Callable) -> void:
	var solo := TournamentConfig.new(TournamentConfig.Cup.QUICK, GameMode.Kind.SINGLE_PLAYER, AiDifficulty.Level.HARD)
	var family := TournamentConfig.new(TournamentConfig.Cup.QUICK, GameMode.Kind.FAMILY, -1, 2, 2)
	for config in [solo, family]:
		TournamentManager.start(config, PackedStringArray(QUICK))
		SceneRouter.open_tournament()
		await _settle(tree)
		_press(tree, "NextGame")
		await _settle(tree)
		var tap := tree.current_scene as TapBattle
		if config == solo:
			check.call("Single-player tournament launches the existing Hard Computer controller",
				tap.cpu != null and tap.session.difficulty == AiDifficulty.Level.HARD
				and tap.session.player_name(2) == "Computer" and tap.session.family == null)
			await _capture(tree, capture, "11-single-player-match")
		else:
			check.call("Family tournament launches with the selected profile and no Computer",
				tap.cpu == null and tap.session.family.assisted_player == 2 and tap.session.family.level == 2
				and tap.session.difficulty == AiDifficulty.Level.NONE)
			await _capture(tree, capture, "12-family-match")
		TournamentManager.abandon()
		await _menu(tree)
		_press(tree, "tap_battle")
		await _settle(tree)
		SceneRouter.start_game(GameMode.Kind.LOCAL_TWO_PLAYER)
		await _settle(tree)
		check.call("Leaving %s cup does not leak context, assistance or difficulty into standalone play" % config.description(),
			not AppState.session.is_tournament() and AppState.session.family == null
			and AppState.session.difficulty == AiDifficulty.Level.NONE)
		await _menu(tree)


static func _joint_and_exit(tree: SceneTree, capture: String, check: Callable) -> void:
	var config := TournamentConfig.new(TournamentConfig.Cup.QUICK, GameMode.Kind.LOCAL_TWO_PLAYER)
	TournamentManager.start(config, PackedStringArray(QUICK))
	for index in QUICK.size():
		var origin := TournamentManager.launch()
		TournamentManager.accept(origin, GameResult.new(0, 0))
	SceneRouter.open_tournament()
	await _settle(tree)
	await _capture(tree, capture, "13-joint-champions")
	_press(tree, "NewTournament")
	await _settle(tree)
	check.call("New Tournament returns to setup without changing the completed cup until Start",
		SceneRouter.cup_page == SceneRouter.CupPage.SETUP and TournamentManager.active.headline() == "Joint Champions!")
	TournamentManager.start(config, PackedStringArray(QUICK))
	SceneRouter.open_tournament()
	await _settle(tree)
	_press(tree, "ExitTournament")
	await _settle(tree)
	_dialog(tree)._end()
	await _settle(tree)
	check.call("Ending a cup requires a second confirmation and leaves progress intact until confirmed",
		TournamentManager.has_unfinished() and _dialog(tree).title == "End this tournament?")
	_dialog(tree)._confirm()
	await _settle(tree)
	check.call("Confirmed abandonment on standings returns to home and removes the resume action",
		tree.current_scene.scene_file_path == SceneRouter.MENU and not TournamentManager.has_unfinished()
		and _button(tree, "OpenTournament").accessibility_name == "Tournament")


static func _finish_live(tree: SceneTree, id: StringName, check: Callable) -> void:
	var game := tree.current_scene
	var before := TournamentManager.active.index()
	var clock := TestClock.new()
	match id:
		&"tap_battle":
			game.set_process(false)
			game.clock = clock.read
			_press(tree, "Start")
			game._advance_round(3.0)
			tree.root.propagate_notification(Node.NOTIFICATION_APPLICATION_PAUSED)
			game._advance_round(10.0)
			check.call("Tournament suspension uses the game pause and commits no hidden score",
				game.rules.state == TapBattleRules.State.PAUSED and TournamentManager.active.index() == before)
			tree.root.propagate_notification(Node.NOTIFICATION_APPLICATION_RESUMED)
			_press(tree, "Resume")
			game._advance_round(10.0)
		&"reaction_battle":
			game.set_process(false)
			game.clock = clock.read
			game.draw_ready_delay = func() -> int: return R.MIN_ARMED_USEC
			for round_index in R.WIN_POINTS:
				_press(tree, "RoundAction")
				clock.now += R.WAIT_USEC
				game._process(0.0)
				clock.now += R.MIN_ARMED_USEC
				game._process(0.0)
				game.rules.press(GameSession.Player.ONE, clock.now + 280_000)
				clock.now += 1_000_000
				game._process(0.0)
				if round_index < R.WIN_POINTS - 1:
					check.call("Reaction round %d does not complete its tournament slot" % (round_index + 1),
						game.rules.state == R.State.ROUND_RESULT and TournamentManager.active.index() == before)
		&"tic_tac_toe":
			for cell in [0, 1, 2, 4, 3, 5, 7, 6, 8]:
				game._place(cell)
		&"air_hockey":
			game.set_physics_process(false)
			_press(tree, "RoundAction")
			for goal in H.GOALS_TO_WIN:
				for step in 375:
					if game.rules.state == AirHockeyRules.State.PLAYING:
						break
					game._step()
				game.physics.puck = Vector2(H.CENTER.x, H.SIZE.y + H.PUCK_RADIUS - 2)
				game.physics.velocity = Vector2(0, 680)
				game._step()
		&"sumo_battle":
			game.set_physics_process(false)
			_press(tree, "RoundAction")
			for tick in S.START_TICKS:
				game._step()
			for round_index in S.WINS:
				game.physics.two = Vector2(0, -S.ARENA_RADIUS - 4)
				game._step()
				if round_index < S.WINS - 1:
					check.call("Sumo round %d does not complete its tournament slot" % (round_index + 1),
						game.rules.state == SumoRules.State.ROUND_RESULT and TournamentManager.active.index() == before)
					for tick in S.FEEDBACK_TICKS + S.NEXT_TICKS:
						game._step()
		&"fishing_battle":
			game.set_process(false)
			game.clock = clock.read
			_press(tree, "RoundAction")
			clock.now += F.START_USEC + F.MATCH_USEC
			game._sync()


static func _button(tree: SceneTree, id: String) -> Button:
	return tree.current_scene.find_child(id, true, false) as Button


static func _press(tree: SceneTree, id: String) -> void:
	var button := _button(tree, id)
	if button != null:
		button.pressed.emit()


static func _dialog(tree: SceneTree) -> TournamentDialog:
	for child in tree.current_scene.get_children():
		if child is TournamentDialog and child.visible:
			return child
	return null


static func _menu(tree: SceneTree) -> void:
	SceneRouter.show_main_menu()
	await _settle(tree)


static func _settle(tree: SceneTree) -> void:
	await tree.process_frame
	await tree.process_frame
	await tree.process_frame


static func _capture(tree: SceneTree, directory: String, name: String) -> void:
	if directory.is_empty():
		return
	await _settle(tree)
	await RenderingServer.frame_post_draw
	var image := tree.root.get_texture().get_image()
	image.save_png(directory.path_join(name + ".png"))
