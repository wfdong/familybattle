class_name TicTacToeResult
extends GameResult

var board: PackedInt32Array
var winning_cells: PackedInt32Array


func _init(
	winner_player: GameSession.Player, final_board: PackedInt32Array, line: PackedInt32Array
) -> void:
	super._init(
		1 if winner_player == GameSession.Player.ONE else 0,
		1 if winner_player == GameSession.Player.TWO else 0
	)
	board = final_board.duplicate()
	winning_cells = line.duplicate()
