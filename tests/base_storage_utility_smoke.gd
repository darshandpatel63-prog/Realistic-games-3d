extends SceneTree

const WorldBuilderScript = preload("res://scripts/world_builder.gd")
const PlayerControllerScript = preload("res://scripts/player_controller.gd")
const BaseStorageChestScript = preload("res://scripts/base_storage_chest.gd")
const BaseStorageManifestScript = preload("res://scripts/base_storage_manifest.gd")
const BaseStorageModeSwitchScript = preload("res://scripts/base_storage_mode_switch.gd")
const WaterUtilityStationScript = preload("res://scripts/water_utility_station.gd")

var _checks_passed := 0
var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var world = WorldBuilderScript.new()
	root.add_child(world)
	world.call("_configure_noise")
	world.call("_create_base_storage_stations")
	world.call("_create_water_utility_station")

	var chest: Node
	var manifest: Node
	var mode_switch: Node
	var utility: Node
	for candidate in get_nodes_in_group("interactable"):
		if candidate is BaseStorageChestScript:
			chest = candidate
		elif candidate is BaseStorageManifestScript:
			manifest = candidate
		elif candidate is BaseStorageModeSwitchScript:
			mode_switch = candidate
		elif candidate is WaterUtilityStationScript:
			utility = candidate
	_check(is_instance_valid(chest), "World creates an interactable Base Storage Chest")
	_check(is_instance_valid(manifest), "World creates an interactable Base Storage Manifest")
	_check(is_instance_valid(mode_switch), "World creates an interactable Base Storage mode switch")
	_check(is_instance_valid(utility), "World creates an interactable Rainwater Utility Station")

	var player = PlayerControllerScript.new()
	root.add_child(player)
	player.set_world_source(world)
	player.call("load_persistent_state", {
		"resource_inventory": {
			"iron_ore": 3,
			"quartz": 2,
			"food_ration": 2,
			"clean_water": 1,
			"wheat_seed": 2
		},
		"selected_base_storage_resource": "iron_ore",
		"base_storage_transfer_mode": "store"
	})
	_check(int(world.call("get_base_storage_capacity_units")) == 120, "Base Storage begins with 120 weighted units")
	_check(int(world.call("get_base_storage_used_units")) == 0, "New Base Storage starts empty")
	_check(int(player.call("get_carried_resource_count", "iron_ore")) == 3, "Player exposes only carried inventory for deposits")

	if is_instance_valid(chest):
		chest.call("interact", player)
	_check(int(player.call("get_carried_resource_count", "iron_ore")) == 2, "Chest deposit removes one carried Iron Ore")
	_check(int(world.call("get_base_storage_count", "iron_ore")) == 1, "Chest deposit adds one Iron Ore to world storage")
	_check(int(world.call("get_base_storage_used_units")) == 2, "Iron Ore consumes two base-storage units")
	_check(int(player.call("get_resource_count", "iron_ore")) == 2, "World storage is kept separate from carried and portable pantry totals")

	if is_instance_valid(mode_switch):
		mode_switch.call("interact", player)
	_check(str(player.call("get_base_storage_transfer_mode")) == "take", "Mode switch changes Base Storage to Take")
	if is_instance_valid(chest):
		chest.call("interact", player)
	_check(int(world.call("get_base_storage_count", "iron_ore")) == 0, "Chest withdrawal removes one stored Iron Ore")
	_check(int(player.call("get_carried_resource_count", "iron_ore")) == 3, "Chest withdrawal returns one Iron Ore to carried inventory")

	if is_instance_valid(mode_switch):
		mode_switch.call("interact", player)
	if is_instance_valid(manifest):
		manifest.call("interact", player)
	_check(str(player.call("get_selected_base_storage_resource")) == "quartz", "Manifest cycles to the next available carried resource")
	_check(bool(world.call("transfer_base_storage_resource", player, "quartz", "store")), "World accepts a valid Quartz deposit")
	_check(int(world.call("get_base_storage_count", "quartz")) == 1, "Quartz deposit is retained in the base chest")
	_check(int(world.call("get_base_storage_used_units")) == 2, "Quartz uses two weighted storage units")
	var saved_player: Dictionary = player.call("get_persistent_state")
	_check(str(saved_player.get("selected_base_storage_resource", "")) == "quartz", "Selected Base Storage resource is saved with the player")
	_check(str(saved_player.get("base_storage_transfer_mode", "")) == "store", "Base Storage transfer mode is saved with the player")
	var restored_player = PlayerControllerScript.new()
	root.add_child(restored_player)
	restored_player.set_world_source(world)
	_check(bool(restored_player.call("load_persistent_state", saved_player)), "Player accepts Base Storage selection state")
	_check(str(restored_player.call("get_selected_base_storage_resource")) == "quartz", "Selected Base Storage resource survives player save/load")
	_check(str(restored_player.call("get_base_storage_transfer_mode")) == "store", "Base Storage mode survives player save/load")
	_check(int(restored_player.call("get_carried_resource_count", "iron_ore")) == 3, "Player carried inventory is restored separately from base stock")

	_check(not bool(world.call("transfer_base_storage_resource", player, "unknown_resource", "store")), "Unknown resource IDs are rejected")
	_check(not bool(world.call("transfer_base_storage_resource", player, "quartz", "invalid_mode")), "Unknown transfer modes are rejected")

	var full_world = WorldBuilderScript.new()
	root.add_child(full_world)
	full_world.call("_configure_noise")
	full_world.call("load_persistent_state", {
		"world_seed": 77,
		"base_storage_inventory": {"iron_ore": 60}
	})
	var full_player = PlayerControllerScript.new()
	root.add_child(full_player)
	full_player.set_world_source(full_world)
	full_player.call("load_persistent_state", {"resource_inventory": {"iron_ore": 2}})
	_check(int(full_world.call("get_base_storage_used_units")) == 120, "Restored storage accepts exactly its 120-unit weighted capacity")
	_check(not bool(full_world.call("transfer_base_storage_resource", full_player, "iron_ore", "store")), "Full base storage rejects additional deposits")
	_check(int(full_player.call("get_carried_resource_count", "iron_ore")) == 2, "Failed full-storage deposit leaves player inventory unchanged")
	_check(int(full_world.call("get_base_storage_count", "iron_ore")) == 60, "Failed full-storage deposit leaves chest stock unchanged")

	var saved_world: Dictionary = world.call("get_persistent_state")
	var saved_inventory: Dictionary = saved_world.get("base_storage_inventory", {})
	_check(int(saved_inventory.get("quartz", 0)) == 1, "Base Storage inventory is included in world save data")
	var restored_world = WorldBuilderScript.new()
	root.add_child(restored_world)
	restored_world.call("_configure_noise")
	_check(bool(restored_world.call("load_persistent_state", saved_world)), "World accepts its Base Storage save data")
	_check(int(restored_world.call("get_base_storage_count", "quartz")) == 1, "Base Storage stock survives world save/load")
	_check(int(restored_world.call("get_base_storage_used_units")) == 2, "Weighted Base Storage usage survives save/load")

	var bounded_world = WorldBuilderScript.new()
	root.add_child(bounded_world)
	bounded_world.call("_configure_noise")
	bounded_world.call("load_persistent_state", {
		"world_seed": 91,
		"base_storage_inventory": {"lumen_crystal": 100, "iron_ore": 100}
	})
	_check(int(bounded_world.call("get_base_storage_used_units")) == 120, "Malformed storage stock is clamped to the exact weighted capacity")
	_check(int(bounded_world.call("get_base_storage_count", "iron_ore")) == 60, "Restore follows the explicit resource order when capacity is exceeded")
	_check(int(bounded_world.call("get_base_storage_count", "lumen_crystal")) == 0, "Lower-priority saved resources are not allowed to overfill storage")
	var lumen_world = WorldBuilderScript.new()
	root.add_child(lumen_world)
	lumen_world.call("_configure_noise")
	lumen_world.call("load_persistent_state", {
		"world_seed": 92,
		"base_storage_inventory": {"lumen_crystal": 100}
	})
	_check(int(lumen_world.call("get_base_storage_used_units")) == 120, "Lumen-only restore respects its three-unit item weight")
	_check(int(lumen_world.call("get_base_storage_count", "lumen_crystal")) == 40, "Lumen-only restore accepts forty crystals at three units each")

	var legacy_world = WorldBuilderScript.new()
	root.add_child(legacy_world)
	legacy_world.call("_configure_noise")
	legacy_world.call("load_persistent_state", {"world_seed": 123})
	_check(int(legacy_world.call("get_base_storage_used_units")) == 0, "Legacy world saves default to an empty Base Storage")
	_check(int(legacy_world.call("get_rainwater_capacity")) == 8, "Legacy world saves retain the original eight-unit cistern")

	var utility_player = PlayerControllerScript.new()
	root.add_child(utility_player)
	utility_player.call("load_persistent_state", {
		"resource_inventory": {"iron_ore": 6, "quartz": 3}
	})
	world.call("load_persistent_state", {
		"world_seed": 77,
		"rainwater_units": 8,
		"rainwater_collection_progress": 12.0
	})
	_check(int(world.call("get_rainwater_capacity")) == 8, "Rainwater starts at eight units before the utility upgrade")
	if is_instance_valid(utility):
		utility.call("interact", utility_player)
	_check(int(world.call("get_rainwater_capacity_tier")) == 2, "Utility station upgrades the cistern to tier two")
	_check(int(world.call("get_rainwater_capacity")) == 16, "Utility upgrade doubles rainwater capacity to sixteen")
	_check(int(world.call("get_rainwater_units")) == 8, "Water already stored in the cistern is preserved during upgrade")
	_check(int(utility_player.call("get_resource_count", "iron_ore")) == 0, "Utility upgrade consumes six Iron Ore")
	_check(int(utility_player.call("get_resource_count", "quartz")) == 0, "Utility upgrade consumes three Quartz")
	_check(not bool(world.call("upgrade_rainwater_capacity", utility_player)), "A completed water utility cannot be upgraded twice")

	var failed_utility_world = WorldBuilderScript.new()
	root.add_child(failed_utility_world)
	failed_utility_world.call("_configure_noise")
	var poor_player = PlayerControllerScript.new()
	root.add_child(poor_player)
	poor_player.call("load_persistent_state", {"resource_inventory": {"iron_ore": 5, "quartz": 3}})
	_check(not bool(failed_utility_world.call("upgrade_rainwater_capacity", poor_player)), "Missing utility materials block the capacity upgrade")
	_check(int(poor_player.call("get_resource_count", "iron_ore")) == 5, "Failed utility validation does not consume partial Iron Ore")
	_check(int(poor_player.call("get_resource_count", "quartz")) == 3, "Failed utility validation does not consume Quartz")
	_check(int(failed_utility_world.call("get_rainwater_capacity")) == 8, "Failed utility upgrade leaves the original capacity intact")

	var saved_utility_state: Dictionary = world.call("get_persistent_state")
	var restored_utility = WorldBuilderScript.new()
	root.add_child(restored_utility)
	restored_utility.call("_configure_noise")
	_check(bool(restored_utility.call("load_persistent_state", saved_utility_state)), "World accepts upgraded water utility state")
	_check(int(restored_utility.call("get_rainwater_capacity_tier")) == 2, "Water utility tier survives world save/load")
	_check(int(restored_utility.call("get_rainwater_capacity")) == 16, "Restored water utility keeps sixteen-unit capacity")
	_check(int(restored_utility.call("get_rainwater_units")) == 8, "Restored water volume remains unchanged")

	var rain_world = WorldBuilderScript.new()
	root.add_child(rain_world)
	rain_world.call("_configure_noise")
	rain_world.call("load_persistent_state", {
		"world_seed": 456,
		"rainwater_capacity_tier": 2,
		"rainwater_units": 15,
		"rainwater_collection_progress": 0.0
	})
	for _second in range(34):
		rain_world.call("update_irrigation_system", 1.0, 1.0)
	_check(int(rain_world.call("get_rainwater_units")) == 16, "Upgraded cistern collects rain until its new sixteen-unit capacity")
	_check(is_equal_approx(float(rain_world.call("get_rainwater_fill_ratio")), 1.0), "Upgraded cistern fill ratio uses the tier-two capacity")

	print("BASE STORAGE + WATER UTILITY SMOKE TEST SOURCE: %d checks, %d failures." % [_checks_passed, _failures.size()])
	for failure in _failures:
		push_error(failure)
	quit(0 if _failures.is_empty() else 1)


func _check(condition: bool, description: String) -> void:
	if condition:
		_checks_passed += 1
	else:
		_failures.append(description)
