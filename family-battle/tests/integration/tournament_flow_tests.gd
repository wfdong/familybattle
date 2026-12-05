extends RefCounted

const TEST_PATH := "user://tournament-automated-test.json"
const Manager := preload("res://autoload/tournament_manager.gd")
const LOCAL := GameMode.Kind.LOCAL_TWO_PLAYER
const SOLO := GameMode.Kind.SINGLE_PLAYER
const FAMILY := GameMode.Kind.FAMILY


static func run(check: Callable) -> void:
	var manager := Manager.new()
	manager.save_path = TEST_PATH
	manager.abandon()
	DirAccess.remove_absolute(TEST_PATH + ".tmp")
	_configuration(check)
	_recovery(manager, check)
	_championship(manager, check)
	_simulate(manager, check)
	_draw_distributions(manager, check)
	manager.abandon()
	manager.free()


static func _configuration(check: Callable) -> void:
	var registry: GameRegistry = AppState.registry
	var random := RandomNumberGenerator.new()
	random.seed = 700
	var grand := TournamentConfig.new(TournamentConfig.Cup.GRAND, LOCAL)
	var sequence := PurchaseManager.tournament_sequence(grand, registry, random)
	check.call("Grand Cup samples all six eligible games exactly once",
		sequence.size() == 6 and _unique(sequence) and registry.all().all(func(game: GameDefinition) -> bool:
			return game.id in sequence))
	random.seed = 700
	seed(839)
	var first := randi()
	var after_reshuffle := PurchaseManager.tournament_sequence(grand, registry, random)
	var second := randi()
	seed(839)
	check.call("Seeded shuffle reproduces the list without consuming game-global random values",
		sequence == after_reshuffle and first == randi() and second == randi())
	randomize()
	check.call("A further pre-start shuffle changes the seeded preview",
		sequence != PurchaseManager.tournament_sequence(grand, registry, random))
	check.call("Configuration rejects unknown cups, modes, difficulty and assistance or mixed fields",
		not TournamentConfig.new(-1, LOCAL).valid()
		and not TournamentConfig.new(1, 4 as GameMode.Kind).valid()
		and not TournamentConfig.new(0, SOLO, 3).valid()
		and not TournamentConfig.new(0, FAMILY, -1, 3, 0).valid()
		and not TournamentConfig.new(0, FAMILY, -1, 1, -1).valid()
		and not TournamentConfig.new(0, LOCAL, 0).valid())
	var bad_registry := GameRegistry.new()
	bad_registry.find(&"tap_battle").supported_modes = [SOLO]
	check.call("Grand Cup refuses insufficient eligible games and rejects unsupported saved entries",
		PurchaseManager.tournament_sequence(grand, bad_registry, random).is_empty()
		and TournamentSession.fresh(grand, sequence, bad_registry) == null)
	var session := TournamentSession.fresh(grand, sequence, registry)
	var altered := session.games()
	altered.reverse()
	var config_data := session.config.encode()
	config_data[0] = 0
	check.call("Active sequence and serialized configuration are detached snapshots",
		session.games() == sequence and session.config.cup == TournamentConfig.Cup.GRAND)
	check.call("Scoring data rejects unfinished fixed-target matches and invalid raw scores",
		not TournamentSession.valid_match_score("sumo_battle", 1, 1)
		and not TournamentSession.valid_match_score("reaction_battle", 3, 3)
		and not TournamentSession.valid_match_score("air_hockey", 4, 0)
		and not TournamentSession.valid_match_score("tic_tac_toe", 1, 1)
		and not TournamentSession.valid_match_score("fishing_battle", 0, -1))


static func _recovery(manager: Node, check: Callable) -> void:
	manager.load_progress()
	check.call("Missing save leaves new tournament setup available", manager.active == null and not manager.recovery_issue)
	var canonical := PackedStringArray(["tap_battle", "tic_tac_toe", "reaction_battle"])
	var config := TournamentConfig.new(TournamentConfig.Cup.QUICK, LOCAL)
	var saved: Error = manager.start(config, canonical)
	check.call("Tournament is written before any match launches", saved == OK and FileAccess.file_exists(TEST_PATH))
	var original_id: String = manager.active.id
	manager.load_progress()
	check.call("Relaunch before game one restores the exact configuration, sequence and zero points",
		manager.active.id == original_id and manager.active.games() == canonical
		and manager.active.index() == 0 and manager.active.points() == Vector2i.ZERO)
	var first: GameSession = manager.launch()
	check.call("An unfinished cup blocks both duplicate launches and replacement starts",
		first != null and manager.launch() == null and manager.start(config, canonical) == ERR_ALREADY_IN_USE)
	manager.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	check.call("Normal suspension preserves the live attempt instead of starting a new match",
		manager.active.attempt == first.tournament_attempt and manager.launch() == null)
	_write(TEST_PATH + ".tmp", "{partial")
	manager.load_progress()
	var second: GameSession = manager.launch()
	check.call("A partial temporary file leaves the committed save readable and restarts the same slot",
		second != null and second.tournament_slot == 0 and second.game_id == first.game_id
		and second.tournament_seed("fishing") == first.tournament_seed("fishing")
		and second.tournament_seed("computer") != second.tournament_seed("fishing")
		and second.tournament_attempt != first.tournament_attempt and manager.active.points() == Vector2i.ZERO)
	var wrong := GameSession.new(&"tic_tac_toe", LOCAL, -1, null, original_id, 0, second.tournament_attempt)
	var foreign := GameSession.new(second.game_id, LOCAL, -1, null, "another cup", 0, second.tournament_attempt)
	check.call("Wrong game, wrong tournament, and previous attempt results cannot score",
		manager.accept(first, GameResult.new(8, 1)) != OK
		and manager.accept(wrong, GameResult.new(1, 0)) != OK
		and manager.accept(foreign, GameResult.new(8, 1)) != OK and manager.active.index() == 0)
	check.call("Negative scores cannot be accepted from the active game",
		manager.accept(second, GameResult.new(-1, 0)) == ERR_INVALID_DATA)
	DirAccess.make_dir_absolute(TEST_PATH + ".tmp")
	var rejected: Error = manager.accept(second, GameResult.new(8, 1))
	check.call("A failed atomic result save retains the pending result and blocks advancement",
		rejected != OK and manager.result_pending() and manager.launch() == null
		and manager.active.index() == 0 and TournamentSave.read(TEST_PATH, AppState.registry).index() == 0)
	DirAccess.remove_absolute(TEST_PATH + ".tmp")
	check.call("Retry commits the original win exactly once",
		manager.retry() == OK and manager.retry() == OK and manager.active.points() == Vector2i(3, 0)
		and manager.accept(second, GameResult.new(8, 1)) != OK)
	manager.load_progress()
	check.call("Termination after commit resumes standings with the next unplayed game",
		manager.active.status == TournamentSession.Status.BETWEEN_GAMES and manager.active.index() == 1
		and manager.active.next_game() == &"tic_tac_toe" and manager.active.points() == Vector2i(3, 0))
	var next: GameSession = manager.launch()
	check.call("Save and Exit retains only committed progress and clears the live match",
		manager.save_and_leave() == OK and manager.accept(next, GameResult.new(0, 0)) != OK)
	manager.load_progress()
	next = manager.launch()
	var draw: Error = manager.accept(next, GameResult.new(0, 0))
	var final: GameSession = manager.launch()
	var below_target: Error = manager.accept(final, GameResult.new(0, 2))
	var final_saved: Error = manager.accept(final, GameResult.new(0, 3))
	manager.load_progress()
	check.call("Draw scores one each, internal round scores zero, and final commit restores local Joint Champions",
		draw == OK and below_target == ERR_INVALID_DATA and final_saved == OK and manager.active.index() == 3
		and manager.active.headline() == "Joint Champions!" and manager.active.points() == Vector2i(4, 4)
		and manager.active.status == TournamentSession.Status.COMPLETED and manager.launch() == null)
	var phantom: Dictionary = manager.active.encode()
	phantom.attempt += 1
	check.call("Completed save rejects a phantom launch after its final result",
		TournamentSession.decode(phantom, AppState.registry) == null)
	var altered: Dictionary = manager.active.encode()
	altered.rounds[0].game = {"unexpected": "tap_battle"}
	check.call("Unexpected JSON types in record identity are rejected safely",
		TournamentSession.decode(altered, AppState.registry) == null)
	altered = manager.active.encode()
	altered.rounds[0].unused = "x".repeat(13_500)
	var normalized := TournamentSession.decode(altered, AppState.registry)
	check.call("Validated results discard unrecognized fields before subsequent saves",
		normalized != null and not normalized.rounds()[0].has("unused"))
	var good: Dictionary = manager.active.encode()
	for field: String in ["schema", "games", "index", "status", "winner", "identity", "attempt", "negative", "points", "config"]:
		var bad := good.duplicate(true)
		match field:
			"schema": bad.schema = 99
			"games": bad.games[0] = bad.games[1]
			"index": bad.index = 2
			"status": bad.status = TournamentSession.Status.IN_PROGRESS
			"winner": bad.rounds[0].winner = 99
			"identity": bad.rounds[0].id = "different"
			"attempt": bad.rounds[1].attempt = bad.rounds[0].attempt
			"negative": bad.rounds[0].one = -1
			"points": bad.points = [90, 90]
			"config": bad.config[2] = 9
		check.call("Saved tournament rejects invalid %s" % field,
			TournamentSession.decode(bad, AppState.registry) == null)
	var unknown := good.duplicate(true)
	unknown.games[0] = "unknown_game"
	check.call("Saved tournament rejects unknown game identifiers",
		TournamentSession.decode(unknown, AppState.registry) == null)
	_write(TEST_PATH, "incomplete json")
	manager.load_progress()
	check.call("Corrupt save is preserved until an explicit discard, and cannot be silently overwritten",
		manager.recovery_issue and manager.start(config, canonical) == ERR_ALREADY_IN_USE
		and FileAccess.get_file_as_string(TEST_PATH) == "incomplete json")
	manager.abandon()
	check.call("Abandonment removes resumable state and the saved file",
		manager.active == null and not FileAccess.file_exists(TEST_PATH) and not manager.recovery_issue)
	var before: Error = manager.start(config, canonical)
	DirAccess.make_dir_absolute(TEST_PATH + ".tmp")
	var failed_launch: GameSession = manager.launch()
	check.call("Failure before launch leaves the persisted game index and state unchanged",
		before == OK and failed_launch == null and manager.active.status == TournamentSession.Status.BETWEEN_GAMES
		and manager.active.attempt == 0)
	DirAccess.remove_absolute(TEST_PATH + ".tmp")
	manager.abandon()


static func _championship(manager: Node, check: Callable) -> void:
	var games := PackedStringArray(["tap_battle", "fishing_battle", "reaction_battle",
		"tic_tac_toe", "air_hockey"])
	var config := TournamentConfig.new(TournamentConfig.Cup.FAMILY, LOCAL)
	manager.start(config, games)
	for slot in 3:
		var won: GameSession = manager.launch()
		manager.accept(won, GameResult.new(3, 0))
	check.call("A secured mathematical lead does not end a Family Cup before all five matches",
		manager.active.points() == Vector2i(9, 0) and manager.active.index() == 3
		and manager.active.status == TournamentSession.Status.BETWEEN_GAMES and manager.launch() != null)
	manager.abandon()
	config = TournamentConfig.new(TournamentConfig.Cup.QUICK, SOLO, AiDifficulty.Level.NORMAL)
	manager.start(config, PackedStringArray(["tap_battle", "fishing_battle", "tic_tac_toe"]))
	for slot in 3:
		var draw: GameSession = manager.launch()
		manager.accept(draw, GameResult.new(0, 0))
	check.call("Tied solo cup is a Tournament Draw with three points each and no extra game",
		manager.active.headline() == "Tournament Draw!" and manager.active.points() == Vector2i(3, 3)
		and manager.active.counts() == Vector3i(0, 0, 3) and manager.launch() == null)
	manager.abandon()


static func _simulate(manager: Node, check: Callable) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 424249
	var configs: Array[TournamentConfig] = []
	for cup in 3:
		configs.append(TournamentConfig.new(cup, LOCAL))
		for level in 3:
			configs.append(TournamentConfig.new(cup, SOLO, level))
		for player in [1, 2]:
			for help in 3:
				configs.append(TournamentConfig.new(cup, FAMILY, -1, player, help))
	var encountered := {}
	var failures := 0
	for run in 130:
		var config := configs[run] if run < configs.size() else configs[random.randi_range(0, configs.size() - 1)]
		var games := PurchaseManager.tournament_sequence(config, AppState.registry, random)
		var passed := _run_simulation(manager, config, games, random, encountered)
		failures += int(not passed)
		check.call("Tournament flow simulation %03d persists exact points and accepts each slot once" % (run + 1), passed)
	check.call("All six existing mini-games are reachable across all 30 supported configurations", encountered.size() == 6)
	print("TOURNAMENT SIMULATION: 30 configuration runs + 100 seeded runs, %d failed, %d games reached" % [
		failures, encountered.size()])


static func _run_simulation(
	manager: Node, config: TournamentConfig, games: PackedStringArray, random: RandomNumberGenerator, reached: Dictionary
) -> bool:
	manager.abandon()
	if games.size() != TournamentConfig.LENGTHS[config.cup] or not _unique(games) or manager.start(config, games) != OK:
		return false
	var total := Vector2i.ZERO
	for position in games.size():
		var game: GameSession = manager.launch()
		if game == null:
			return false
		var stale := game
		if random.randi_range(0, 1) == 1:
			manager.load_progress()
			game = manager.launch()
			if game == null or manager.accept(stale, GameResult.new(0, 0)) == OK:
				return false
		if game.game_id != StringName(games[position]) or game.mode != config.mode or game.difficulty != config.difficulty:
			return false
		if config.mode == FAMILY and (game.family == null or game.family.level != config.family().level
				or game.family.assisted_player != config.family().assisted_player):
			return false
		reached[String(game.game_id)] = true
		var scores := _scores(game.game_id, random.randi_range(0, 2))
		var result := GameResult.new(scores.x, scores.y)
		match result.winner:
			GameResult.Winner.DRAW: total += Vector2i.ONE
			GameResult.Winner.PLAYER_ONE: total.x += 3
			GameResult.Winner.PLAYER_TWO: total.y += 3
		if manager.accept(game, result) != OK or manager.accept(game, result) == OK:
			return false
		if random.randi_range(0, 1) == 1:
			manager.load_progress()
		if manager.active.points() != total or manager.active.index() != position + 1:
			return false
	if manager.active.status != TournamentSession.Status.COMPLETED or manager.launch() != null:
		return false
	return total.x != total.y or manager.active.headline() == ("Tournament Draw!" if config.mode == SOLO else "Joint Champions!")


static func _scores(game: StringName, outcome: int) -> Vector2i:
	var score := 3
	match game:
		&"tic_tac_toe": score = 1
		&"air_hockey": score = 5
	if outcome == 0 and game in [&"tap_battle", &"tic_tac_toe", &"fishing_battle"]:
		return Vector2i.ZERO
	return Vector2i(score, 0) if outcome == 1 else Vector2i(0, score)


static func _draw_distributions(manager: Node, check: Callable) -> void:
	var registry := GameRegistry.new()
	for id in [&"air_hockey", &"reaction_battle", &"sumo_battle"]:
		registry.find(id).availability = GameDefinition.Availability.COMING_SOON
	var random := RandomNumberGenerator.new()
	random.seed = 51079
	var sequences := {}
	var failures := 0
	for distribution in 27:
		manager.abandon()
		var config := TournamentConfig.new(TournamentConfig.Cup.QUICK, LOCAL)
		var games := PurchaseManager.tournament_sequence(config, registry, random)
		sequences[",".join(games)] = true
		var started: Error = manager.start(config, games)
		var expected := Vector2i.ZERO
		var correct := started == OK
		for slot in 3:
			var outcome := int(distribution / pow(3, slot)) % 3
			match outcome:
				0: expected += Vector2i.ONE
				1: expected.x += 3
				2: expected.y += 3
			var first: GameSession = manager.launch()
			manager.load_progress()
			var restored: GameSession = manager.launch()
			var scores := _scores(StringName(games[slot]), outcome)
			var result := GameResult.new(scores.x, scores.y)
			var stale_rejected: bool = manager.accept(first, result) != OK
			var committed: bool = manager.accept(restored, result) == OK
			var duplicate_rejected: bool = manager.accept(restored, result) != OK
			manager.load_progress()
			correct = correct and stale_rejected and committed and duplicate_rejected \
				and manager.active != null and manager.active.points() == expected and manager.active.index() == slot + 1
		correct = correct and manager.active.status == TournamentSession.Status.COMPLETED and manager.launch() == null
		failures += int(not correct)
		check.call("Seeded draw-capable cup distribution %02d scores once across relaunches" % (distribution + 1), correct)
	check.call("Draw-capable seeded cups exercise every ordering of the three games", sequences.size() == 6)
	print("TOURNAMENT REVIEW DISTRIBUTIONS: 27 scenarios, %d sequences, %d failed" % [sequences.size(), failures])


static func _unique(games: PackedStringArray) -> bool:
	var seen := {}
	for game in games:
		seen[game] = true
	return seen.size() == games.size()


static func _write(path: String, contents: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(contents)
		file.close()
