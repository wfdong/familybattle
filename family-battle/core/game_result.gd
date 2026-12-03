class_name GameResult
extends RefCounted

enum Winner { DRAW, PLAYER_ONE, PLAYER_TWO }

var player_one_score: int
var player_two_score: int
var detail := ""
var winner: Winner:
	get:
		if player_one_score == player_two_score:
			return Winner.DRAW
		return Winner.PLAYER_ONE if player_one_score > player_two_score else Winner.PLAYER_TWO


func _init(first_score: int, second_score: int) -> void:
	player_one_score = first_score
	player_two_score = second_score
