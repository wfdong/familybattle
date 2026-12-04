class_name TournamentConfig
extends RefCounted

enum Cup { QUICK, FAMILY, GRAND }

const LENGTHS := [3, 5, 6]
const TITLES := ["Quick Cup", "Family Cup", "Grand Cup"]
const MODE_TITLES := ["2 Players", "1 Player", "Family Mode"]

var cup: int:
	get:
		return _cup
var mode: GameMode.Kind:
	get:
		return _mode
var difficulty: int:
	get:
		return _difficulty

var _cup: int
var _mode: GameMode.Kind
var _difficulty: int
var _assisted: int
var _help: int


func _init(
	type: int, gameplay: GameMode.Kind, level: int = AiDifficulty.Level.NONE,
	player: int = 0, assistance: int = -1
) -> void:
	_cup = type
	_mode = gameplay
	_difficulty = level
	_assisted = player
	_help = assistance


func valid() -> bool:
	if cup < 0 or cup >= LENGTHS.size():
		return false
	match mode:
		GameMode.Kind.LOCAL_TWO_PLAYER:
			return difficulty == AiDifficulty.Level.NONE and _assisted == 0 and _help == -1
		GameMode.Kind.SINGLE_PLAYER:
			return AiDifficulty.valid(difficulty) and _assisted == 0 and _help == -1
		GameMode.Kind.FAMILY:
			return difficulty == AiDifficulty.Level.NONE and FamilyModeConfig.valid(_assisted, _help)
	return false


func family() -> FamilyModeConfig:
	return FamilyModeConfig.new(_assisted, _help) if mode == GameMode.Kind.FAMILY else null


func player_name(player: int) -> String:
	if mode == GameMode.Kind.SINGLE_PLAYER:
		return "You" if player == 1 else "Computer"
	return "Player %d" % player


func description() -> String:
	var label: String = MODE_TITLES[mode]
	if mode == GameMode.Kind.SINGLE_PLAYER:
		label += " · " + AiDifficulty.display_name(difficulty)
	elif mode == GameMode.Kind.FAMILY:
		label += " · Player %d · %s" % [_assisted, family().title()]
	return label


func encode() -> Array:
	return [cup, int(mode), difficulty, _assisted, _help]


static func decode(value: Variant) -> TournamentConfig:
	if not value is Array or value.size() != 5:
		return null
	for number: Variant in value:
		if not is_integer(number, -1, 5):
			return null
	var config := TournamentConfig.new(int(value[0]), int(value[1]) as GameMode.Kind,
		int(value[2]), int(value[3]), int(value[4]))
	return config if config.valid() else null


static func sequence(
	config: TournamentConfig, registry: GameRegistry, random: RandomNumberGenerator
) -> PackedStringArray:
	var eligible := PackedStringArray()
	if config == null or not config.valid():
		return eligible
	for game in registry.all():
		if game.supports(config.mode) and ResourceLoader.exists(game.scene_path, "PackedScene") and game.id not in eligible:
			eligible.append(game.id)
	var count: int = LENGTHS[config.cup]
	if eligible.size() < count:
		return PackedStringArray()
	# Fisher–Yates selects without replacement using a dedicated RNG.
	for index in range(eligible.size() - 1, 0, -1):
		var other := random.randi_range(0, index)
		var temp := eligible[index]
		eligible[index] = eligible[other]
		eligible[other] = temp
	return eligible.slice(0, count)


static func is_integer(value: Variant, minimum: int, maximum: int) -> bool:
	return (value is int or value is float) and value >= minimum and value <= maximum and floor(value) == value
