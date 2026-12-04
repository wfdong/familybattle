class_name GameRegistry
extends RefCounted

var _games: Array[GameDefinition] = [
	GameDefinition.new(
		&"tap_battle", "Tap Battle", "Tap fast in a ten-second face-off.",
		GameDefinition.Availability.PLAYABLE, "res://games/tap_battle/tap_battle.tscn",
		[GameMode.Kind.LOCAL_TWO_PLAYER, GameMode.Kind.SINGLE_PLAYER, GameMode.Kind.FAMILY]
	),
	GameDefinition.new(
		&"air_hockey", "Air Hockey", "Drag your paddle. First to five goals wins.",
		GameDefinition.Availability.PLAYABLE, "res://games/air_hockey/air_hockey.tscn",
		[GameMode.Kind.LOCAL_TWO_PLAYER, GameMode.Kind.SINGLE_PLAYER, GameMode.Kind.FAMILY]
	),
	GameDefinition.new(
		&"tic_tac_toe", "Tic Tac Toe", "Take turns lining up three in a row.",
		GameDefinition.Availability.PLAYABLE, "res://games/tic_tac_toe/tic_tac_toe.tscn",
		[GameMode.Kind.LOCAL_TWO_PLAYER, GameMode.Kind.SINGLE_PLAYER, GameMode.Kind.FAMILY], true
	),
	GameDefinition.new(
		&"reaction_battle", "Reaction Battle", "Wait for green. First to three points wins.",
		GameDefinition.Availability.PLAYABLE, "res://games/reaction_battle/reaction_battle.tscn",
		[GameMode.Kind.LOCAL_TWO_PLAYER, GameMode.Kind.SINGLE_PLAYER, GameMode.Kind.FAMILY]
	),
	GameDefinition.new(
		&"sumo_battle", "Sumo Battle", "Push your rival out of the shrinking ring.",
		GameDefinition.Availability.PLAYABLE, "res://games/sumo_battle/sumo_battle.tscn",
		[GameMode.Kind.LOCAL_TWO_PLAYER, GameMode.Kind.SINGLE_PLAYER, GameMode.Kind.FAMILY]
	),
	GameDefinition.new(
		&"fishing_battle", "Fishing Battle", "Watch for bites and reel in the biggest catch.",
		GameDefinition.Availability.PLAYABLE, "res://games/fishing_battle/fishing_battle.tscn",
		[GameMode.Kind.LOCAL_TWO_PLAYER, GameMode.Kind.SINGLE_PLAYER, GameMode.Kind.FAMILY]
	),
]


func all() -> Array[GameDefinition]:
	return _games.duplicate()


func find(game_id: StringName) -> GameDefinition:
	for game in _games:
		if game.id == game_id:
			return game
	return null
