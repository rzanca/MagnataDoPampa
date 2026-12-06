class_name AutosaveService
extends RefCounted


func save_json_dict(file_path: String, payload: Dictionary) -> bool:
	if file_path == "":
		return false
	var f: FileAccess = FileAccess.open(file_path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(payload, "\t"))
	f.close()
	return true


func load_json_dict(file_path: String) -> Dictionary:
	if file_path == "" or not FileAccess.file_exists(file_path):
		return {}
	var f: FileAccess = FileAccess.open(file_path, FileAccess.READ)
	if f == null:
		return {}
	var raw: String = f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(raw)
	if parsed is Dictionary:
		return parsed as Dictionary
	return {}


func clear_autosave(file_path: String) -> void:
	if file_path == "":
		return
	var abs_path: String = ProjectSettings.globalize_path(file_path)
	if abs_path != "" and FileAccess.file_exists(abs_path):
		DirAccess.remove_absolute(abs_path)


func has_valid_autosave(file_path: String) -> bool:
	var data: Dictionary = load_json_dict(file_path)
	return not data.is_empty() and data.has("players")


func get_autosave_summary(file_path: String) -> Dictionary:
	var d: Dictionary = load_json_dict(file_path)
	if d.is_empty():
		return {}
	var raw_p: Variant = d.get("players", [])
	if not (raw_p is Array) or (raw_p as Array).is_empty():
		return {}
	return {
		"exists": true,
		"round": maxi(1, int(d.get("current_round", 1))),
		"players_count": (raw_p as Array).size(),
		"rules_mode": str(d.get("game_rules_mode", "dynamic")),
		"team_mode": str(d.get("team_mode", "ffa")),
		"saved_at": str(d.get("saved_at", ""))
	}
