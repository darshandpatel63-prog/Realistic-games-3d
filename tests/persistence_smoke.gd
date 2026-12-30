extends SceneTree

const WorldBuilderScript = preload("res://scripts/world_builder.gd")
const PlayerControllerScript = preload("res://scripts/player_controller.gd")
const SaveManagerScript = preload("res://scripts/save_manager.gd")
const MainMenuScript = preload("res://scripts/main_menu.gd")

var _checks_passed := 0
var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var world = WorldBuilderScript.new()
	root.add_child(world)
	world.set("world_seed", 99127)
	world.call("_configure_noise")
	_check(int(world.get("world_seed")) == 99127, "World test seed is configured before persistence")

	var companion_id := "persistence_test:mossback"
	var companion_position := Vector3(142.0, 18.5, -70.0)
	_check(
		bool(world.call("register_tamed_creature", companion_id, "mossback", "Mossback", companion_position)),
		"World registers a bonded companion for the save snapshot"
	)
	_check(bool(world.call("set_creature_training_level", companion_id, 1)), "Companion training rank one is recorded")
	_check(bool(world.call("set_creature_training_level", companion_id, 2)), "Companion training rank two is recorded")
	_check(bool(world.call("set_tamed_creature_command", companion_id, true)), "Companion Stay command is recorded")
	_check(bool(world.call("update_tamed_creature_position", companion_id, companion_position)), "Companion world position is recorded")
	world.call("mark_resource_collected", "2:-1:quartz:0")
	world.call("discover_creature", "mossback", "Mossback")
	world.call("discover_creature", "ridgehorn", "Ridgehorn")
	world.call("set_rift_anchor_activated", true)

	var transport_origin := Vector3(150.0, 15.0, -66.0)
	_check(
		bool(world.call("register_captured_creature", "persistence_test:carried", "ridgehorn", "Ridgehorn", transport_origin)),
		"World records a carried creature in the Field Capsule registry"
	)

	var player = PlayerControllerScript.new()
	root.add_child(player)
	player.call("set_world_source", world)
	_check(int(player.call("get_resource_count", "food_ration")) == 3, "New player receives three starter food rations")
	_check(int(player.call("get_resource_count", "clean_water")) == 3, "New player receives three starter clean-water portions")
	var consumption_probe = PlayerControllerScript.new()
	root.add_child(consumption_probe)
	var consumption_vitals: RefCounted = consumption_probe.get("_survival_vitals")
	consumption_vitals.call("load_persistent_state", {"hunger": 50.0, "hydration": 50.0})
	consumption_probe.call("eat_ration")
	_check(int(consumption_probe.call("get_resource_count", "food_ration")) == 2, "Eating a ration consumes one item from the pouch")
	_check(is_equal_approx(float(consumption_vitals.call("get_hunger")), 92.0), "Player ration action restores hunger by 42 points")
	consumption_probe.call("drink_water")
	_check(int(consumption_probe.call("get_resource_count", "clean_water")) == 2, "Drinking water consumes one clean-water portion")
	_check(is_equal_approx(float(consumption_vitals.call("get_hydration")), 96.0), "Player water action restores hydration by 46 points")
	var player_vitals: RefCounted = player.get("_survival_vitals")
	player_vitals.call("load_persistent_state", {
		"health": 87.0,
		"stamina": 42.0,
		"hunger": 65.0,
		"hydration": 55.0,
		"body_temperature": 35.8
	})
	player.global_position = Vector3(147.5, 19.0, -68.0)
	player.rotation.y = 1.2
	player.call("notify_resource_collected", "quartz", "Quartz", 4)
	player.call("notify_resource_collected", "lumen_crystal", "Lumen Crystal", 2)
	player.call("notify_resource_collected", "wild_food", "Wild Berries", 3)
	player.call("notify_creature_captured", {
		"id": "persistence_test:carried",
		"species_id": "ridgehorn",
		"display_name": "Ridgehorn",
		"origin_position": transport_origin
	})
	var camera_pivot: Node3D = player.get("_camera_pivot")
	camera_pivot.rotation = Vector3(-0.32, 0.74, 0.0)
	player.set("_is_first_person", true)

	var save_manager = SaveManagerScript.new()
	root.add_child(save_manager)
	_check(int(save_manager.call("get_slot_count")) == 3, "Save manager exposes three independent local slots")
	_check(save_manager.call("get_slot_path", 1) == "user://riftbound_saves/slot_1.json", "First slot uses its dedicated save file")
	_check(save_manager.call("get_slot_path", 3) == "user://riftbound_saves/slot_3.json", "Third slot uses its dedicated save file")
	_check(str(save_manager.call("get_slot_path", 4)).is_empty(), "Out-of-range slot IDs do not produce a path")
	_check(not bool(save_manager.call("begin_new_expedition", 4)), "New expedition rejects an invalid slot")
	_check(bool(save_manager.call("begin_new_expedition", 2)), "New expedition can select slot two")
	_check(int(save_manager.call("get_active_slot_id")) == 2, "Selected slot becomes the active save target")
	var slot_listing: Array = save_manager.call("list_slots")
	_check(slot_listing.size() == 3, "Slot browser always returns three slot entries")
	_check(not bool(save_manager.call("delete_slot", 4)), "Slot deletion rejects an invalid slot ID")
	var slot_cards: Array[Dictionary] = [
		{"slot_id": 1, "occupied": false, "valid": false, "status": "EMPTY", "summary": "Empty slot.", "saved_at_unix": 0},
		{"slot_id": 2, "occupied": true, "valid": true, "status": "READY", "summary": "Saved expedition.", "saved_at_unix": 100},
		{"slot_id": 3, "occupied": false, "valid": false, "status": "EMPTY", "summary": "Empty slot.", "saved_at_unix": 0}
	]
	var menu = MainMenuScript.new()
	root.add_child(menu)
	menu.call("configure", slot_cards, 2)
	await process_frame
	var chosen_new_slots: Array[int] = []
	var chosen_continue_slots: Array[int] = []
	menu.new_expedition_requested.connect(func(slot_id: int): chosen_new_slots.append(slot_id))
	menu.continue_requested.connect(func(slot_id: int): chosen_continue_slots.append(slot_id))
	menu.call("_on_new_slot_selected", 1)
	_check(chosen_new_slots == [1], "Empty slot starts a new expedition without an overwrite prompt")
	menu.configure(slot_cards, 2)
	await process_frame
	menu.call("_on_new_slot_selected", 2)
	await process_frame
	_check(chosen_new_slots.size() == 1, "Occupied slot requires overwrite confirmation before starting")
	var menu_content: VBoxContainer = menu.get("_content")
	var overwrite_button := menu_content.get_child(3) as Button
	_check(is_instance_valid(overwrite_button) and overwrite_button.text == "OVERWRITE  /  START NEW", "Occupied slot confirmation exposes the explicit overwrite action")
	if is_instance_valid(overwrite_button):
		overwrite_button.pressed.emit()
	_check(chosen_new_slots == [1, 2], "Confirming overwrite emits the selected slot ID")
	menu.call("_show_home")
	await process_frame
	var home_content: VBoxContainer = menu.get("_content")
	var continue_button := home_content.get_child(3) as Button
	_check(is_instance_valid(continue_button) and not continue_button.disabled, "Continue is enabled when a valid latest slot exists")
	if is_instance_valid(continue_button):
		continue_button.pressed.emit()
	_check(chosen_continue_slots == [2], "Continue opens the most recently saved valid slot")

	var payload: Dictionary = save_manager.call("create_payload", world, player)
	_check(not payload.is_empty(), "Save manager creates a versioned world/player payload")
	_check(int(payload.get("schema_version", 0)) == 1, "Save payload carries schema version one")
	_check(int(payload.get("slot_id", 0)) == 2, "Save payload records its selected slot ID")

	var json_text := JSON.stringify(payload, "\t", true, true)
	var parse_result: Dictionary = save_manager.call("parse_payload_text", json_text)
	_check(bool(parse_result.get("ok", false)), "Valid JSON save payload passes schema validation")
	var parsed_payload: Dictionary = parse_result.get("data", {})
	_check(parsed_payload.has("world") and parsed_payload.has("player"), "Parsed payload retains both top-level state sections")

	var restored_world = WorldBuilderScript.new()
	root.add_child(restored_world)
	_check(bool(restored_world.call("load_persistent_state", parsed_payload.get("world", {})), "World state loads into a fresh WorldBuilder"))
	restored_world.call("_configure_noise")
	_check(int(restored_world.get("world_seed")) == 99127, "World seed survives JSON round-trip")
	_check(bool(restored_world.call("is_rift_anchor_activated")), "Rift Anchor objective completion survives JSON round-trip")
	_check(bool(restored_world.call("is_resource_collected", "2:-1:quartz:0")), "Collected resource IDs survive JSON round-trip")
	_check(int(restored_world.call("get_discovered_creature_count")) == 2, "Field Notes discoveries survive JSON round-trip")
	_check(int(restored_world.call("get_tamed_creature_count")) == 1, "Bonded companion records survive JSON round-trip")
	_check(int(restored_world.call("get_transported_creature_count")) == 1, "Field Capsule transport registry survives JSON round-trip")
	_check(bool(restored_world.call("is_creature_origin_suppressed", "persistence_test:carried")), "Carried creature origin remains suppressed after loading")

	var companion_chunk := Vector2i(2, -2)
	var companion_spawns: Array = restored_world.call("get_chunk_tamed_creature_spawns", companion_chunk, 64.0)
	_check(companion_spawns.size() == 1, "Saved companion is emitted from its current destination chunk")
	if not companion_spawns.is_empty():
		var restored_spawn: Dictionary = companion_spawns[0]
		_check(str(restored_spawn.get("id", "")) == companion_id, "Saved companion keeps its stable ID")
		_check(restored_spawn.get("local_position", Vector3.ZERO).distance_to(Vector3(14.0, 18.5, 58.0)) <= 0.001, "Saved companion keeps its precise local position")
		_check(bool(restored_spawn.get("stays", false)), "Saved companion keeps the Stay command")
	_check(int(restored_world.call("get_creature_training_level", companion_id)) == 2, "Saved companion keeps both Trail Training ranks")

	var restored_player = PlayerControllerScript.new()
	root.add_child(restored_player)
	restored_player.call("set_world_source", restored_world)
	_check(bool(restored_player.call("load_persistent_state", parsed_payload.get("player", {})), "Player state loads into a fresh controller"))
	_check(restored_player.global_position.distance_to(Vector3(147.5, 19.0, -68.0)) <= 0.001, "Player position survives JSON round-trip")
	_check(is_equal_approx(restored_player.rotation.y, 1.2), "Player heading survives JSON round-trip")
	_check(int(restored_player.call("get_resource_count", "quartz")) == 4, "Quartz inventory survives JSON round-trip")
	_check(int(restored_player.call("get_resource_count", "lumen_crystal")) == 2, "Lumen inventory survives JSON round-trip")
	_check(int(restored_player.call("get_resource_count", "wild_food")) == 3, "Foraged food inventory survives JSON round-trip")
	_check(int(restored_player.call("get_resource_count", "food_ration")) == 3, "Food ration inventory survives JSON round-trip")
	_check(int(restored_player.call("get_resource_count", "clean_water")) == 3, "Clean-water inventory survives JSON round-trip")
	var restored_vitals: RefCounted = restored_player.get("_survival_vitals")
	_check(is_equal_approx(float(restored_vitals.call("get_health")), 87.0), "Health survives local save/load")
	_check(is_equal_approx(float(restored_vitals.call("get_stamina")), 42.0), "Stamina survives local save/load")
	_check(is_equal_approx(float(restored_vitals.call("get_hunger")), 65.0), "Hunger survives local save/load")
	_check(is_equal_approx(float(restored_vitals.call("get_hydration")), 55.0), "Hydration survives local save/load")
	_check(is_equal_approx(float(restored_vitals.call("get_body_temperature")), 35.8), "Core temperature survives local save/load")
	_check(bool(restored_player.call("has_carried_creature")), "Field Capsule carried state survives JSON round-trip")
	_check(bool(restored_player.get("_is_first_person")), "Camera mode survives JSON round-trip")
	var restored_pivot: Node3D = restored_player.get("_camera_pivot")
	_check(is_equal_approx(restored_pivot.rotation.x, -0.32), "Camera pitch survives JSON round-trip")
	_check(is_equal_approx(restored_pivot.rotation.y, 0.74), "Camera yaw survives JSON round-trip")
	var carried_record: Dictionary = restored_player.call("get_carried_creature_record")
	_check(carried_record.get("origin_position", Vector3.ZERO).distance_to(transport_origin) <= 0.001, "Carried creature origin position is restored as a Vector3")

	var legacy_player = PlayerControllerScript.new()
	root.add_child(legacy_player)
	legacy_player.call("load_persistent_state", {"resource_inventory": {"iron_ore": 2}})
	_check(int(legacy_player.call("get_resource_count", "food_ration")) == 3, "Older saves without survival inventory receive starter rations")
	_check(int(legacy_player.call("get_resource_count", "clean_water")) == 3, "Older saves without survival inventory receive clean water")

	var corrupt_result: Dictionary = save_manager.call("parse_payload_text", "{not-json")
	_check(not bool(corrupt_result.get("ok", false)), "Corrupt JSON is rejected without partial loading")
	var unsupported_payload := payload.duplicate(true)
	unsupported_payload["schema_version"] = 999
	var unsupported_result: Dictionary = save_manager.call("parse_payload_text", JSON.stringify(unsupported_payload))
	_check(not bool(unsupported_result.get("ok", false)), "Unknown save versions are rejected safely")
	var invalid_slot_payload := payload.duplicate(true)
	invalid_slot_payload["slot_id"] = 7
	var invalid_slot_result: Dictionary = save_manager.call("parse_payload_text", JSON.stringify(invalid_slot_payload))
	_check(not bool(invalid_slot_result.get("ok", false)), "Payloads with invalid slot IDs are rejected safely")

	print("PERSISTENCE SMOKE TEST SOURCE: %d checks, %d failures." % [_checks_passed, _failures.size()])
	for failure in _failures:
		push_error(failure)
	quit(0 if _failures.is_empty() else 1)


func _check(condition: bool, description: String) -> void:
	if condition:
		_checks_passed += 1
	else:
		_failures.append(description)
		push_error("FAIL: " + description)
