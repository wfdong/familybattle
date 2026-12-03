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
		AppState.session = null
		AppState.result = null
	return error


func show_modes(game_id: StringName) -> Error:
	var game := AppState.registry.find(game_id)
	if game == null or game.availability != GameDefinition.Availability.PLAYABLE:
		return ERR_UNAVAILABLE
	var error := _change_scene(MODES)
	if error == OK:
		AppState.selected_game = game
	return error


func show_settings() -> Error:
	return _change_scene(SETTINGS)


func start_game(mode: GameMode.Kind) -> Error:
	return _launch_game(mode, null)


func _launch_game(mode: GameMode.Kind, continuing: GameSession) -> Error:
	var game := AppState.selected_game
	if game == null or not game.supports(mode):
		return ERR_UNAVAILABLE
	var error := _change_scene(game.scene_path)
	if error == OK:
		AudioManager.stop()
		AppState.session = continuing if continuing != null else GameSession.new(game.id, mode)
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
	var continuing := AppState.session if AppState.selected_game.keep_session_on_replay else null
	return _launch_game(AppState.session.mode, continuing)


func _change_scene(path: String) -> Error:
	# Godot detaches the old scene immediately and installs its replacement later.
	if get_tree().current_scene == null:
		return ERR_BUSY
	return get_tree().change_scene_to_file(path)
