extends RefCounted

const P := GameSession.Player
const FULL := 0b111111111
const LINES := [0b000000111, 0b000111000, 0b111000000, 0b001001001,
	0b010010010, 0b100100100, 0b100010001, 0b001010100]


static func run(check: Callable) -> void:
	var cpu := TicTacToeAI.new(AiDifficulty.Level.HARD, 922)
	var oracle: Dictionary[int, int] = {}
	for starter in [P.ONE, P.TWO]:
		var visited: Dictionary[int, bool] = {}
		var stats := {"cpu_turns": 0, "suboptimal": 0, "illegal": 0}
		var hints := {"turns": 0, "suboptimal": 0, "illegal": 0}
		_verify_board(0, 0, starter, cpu, visited, oracle, stats, hints)
		print("AI REVIEW TIC TAC TOE ORACLE, %s starts: %d unique positions, %s" % [
			"human" if starter == P.ONE else "CPU", visited.size(), str(stats)])
		check.call("Hard Tic Tac Toe agrees with an independent bitboard oracle on every reachable CPU turn when %s starts" % (
			"human" if starter == P.ONE else "CPU"),
			visited.size() == 5_478 and stats.cpu_turns > 2_000 and stats.suboptimal == 0 and stats.illegal == 0)
		print("FAMILY TIC TAC TOE ORACLE, Player %d starts: %s" % [starter, str(hints)])
		check.call("Family Super Help agrees with the independent bitboard oracle for both players when Player %d starts" % starter,
			hints.turns == 4_520 and hints.suboptimal == 0 and hints.illegal == 0)


static func _verify_board(one: int, two: int, turn: int, cpu: TicTacToeAI,
		visited: Dictionary[int, bool], oracle: Dictionary[int, int], stats: Dictionary, hints: Dictionary) -> void:
	var key := _key(one, two, turn)
	if visited.has(key):
		return
	visited[key] = true
	var occupied := one | two
	if _wins(one) or _wins(two) or occupied == FULL:
		return
	var board := PackedInt32Array()
	for cell in 9:
		var bit := 1 << cell
		board.append(P.ONE if (one & bit) != 0 else (P.TWO if (two & bit) != 0 else P.NONE))
	var optimum := _value(one, two, turn, oracle)
	var hint := cpu.suggest(board, turn as GameSession.Player, FamilyModeConfig.Level.SUPER)
	hints.turns += 1
	if hint < 0 or hint > 8 or (occupied & (1 << hint)) != 0:
		hints.illegal += 1
	else:
		var mark := 1 << hint
		var after := _value(one | mark, two, P.TWO, oracle) if turn == P.ONE else _value(one, two | mark, P.ONE, oracle)
		if after != optimum:
			hints.suboptimal += 1
	if turn == P.TWO:
		stats.cpu_turns += 1
		var choices := cpu.optimal_moves(board)
		if choices.is_empty() or not choices.has(cpu.choose(board)):
			stats.illegal += 1
		for cell in choices:
			if cell < 0 or cell > 8 or (occupied & (1 << cell)) != 0:
				stats.illegal += 1
			elif _value(one, two | (1 << cell), P.ONE, oracle) != optimum:
				stats.suboptimal += 1
	# Enumerate all legal choices for both sides, including non-optimal CPU moves.
	for cell in 9:
		var bit := 1 << cell
		if (occupied & bit) == 0:
			if turn == P.ONE:
				_verify_board(one | bit, two, P.TWO, cpu, visited, oracle, stats, hints)
			else:
				_verify_board(one, two | bit, P.ONE, cpu, visited, oracle, stats, hints)


static func _value(one: int, two: int, turn: int, oracle: Dictionary[int, int]) -> int:
	if _wins(one):
		return -1
	if _wins(two):
		return 1
	var occupied := one | two
	if occupied == FULL:
		return 0
	var key := _key(one, two, turn)
	if oracle.has(key):
		return oracle[key]
	var best := 1 if turn == P.ONE else -1
	for cell in 9:
		var bit := 1 << cell
		if (occupied & bit) != 0:
			continue
		if turn == P.ONE:
			best = mini(best, _value(one | bit, two, P.TWO, oracle))
		else:
			best = maxi(best, _value(one, two | bit, P.ONE, oracle))
	oracle[key] = best
	return best


static func _wins(mark: int) -> bool:
	for line: int in LINES:
		if (mark & line) == line:
			return true
	return false


static func _key(one: int, two: int, turn: int) -> int:
	return one | (two << 9) | (turn << 18)
