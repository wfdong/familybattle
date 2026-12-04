extends Node

const MENU := "res://scenes/main_menu/main_menu.tscn"
const MODES := "res://scenes/mode_selection/mode_selection.tscn"
const SETTINGS := "res://scenes/settings/settings.tscn"
const RESULTS := "res://scenes/results/results.tscn"


func show_main_menu() -> Error:
	var error := _change_scene(MENU)
	if error == OK:
		AudioManager.stop()
		AppState.selected_game = null
		AppState.family_setup = null
		AppState.session = null
		AppState.result = null
	return error


func show_modes(game_id: StringName, family_setup: FamilyModeConfig = null) -> Error:
	var game := AppState.registry.find(game_id)
	if game == null or game.availability != GameDefinition.Availability.PLAYABLE:
		return ERR_UNAVAILABLE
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
	return _change_scene(SETTINGS)


func start_game(
	mode: GameMode.Kind,
	difficulty: int = AiDifficulty.Level.NONE,
	family: FamilyModeConfig = null
) -> Error:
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
	var error := _change_scene(game.scene_path)
	if error == OK:
		AudioManager.stop()
		AppState.session = continuing if continuing != null else GameSession.new(game.id, mode, difficulty, family)
		AppState.result = null
	return error


func show_results(result: GameResult) -> Error:
	if AppState.session == null or AppState.result != null or result == null:
		return ERR_UNAVAILABLE
	var error := _change_scene(RESULTS)
	if error == OK:
		AppState.result = result
		if AppState.selected_game.keep_session_on_replay:
			AppState.session.record_result(result)
	return error


func play_again() -> Error:
	if AppState.session == null or AppState.result == null:
		return ERR_UNAVAILABLE
	var current := AppState.session
	var continuing := current if AppState.selected_game.keep_session_on_replay else null
	return _launch_game(current.mode, current.difficulty, continuing, current.family)


func _change_scene(path: String) -> Error:
	# Godot detaches the old scene immediately and installs its replacement later.
	if get_tree().current_scene == null:
		return ERR_BUSY
	return get_tree().change_scene_to_file(path)
