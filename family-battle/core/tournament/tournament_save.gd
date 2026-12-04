class_name TournamentSave
extends RefCounted

const PATH := "user://tournament.json"
const MAX_BYTES := 16384


static func read(path: String, registry: GameRegistry) -> TournamentSession:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() > MAX_BYTES:
		return null
	var json := JSON.new()
	if json.parse(file.get_as_text()) != OK:
		return null
	return TournamentSession.decode(json.data, registry)


static func write(path: String, session: TournamentSession) -> Error:
	var temporary := path + ".tmp"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	var written := file.store_string(JSON.stringify(session.encode()))
	file.flush()
	var error := file.get_error()
	file.close()
	if not written or error != OK:
		return error if error != OK else ERR_FILE_CANT_WRITE
	# Replace in the same directory. An incomplete temporary file is never loaded.
	return DirAccess.rename_absolute(temporary, path)


static func clear(path: String) -> Error:
	if not FileAccess.file_exists(path):
		return OK
	return DirAccess.remove_absolute(path)
