extends MenuPage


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

	var again := BattleUI.button("Play Again", SceneRouter.play_again)
	again.name = &"PlayAgain"
	body.add_child(again)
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
	panel.add_theme_stylebox_override("panel", BattleUI.box(fill, 32, BattleUI.NAVY, 3))
	var padding := BattleUI.inset(panel, 20, 26)
	var labels := VBoxContainer.new()
	labels.add_theme_constant_override("separation", 2)
	padding.add_child(labels)
	labels.add_child(BattleUI.label(player_name(player), 27))
	labels.add_child(BattleUI.label(str(score), 74))
	return panel
