extends Node

const SAVE_VERSION := 1
const SLOT_COUNT := 3
const SAVE_DIRECTORY := "user://riftbound_saves"
const LEGACY_SAVE_PATH := "user://riftbound_infinite_worlds.save.json"
const LEGACY_BACKUP_PATH := "user://riftbound_infinite_worlds.save.backup.json"
const AUTO_SAVE_INTERVAL := 60.0

var _world: Node
var _player: Node
var _hud: Node
var _active_slot_id := 1
var _autosave_timer := AUTO_SAVE_INTERVAL
var _is_saving := false


func configure(world: Node, player: Node, hud: Node = null, slot_id: int = 1) -> void:
	_world = world
	_player = player
	_hud = hud
	_active_slot_id = clampi(slot_id, 1, SLOT_COUNT)
	_autosave_timer = AUTO_SAVE_INTERVAL
	set_process(true)


func get_active_slot_id() -> int:
	return _active_slot_id


func get_slot_count() -> int:
	return SLOT_COUNT


func get_slot_path(slot_id: int) -> String:
	if slot_id < 1 or slot_id > SLOT_COUNT:
		return ""
	return "%s/slot_%d.json" % [SAVE_DIRECTORY, slot_id]


func get_latest_slot_id() -> int:
	var latest_slot_id := -1
	var latest_timestamp := -1
	for slot in list_slots():
		if not bool(slot.get("valid", false)):
			continue
		var timestamp := int(slot.get("saved_at_unix", 0))
		if timestamp > latest_timestamp:
			latest_timestamp = timestamp
			latest_slot_id = int(slot.get("slot_id", -1))
	return latest_slot_id


func list_slots() -> Array[Dictionary]:
	var slots: Array[Dictionary] = []
	for slot_id in range(1, SLOT_COUNT + 1):
		var candidate := _find_slot_payload(slot_id)
		var occupied := _slot_has_files(slot_id)
		var is_valid := bool(candidate.get("ok", false))
		var payload: Dictionary = candidate.get("data", {}) if is_valid else {}
		var saved_at := int(payload.get("saved_at_unix", 0))
		var companion_count := 0
		var discovered_count := 0
		var world_state = payload.get("world", {})
		if world_state is Dictionary:
			var companions = world_state.get("tamed_creatures", [])
			var discoveries = world_state.get("discovered_creatures", [])
			if companions is Array:
				companion_count = companions.size()
			if discoveries is Array:
				discovered_count = discoveries.size()
		var status := "EMPTY"
		if occupied and not is_valid:
			status = "SAVE NEEDS ATTENTION"
		elif is_valid and bool(candidate.get("recovered_backup", false)):
			status = "BACKUP RECOVERY"
		elif is_valid and str(candidate.get("source", "")) == "legacy":
			status = "LEGACY SAVE"
		elif is_valid:
			status = "READY"
		var summary := "No expedition saved yet."
		if is_valid:
			summary = "World seed %d  •  %d companions  •  %d discoveries" % [
				int(world_state.get("world_seed", 0)) if world_state is Dictionary else 0,
				companion_count,
				discovered_count
			]
		slots.append({
			"slot_id": slot_id,
			"occupied": occupied,
			"valid": is_valid,
			"recovered_backup": bool(candidate.get("recovered_backup", false)),
			"saved_at_unix": saved_at,
			"status": status,
			"summary": summary
		})
	return slots


func load_slot(slot_id: int) -> Dictionary:
	if slot_id < 1 or slot_id > SLOT_COUNT:
		return {"ok": false, "message": "Choose a valid save slot."}
	var candidate := _find_slot_payload(slot_id)
	if not bool(candidate.get("ok", false)):
		return {
			"ok": false,
			"message": "This slot has no valid save. Start a new expedition or delete the damaged slot."
		}
	_active_slot_id = slot_id
	var migrated_legacy := str(candidate.get("source", "")) == "legacy"
	if migrated_legacy:
		var legacy_payload: Dictionary = candidate.get("data", {})
		legacy_payload["slot_id"] = slot_id
		_write_payload_to_slot(slot_id, legacy_payload)
	return {
		"ok": true,
		"data": candidate.get("data", {}),
		"recovered_backup": bool(candidate.get("recovered_backup", false)),
		"migrated_legacy": migrated_legacy,
		"message": "Expedition loaded."
	}


func begin_new_expedition(slot_id: int) -> bool:
	if slot_id < 1 or slot_id > SLOT_COUNT:
		return false
	_active_slot_id = slot_id
	return true


func delete_slot(slot_id: int) -> bool:
	if slot_id < 1 or slot_id > SLOT_COUNT:
		return false
	var paths := [
		get_slot_path(slot_id),
		_get_slot_backup_path(slot_id),
		_get_slot_temp_path(slot_id)
	]
	if slot_id == 1:
		paths.append(LEGACY_SAVE_PATH)
		paths.append(LEGACY_BACKUP_PATH)
	var failed := false
	for path in paths:
		if path.is_empty() or not FileAccess.file_exists(path):
			continue
		var error := DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		if error != OK:
			failed = true
	return not failed


func create_payload(world: Node, player: Node) -> Dictionary:
	if not is_instance_valid(world) or not is_instance_valid(player):
		return {}
	if not world.has_method("get_persistent_state") or not player.has_method("get_persistent_state"):
		return {}
	var world_state: Dictionary = world.call("get_persistent_state")
	var player_state: Dictionary = player.call("get_persistent_state")
	if world_state.is_empty() or player_state.is_empty():
		return {}
	return {
		"schema_version": SAVE_VERSION,
		"slot_id": _active_slot_id,
		"saved_at_unix": int(Time.get_unix_time_from_system()),
		"world": world_state,
		"player": player_state
	}


func parse_payload_text(source: String) -> Dictionary:
	var parser := JSON.new()
	var parse_error := parser.parse(source)
	if parse_error != OK:
		return {
			"ok": false,
			"code": "parse_error",
			"message": "Save data is not valid JSON."
		}
	var payload = parser.data
	if not payload is Dictionary:
		return {
			"ok": false,
			"code": "invalid_shape",
			"message": "Save data has an invalid root structure."
		}
	if int(payload.get("schema_version", -1)) != SAVE_VERSION:
		return {
			"ok": false,
			"code": "unsupported_version",
			"message": "This save was created by an unsupported save version."
		}
	if not payload.get("world", null) is Dictionary or not payload.get("player", null) is Dictionary:
		return {
			"ok": false,
			"code": "invalid_shape",
			"message": "Save data is missing the world or player state."
		}
	if payload.has("slot_id") and (int(payload.get("slot_id", 0)) < 1 or int(payload.get("slot_id", 0)) > SLOT_COUNT):
		return {
			"ok": false,
			"code": "invalid_slot",
			"message": "Save data references an invalid slot."
		}
	return {
		"ok": true,
		"code": "ok",
		"data": payload,
		"message": "Save data validated."
	}


func save_game(show_feedback: bool = true) -> bool:
	if _is_saving:
		return false
	if not is_instance_valid(_world) or not is_instance_valid(_player):
		if show_feedback:
			_notify("SAVE FAILED  /  GAME STATE IS NOT READY")
		return false

	_is_saving = true
	var payload := create_payload(_world, _player)
	var saved := not payload.is_empty() and _write_payload_to_slot(_active_slot_id, payload)
	_is_saving = false
	if not saved:
		if show_feedback:
			_notify("SAVE FAILED  /  SLOT %d WAS NOT CHANGED" % _active_slot_id)
		return false
	_autosave_timer = AUTO_SAVE_INTERVAL
	if show_feedback:
		_notify("GAME SAVED  /  SLOT %d" % _active_slot_id)
	return true


func _write_payload_to_slot(slot_id: int, payload: Dictionary) -> bool:
	if slot_id < 1 or slot_id > SLOT_COUNT or payload.is_empty():
		return false
	if not _ensure_save_directory():
		return false
	var primary_path := get_slot_path(slot_id)
	var backup_path := _get_slot_backup_path(slot_id)
	var temp_path := _get_slot_temp_path(slot_id)
	var primary_absolute := ProjectSettings.globalize_path(primary_path)
	var backup_absolute := ProjectSettings.globalize_path(backup_path)
	var temp_absolute := ProjectSettings.globalize_path(temp_path)

	var file := FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(payload, "\t", true, true))
	file.flush()
	var write_error := file.get_error()
	file.close()
	if write_error != OK:
		_remove_file(temp_path)
		return false
	if not bool(_read_payload(temp_path).get("ok", false)):
		_remove_file(temp_path)
		return false

	var primary_is_valid := bool(_read_payload(primary_path).get("ok", false))
	if primary_is_valid:
		if FileAccess.file_exists(backup_path):
			if DirAccess.remove_absolute(backup_absolute) != OK:
				_remove_file(temp_path)
				return false
		if DirAccess.rename_absolute(primary_absolute, backup_absolute) != OK:
			_remove_file(temp_path)
			return false
	elif FileAccess.file_exists(primary_path):
		if DirAccess.remove_absolute(primary_absolute) != OK:
			_remove_file(temp_path)
			return false

	var promote_error := DirAccess.rename_absolute(temp_absolute, primary_absolute)
	if promote_error != OK:
		if primary_is_valid and FileAccess.file_exists(backup_path) and not FileAccess.file_exists(primary_path):
			DirAccess.rename_absolute(backup_absolute, primary_absolute)
		_remove_file(temp_path)
		return false
	return true


func _find_slot_payload(slot_id: int) -> Dictionary:
	var primary := _read_payload(get_slot_path(slot_id))
	if bool(primary.get("ok", false)):
		primary["source"] = "primary"
		return primary
	var backup := _read_payload(_get_slot_backup_path(slot_id))
	if bool(backup.get("ok", false)):
		backup["source"] = "backup"
		backup["recovered_backup"] = true
		return backup
	if slot_id == 1:
		var legacy := _read_payload(LEGACY_SAVE_PATH)
		if bool(legacy.get("ok", false)):
			legacy["source"] = "legacy"
			return legacy
		var legacy_backup := _read_payload(LEGACY_BACKUP_PATH)
		if bool(legacy_backup.get("ok", false)):
			legacy_backup["source"] = "legacy"
			legacy_backup["recovered_backup"] = true
			return legacy_backup
	return {"ok": false, "code": "missing"}


func _slot_has_files(slot_id: int) -> bool:
	if FileAccess.file_exists(get_slot_path(slot_id)) or FileAccess.file_exists(_get_slot_backup_path(slot_id)):
		return true
	return slot_id == 1 and (
		FileAccess.file_exists(LEGACY_SAVE_PATH) or FileAccess.file_exists(LEGACY_BACKUP_PATH)
	)


func _read_payload(path: String) -> Dictionary:
	if path.is_empty() or not FileAccess.file_exists(path):
		return {"ok": false, "code": "missing"}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"ok": false, "code": "read_error"}
	var source := file.get_as_text()
	file.close()
	return parse_payload_text(source)


func _ensure_save_directory() -> bool:
	var absolute_path := ProjectSettings.globalize_path(SAVE_DIRECTORY)
	if DirAccess.dir_exists_absolute(absolute_path):
		return true
	return DirAccess.make_dir_recursive_absolute(absolute_path) == OK


func _get_slot_backup_path(slot_id: int) -> String:
	if slot_id < 1 or slot_id > SLOT_COUNT:
		return ""
	return "%s/slot_%d.backup.json" % [SAVE_DIRECTORY, slot_id]


func _get_slot_temp_path(slot_id: int) -> String:
	if slot_id < 1 or slot_id > SLOT_COUNT:
		return ""
	return "%s/slot_%d.tmp" % [SAVE_DIRECTORY, slot_id]


func _remove_file(path: String) -> void:
	if path.is_empty() or not FileAccess.file_exists(path):
		return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _process(delta: float) -> void:
	if not is_instance_valid(_world) or not is_instance_valid(_player):
		return
	_autosave_timer -= delta
	if _autosave_timer <= 0.0:
		_autosave_timer = AUTO_SAVE_INTERVAL
		save_game(false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_WM_GO_BACK_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		save_game(false)


func _notify(message: String) -> void:
	if is_instance_valid(_hud) and _hud.has_method("show_message"):
		_hud.call("show_message", message)
