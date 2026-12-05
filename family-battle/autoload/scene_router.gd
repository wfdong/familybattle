extends Node

const MENU := "res://scenes/main_menu/main_menu.tscn"
const MODES := "res://scenes/mode_selection/mode_selection.tscn"
const SETTINGS := "res://scenes/settings/settings.tscn"
const PRIVACY := "res://scenes/settings/privacy_policy.tscn"
const TOURNAMENT := "res://scenes/tournament/tournament.tscn"
enum CupPage { SETUP, PREVIEW, STANDINGS, FINAL, LOCKED }

var cup_page := CupPage.SETUP
var cup_type := TournamentConfig.Cup.QUICK
var cup_mode := GameMode.Kind.LOCAL_TWO_PLAYER
var cup_difficulty := AiDifficulty.Level.EASY
var cup_assisted := 1
var cup_help := FamilyModeConfig.Level.LITTLE
var cup_preview := PackedStringArray()

const RESULTS := "res://scenes/results/results.tscn"


func show_main_menu() -> Error:
	if TournamentManager.result_pending():
		return ERR_UNAVAILABLE
	var error := _change_scene(MENU)
	if error == OK:
		AudioManager.stop()
		TournamentManager.release_game()
		AppState.selected_game = null
		AppState.family_setup = null
		AppState.session = null
		AppState.result = null
	return error


func show_modes(game_id: StringName, family_setup: FamilyModeConfig = null) -> Error:
	if _tournament_match_open():
		return ERR_UNAVAILABLE
	var game := AppState.registry.find(game_id)
	if game == null or game.availability != GameDefinition.Availability.PLAYABLE:
		return ERR_UNAVAILABLE
	if not PurchaseManager.can_access_game(game_id):
		return ERR_UNAUTHORIZED
	if family_setup != null:
		if not FamilyModeConfig.valid(family_setup.assisted_player, family_setup.level):
			return ERR_INVALID_PARAMETER
		if not game.supports(GameMode.Kind.FAMILY):
			return ERR_UNAVAILABLE
	var error := _change_scene(MODES)
	if error == OK:
		AudioManager.stop()
		AppState.selected_game = game
		AppState.family_setup = family_setup
		AppState.session = null
		AppState.result = null
	return error


func show_settings() -> Error:
	return ERR_UNAVAILABLE if _tournament_match_open() else _change_scene(SETTINGS)


func show_privacy_policy() -> Error:
	var scene := get_tree().current_scene
	if scene == null or scene.scene_file_path != SETTINGS:
		return ERR_UNAVAILABLE
	return _change_scene(PRIVACY)


func start_game(
	mode: GameMode.Kind,
	difficulty: int = AiDifficulty.Level.NONE,
	family: FamilyModeConfig = null
) -> Error:
	if _tournament_match_open():
		return ERR_UNAVAILABLE
	if mode == GameMode.Kind.FAMILY and (family == null or not FamilyModeConfig.valid(family.assisted_player, family.level)):
		return ERR_INVALID_PARAMETER
	if mode == GameMode.Kind.FAMILY:
		var current := get_tree().current_scene
		if current == null:
			return ERR_BUSY
		if current.scene_file_path != MODES and (current.scene_file_path != RESULTS
				or AppState.session == null or AppState.session.family != family):
			return ERR_UNAVAILABLE
	if mode == GameMode.Kind.SINGLE_PLAYER and not AiDifficulty.valid(difficulty):
		return ERR_INVALID_PARAMETER
	return _launch_game(mode, difficulty, null, family)


func start_family(player: int, level: int) -> Error:
	return start_game(GameMode.Kind.FAMILY, AiDifficulty.Level.NONE, FamilyModeConfig.new(player, level))


func _launch_game(
	mode: GameMode.Kind, difficulty: int, continuing: GameSession, family: FamilyModeConfig
) -> Error:
	var game := AppState.selected_game
	if game == null or not game.supports(mode):
		return ERR_UNAVAILABLE
	if not PurchaseManager.can_access_game_mode(game.id, mode):
		return ERR_UNAUTHORIZED
	var error := _change_scene(game.scene_path)
	if error == OK:
		AudioManager.stop()
		AppState.session = continuing if continuing != null else GameSession.new(game.id, mode, difficulty, family)
		AppState.result = null
	return error


func show_results(result: GameResult, origin: GameSession = null) -> Error:
	if AppState.session == null or AppState.result != null or result == null:
		return ERR_UNAVAILABLE
	if origin != null and origin != AppState.session:
		return ERR_UNAVAILABLE
	if AppState.session.is_tournament():
		var current := get_tree().current_scene
		if origin != AppState.session or current == null or AppState.selected_game == null \
				or current.scene_file_path != AppState.selected_game.scene_path:
			return ERR_UNAVAILABLE
		var accepted := TournamentManager.accept(origin, result)
		if accepted != OK and not TournamentManager.result_pending():
			return accepted
	var error := _change_scene(RESULTS)
	if error == OK:
		AppState.result = result
		if AppState.selected_game.keep_session_on_replay and not AppState.session.is_tournament():
			AppState.session.record_result(result)
	return error


func play_again() -> Error:
	if AppState.session == null or AppState.result == null:
		return ERR_UNAVAILABLE
	var current := AppState.session
	if current.is_tournament():
		return ERR_UNAVAILABLE
	var continuing := current if AppState.selected_game.keep_session_on_replay else null
	return _launch_game(current.mode, current.difficulty, continuing, current.family)


func _change_scene(path: String) -> Error:
	# Godot detaches the old scene immediately and installs its replacement later.
	if get_tree().current_scene == null:
		return ERR_BUSY
	if _purchase_open():
		return ERR_BUSY
	for game in AppState.registry.all():
		if path == game.scene_path and not PurchaseManager.can_access_game(game.id):
			return ERR_UNAUTHORIZED
	return get_tree().change_scene_to_file(path)


func show_tournament(page: CupPage) -> Error:
	if _tournament_match_open() and AppState.result == null:
		return ERR_UNAVAILABLE
	if page == CupPage.SETUP or page == CupPage.PREVIEW:
		if TournamentManager.has_unfinished() or TournamentManager.recovery_issue:
			return ERR_ALREADY_IN_USE
		if page == CupPage.PREVIEW:
			if not PurchaseManager.can_access_cup(cup_type):
				return ERR_UNAUTHORIZED
			for id: String in cup_preview:
				if not PurchaseManager.can_access_game_mode(StringName(id), cup_mode):
					return ERR_UNAUTHORIZED
	elif TournamentManager.active == null or TournamentManager.result_pending():
		return ERR_UNAVAILABLE
	elif (page == CupPage.FINAL) != (TournamentManager.active.status == TournamentSession.Status.COMPLETED):
		return ERR_UNAVAILABLE
	elif page == CupPage.STANDINGS and not PurchaseManager.can_resume_tournament(TournamentManager.active):
		return ERR_UNAUTHORIZED
	elif page == CupPage.LOCKED and PurchaseManager.can_resume_tournament(TournamentManager.active):
		return ERR_UNAVAILABLE
	var error := _change_scene(TOURNAMENT)
	if error == OK:
		cup_page = page
		AppState.session = null
		AppState.result = null
	return error


func open_tournament() -> void:
	if get_tree().current_scene == null or _tournament_dialog_open() or _purchase_open():
		return
	if TournamentManager.recovery_issue:
		var dialog := _dialog("Tournament save unavailable",
			"The saved cup could not be read. Keep the file or discard it to start a new cup.",
			"Discard Save", "Keep Save")
		dialog.confirmed.connect(_discard_unreadable_save)
	elif TournamentManager.active != null:
		show_tournament(_current_cup_page())
	else:
		show_tournament(CupPage.SETUP)


func launch_tournament_game() -> Error:
	var current := get_tree().current_scene
	if current == null:
		return ERR_BUSY
	if current.scene_file_path != TOURNAMENT or cup_page not in [CupPage.PREVIEW, CupPage.STANDINGS] \
			or _tournament_dialog_open() or _purchase_open():
		return ERR_UNAVAILABLE
	if not PurchaseManager.can_resume_tournament(TournamentManager.active):
		return ERR_UNAUTHORIZED
	var session := TournamentManager.launch()
	if session == null:
		return TournamentManager.save_error if TournamentManager.save_error != OK else ERR_UNAVAILABLE
	var game := AppState.registry.find(session.game_id)
	var error := _change_scene(game.scene_path)
	if error != OK:
		TournamentManager.release_game()
		return error
	AudioManager.stop()
	AppState.selected_game = game
	AppState.session = session
	AppState.result = null
	return OK


func show_tournament_after_result() -> Error:
	if AppState.session == null or not AppState.session.is_tournament() or AppState.result == null:
		return ERR_UNAVAILABLE
	var error := TournamentManager.retry()
	if error != OK:
		return error
	return show_tournament(_current_cup_page())


func confirm_tournament_exit(pause_before_exit: Callable = Callable()) -> void:
	if not TournamentManager.has_unfinished() or get_tree().current_scene == null:
		return
	if _tournament_dialog_open() or _purchase_open():
		return
	if pause_before_exit.is_valid():
		pause_before_exit.call()
	var message := "Save completed games and return to the menu."
	if TournamentManager.active.status == TournamentSession.Status.IN_PROGRESS and not TournamentManager.result_pending():
		message += " The current match will restart when you return."
	var dialog := _dialog("Leave the cup?", message, "Save and Exit", "Continue Playing", true)
	dialog.confirmed.connect(_save_and_exit)
	dialog.end_requested.connect(func() -> void:
		var confirmation := _dialog("End this tournament?", "Completed results from this cup will be lost.",
			"End Tournament", "Keep Playing")
		confirmation.confirmed.connect(_end_tournament)
	)


func show_tournament_error() -> void:
	if get_tree().current_scene == null or _tournament_dialog_open():
		return
	_dialog("Couldn’t save the tournament",
		"Check device storage and try again. Any previously saved progress is still available.",
		"OK", "")


func _save_and_exit() -> void:
	if TournamentManager.save_and_leave() == OK:
		show_main_menu()
	else:
		show_tournament_error()


func _end_tournament() -> void:
	if TournamentManager.abandon() == OK:
		show_main_menu()
	else:
		show_tournament_error()


func _discard_unreadable_save() -> void:
	if TournamentManager.abandon() == OK:
		show_tournament(CupPage.SETUP)
	else:
		show_tournament_error()


func _dialog(title: String, message: String, action: String, cancel: String,
		offer_end := false) -> TournamentDialog:
	var scene := get_tree().current_scene
	var dialog := TournamentDialog.new(title, message, action, cancel, offer_end)
	scene.add_child(dialog)
	return dialog


func _tournament_match_open() -> bool:
	return AppState.session != null and AppState.session.is_tournament()


func _tournament_dialog_open() -> bool:
	var current := get_tree().current_scene
	for child in current.get_children():
		if child is TournamentDialog and child.visible:
			return true
	return false


func _current_cup_page() -> CupPage:
	if not TournamentManager.has_unfinished():
		return CupPage.FINAL
	return CupPage.STANDINGS if PurchaseManager.can_resume_tournament(TournamentManager.active) else CupPage.LOCKED


func can_submit_cup_action(screen: Control) -> bool:
	return screen == get_tree().current_scene and not _purchase_open() and not _tournament_dialog_open()


func select_home_game(game: StringName) -> void:
	if show_modes(game) == ERR_UNAUTHORIZED:
		var definition := AppState.registry.find(game)
		request_purchase(false, "%s is part of Full Game." % definition.display_name)


func request_replay() -> void:
	if play_again() == ERR_UNAUTHORIZED:
		request_purchase(false, "Unlock Full Game to play this game again.")


func request_purchase(restore_first := false, reason := "") -> Error:
	var current := get_tree().current_scene as SafeScreen
	if current == null or (AppState.session != null and AppState.result == null):
		return ERR_UNAVAILABLE
	if _purchase_open() or _tournament_dialog_open():
		return ERR_BUSY
	current.add_child(PurchasePanel.new(restore_first, reason))
	return OK


func _purchase_open() -> bool:
	for child in get_tree().current_scene.get_children():
		if child is PurchasePanel and child.visible:
			return true
	return false
