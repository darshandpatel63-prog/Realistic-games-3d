extends Node

const SAVE_VERSION := 1
const SAVE_PATH := "user://riftbound_infinite_worlds.save.json"
const TEMP_PATH := "user://riftbound_infinite_worlds.save.tmp"
const BACKUP_PATH := "user://riftbound_infinite_worlds.save.backup.json"
const AUTO_SAVE_INTERVAL := 60.0

var _world: Node
var _player: Node
var _hud: Node
var _autosave_timer := AUTO_SAVE_INTERVAL
var _is_saving := false


func configure(world: Node, player: Node, hud: Node = null) -> void:
	_world = world
	_player = player
	_hud = hud
	_autosave_timer = AUTO_SAVE_INTERVAL
	set_process(true)


func read_existing_save() -> Dictionary:
	var primary := _read_payload(SAVE_PATH)
	if bool(primary.get("ok", false)):
		return primary

	var backup := _read_payload(BACKUP_PATH)
	if bool(backup.get("ok", false)):
		backup["recovered_backup"] = true
		backup["message"] = "The latest save was unavailable. A verified backup was restored."
		return backup

	if primary.get("code", "") == "missing" and backup.get("code", "") == "missing":
		return {
			"ok": false,
			"code": "missing",
			"message": "No previous save was found."
		}
	return {
		"ok": false,
		"code": str(primary.get("code", "invalid")),
		"message": "No valid save or backup could be read. A new expedition will start."
	}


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
	if payload.is_empty():
		_is_saving = false
		if show_feedback:
			_notify("SAVE FAILED  /  GAME STATE COULD NOT BE READ")
		return false

	var temporary_file := FileAccess.open(TEMP_PATH, FileAccess.WRITE)
	if temporary_file == null:
		_is_saving = false
		if show_feedback:
			_notify("SAVE FAILED  /  LOCAL STORAGE IS UNAVAILABLE")
		return false

	temporary_file.store_string(JSON.stringify(payload, "\t", true, true))
	temporary_file.flush()
	var write_error := temporary_file.get_error()
	temporary_file.close()
	if write_error != OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEMP_PATH))
		_is_saving = false
		if show_feedback:
			_notify("SAVE FAILED  /  TEMPORARY WRITE ERROR")
		return false

	var save_absolute := ProjectSettings.globalize_path(SAVE_PATH)
	var backup_absolute := ProjectSettings.globalize_path(BACKUP_PATH)
	var temp_absolute := ProjectSettings.globalize_path(TEMP_PATH)
	if FileAccess.file_exists(BACKUP_PATH):
		var remove_backup_error := DirAccess.remove_absolute(backup_absolute)
		if remove_backup_error != OK:
			DirAccess.remove_absolute(temp_absolute)
			_is_saving = false
			if show_feedback:
				_notify("SAVE FAILED  /  BACKUP COULD NOT BE ROTATED")
			return false

	var backup_created := false
	if FileAccess.file_exists(SAVE_PATH):
		var backup_error := DirAccess.rename_absolute(save_absolute, backup_absolute)
		if backup_error != OK:
			DirAccess.remove_absolute(temp_absolute)
			_is_saving = false
			if show_feedback:
				_notify("SAVE FAILED  /  EXISTING SAVE WAS LEFT UNCHANGED")
			return false
		backup_created = true

	var promote_error := DirAccess.rename_absolute(temp_absolute, save_absolute)
	if promote_error != OK:
		if backup_created:
			DirAccess.rename_absolute(backup_absolute, save_absolute)
		DirAccess.remove_absolute(temp_absolute)
		_is_saving = false
		if show_feedback:
			_notify("SAVE FAILED  /  ORIGINAL SAVE WAS PRESERVED")
		return false

	_is_saving = false
	_autosave_timer = AUTO_SAVE_INTERVAL
	if show_feedback:
		_notify("GAME SAVED  /  LOCAL DEVICE")
	return true


func _read_payload(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"ok": false, "code": "missing"}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"ok": false, "code": "read_error"}
	var source := file.get_as_text()
	file.close()
	return parse_payload_text(source)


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
