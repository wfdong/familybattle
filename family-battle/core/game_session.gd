class_name GameSession
extends RefCounted

enum Player { NONE, ONE, TWO }

var game_id: StringName
var mode: GameMode.Kind
var player_one_wins := 0
var player_two_wins := 0
var draws := 0


func _init(selected_game: StringName, selected_mode: GameMode.Kind) -> void:
	game_id = selected_game
	mode = selected_mode


func starting_player() -> Player:
	var completed := player_one_wins + player_two_wins + draws
	return Player.ONE if completed % 2 == 0 else Player.TWO


func record_result(result: GameResult) -> void:
	match result.winner:
		GameResult.Winner.PLAYER_ONE:
			player_one_wins += 1
		GameResult.Winner.PLAYER_TWO:
			player_two_wins += 1
		GameResult.Winner.DRAW:
			draws += 1
