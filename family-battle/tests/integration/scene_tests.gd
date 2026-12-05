extends RefCounted

const InputFixtures := preload("res://tests/unit/touch_tests.gd")
const State := TapBattleRules.State


static func run(tree: SceneTree, check: Callable) -> void:
	var games := AppState.registry.all()
	var playable: Array[GameDefinition] = []
	var ids: Dictionary[StringName, bool] = {}
	for game in games:
		ids[game.id] = true
		if game.availability == GameDefinition.Availability.PLAYABLE:
			playable.append(game)
	var playable_ids: Array[StringName] = []
	for game in playable:
		if ResourceLoader.exists(game.scene_path) and game.supported_modes == [
			GameMode.Kind.LOCAL_TWO_PLAYER, GameMode.Kind.SINGLE_PLAYER, GameMode.Kind.FAMILY,
		]:
			playable_ids.append(game.id)
	check.call("Registry contains six distinct games and exactly six playable local games",
		games.size() == 6 and ids.size() == 6 and playable.size() == 6
		and playable_ids == [&"tap_battle", &"air_hockey", &"tic_tac_toe", &"reaction_battle", &"sumo_battle", &"fishing_battle"])
	var tap_battle := AppState.registry.find(&"tap_battle")
	check.call("Router rejects missing games", SceneRouter.show_modes(&"missing") == ERR_UNAVAILABLE)

	var opened := SceneRouter.show_main_menu() == OK
	check.call("Main menu scene loads", opened)
	if not opened:
		return
	await tree.scene_changed
	for game in games:
		var card := _button(tree, game.id)
		check.call("%s menu card has the registry availability" % game.display_name,
			card != null and card.disabled == (game not in playable))

	if not await _press_and_open(tree, &"OpenSettings", SceneRouter.SETTINGS, check):
		return
	check.call("Settings displays both feedback toggles",
		_button(tree, &"Sound") != null and _button(tree, &"Vibration") != null)
	var privacy := _button(tree, &"OpenPrivacyPolicy")
	check.call("Settings exposes a named Privacy Policy control",
		privacy != null and privacy.accessibility_name == "Privacy Policy")
	if not await _press_and_open(tree, &"OpenPrivacyPolicy", SceneRouter.PRIVACY, check):
		return
	var policy := tree.current_scene as MenuPage
	var text := ""
	for child in policy.body.get_children():
		if child is Label:
			text += (child as Label).text
	check.call("Privacy Policy explains local saves, purchases and deletion in the app",
		"BITCRAFT LABS" in text and "tournament progress" in text
		and "Restore Purchases" in text and "Delete App" in text)
	var open_notices := _button(tree, &"OpenSourceNotices")
	if open_notices != null:
		open_notices.pressed.emit()
	var notices := policy.get_node_or_null("SourceNotices") as AcceptDialog
	var license_text := notices.get_node_or_null("NoticeText") as RichTextLabel if notices != null else null
	check.call("Privacy Policy opens bundled Godot and third-party notices",
		notices != null and notices.visible and license_text != null
		and "Godot Engine" in license_text.text and "Third-party components" in license_text.text
		and Engine.get_license_text() in license_text.text)
	if notices != null:
		notices.hide()
	if not await _press_and_open(tree, &"PrivacyBack", SceneRouter.SETTINGS, check):
		return
	if not await _press_and_open(tree, &"SettingsBack", SceneRouter.MENU, check):
		return
	if not await _press_and_open(tree, &"tap_battle", SceneRouter.MODES, check):
		return
	if not await _press_and_open(tree, &"LocalTwoPlayer", tap_battle.scene_path, check):
		return

	var battle := tree.current_scene as TapBattle
	await tree.process_frame
	await tree.process_frame
	var player_two_labels := battle.find_child("Player2Labels", true, false) as Control
	check.call("Player 2 labels stay rotated after containers lay out",
		player_two_labels != null and is_equal_approx(player_two_labels.rotation, PI))
	battle.set_process(false)
	_button(tree, &"Start").pressed.emit()
	check.call("Start control enters countdown", battle.rules.state == State.COUNTDOWN)
	var bottom := (battle.find_child("Player1Zone", true, false) as Control).get_global_rect().get_center()
	var top := (battle.find_child("Player2Zone", true, false) as Control).get_global_rect().get_center()
	var one := InputFixtures.touch(0, bottom)
	var two := InputFixtures.touch(1, top)
	tree.root.push_input(one, true)
	check.call("Scene rejects a press during countdown", battle.rules.player_one_score == 0)
	battle.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	var remaining_countdown := battle.rules.countdown_left
	battle._advance_round(20.0)
	battle.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	check.call("Application suspension freezes countdown and waits for explicit Resume",
		battle.rules.state == State.PAUSED and battle.rules.countdown_left == remaining_countdown)
	_button(tree, &"Resume").pressed.emit()
	tree.root.push_input(one, true)
	battle._advance_round(3.0)
	tree.root.push_input(one, true)
	tree.root.push_input(two, true)
	check.call("Scene rejects countdown-held touch and accepts the other player",
		battle.rules.player_one_score == 0 and battle.rules.player_two_score == 1)
	tree.root.push_input(InputFixtures.touch(0, bottom, false), true)
	tree.root.push_input(one, true)
	check.call("Concurrent synthetic touch events reach both live scoring zones",
		battle.rules.player_one_score == 1 and battle.rules.player_two_score == 1)

	battle.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	battle._advance_round(20.0)
	check.call("Focus loss pauses gameplay, freezes time and clears held contacts",
		battle.rules.state == State.PAUSED and battle.rules.round_left > 9.0
		and battle.touch_router.owner_of(0) == GameSession.Player.NONE
		and battle.touch_router.owner_of(1) == GameSession.Player.NONE)
	battle.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	check.call("Focus return leaves the Resume action in control", battle.rules.state == State.PAUSED)
	_button(tree, &"Resume").pressed.emit()
	tree.root.push_input(one, true)
	check.call("Resume accepts a new press", battle.rules.state == State.PLAYING and battle.rules.player_one_score == 2)
	battle._advance_round(10.0)
	tree.root.push_input(two, true)
	check.call("Scene rejects input after finishing", battle.rules.player_two_score == 1)
	await tree.scene_changed
	check.call("Results receives both final scores and the winner", tree.current_scene.scene_file_path == SceneRouter.RESULTS
		and AppState.result.player_one_score == 2 and AppState.result.player_two_score == 1
		and AppState.result.winner == GameResult.Winner.PLAYER_ONE)
	if not await _press_and_open(tree, &"PlayAgain", tap_battle.scene_path, check):
		return
	battle = tree.current_scene as TapBattle
	check.call("Replay starts a fresh ready round", battle.rules.state == State.READY
		and battle.rules.player_one_score == 0 and battle.rules.player_two_score == 0
		and battle.rules.countdown_left == 3.0 and battle.rules.round_left == 10.0
		and AppState.result == null)
	battle.set_process(false)
	_button(tree, &"Start").pressed.emit()
	battle._advance_round(13.0)
	await tree.scene_changed
	check.call("A replay with equal scores shows a Draw", AppState.result != null
		and AppState.result.winner == GameResult.Winner.DRAW)
	if await _press_and_open(tree, &"MainMenu", SceneRouter.MENU, check):
		check.call("Returning to Main Menu clears the session", AppState.session == null)


	if tree.current_scene.scene_file_path == SceneRouter.MENU:
		await _lifecycle_regressions(tree, check)


static func _lifecycle_regressions(tree: SceneTree, check: Callable) -> void:
	var safe_area_probe := SafeAreaProbe.new()
	safe_area_probe.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	await tree.process_frame
	check.call("Resume schedules one inherited safe-area update",
		safe_area_probe.updates == 1)
	safe_area_probe.free()

	var menu_connections := tree.root.size_changed.get_connections().size()
	var orphans := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	for round_index in 3:
		var battle := await _open_battle(tree, check)
		if battle == null:
			return
		var router := battle.touch_router
		var battle_id := battle.get_instance_id()
		if round_index == 0:
			check.call("Replay while the current round has no result is rejected",
				SceneRouter.play_again() != OK)
			if tree.current_scene != battle:
				await tree.scene_changed
				battle = tree.current_scene as TapBattle
				battle.set_process(false)
				router = battle.touch_router
				battle_id = battle.get_instance_id()
				await tree.process_frame
				await tree.process_frame

		var zone := battle.find_child("Player1Zone", true, false) as Control
		var press := InputFixtures.touch(0, zone.get_global_rect().get_center())
		_button(tree, &"Start").pressed.emit()
		if round_index == 0:
			var before := battle.rules.countdown_left
			battle._last_tick_usec = Time.get_ticks_usec() - 1_000_000
			battle.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
			var frozen := battle.rules.countdown_left
			check.call("Backgrounding accounts for elapsed time before the countdown freezes",
				battle.rules.state == State.PAUSED and before - frozen >= 0.99 and frozen > 0.0)
			battle.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
			_button(tree, &"Resume").pressed.emit()
		battle._advance_round(3.0)
		tree.root.push_input(press, true)

		if round_index == 0:
			var before := battle.rules.round_left
			battle._last_tick_usec = Time.get_ticks_usec() - 1_250_000
			battle.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
			var frozen := battle.rules.round_left
			battle._advance_round(20.0)
			battle.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
			tree.root.push_input(press, true)
			check.call("Backgrounding settles live time, clears touches and requires Resume",
				battle.rules.state == State.PAUSED and before - frozen >= 1.24
				and battle.rules.round_left == frozen and router.owner_of(0) == GameSession.Player.NONE
				and battle.rules.player_one_score == 1)
			_button(tree, &"Resume").pressed.emit()
		var held := router.owner_of(0) == GameSession.Player.ONE
		if not held:
			tree.root.push_input(press, true)
			held = router.owner_of(0) == GameSession.Player.ONE
		var opened := SceneRouter.show_main_menu() == OK
		check.call("Leaving active round %d clears a held touch immediately" % (round_index + 1),
			opened and held and router.owner_of(0) == GameSession.Player.NONE)
		if not opened:
			return
		await tree.scene_changed
		await tree.process_frame
		check.call("Round %d is freed and the menu has one screen's resize connections" % (round_index + 1),
			not is_instance_id_valid(battle_id)
			and tree.current_scene.scene_file_path == SceneRouter.MENU
			and tree.root.size_changed.get_connections().size() == menu_connections
			and AppState.session == null and AppState.result == null)

	check.call("Repeated menu and game navigation leaves no extra orphan nodes",
		Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT) <= orphans)

	var battle := await _open_battle(tree, check)
	if battle == null:
		return
	_button(tree, &"Start").pressed.emit()
	battle._advance_round(13.0)
	await tree.scene_changed
	if tree.current_scene.scene_file_path != SceneRouter.RESULTS:
		check.call("Lifecycle test reaches Results for replay", false)
		return
	var replay := _button(tree, &"PlayAgain")
	replay.pressed.emit()
	var first_session := AppState.session
	replay.pressed.emit()
	replay.pressed.emit()
	check.call("Rapid repeated replay actions leave the first replay session intact",
		first_session != null and AppState.session == first_session)
	check.call("A competing route cannot replace an in-flight replay",
		SceneRouter.show_main_menu() == ERR_BUSY and AppState.session == first_session)
	await tree.scene_changed
	battle = tree.current_scene as TapBattle
	check.call("Rapid replay opens one fresh ready game",
		battle != null and battle.rules.state == State.READY and AppState.result == null)
	if battle == null:
		return
	battle.set_process(false)
	_button(tree, &"Start").pressed.emit()
	battle._advance_round(13.0)
	var target := tree.change_scene_to_file(SceneRouter.SETTINGS)
	if target != OK:
		check.call("Starting the scene-exit race opens the destination", false)
		return
	await tree.scene_changed
	await tree.process_frame
	check.call("A deferred result cannot override the destination of an exited game",
		tree.current_scene.scene_file_path == SceneRouter.SETTINGS and AppState.result == null)


static func _open_battle(tree: SceneTree, check: Callable) -> TapBattle:
	if SceneRouter.show_modes(&"tap_battle") != OK:
		check.call("Open Tap Battle mode selection for lifecycle regression", false)
		return null
	await tree.scene_changed
	if SceneRouter.start_game(GameMode.Kind.LOCAL_TWO_PLAYER) != OK:
		check.call("Start Tap Battle for lifecycle regression", false)
		return null
	await tree.scene_changed
	await tree.process_frame
	await tree.process_frame
	var battle := tree.current_scene as TapBattle
	battle.set_process(false)
	return battle


class SafeAreaProbe extends TapBattle:
	var updates := 0

	func _apply_safe_area() -> void:
		updates += 1


static func _button(tree: SceneTree, name: StringName) -> Button:
	return tree.current_scene.find_child(String(name), true, false) as Button


static func _press_and_open(tree: SceneTree, name: StringName, path: String, check: Callable) -> bool:
	var button := _button(tree, name)
	if button == null or button.disabled:
		check.call("%s is an actionable screen control" % name, false)
		return false
	button.pressed.emit()
	# change_scene_to_file removes the current scene before adding the next one.
	if tree.current_scene != null:
		check.call("%s initiates navigation" % name, false)
		return false
	await tree.scene_changed
	var loaded := tree.current_scene.scene_file_path == path
	check.call("%s opens the expected scene" % name, loaded)
	return loaded
