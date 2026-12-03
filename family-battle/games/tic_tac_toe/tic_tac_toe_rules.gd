class_name TicTacToeRules
extends RefCounted

const Player := GameSession.Player
const CELL_COUNT := 9
const WINNING_LINES := [
	[0, 1, 2], [3, 4, 5], [6, 7, 8],
	[0, 3, 6], [1, 4, 7], [2, 5, 8],
	[0, 4, 8], [2, 4, 6],
]

var turn: GameSession.Player
var board := PackedInt32Array([0, 0, 0, 0, 0, 0, 0, 0, 0])
var winning_cells := PackedInt32Array()
var winner := Player.NONE
var finished := false

var _moves := 0


func _init(starting_player: GameSession.Player = Player.ONE) -> void:
	turn = Player.TWO if starting_player == Player.TWO else Player.ONE


func place(cell: int) -> bool:
	if finished or cell < 0 or cell >= CELL_COUNT or board[cell] != Player.NONE:
		return false
	board[cell] = turn
	_moves += 1
	for line in WINNING_LINES:
		if board[line[0]] == turn and board[line[1]] == turn and board[line[2]] == turn:
			winning_cells = PackedInt32Array(line)
			winner = turn
			finished = true
			return true
	finished = _moves == CELL_COUNT
	if not finished:
		turn = Player.TWO if turn == Player.ONE else Player.ONE
	return true


func result() -> TicTacToeResult:
	return TicTacToeResult.new(winner, board, winning_cells) if finished else null
