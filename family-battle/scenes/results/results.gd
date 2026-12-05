extends MenuPage

const MASCOTS := preload("res://assets/illustrations/mascots.svg")

var _tournament_progress: Button
var _tournament_save_hint: Label
var _tournament_exit: Button
var _celebration: GameplayFX
var _celebrated := false


func _ready() -> void:
	super._ready()
	var result := AppState.result
	if result == null:
		SceneRouter.show_main_menu.call_deferred()
		return
	var headline := "Draw!"
	match result.winner:
		GameResult.Winner.PLAYER_ONE:
			headline = "You Win!" if solo() else "Player 1 wins!"
		GameResult.Winner.PLAYER_TWO:
			headline = "Computer Wins!" if solo() else "Player 2 wins!"
	var subtitle := AppState.selected_game.display_name
	if solo():
		subtitle += " · " + AiDifficulty.display_name(session.difficulty)
	if session.family != null:
		subtitle += " · Family Mode"
	if not result is TicTacToeResult:
		var art := BattleUI.illustration(MASCOTS, Vector2(0, 143))
		body.add_child(art)
		_celebration = GameplayFX.attach(art)
	add_heading(headline, subtitle)
	if session.family != null:
		var help := BattleUI.label("★ Player %d · %s\n%s" % [
			session.family.assisted_player, session.family.title(), session.family.badge(session.game_id),
		], 25, BattleUI.MUTED)
		help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_child(help)

	if result is TicTacToeResult:
		var board := TicTacToeBoard.new()
		board.name = &"FinalBoard"
		board.custom_minimum_size.y = 460
		body.add_child(board)
		board.show_position(result.board, result.winning_cells)
		if not session.is_tournament():
			body.add_child(BattleUI.label(BattleUI.series_caption(AppState.session), 24))
	else:
		var scores := HBoxContainer.new()
		scores.add_child(_score_card(1, result.player_one_score, BattleUI.CORAL_LIGHT))
		scores.add_child(_score_card(2, result.player_two_score, BattleUI.SKY_LIGHT))
		body.add_child(scores)
		if not result.detail.is_empty():
			var detail := BattleUI.label(result.detail, 25, BattleUI.MUTED)
			detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			body.add_child(detail)

	if session.is_tournament():
		_tournament_save_hint = BattleUI.label("Couldn’t save this result. Check device storage and retry.", 24)
		_tournament_save_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_child(_tournament_save_hint)
		_tournament_progress = BattleUI.button("", _continue_tournament, &"CoralButton")
		_tournament_progress.name = &"ViewTournament"
		body.add_child(_tournament_progress)
		BattleUI.motion_button(_tournament_progress)
		_tournament_exit = BattleUI.button("Exit Tournament", SceneRouter.confirm_tournament_exit, &"QuietButton")
		_tournament_exit.name = &"ExitTournament"
		body.add_child(_tournament_exit)
		_update_tournament_controls()
		return

	_present_result()
	var again := BattleUI.button("Play Again", SceneRouter.request_replay, &"CoralButton")
	again.name = &"PlayAgain"
	body.add_child(again)
	BattleUI.motion_button(again)
	if result is TicTacToeResult:
		var reset := BattleUI.button(
			"Reset Match", SceneRouter.start_game.bind(session.mode, session.difficulty, session.family), &"QuietButton"
		)
		reset.name = &"ResetMatch"
		body.add_child(reset)
	if solo():
		var mode := BattleUI.button(
			"Change Mode or Difficulty", SceneRouter.show_modes.bind(session.game_id), &"QuietButton"
		)
		mode.name = &"ChangeMode"
		body.add_child(mode)
	if session.family != null:
		var setup := BattleUI.button(
			"Change Assistance", SceneRouter.show_modes.bind(session.game_id, session.family), &"QuietButton"
		)
		setup.name = &"ChangeAssistance"
		body.add_child(setup)
	add_menu_button().name = &"MainMenu"


func _score_card(player: int, score: int, fill: Color) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", BattleUI.surface(fill))
	var padding := BattleUI.inset(panel, 20, 26)
	var labels := VBoxContainer.new()
	labels.add_theme_constant_override("separation", 2)
	padding.add_child(labels)
	labels.add_child(BattleUI.label(player_name(player), 27))
	labels.add_child(BattleUI.display(str(score), 78))
	return panel


func _continue_tournament() -> void:
	if is_inside_tree() and SceneRouter.show_tournament_after_result() != OK:
		SceneRouter.show_tournament_error()


func _notification(what: int) -> void:
	super._notification(what)
	if _tournament_progress != null and (what == NOTIFICATION_APPLICATION_RESUMED \
			or what == NOTIFICATION_APPLICATION_FOCUS_IN):
		_update_tournament_controls()


func _update_tournament_controls() -> void:
	var pending := TournamentManager.result_pending()
	var unfinished := TournamentManager.has_unfinished()
	_tournament_save_hint.visible = pending
	_tournament_exit.visible = unfinished
	if pending:
		_tournament_progress.text = "Retry Saving Result"
	else:
		_tournament_progress.text = "View Standings" if unfinished else "View Championship"

	_tournament_progress.accessibility_name = _tournament_progress.text
	if not pending:
		_present_result()


func _present_result() -> void:
	if _celebrated:
		return
	_celebrated = true
	tree_exiting.connect(AudioManager.stop)
	var winner := AppState.result.winner
	if _celebration != null:
		var accent := BattleUI.GOLD
		if winner == GameResult.Winner.PLAYER_ONE:
			accent = BattleUI.CORAL
		elif winner == GameResult.Winner.PLAYER_TWO:
			accent = BattleUI.SKY
		_celebration.celebrate(accent)
	AudioManager.play(AudioManager.Cue.DRAW if winner == GameResult.Winner.DRAW else AudioManager.Cue.WIN)
