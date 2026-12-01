extends Node
## SaveManager — versioned JSON persistence to user://.
## Corrupt or older saves are handled gracefully.

const SAVE_PATH := "user://orbital_save.json"
const SAVE_VERSION := 1

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

func save_game() -> void:
	var payload := {
		"version": SAVE_VERSION,
		"game": Game.to_dict(),
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		push_error("SaveManager: cannot open save file for writing")
		return
	f.store_string(JSON.stringify(payload, "\t"))
	f.close()

func load_game() -> bool:
	if not has_save():
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return false
	var txt := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(txt)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_warning("SaveManager: save is corrupt, ignoring")
		return false
	Game.from_dict(parsed.get("game", {}))
	return true

func delete_save() -> void:
	if has_save():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))