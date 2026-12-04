class_name GameSession
extends RefCounted

enum Player { NONE, ONE, TWO }

var game_id: StringName
var mode: GameMode.Kind
var difficulty: int
var tournament_id: String:
	get:
		return _tournament_id
var tournament_slot: int:
	get:
		return _tournament_slot
var tournament_attempt: int:
	get:
		return _tournament_attempt

var _tournament_id: String
var _tournament_slot: int
var _tournament_attempt: int
var family: FamilyModeConfig:
	get:
		return _family

var _family: FamilyModeConfig
var player_one_wins := 0
var player_two_wins := 0
var draws := 0


func _init(
	selected_game: StringName, selected_mode: GameMode.Kind, selected_difficulty: int = AiDifficulty.Level.EASY,
	assistance: FamilyModeConfig = null, cup_id: String = "", slot: int = -1, attempt: int = 0
) -> void:
	game_id = selected_game
	mode = selected_mode
	_tournament_id = cup_id
	_tournament_slot = slot
	_tournament_attempt = attempt
	if mode == GameMode.Kind.FAMILY and assistance != null and FamilyModeConfig.valid(assistance.assisted_player, assistance.level):
		_family = assistance
	difficulty = AiDifficulty.Level.NONE
	if is_solo():
		difficulty = selected_difficulty if AiDifficulty.valid(selected_difficulty) else AiDifficulty.Level.EASY


func is_solo() -> bool:
	return mode == GameMode.Kind.SINGLE_PLAYER


func player_name(player: int) -> String:
	if is_solo():
		return "You" if player == Player.ONE else "Computer"
	return "Player %d" % player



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


func is_tournament() -> bool:
	return not tournament_id.is_empty()


func tournament_seed(stream: String) -> int:
	# The slot and stream stay fixed when an interrupted match restarts.
	return ("%s/%d/%s" % [tournament_id, tournament_slot, stream]).sha256_text().substr(0, 15).hex_to_int()
