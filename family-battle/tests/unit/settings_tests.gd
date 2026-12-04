extends RefCounted


static func run(check: Callable) -> void:
	var path := OS.get_temp_dir().path_join(
		"family_battle_settings_%d_%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	)
	var settings := LocalSettings.new()
	settings.sound_enabled = false
	settings.vibration_enabled = false
	check.call("Missing settings restores defaults", settings.load_from(path) == ERR_FILE_NOT_FOUND
		and settings.sound_enabled and settings.vibration_enabled)
	check.call("First-time CPU difficulty is Easy", settings.ai_difficulty == AiDifficulty.Level.EASY)

	settings.sound_enabled = false
	settings.vibration_enabled = true
	var restored := LocalSettings.new()
	check.call("Settings persist to disk", settings.save_to(path) == OK
		and restored.load_from(path) == OK and not restored.sound_enabled and restored.vibration_enabled)
	settings.sound_enabled = true
	settings.vibration_enabled = false
	check.call("Saving replaces previous settings", settings.save_to(path) == OK
		and restored.load_from(path) == OK and restored.sound_enabled and not restored.vibration_enabled)

	check.call("Corrupted settings restore safe defaults", _write(path, "{ broken")
		and restored.load_from(path) != OK and restored.sound_enabled and restored.vibration_enabled)
	check.call("Invalid setting types default independently", _write(path, '{"sound":"off","vibration":false}')
		and restored.load_from(path) == OK and restored.sound_enabled and not restored.vibration_enabled)
	settings.ai_difficulty = AiDifficulty.Level.HARD
	check.call("The last CPU difficulty persists with the device settings",
		settings.save_to(path) == OK and restored.load_from(path) == OK and restored.ai_difficulty == AiDifficulty.Level.HARD)
	check.call("An invalid saved difficulty safely falls back to Easy",
		_write(path, '{"ai_difficulty":1.2}') and restored.load_from(path) == OK
		and restored.ai_difficulty == AiDifficulty.Level.EASY)
	check.call("Valid JSON with a non-object root restores safe defaults", _write(path, "[]")
		and restored.load_from(path) == ERR_INVALID_DATA
		and restored.sound_enabled and restored.vibration_enabled)
	check.call("A new save repairs the corrupted settings file", settings.save_to(path) == OK
		and restored.load_from(path) == OK and restored.sound_enabled and not restored.vibration_enabled)

	var temporary_path := path + ".tmp"
	check.call("An abandoned temporary write leaves the saved settings intact",
		_write(temporary_path, '{"sound":false,"vibration":true}')
		and restored.load_from(path) == OK and restored.sound_enabled and not restored.vibration_enabled)
	DirAccess.remove_absolute(temporary_path)
	var directory_error := DirAccess.make_dir_absolute(temporary_path)
	settings.sound_enabled = false
	check.call("A blocked settings write reports failure and preserves prior settings",
		directory_error == OK and settings.save_to(path) != OK
		and restored.load_from(path) == OK and restored.sound_enabled and not restored.vibration_enabled)
	DirAccess.remove_absolute(temporary_path)
	settings.reduced_motion = true
	check.call("Reduced Motion persists with the other local preferences", settings.save_to(path) == OK
		and restored.load_from(path) == OK and restored.reduced_motion)
	check.call("A pre-V0.8 settings file keeps animations enabled by default", _write(path, '{"sound":false}')
		and restored.load_from(path) == OK and not restored.reduced_motion and not restored.sound_enabled)
	check.call("Invalid Reduced Motion values default independently", _write(path, '{"reduced_motion":"on","vibration":false}')
		and restored.load_from(path) == OK and not restored.reduced_motion and not restored.vibration_enabled)
	DirAccess.remove_absolute(path)


static func _write(path: String, data: String) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(data)
	file.close()
	return true
