class_name GameDefinition
extends RefCounted

enum Availability { PLAYABLE, COMING_SOON }

var id: StringName
var display_name: String
var description: String
var supported_modes: Array[GameMode.Kind]
var availability: Availability
var scene_path: String


func _init(
	game_id: StringName,
	title: String,
	summary: String,
	status: Availability = Availability.COMING_SOON,
	path: String = "",
	modes: Array[GameMode.Kind] = []
) -> void:
	id = game_id
	display_name = title
	description = summary
	availability = status
	scene_path = path
	supported_modes = modes


func supports(mode: GameMode.Kind) -> bool:
	return availability == Availability.PLAYABLE and not scene_path.is_empty() and mode in supported_modes
