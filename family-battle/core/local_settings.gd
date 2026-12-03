class_name LocalSettings
extends RefCounted

var sound_enabled := true
var vibration_enabled := true


func load_from(path: String) -> Error:
	sound_enabled = true
	vibration_enabled = true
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
	return OK


func save_to(path: String) -> Error:
	var temporary_path := path + ".tmp"
	var file := FileAccess.open(temporary_path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	var data := JSON.stringify({"sound": sound_enabled, "vibration": vibration_enabled})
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


func _read_toggle(data: Dictionary, key: String) -> bool:
	var value: Variant = data.get(key, true)
	return value if value is bool else true
