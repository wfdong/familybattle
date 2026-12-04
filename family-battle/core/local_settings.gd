class_name LocalSettings
extends RefCounted

var sound_enabled := true
var vibration_enabled := true
var reduced_motion := false
var ai_difficulty := AiDifficulty.Level.EASY


func load_from(path: String) -> Error:
	sound_enabled = true
	vibration_enabled = true
	reduced_motion = false
	ai_difficulty = AiDifficulty.Level.EASY
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return FileAccess.get_open_error()
	var json := JSON.new()
	var error := json.parse(file.get_as_text())
	file.close()
	if error != OK:
		return error
	if not json.data is Dictionary:
		return ERR_INVALID_DATA
	var data: Dictionary = json.data
	sound_enabled = _read_toggle(data, "sound")
	vibration_enabled = _read_toggle(data, "vibration")
	reduced_motion = _read_toggle(data, "reduced_motion", false)
	var saved_level: Variant = data.get("ai_difficulty")
	if saved_level is float or saved_level is int:
		var candidate := int(saved_level)
		if float(candidate) == float(saved_level) and AiDifficulty.valid(candidate):
			ai_difficulty = candidate as AiDifficulty.Level
	return OK


func save_to(path: String) -> Error:
	var temporary_path := path + ".tmp"
	var file := FileAccess.open(temporary_path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	var data := JSON.stringify({
		"sound": sound_enabled, "vibration": vibration_enabled, "ai_difficulty": ai_difficulty,
		"reduced_motion": reduced_motion,
	})
	var stored := file.store_string(data)
	file.close()

	# Godot's Unix file backend can miss a buffered write failure on close.
	var error := ERR_FILE_CANT_WRITE
	if stored:
		var saved := FileAccess.open(temporary_path, FileAccess.READ)
		if saved != null:
			var contents := saved.get_as_text()
			saved.close()
			if contents == data:
				error = DirAccess.rename_absolute(temporary_path, path)
	if error != OK:
		DirAccess.remove_absolute(temporary_path)
	return error


func _read_toggle(data: Dictionary, key: String, fallback := true) -> bool:
	var value: Variant = data.get(key, fallback)
	return value if value is bool else fallback
