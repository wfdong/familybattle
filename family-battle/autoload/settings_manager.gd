extends Node

const SETTINGS_PATH := "user://settings.json"

var preferences := LocalSettings.new()


func _ready() -> void:
	preferences.load_from(SETTINGS_PATH)


func set_ai_difficulty(level: int) -> Error:
	if not AiDifficulty.valid(level):
		return ERR_INVALID_PARAMETER
	preferences.ai_difficulty = level as AiDifficulty.Level
	return preferences.save_to(SETTINGS_PATH)


func set_sound_enabled(enabled: bool) -> Error:
	preferences.sound_enabled = enabled
	if not enabled:
		AudioManager.stop()
	return preferences.save_to(SETTINGS_PATH)


func set_vibration_enabled(enabled: bool) -> Error:
	preferences.vibration_enabled = enabled
	return preferences.save_to(SETTINGS_PATH)


func set_reduced_motion(enabled: bool) -> Error:
	preferences.reduced_motion = enabled
	return preferences.save_to(SETTINGS_PATH)
