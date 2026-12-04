extends Node

var registry := GameRegistry.new()
var selected_game: GameDefinition
var session: GameSession
var result: GameResult
var family_setup: FamilyModeConfig
var application_suspended := false
var application_focused := true


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED:
			application_suspended = true
		NOTIFICATION_APPLICATION_RESUMED:
			application_suspended = false
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			application_focused = false
		NOTIFICATION_APPLICATION_FOCUS_IN:
			application_focused = true
