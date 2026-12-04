extends Node
## Renders production navigation screens on desktop with an isolated cup save.

const GAMES := ["tap_battle", "tic_tac_toe", "fishing_battle"]

var _directory: String
var _tree: SceneTree


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	_tree = get_tree()
	reparent(_tree.root)
	var arguments := OS.get_cmdline_user_args()
	if DisplayServer.get_name() == "headless" or arguments.size() != 1:
		push_error("Provide one capture directory and run with a graphical display.")
		_tree.quit(1)
		return
	_directory = arguments[0]
	DirAccess.make_dir_recursive_absolute(_directory)
	TournamentManager.save_path = _directory.path_join(".gallery-tournament.json")
	TournamentManager.abandon()
	_tree.change_scene_to_file(SceneRouter.MENU)
	_tree.root.size = Vector2i(375, 700)
	await _capture("01-home-narrow")
	_tree.root.size = Vector2i(430, 845)
	await _capture("02-home-phone")
	_press("tap_battle")
	await _capture("03-mode-selection")
	_press("SinglePlayer")
	await _capture("04-computer-difficulty")
	_press_text("Back to Modes")
	_press("FamilyMode")
	await _settle()
	_press("AssistPlayer1")
	await _capture("05-family-setup")
	SceneRouter.show_main_menu()
	await _settle()
	_press("OpenSettings")
	await _capture("06-settings")
	SceneRouter.show_main_menu()
	await _settle()
	_press("OpenTournament")
	await _capture("07-tournament-setup")
	_press("PreviewGames")
	await _capture("08-sequence-preview")
	TournamentManager.start(TournamentConfig.new(0, GameMode.Kind.LOCAL_TWO_PLAYER), PackedStringArray(GAMES))
	var origin := TournamentManager.launch()
	TournamentManager.accept(origin, GameResult.new(4, 0))
	SceneRouter.show_tournament(SceneRouter.CupPage.STANDINGS)
	await _capture("09-standings")
	_press("ExitTournament")
	await _capture("10-exit-dialog")
	var next := TournamentManager.launch()
	TournamentManager.accept(next, GameResult.new(1, 0))
	next = TournamentManager.launch()
	TournamentManager.accept(next, GameResult.new(0, 0))
	SceneRouter.show_tournament(SceneRouter.CupPage.FINAL)
	await _capture("11-championship")
	TournamentManager.abandon()
	SceneRouter.show_main_menu()
	_tree.root.size = Vector2i(768, 1024)
	await _capture("12-home-tablet")
	print("MENU GALLERY PASS")
	_tree.quit()


func _press(id: String) -> void:
	var button := _tree.current_scene.find_child(id, true, false) as Button
	if button != null:
		button.pressed.emit()
	else:
		push_error("Gallery button missing: " + id)


func _press_text(caption: String) -> void:
	for child in _tree.current_scene.find_children("*", "Button", true, false):
		var button := child as Button
		if button.visible and button.is_visible_in_tree() and button.text == caption:
			button.pressed.emit()
			return
	push_error("Gallery button missing: " + caption)


func _settle() -> void:
	for frame in 3:
		await _tree.process_frame


func _capture(name: String) -> void:
	await _settle()
	await _tree.create_timer(0.30).timeout
	await RenderingServer.frame_post_draw
	var result := _tree.root.get_texture().get_image().save_png(_directory.path_join(name + ".png"))
	if result != OK:
		push_error("Could not save gallery capture: " + name)
