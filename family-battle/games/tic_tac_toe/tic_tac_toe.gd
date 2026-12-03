class_name TicTacToe
extends SafeScreen

const Player := GameSession.Player

var rules: TicTacToeRules
var board_input := TicTacToeBoardInput.new()

var _board: TicTacToeBoard
var _turn: Label
var _resume: Button
var _suspended := false
var _previous_input_accumulation := true


func _enter_tree() -> void:
	# A coalesced drag can hide a trip away from a cell and back.
	_previous_input_accumulation = Input.use_accumulated_input
	Input.use_accumulated_input = false


func _ready() -> void:
	super._ready()
	var session := AppState.session
	rules = TicTacToeRules.new(session.starting_player() if session != null else Player.ONE)
	var padding := BattleUI.inset(content, 24, 18)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 12)
	padding.add_child(stack)

	stack.add_child(_player_banner(2, BattleUI.SKY_LIGHT))
	stack.add_child(BattleUI.label("Tic Tac Toe", 46))
	_turn = BattleUI.label("", 34)
	stack.add_child(_turn)
	_board = TicTacToeBoard.new()
	_board.name = &"Board"
	_board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(_board)
	stack.add_child(BattleUI.label(BattleUI.series_caption(session) if session != null else "", 24))
	stack.add_child(_player_banner(1, BattleUI.CORAL_LIGHT))
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_child(buttons)
	var menu := BattleUI.button("Main Menu", SceneRouter.show_main_menu, &"QuietButton")
	menu.name = &"MainMenu"
	_resume = BattleUI.button("Resume", _resume_board)
	_resume.name = &"Resume"
	for button in [menu, _resume]:
		button.custom_minimum_size.x = 188
		buttons.add_child(button)
	_refresh()


func _player_banner(player: int, fill: Color) -> PanelContainer:
	var banner := PanelContainer.new()
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.custom_minimum_size.y = 66
	banner.add_theme_stylebox_override("panel", BattleUI.box(fill, 20))
	var mark := "X" if player == 1 else "O"
	var label := BattleUI.label("PLAYER %d  ·  %s" % [player, mark], 29)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	banner.add_child(BattleUI.face_opponent(label) if player == 2 else label)
	return banner


func _input(event: InputEvent) -> void:
	if not is_node_ready() or _suspended or rules.finished:
		return
	var cycle := Engine.get_process_frames()
	var cell := board_input.route(event, _board.cell_at, cycle)
	if cell == TicTacToeBoardInput.NO_CELL or not rules.place(cell):
		return
	board_input.accept_move(cycle)
	_refresh()
	if rules.finished:
		AudioManager.play(AudioManager.Cue.FINISH)
		AudioManager.vibrate_round_end()
		_show_results.call_deferred(rules.result())


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		board_input.clear(Engine.get_process_frames())
		if is_node_ready() and not rules.finished:
			_suspended = true
			_refresh()


func _exit_tree() -> void:
	board_input.clear(Engine.get_process_frames())
	Input.use_accumulated_input = _previous_input_accumulation


func _resume_board() -> void:
	if _suspended:
		board_input.clear(Engine.get_process_frames())
		_suspended = false
		_refresh()


func _refresh() -> void:
	_board.show_position(rules.board)
	_resume.visible = _suspended
	if _suspended:
		_turn.text = "Paused"
	else:
		_turn.text = "Player %d’s turn  ·  %s" % [rules.turn, "X" if rules.turn == Player.ONE else "O"]


func _show_results(result: GameResult) -> void:
	if is_inside_tree() and get_tree().current_scene == self:
		SceneRouter.show_results(result)
