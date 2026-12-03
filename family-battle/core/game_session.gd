class_name GameSession
extends RefCounted

enum Player { NONE, ONE, TWO }

var game_id: StringName
var mode: GameMode.Kind


func _init(selected_game: StringName, selected_mode: GameMode.Kind) -> void:
	game_id = selected_game
	mode = selected_mode
