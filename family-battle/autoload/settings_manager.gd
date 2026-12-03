extends Node

const SETTINGS_PATH := "user://settings.json"

var preferences := LocalSettings.new()


func _ready() -> void:
	preferences.load_from(SETTINGS_PATH)


func set_sound_enabled(enabled: bool) -> Error:
	preferences.sound_enabled = enabled
	return preferences.save_to(SETTINGS_PATH)


func set_vibration_enabled(enabled: bool) -> Error:
	preferences.vibration_enabled = enabled
	return preferences.save_to(SETTINGS_PATH)
