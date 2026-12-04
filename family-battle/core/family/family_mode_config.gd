class_name FamilyModeConfig
extends RefCounted
## The router creates a fresh, validated selection. Public fields are read-only.

enum Level { LITTLE, MORE, SUPER }

const TITLES := ["A Little Help", "More Help", "Super Help"]
const DESCRIPTIONS := ["A small boost.", "A bigger boost.", "The most help."]
const TAP := [125, 150, 200]
const REACTION_MS := [150, 300, 500]
const HOCKEY_PADDLE := [110, 120, 130]
const HOCKEY_GOAL := [95, 90, 80]
const SUMO_MASS := [110, 120, 135]
const SUMO_ACCEL := [105, 110, 115]
const FISH_WINDOW := [125, 160, 200]
const HINTS := ["Winning moves", "Wins and blocks", "Best available move"]
const TAP_LABELS := ["1.25×", "1.5×", "2×"]
const FISH_LABELS := ["1.25×", "1.6×", "2×"]

var assisted_player: int:
	get:
		return _player
var level: int:
	get:
		return _level

var _player: int
var _level: int


func _init(player: int, assistance: int) -> void:
	_player = player
	_level = assistance


static func valid(player: int, assistance: int) -> bool:
	return (player == 1 or player == 2) and assistance >= Level.LITTLE and assistance <= Level.SUPER


func applies_to(player: int) -> bool:
	return player == assisted_player


func title() -> String:
	return TITLES[level]


func badge(game: StringName) -> String:
	match game:
		&"tap_battle":
			return TAP_LABELS[level] + " points"
		&"reaction_battle":
			return "−%d ms" % REACTION_MS[level]
		&"tic_tac_toe":
			return "Move hints"
		&"air_hockey":
			return "Paddle %d%% · goal %d%%" % [HOCKEY_PADDLE[level], HOCKEY_GOAL[level]]
		&"sumo_battle":
			return "Mass %d%% · accel. %d%%" % [SUMO_MASS[level], SUMO_ACCEL[level]]
		&"fishing_battle":
			return FISH_LABELS[level] + " reel time"
	return title()


func preview(game: StringName) -> String:
	match game:
		&"tap_battle":
			return "Each valid tap earns %s points. Totals round to the nearest whole point." % TAP_LABELS[level]
		&"reaction_battle":
			return "%d ms is subtracted from a valid reaction, down to zero. Early taps still count as false starts." % REACTION_MS[level]
		&"tic_tac_toe":
			return "%s: %s. The player still makes every move." % [title(), HINTS[level].to_lower()]
		&"air_hockey":
			return "Paddle radius is %d%% of standard. The goal this player defends is %d%% as wide." % [HOCKEY_PADDLE[level], HOCKEY_GOAL[level]]
		&"sumo_battle":
			return "The fighter has %d%% of standard mass and %d%% of standard acceleration. Maximum speed stays the same." % [SUMO_MASS[level], SUMO_ACCEL[level]]
		&"fishing_battle":
			return "The reel-in window lasts %s as long. Fish, scores and match time stay the same." % FISH_LABELS[level]
	return ""
