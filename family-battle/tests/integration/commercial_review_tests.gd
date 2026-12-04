extends RefCounted

const MODES := [GameMode.Kind.LOCAL_TWO_PLAYER, GameMode.Kind.SINGLE_PLAYER, GameMode.Kind.FAMILY]


static func run(tree: SceneTree, check: Callable) -> void:
	var original_size := tree.root.size
	var original_motion := SettingsManager.preferences.reduced_motion
	SettingsManager.preferences.reduced_motion = false
	var gallery := OS.get_environment("FAMILY_COMMERCIAL_REVIEW_CAPTURES")
	if DisplayServer.get_name() == "headless":
		gallery = ""
	if not gallery.is_empty():
		DirAccess.make_dir_recursive_absolute(gallery)
	tree.root.size = Vector2i(375, 700)
	await _layout(tree)
	for definition in AppState.registry.all():
		for mode: GameMode.Kind in MODES:
			await _open(tree, definition.id, mode)
			var game := tree.current_scene as SafeScreen
			check.call("%s mode %d routes to a fitted narrow gameplay scene" % [definition.display_name, mode],
				game != null and game.scene_file_path == definition.scene_path and AppState.session.mode == mode
				and _buttons_fit(game))
	await _resume_captions(tree, check)
	await _cancel_animations(tree, check)
	await _tournament_dialogs(tree, check, gallery)
	tree.root.size = original_size
	SettingsManager.preferences.reduced_motion = original_motion
	SceneRouter.show_main_menu()
	await _layout(tree)


static func _resume_captions(tree: SceneTree, check: Callable) -> void:
	for id in [&"reaction_battle", &"air_hockey", &"sumo_battle", &"fishing_battle"]:
		await _open(tree, id, GameMode.Kind.LOCAL_TWO_PLAYER)
		var game := tree.current_scene
		match id:
			&"reaction_battle":
				game._start_round()
				game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
				game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
			&"air_hockey":
				game._action_pressed()
				game._suspend()
			&"sumo_battle":
				game._action_pressed()
				game._pause_match()
			&"fishing_battle":
				game._action_pressed()
				game._pause_match()
		var action := game.find_child("RoundAction", true, false) as Button
		var expected := "Restart Round" if id == &"reaction_battle" else "Resume"
		check.call("%s exposes the current resume action to accessibility" % id,
			action.visible and action.text == expected and action.accessibility_name == expected)


static func _cancel_animations(tree: SceneTree, check: Callable) -> void:
	var fx := GameplayFX.new()
	tree.root.add_child(fx)
	fx.celebrate(BattleUI.GOLD)
	fx.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	fx.size = Vector2(400, 240)
	check.call("Suspending before the celebration is laid out cancels the deferred particles",
		fx.live_count() == 0 and not fx.is_processing())
	fx.free()

	var board := TicTacToeBoard.new()
	tree.root.add_child(board)
	board.show_position(PackedInt32Array([1, 1, 1, 2, 2, 0, 0, 0, 0]), PackedInt32Array([0, 1, 2]))
	var before := board.is_processing()
	board.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check.call("The completed board settles its winning line on focus loss without clearing the result",
		before and not board.is_processing() and board._line_progress == 1.0
		and board._line == PackedInt32Array([0, 1, 2]))
	board.free()


static func _tournament_dialogs(tree: SceneTree, check: Callable, gallery: String) -> void:
	var previous_path := TournamentManager.save_path
	var save := OS.get_temp_dir().path_join("family-v08-review-%d.json" % OS.get_process_id())
	TournamentManager.save_path = save
	TournamentManager.abandon()
	SceneRouter.show_main_menu()
	await _layout(tree)
	TournamentManager.start(TournamentConfig.new(0, GameMode.Kind.LOCAL_TWO_PLAYER),
		PackedStringArray(["tap_battle", "tic_tac_toe", "fishing_battle"]))
	SceneRouter.show_tournament(SceneRouter.CupPage.STANDINGS)
	await _layout(tree)
	SceneRouter.launch_tournament_game()
	await _layout(tree)
	DirAccess.make_dir_absolute(save + ".tmp")
	SceneRouter.show_results(GameResult.new(3, 2), AppState.session)
	await _layout(tree)
	var progress := tree.current_scene.find_child("ViewTournament", true, false) as Button
	progress.grab_focus()
	progress.pressed.emit()
	progress.pressed.emit()
	progress.pressed.emit()
	var dialogs := _visible_dialogs(tree)
	check.call("Rapid save retries leave one error dialog above the uncommitted result",
		dialogs.size() == 1 and TournamentManager.result_pending() and TournamentManager.active.index() == 0)
	var panel := dialogs[0].find_child("DialogPanel", true, false) as PanelContainer if not dialogs.is_empty() else null
	check.call("Save error has an opaque surface from its first frame while its contents animate",
		panel != null and panel.modulate.a == 1.0)
	await _capture(tree, gallery, "save-error-narrow")
	for dialog: TournamentDialog in dialogs:
		dialog._dismiss()
	check.call("Dismissing the single save error returns focus to Retry Saving Result",
		tree.root.gui_get_focus_owner() == progress and progress.accessibility_name == "Retry Saving Result")
	DirAccess.remove_absolute(save + ".tmp")
	progress.pressed.emit()
	await _layout(tree)
	check.call("Retrying after storage recovers commits the result exactly once",
		TournamentManager.active.points() == Vector2i(3, 0) and TournamentManager.active.index() == 1)
	TournamentManager.abandon()
	var file := FileAccess.open(save, FileAccess.WRITE)
	file.store_string("intentionally unreadable")
	file.close()
	TournamentManager.load_progress()
	SceneRouter.show_main_menu()
	await _layout(tree)
	SceneRouter.open_tournament()
	await _layout(tree)
	dialogs = _visible_dialogs(tree)
	check.call("The recovery dialog leaves an invalid cup file intact unless explicitly discarded",
		dialogs.size() == 1 and dialogs[0].title == "Tournament save unavailable"
		and FileAccess.file_exists(save) and TournamentManager.active == null)
	await _capture(tree, gallery, "unreadable-save-narrow")
	for dialog: TournamentDialog in dialogs:
		dialog._dismiss()
	TournamentManager.abandon()
	TournamentManager.save_path = previous_path
	TournamentManager.load_progress()
	SceneRouter.show_main_menu()
	await _layout(tree)


static func _buttons_fit(game: SafeScreen) -> bool:
	var bounds := Rect2(Vector2.ZERO, game.size).grow(1.0)
	for node in game.find_children("*", "Button", true, false):
		var button := node as Button
		if button.is_visible_in_tree() and not bounds.encloses(button.get_global_rect()):
			return false
	return true


static func _open(tree: SceneTree, id: StringName, mode: GameMode.Kind) -> void:
	SceneRouter.show_modes(id)
	await _layout(tree)
	if mode == GameMode.Kind.FAMILY:
		SceneRouter.start_family(2, FamilyModeConfig.Level.SUPER)
	else:
		SceneRouter.start_game(mode, AiDifficulty.Level.HARD)
	await _layout(tree)
	tree.current_scene.set_process(false)
	tree.current_scene.set_physics_process(false)


static func _visible_dialogs(tree: SceneTree) -> Array[Node]:
	return tree.current_scene.get_children().filter(func(child: Node) -> bool:
		return child is TournamentDialog and child.visible)


static func _capture(tree: SceneTree, gallery: String, caption: String) -> void:
	if gallery.is_empty():
		return
	await _layout(tree)
	await RenderingServer.frame_post_draw
	var image := tree.root.get_texture().get_image()
	if image.save_png(gallery.path_join(caption + ".png")) != OK:
		push_error("Could not save review capture " + caption)


static func _layout(tree: SceneTree) -> void:
	for frame in 3:
		await tree.process_frame
