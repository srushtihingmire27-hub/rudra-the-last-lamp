extends Node
## SaveSystem — JSON checkpoints in user:// plus a small profile of endings.
## One autosave/checkpoint slot is plenty for a single-night game.

const SAVE_PATH := "user://rudra_save.json"
const PROFILE_PATH := "user://rudra_profile.json"


func _ready() -> void:
	_load_profile()


# ------------------------------------------------------------------ Save data
func save_checkpoint() -> void:
	var data := {
		"version": 1,
		"state": GameState.to_dict(),
		"saved_at": Time.get_datetime_string_from_system(),
	}
	_write_json(SAVE_PATH, data)


func load_checkpoint() -> Dictionary:
	var data := _read_json(SAVE_PATH)
	if data.is_empty() or not data.has("state"):
		return {}
	return data


func has_checkpoint() -> bool:
	return not load_checkpoint().is_empty()


func clear_checkpoint() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(SAVE_PATH)


# ------------------------------------------------------------------ Profile
func _load_profile() -> void:
	var data := _read_json(PROFILE_PATH)
	for e in data.get("endings_seen", []):
		if not GameState.endings_seen.has(str(e)):
			GameState.endings_seen.append(str(e))


func record_ending(ending_id: String) -> void:
	GameState.mark_ending_seen(ending_id)
	_write_json(PROFILE_PATH, {"endings_seen": GameState.endings_seen.duplicate()})


# ------------------------------------------------------------------ Helpers
func _write_json(path: String, data: Dictionary) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_warning("Could not write %s" % path)
		return
	f.store_string(JSON.stringify(data, "\t"))
	f.close()


func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var text := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(text)
	if parsed is Dictionary:
		return parsed
	return {}
