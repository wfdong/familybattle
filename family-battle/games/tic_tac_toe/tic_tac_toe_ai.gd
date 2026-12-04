class_name TicTacToeAI
extends RefCounted

const P := GameSession.Player
const THINK := Vector2i(350_000, 750_000)
const NO_CELL := -1

var schedule: AiSchedule
var _level: int
var _positions: Dictionary[int, int] = {}


func _init(level: int, seed_value: Variant = null) -> void:
	_level = level
	schedule = AiSchedule.new(seed_value)


func choose(board: PackedInt32Array) -> int:
	var legal := _legal_cells(board)
	if legal.is_empty() or _winner(board) != P.NONE:
		return NO_CELL
	match _level:
		AiDifficulty.Level.HARD:
			return _pick(optimal_moves(board))
		AiDifficulty.Level.NORMAL:
			for mark: int in [P.TWO, P.ONE]:
				var tactical := _immediate_win(board, legal, mark)
				if tactical != NO_CELL:
					return tactical
			if schedule.rng.randf() < 0.72:
				if board[4] == P.NONE:
					return 4
				var corners := PackedInt32Array()
				for cell in legal:
					if cell in [0, 2, 6, 8]:
						corners.append(cell)
				if not corners.is_empty():
					return _pick(corners)
		AiDifficulty.Level.EASY:
			if schedule.rng.randf() < 0.25:
				var win := _immediate_win(board, legal, P.TWO)
				if win != NO_CELL:
					return win
	return _pick(legal)


func suggest(board: PackedInt32Array, player: GameSession.Player, level: int) -> int:
	var legal := _legal_cells(board)
	if legal.is_empty() or _winner(board) != P.NONE:
		return NO_CELL
	var win := _immediate_win(board, legal, player)
	if win != NO_CELL or level == FamilyModeConfig.Level.LITTLE:
		return win
	var other := P.TWO if player == P.ONE else P.ONE
	if level == FamilyModeConfig.Level.MORE:
		return _immediate_win(board, legal, other)
	var work := board.duplicate()
	if player == P.ONE:
		for cell in work.size():
			if work[cell] != P.NONE:
				work[cell] = P.ONE if work[cell] == P.TWO else P.TWO
	var optimal := optimal_moves(work)
	return optimal[0] if not optimal.is_empty() else NO_CELL


func optimal_moves(board: PackedInt32Array) -> PackedInt32Array:
	var options := PackedInt32Array()
	if _winner(board) != P.NONE:
		return options
	var work := board.duplicate()
	var best := -100
	for cell in _legal_cells(work):
		work[cell] = P.TWO
		var score := _solve(work, P.ONE)
		work[cell] = P.NONE
		if score > best:
			options.clear()
			best = score
		if score == best:
			options.append(cell)
	return options


func _solve(board: PackedInt32Array, turn: int) -> int:
	var key := turn
	var free := 0
	for mark in board:
		key = key * 3 + mark
		free += int(mark == P.NONE)
	if _positions.has(key):
		return _positions[key]
	var won := _winner(board)
	if won != P.NONE:
		return 10 + free if won == P.TWO else -10 - free
	if free == 0:
		return 0
	var best := -100 if turn == P.TWO else 100
	var next := P.ONE if turn == P.TWO else P.TWO
	for cell in board.size():
		if board[cell] != P.NONE:
			continue
		board[cell] = turn
		var score := _solve(board, next)
		board[cell] = P.NONE
		best = maxi(best, score) if turn == P.TWO else mini(best, score)
	_positions[key] = best
	return best


func _immediate_win(board: PackedInt32Array, legal: PackedInt32Array, mark: int) -> int:
	var work := board.duplicate()
	for cell in legal:
		work[cell] = mark
		if _winner(work) == mark:
			return cell
		work[cell] = P.NONE
	return NO_CELL


func _winner(board: PackedInt32Array) -> int:
	for line in TicTacToeRules.WINNING_LINES:
		var first: int = board[line[0]]
		if first != P.NONE and first == board[line[1]] and first == board[line[2]]:
			return first
	return P.NONE


func _legal_cells(board: PackedInt32Array) -> PackedInt32Array:
	var cells := PackedInt32Array()
	for cell in board.size():
		if board[cell] == P.NONE:
			cells.append(cell)
	return cells


func _pick(cells: PackedInt32Array) -> int:
	return cells[schedule.rng.randi_range(0, cells.size() - 1)] if not cells.is_empty() else NO_CELL
