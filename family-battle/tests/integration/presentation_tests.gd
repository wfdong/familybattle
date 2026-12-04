extends RefCounted


static func run(tree: SceneTree, check: Callable) -> void:
	var original_size := tree.root.size
	var original_motion := SettingsManager.preferences.reduced_motion
	var original_path := TournamentManager.save_path
	var original_cup_page := SceneRouter.cup_page
	SettingsManager.preferences.reduced_motion = false
	TournamentManager.save_path = OS.get_temp_dir().path_join("family-battle-presentation-%d.json" % OS.get_process_id())
	TournamentManager.abandon()
	_theme(check)
	SceneRouter.show_main_menu()
	await _layout(tree)
	var menu := tree.current_scene as MenuPage
	var grid := menu.find_child("GameGrid", true, false) as GridContainer
	tree.root.size = Vector2i(375, 700)
	await _layout(tree)
	check.call("Narrow home fits six cards in two columns and keeps Settings and Tournament above the grid",
		grid.columns == 2 and grid.get_child_count() == 6 and _width_fits(menu)
		and _button(tree, "OpenSettings").get_global_rect().position.y < grid.get_global_rect().position.y
		and _button(tree, "OpenTournament").get_global_rect().position.y < grid.get_global_rect().position.y)
	var brand := menu.find_child("BrandPanel", true, false) as Control
	var tagline := menu.find_child("BrandTagline", true, false) as Label
	check.call("Narrow home keeps the whole brand tagline inside its hero panel",
		brand.get_global_rect().encloses(tagline.get_global_rect()) and tagline.text == "Play together. Laugh together.")
	var accessible := true
	for id in AppState.registry.all():
		var card := _button(tree, id.id)
		accessible = accessible and card != null and not card.disabled and card.focus_mode == Control.FOCUS_ALL \
			and card.custom_minimum_size.y >= BattleUI.TAP_HEIGHT and card.accessibility_name.begins_with(id.display_name) \
			and _ignores_mouse(card.get_child(0))
	check.call("All six game buttons remain reachable with accessible names and input-transparent illustration layers",
		accessible)
	tree.root.size = Vector2i(768, 1024)
	await _layout(tree)
	check.call("Tablet home uses three columns without horizontal overflow", grid.columns == 3 and _width_fits(menu))
	var tap := _button(tree, "tap_battle")
	tap.button_down.emit()
	check.call("Press effects are scene-owned tweens and keep the hit target unchanged",
		tap.has_meta(&"press_tween") and tap.scale == Vector2.ONE and tap.mouse_filter == Control.MOUSE_FILTER_STOP)
	tap.pressed.emit()
	tap.pressed.emit()
	await _layout(tree)
	check.call("Duplicate animated card presses still open a single mode screen",
		tree.current_scene.scene_file_path == SceneRouter.MODES and AppState.session == null
		and AppState.selected_game.id == &"tap_battle")
	tree.root.size = Vector2i(375, 700)
	var mode := _button(tree, "SinglePlayer")
	mode.pressed.emit()
	await _layout(tree)
	var difficulty := tree.current_scene.find_child("DifficultySelection", true, false) as VBoxContainer
	var preferred := _button(tree, StringName(AiDifficulty.display_name(SettingsManager.preferences.ai_difficulty)))
	check.call("Difficulty choices keep names and announce the last used difficulty", difficulty.visible
		and preferred.accessibility_name.contains("Last used")
		and _button(tree, "Hard").accessibility_name.begins_with("Hard."))
	var hard := _button(tree, "Hard")
	var detail := hard.find_child("CardDescription", true, false) as Label
	check.call("Narrow difficulty cards contain wrapped descriptions", detail != null
		and hard.get_global_rect().encloses(detail.get_global_rect())
		and detail.get_global_rect().end.y <= hard.get_global_rect().end.y - 5)
	difficulty.get_child(difficulty.get_child_count() - 1).pressed.emit()
	_button(tree, "FamilyMode").pressed.emit()
	_button(tree, "AssistPlayer2").pressed.emit()
	var choice := _button(tree, "HelpLevel2")
	choice.pressed.emit()
	var preview := tree.current_scene.find_child("AssistancePreview", true, false) as Label
	check.call("Family presentation retains non-colour checkmarks and the game-specific assistance description",
		choice.text.begins_with("✓") and choice.button_pressed and _button(tree, "AssistPlayer2").text.begins_with("✓")
		and preview.text == FamilyModeConfig.new(2, 2).preview(&"tap_battle"))
	_button(tree, "StartFamily").pressed.emit()
	await _layout(tree)
	check.call("Animated setup routes directly to the original game scene with the chosen assistance",
		tree.current_scene is TapBattle and AppState.session.family.assisted_player == 2
		and AppState.session.family.level == 2)
	SceneRouter.show_results(GameResult.new(2, 1), AppState.session)
	await _layout(tree)
	check.call("Standalone result uses the shared theme and keeps replay as the primary action",
		tree.current_scene.scene_file_path == SceneRouter.RESULTS and _button(tree, "PlayAgain").theme_type_variation == &"CoralButton"
		and _button(tree, "MainMenu").visible)
	SettingsManager.preferences.reduced_motion = true
	SceneRouter.show_main_menu()
	await _layout(tree)
	var home := tree.current_scene as MenuPage
	check.call("Reduced Motion skips page entrance and press accents",
		home.body.modulate.a == 1.0 and not home.body.has_meta(&"appearance_tween"))
	var settings := _button(tree, "OpenSettings")
	settings.button_down.emit()
	check.call("Reduced Motion leaves settings hit targets unanimated", not settings.has_meta(&"press_tween"))
	settings.pressed.emit()
	await _layout(tree)
	check.call("Reduced Motion exposes its selected state and readable accessible name in Settings",
		_button(tree, "ReducedMotion").button_pressed
		and _button(tree, "ReducedMotion").accessibility_name == "Reduced Motion. On")
	TournamentManager.start(TournamentConfig.new(0, GameMode.Kind.LOCAL_TWO_PLAYER),
		PackedStringArray(["tap_battle", "tic_tac_toe", "fishing_battle"]))
	SceneRouter.show_main_menu()
	await _layout(tree)
	var resume := _button(tree, "OpenTournament")
	check.call("Saved cup gets a prominent accessible Resume Tournament entry", resume.accessibility_name == "Resume Tournament")
	resume.pressed.emit()
	await _layout(tree)
	var leave := _button(tree, "ExitTournament")
	leave.grab_focus()
	leave.pressed.emit()
	var dialog := _find_dialog(tree)
	check.call("Exit dialog keeps its immediate keyboard focus and reduced-motion surface",
		dialog != null and dialog.is_ancestor_of(tree.root.gui_get_focus_owner()) and not _has_appearance_tween(dialog))
	dialog._dismiss()
	check.call("Closing the exit dialog restores focus without changing saved progress",
		tree.root.gui_get_focus_owner() == leave and TournamentManager.has_unfinished())
	TournamentManager.abandon()
	TournamentManager.save_path = original_path
	TournamentManager.load_progress()
	SettingsManager.preferences.reduced_motion = original_motion
	SceneRouter.cup_page = original_cup_page
	tree.root.size = original_size
	SceneRouter.show_main_menu()
	await _layout(tree)


static func _theme(check: Callable) -> void:
	var theme := BattleUI.theme()
	check.call("Design theme retains shared focus, disabled and pressed treatments",
		theme == BattleUI.theme() and theme.has_stylebox("focus", "QuietButton")
		and theme.has_stylebox("disabled", "CoralButton") and theme.has_stylebox("pressed", "Button"))
	check.call("Primary button and helper text palette pairs meet AA contrast for ordinary text",
		_contrast(BattleUI.NAVY, BattleUI.CORAL) >= 4.5
		and _contrast(BattleUI.ON_NAVY, BattleUI.NAVY) >= 4.5
		and _contrast(BattleUI.MUTED, BattleUI.PAPER) >= 4.5)
	var light := {}
	for game in AppState.registry.all():
		light[GameIcon.game_tint(game.id)] = true
	check.call("Each of the six playable games has a distinct card tint", light.size() == 6)


static func _contrast(one: Color, two: Color) -> float:
	var a := one.srgb_to_linear().get_luminance()
	var b := two.srgb_to_linear().get_luminance()
	return (maxf(a, b) + 0.05) / (minf(a, b) + 0.05)


static func _width_fits(menu: MenuPage) -> bool:
	return menu.body.get_global_rect().end.x <= menu.content.get_global_rect().end.x + 1.0


static func _ignores_mouse(node: Control) -> bool:
	if node.mouse_filter != Control.MOUSE_FILTER_IGNORE:
		return false
	for child in node.get_children():
		if child is Control and not _ignores_mouse(child):
			return false
	return true


static func _has_appearance_tween(node: Node) -> bool:
	if node.has_meta(&"appearance_tween"):
		return true
	for child in node.get_children():
		if _has_appearance_tween(child):
			return true
	return false


static func _find_dialog(tree: SceneTree) -> TournamentDialog:
	for child in tree.current_scene.get_children():
		if child is TournamentDialog:
			return child
	return null


static func _button(tree: SceneTree, id: StringName) -> Button:
	return tree.current_scene.find_child(id, true, false) as Button


static func _layout(tree: SceneTree) -> void:
	for frame in 4:
		await tree.process_frame
