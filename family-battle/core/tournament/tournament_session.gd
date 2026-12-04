class_name TournamentSession
extends RefCounted

enum Status { BETWEEN_GAMES, IN_PROGRESS, COMPLETED }

const SCHEMA := 1
const MAX_ATTEMPT := 2147483647
const MAX_SCORE := 2147483647

var config: TournamentConfig:
	get:
		return _config
var id: String:
	get:
		return _id
var status: Status:
	get:
		return _status
var attempt: int:
	get:
		return _attempt

var _config: TournamentConfig
var _id: String
var _games: PackedStringArray
var _rounds: Array[Dictionary] = []
var _status := Status.BETWEEN_GAMES
var _attempt := 0


func games() -> PackedStringArray:
	return _games.duplicate()


func rounds() -> Array[Dictionary]:
	return _rounds.duplicate(true)


func index() -> int:
	return _rounds.size()


func next_game() -> StringName:
	return StringName(_games[index()]) if index() < _games.size() else &""


func points() -> Vector2i:
	var total := Vector2i.ZERO
	for round_result in _rounds:
		match int(round_result.winner):
			GameResult.Winner.PLAYER_ONE:
				total.x += 3
			GameResult.Winner.PLAYER_TWO:
				total.y += 3
			GameResult.Winner.DRAW:
				total += Vector2i.ONE
	return total


func counts() -> Vector3i:
	var total := Vector3i.ZERO
	for round_result in _rounds:
		match int(round_result.winner):
			GameResult.Winner.PLAYER_ONE:
				total.x += 1
			GameResult.Winner.PLAYER_TWO:
				total.y += 1
			GameResult.Winner.DRAW:
				total.z += 1
	return total


func headline() -> String:
	var score := points()
	if score.x == score.y:
		return "Tournament Draw!" if config.mode == GameMode.Kind.SINGLE_PLAYER else "Joint Champions!"
	if config.mode == GameMode.Kind.SINGLE_PLAYER:
		return "You Are the Champion!" if score.x > score.y else "Computer Wins!"
	return "%s Is the Champion!" % config.player_name(1 if score.x > score.y else 2)


func encode() -> Dictionary:
	return {"schema": SCHEMA, "id": id, "config": config.encode(), "games": Array(_games),
		"index": index(), "status": int(status), "attempt": attempt, "rounds": rounds()}


static func fresh(
	configuration: TournamentConfig, sequence: PackedStringArray, registry: GameRegistry
) -> TournamentSession:
	if configuration == null:
		return null
	return decode({"schema": SCHEMA, "id": Crypto.new().generate_random_bytes(16).hex_encode(),
		"config": configuration.encode(), "games": Array(sequence), "index": 0,
		"status": Status.BETWEEN_GAMES, "attempt": 0, "rounds": []}, registry)


static func decode(value: Variant, registry: GameRegistry) -> TournamentSession:
	if not value is Dictionary or not TournamentConfig.is_integer(value.get("schema"), SCHEMA, SCHEMA):
		return null
	if not value.get("id") is String or value.id.length() != 32 or not value.id.is_valid_hex_number(false):
		return null
	var settings := TournamentConfig.decode(value.get("config"))
	if settings == null or not value.get("games") is Array or not value.get("rounds") is Array:
		return null
	var length: int = TournamentConfig.LENGTHS[settings.cup]
	if value.games.size() != length or not TournamentConfig.is_integer(value.get("index"), 0, length):
		return null
	var completed := int(value.index)
	if value.rounds.size() != completed or value.has("points"):
		return null
	if not TournamentConfig.is_integer(value.get("status"), Status.BETWEEN_GAMES, Status.COMPLETED):
		return null
	if not TournamentConfig.is_integer(value.get("attempt"), 0, MAX_ATTEMPT):
		return null
	var state := int(value.status) as Status
	var attempts := int(value.attempt)
	if (state == Status.COMPLETED) != (completed == length):
		return null
	if attempts < completed + int(state == Status.IN_PROGRESS):
		return null

	var session := TournamentSession.new()
	session._id = value.id
	session._config = settings
	session._status = state
	session._attempt = attempts
	var previous_attempt := 0
	for position in length:
		var game_id: Variant = value.games[position]
		if not game_id is String or game_id in session._games:
			return null
		var game := registry.find(StringName(game_id))
		if game == null or not game.supports(settings.mode) or not ResourceLoader.exists(game.scene_path, "PackedScene"):
			return null
		session._games.append(game_id)
		if position < completed:
			var record: Variant = value.rounds[position]
			var limit := attempts - int(state == Status.IN_PROGRESS)
			if not _valid_record(record, session.id, game_id, position, previous_attempt, limit):
				return null
			previous_attempt = int(record.attempt)
			session._rounds.append({"id": session.id, "game": game_id, "slot": position,
				"attempt": previous_attempt, "one": int(record.one), "two": int(record.two),
				"winner": int(record.winner)})
	# Between matches, the last committed attempt is the latest launch.
	if state != Status.IN_PROGRESS and previous_attempt != attempts:
		return null
	return session


static func _valid_record(
	record: Variant, session_id: String, game: String, slot: int, previous: int, limit: int
) -> bool:
	return record is Dictionary and record.get("id") is String and record.id == session_id \
		and record.get("game") is String and record.game == game \
		and TournamentConfig.is_integer(record.get("slot"), slot, slot) \
		and TournamentConfig.is_integer(record.get("attempt"), previous + 1, limit) \
		and TournamentConfig.is_integer(record.get("one"), 0, MAX_SCORE) and TournamentConfig.is_integer(record.get("two"), 0, MAX_SCORE) \
		and TournamentConfig.is_integer(record.get("winner"), GameResult.Winner.DRAW, GameResult.Winner.PLAYER_TWO) \
		and GameResult.new(int(record.one), int(record.two)).winner == int(record.winner) \
		and valid_match_score(game, int(record.one), int(record.two))


static func valid_match_score(game: String, one: int, two: int) -> bool:
	if one < 0 or two < 0 or one > MAX_SCORE or two > MAX_SCORE:
		return false
	var lead := maxi(one, two)
	match game:
		"tic_tac_toe":
			return one + two <= 1
		"air_hockey":
			return lead == 5 and mini(one, two) < lead
		"sumo_battle", "reaction_battle":
			return lead == 3 and mini(one, two) < lead
		"tap_battle", "fishing_battle":
			return true
	return false
