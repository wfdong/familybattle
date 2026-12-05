extends Node

var active: TournamentSession
var recovery_issue := false
var save_error := OK
var save_path := TournamentSave.PATH

var _game: GameSession
var _pending: GameResult


func _ready() -> void:
	load_progress()


func load_progress() -> void:
	_game = null
	_pending = null
	save_error = OK
	active = TournamentSave.read(save_path, AppState.registry) if FileAccess.file_exists(save_path) else null
	recovery_issue = active == null and FileAccess.file_exists(save_path)


func start(config: TournamentConfig, games: PackedStringArray) -> Error:
	if has_unfinished() or recovery_issue or _pending != null:
		return ERR_ALREADY_IN_USE
	var candidate := TournamentSession.fresh(config, games, AppState.registry)
	if candidate == null:
		return ERR_INVALID_DATA
	if not PurchaseManager.can_resume_tournament(candidate):
		return ERR_UNAUTHORIZED
	return _commit(candidate)


func has_unfinished() -> bool:
	return active != null and active.status != TournamentSession.Status.COMPLETED


func launch() -> GameSession:
	if not has_unfinished() or _pending != null or _game != null or active.attempt == TournamentSession.MAX_ATTEMPT:
		return null
	if not PurchaseManager.can_resume_tournament(active):
		return null
	var payload := active.encode()
	payload.status = TournamentSession.Status.IN_PROGRESS
	payload.attempt = active.attempt + 1
	if _commit(TournamentSession.decode(payload, AppState.registry)) != OK:
		return null
	var config := active.config
	_game = GameSession.new(active.next_game(), config.mode, config.difficulty, config.family(),
		active.id, active.index(), active.attempt)
	return _game


func accept(game: GameSession, result: GameResult) -> Error:
	if active == null or active.status != TournamentSession.Status.IN_PROGRESS or game == null \
			or game != _game or _pending != null:
		return ERR_UNAVAILABLE
	if game.tournament_id != active.id or game.tournament_slot != active.index() \
			or game.tournament_attempt != active.attempt or game.game_id != active.next_game():
		return ERR_INVALID_PARAMETER
	if result == null or not TournamentSession.valid_match_score(String(game.game_id),
			result.player_one_score, result.player_two_score):
		return ERR_INVALID_DATA
	# Keep independent scores for retry, even if the original result is displayed.
	_pending = GameResult.new(result.player_one_score, result.player_two_score)
	_game = null
	return retry()


func retry() -> Error:
	if _pending == null:
		return OK
	var payload := active.encode()
	payload.rounds.append({"id": active.id, "game": String(active.next_game()), "slot": active.index(),
		"attempt": active.attempt, "one": _pending.player_one_score, "two": _pending.player_two_score,
		"winner": int(_pending.winner)})
	payload.index = active.index() + 1
	payload.status = TournamentSession.Status.COMPLETED if payload.index == payload.games.size() \
		else TournamentSession.Status.BETWEEN_GAMES
	var error := _commit(TournamentSession.decode(payload, AppState.registry))
	if error == OK:
		_pending = null
	return error


func result_pending() -> bool:
	return _pending != null


func save_and_leave() -> Error:
	var error := OK
	if result_pending():
		error = retry()
	elif active != null:
		error = TournamentSave.write(save_path, active)
	save_error = error
	if error == OK:
		_game = null
	return error


func release_game() -> void:
	_game = null


func abandon() -> Error:
	save_error = TournamentSave.clear(save_path)
	if save_error == OK:
		active = null
		_game = null
		_pending = null
		recovery_issue = false
	return save_error


func _commit(candidate: TournamentSession) -> Error:
	if candidate == null:
		return ERR_INVALID_DATA
	save_error = TournamentSave.write(save_path, candidate)
	if save_error == OK:
		active = candidate
	return save_error


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and active != null:
		if result_pending():
			retry()
		else:
			save_error = TournamentSave.write(save_path, active)
