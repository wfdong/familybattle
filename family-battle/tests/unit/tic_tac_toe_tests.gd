extends RefCounted

const Player := GameSession.Player
const InputFixtures := preload("res://tests/unit/touch_tests.gd")
const DrawMoves := [0, 1, 2, 4, 3, 5, 7, 6, 8]
const NinthWin := [0, 1, 4, 2, 3, 5, 7, 6, 8]
const ExpectedLines := [
	[0, 1, 2], [3, 4, 5], [6, 7, 8],
	[0, 3, 6], [1, 4, 7], [2, 5, 8],
	[0, 4, 8], [2, 4, 6],
]
const A_CELL := Vector2(20, 20)
const B_CELL := Vector2(120, 20)


static func run(check: Callable) -> void:
	var rules := TicTacToeRules.new()
	check.call("Tic Tac Toe starts with an empty board and Player 1",
		rules.board.count(Player.NONE) == 9 and rules.turn == Player.ONE and rules.result() == null)
	check.call("Tic Tac Toe places X then hands the turn to Player 2",
		rules.place(0) and rules.board[0] == Player.ONE and rules.turn == Player.TWO)
	check.call("Tic Tac Toe rejects an occupied cell without changing turn",
		not rules.place(0) and rules.board[0] == Player.ONE and rules.turn == Player.TWO)
	check.call("Tic Tac Toe rejects invalid indices without changing turn",
		not rules.place(-1) and not rules.place(9) and rules.turn == Player.TWO)
	check.call("Tic Tac Toe places O then hands the turn back to Player 1",
		rules.place(1) and rules.board[1] == Player.TWO and rules.turn == Player.ONE)
	for player: GameSession.Player in [Player.ONE, Player.TWO]:
		for line: Array in ExpectedLines:
			rules = TicTacToeRules.new(player)
			var fillers: Array[int] = []
			for index in 9:
				if index not in line:
					fillers.append(index)
			for index: int in [line[0], fillers[0], line[1], fillers[1], line[2]]:
				rules.place(index)
			check.call("Tic Tac Toe Player %d wins line %s and subsequent moves are rejected" % [player, line],
				rules.finished and rules.winner == player and rules.winning_cells == PackedInt32Array(line)
				and not rules.place(fillers[2]) and rules.result() != null)
	rules = TicTacToeRules.new()
	for cell in DrawMoves:
		rules.place(cell)
	check.call("Tic Tac Toe full board draw terminates without a line",
		rules.finished and rules.result().winner == GameResult.Winner.DRAW
		and rules.winning_cells.is_empty() and not rules.place(1))
	rules = TicTacToeRules.new()
	for cell in NinthWin:
		rules.place(cell)
	check.call("Tic Tac Toe evaluates a ninth-move win before draw",
		rules.finished and rules.result().winner == GameResult.Winner.PLAYER_ONE
		and rules.winning_cells == PackedInt32Array([0, 4, 8]))

	var session := GameSession.new(&"tic_tac_toe", GameMode.Kind.LOCAL_TWO_PLAYER)
	session.record_result(rules.result())
	check.call("Tic Tac Toe replay keeps counters and alternates the starter",
		session.player_one_wins == 1 and session.starting_player() == Player.TWO)
	rules = TicTacToeRules.new(session.starting_player())
	for cell in DrawMoves:
		rules.place(cell)
	session.record_result(rules.result())
	check.call("Tic Tac Toe draw counts once and alternates back to Player 1",
		session.player_one_wins == 1 and session.player_two_wins == 0 and session.draws == 1
		and session.starting_player() == Player.ONE)
	_input_cases(check)


static func _input_cases(check: Callable) -> void:
	var router := TicTacToeBoardInput.new()
	var cycle := 1
	check.call("Board requires a matching release for a deliberate move",
		router.route(InputFixtures.touch(0, A_CELL, false), _cell_at, cycle) == -1
		and router.route(InputFixtures.touch(0, A_CELL), _cell_at, cycle) == -1
		and router.route(InputFixtures.touch(0, A_CELL), _cell_at, cycle) == -1
		and router.route(InputFixtures.touch(0, A_CELL, false), _cell_at, cycle) == 0
		and router.route(InputFixtures.touch(0, A_CELL, false), _cell_at, cycle) == -1)
	router.accept_move(cycle)
	router.route(InputFixtures.touch(1, B_CELL), _cell_at, cycle)
	check.call("Board rejects a second gesture in the accepted turn cycle",
		router.route(InputFixtures.touch(1, B_CELL, false), _cell_at, cycle + 1) == -1)

	cycle += 2
	router.route(InputFixtures.touch(2, A_CELL), _cell_at, cycle)
	router.route(InputFixtures.touch(3, B_CELL), _cell_at, cycle)
	check.call("Board rejects both gestures when fingers overlap",
		router.route(InputFixtures.touch(2, A_CELL, false), _cell_at, cycle) == -1
		and router.route(InputFixtures.touch(3, B_CELL, false), _cell_at, cycle + 1) == -1)

	router.route(InputFixtures.touch(4, A_CELL), _cell_at, cycle)
	var drag := InputEventScreenDrag.new()
	drag.index = 4
	drag.position = B_CELL
	router.route(drag, _cell_at, cycle)
	check.call("Board drag cancels the move even if the finger returns to the origin",
		router.route(InputFixtures.touch(4, A_CELL, false), _cell_at, cycle) == -1)

	router.route(InputFixtures.touch(5, A_CELL), _cell_at, cycle)
	var cancelled := InputFixtures.touch(5, A_CELL, false)
	cancelled.canceled = true
	check.call("Board cancellation and index reuse require a fresh deliberate gesture",
		router.route(cancelled, _cell_at, cycle) == -1
		and router.route(InputFixtures.touch(5, B_CELL), _cell_at, cycle + 1) == -1
		and router.route(InputFixtures.touch(5, B_CELL, false), _cell_at, cycle + 1) == 1)

	router.route(InputFixtures.touch(6, A_CELL), _cell_at, cycle)
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.device = InputEvent.DEVICE_ID_EMULATION
	mouse.pressed = true
	mouse.position = B_CELL
	check.call("Board ignores touch-to-mouse emulation without invalidating the real gesture",
		router.route(mouse, _cell_at, cycle) == -1
		and router.route(InputFixtures.touch(6, A_CELL, false), _cell_at, cycle) == 0)
	router.route(InputFixtures.touch(7, A_CELL), _cell_at, cycle)
	router.clear(cycle)
	check.call("Board restoration discards stale releases and same-cycle contacts",
		router.route(InputFixtures.touch(7, A_CELL, false), _cell_at, cycle) == -1
		and router.route(InputFixtures.touch(8, A_CELL), _cell_at, cycle) == -1
		and router.route(InputFixtures.touch(8, A_CELL, false), _cell_at, cycle + 1) == -1)


static func _cell_at(position: Vector2) -> int:
	return 0 if position.x < 100.0 else 1
