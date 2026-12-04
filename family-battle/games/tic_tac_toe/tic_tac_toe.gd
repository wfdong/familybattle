class_name TicTacToe
extends DuelScreen

const Player := GameSession.Player

var rules: TicTacToeRules
var board_input := TicTacToeBoardInput.new()
var cpu: TicTacToeAI
var _cpu_elapsed := 0
var _hint_ai: TicTacToeAI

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
	if solo():
		cpu = TicTacToeAI.new(session.difficulty, tournament_ai_seed())
	if session != null and session.family != null:
		_hint_ai = TicTacToeAI.new(AiDifficulty.Level.HARD, 0)
	set_process(cpu != null)
	rules = TicTacToeRules.new(session.starting_player() if session != null else Player.ONE)
	_suspended = not can_interact()
	var padding := BattleUI.inset(content, 24, 18)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 12)
	padding.add_child(stack)

	stack.add_child(_player_banner(2, BattleUI.SKY_LIGHT))
	stack.add_child(BattleUI.display("Tic Tac Toe", 46))
	stack.add_child(BattleUI.label("Get three in a row.", 23, BattleUI.MUTED))
	_turn = BattleUI.label("", 34)
	stack.add_child(_turn)
	_board = TicTacToeBoard.new()
	_board.name = &"Board"
	_board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(_board)
	if session != null and not session.is_tournament():
		stack.add_child(BattleUI.label(BattleUI.series_caption(session), 24))
	stack.add_child(_player_banner(1, BattleUI.CORAL_LIGHT))
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_child(buttons)
	var menu := game_menu_button(_pause_for_exit)
	menu.name = &"MainMenu"
	_resume = BattleUI.button("Resume", _resume_board)
	_resume.name = &"Resume"
	motion_controls([menu, _resume])
	for button in [menu, _resume]:
		button.custom_minimum_size.x = 188
		buttons.add_child(button)
	_update_controls()


func _player_banner(player: int, fill: Color) -> PanelContainer:
	var banner := PanelContainer.new()
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.custom_minimum_size.y = 66
	banner.add_theme_stylebox_override("panel", BattleUI.box(fill, 20))
	var mark := "X" if player == 1 else "O"
	var label := BattleUI.label("%s  ·  %s" % [player_caption(player), mark], 29)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	banner.add_child(BattleUI.face_opponent(label) if player == 2 and not solo() else label)
	return banner


func _input(event: InputEvent) -> void:
	if not is_node_ready() or not can_interact() or _suspended or rules.finished or _cpu_turn():
		return
	var cycle := Engine.get_process_frames()
	var cell := board_input.route(event, _board.cell_at, cycle)
	if cell != TicTacToeBoardInput.NO_CELL and _place(cell):
		board_input.accept_move(cycle)


func _cpu_turn() -> bool:
	return cpu != null and rules.turn == Player.TWO


func _process(delta: float) -> void:
	if not can_interact() or _suspended or rules.finished or not _cpu_turn():
		return
	if cpu.schedule.deadline == AiSchedule.NONE:
		cpu.schedule.arm(_cpu_elapsed, TicTacToeAI.THINK)
	_cpu_elapsed += roundi(delta * 1_000_000)
	if cpu.schedule.take(_cpu_elapsed) != AiSchedule.NONE:
		board_input.clear(Engine.get_process_frames())
		_place(cpu.choose(rules.board))


func _place(cell: int) -> bool:
	if not rules.place(cell):
		return false
	_update_controls()
	_board.mark_played(cell)
	if not rules.finished:
		AudioManager.play(AudioManager.Cue.PLACE)
	if rules.finished:
		AudioManager.vibrate_round_end()
		_show_results.call_deferred(rules.result())
	return true


func _pause_match() -> void:
	board_input.clear(Engine.get_process_frames())
	if not rules.finished:
		_suspended = true
		_board.settle_marks()
		AudioManager.stop()


func _exit_tree() -> void:
	board_input.clear(Engine.get_process_frames())
	Input.use_accumulated_input = _previous_input_accumulation


func _resume_board() -> void:
	if _suspended and can_interact():
		board_input.clear(Engine.get_process_frames())
		_suspended = false
		_update_controls()


func _update_controls() -> void:
	_board.show_position(rules.board)
	if _hint_ai != null and not _suspended and not rules.finished and session.family.applies_to(rules.turn):
		_board.show_hint(_hint_ai.suggest(rules.board, rules.turn, session.family.level))
	_resume.visible = _suspended
	_resume.disabled = not can_interact()
	if _suspended:
		_turn.text = "Paused"
	elif solo():
		_turn.text = "Computer is thinking  ·  O" if _cpu_turn() else "Your turn  ·  X"
	else:
		_turn.text = "Player %d’s turn  ·  %s" % [rules.turn, "X" if rules.turn == Player.ONE else "O"]


func _show_results(result: GameResult) -> void:
	if is_inside_tree() and get_tree().current_scene == self:
		SceneRouter.show_results(result, session)


func _pause_for_exit() -> void:
	_pause_match()
	_update_controls()
