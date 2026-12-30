extends SceneTree

const WorldBuilderScript = preload("res://scripts/world_builder.gd")
const PlayerControllerScript = preload("res://scripts/player_controller.gd")
const SolarGeneratorScript = preload("res://scripts/solar_generator.gd")
const PowerBatteryScript = preload("res://scripts/power_battery.gd")
const PowerDistributionBoardScript = preload("res://scripts/power_distribution_board.gd")
const PowerPrioritySelectorScript = preload("res://scripts/power_priority_selector.gd")
const PowerFabricatorScript = preload("res://scripts/power_fabricator.gd")

class FakeEnvironment extends Node:
	var solar_factor := 0.0

	func get_solar_generation_factor() -> float:
		return solar_factor


var _checks_passed := 0
var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var world = WorldBuilderScript.new()
	root.add_child(world)
	world.call("_configure_noise")
	world.call("_create_power_infrastructure")
	var solar: Node
	var battery: Node
	var board: Node
	var priority_selector: Node
	var fabricator: Node
	for candidate in get_nodes_in_group("interactable"):
		if candidate is SolarGeneratorScript:
			solar = candidate
		elif candidate is PowerBatteryScript:
			battery = candidate
		elif candidate is PowerDistributionBoardScript:
			board = candidate
		elif candidate is PowerPrioritySelectorScript:
			priority_selector = candidate
		elif candidate is PowerFabricatorScript:
			fabricator = candidate
	_check(is_instance_valid(solar), "World creates an interactable solar array")
	_check(is_instance_valid(battery), "World creates an interactable battery")
	_check(is_instance_valid(board), "World creates an interactable distribution board")
	_check(is_instance_valid(priority_selector), "World creates an interactable power-priority selector")
	_check(is_instance_valid(fabricator), "World creates an interactable powered fabricator")
	var environment := FakeEnvironment.new()
	root.add_child(environment)
	world.call("set_environment_source", environment)
	_check(is_equal_approx(float(world.call("get_solar_generation_factor")), 0.0), "No daylight source means no solar generation")
	var initial_energy := float(world.call("get_power_battery_energy"))
	_check(is_equal_approx(initial_energy, 18.0), "New and legacy expeditions receive a starter battery buffer")
	_check(int(world.call("get_power_battery_capacity")) == 180, "Base battery capacity is 180 power units")
	_check(bool(world.call("is_power_network_enabled")), "New base begins with power distribution enabled")
	_check(str(world.call("get_power_priority_mode")) == "balanced", "New base defaults to balanced power priority")
	environment.solar_factor = 1.0
	world.call("_update_base_power", 20.0)
	var charged_energy := float(world.call("get_power_battery_energy"))
	_check(charged_energy > initial_energy, "Daylight solar factor charges the battery")
	_check(charged_energy <= 180.0, "Solar charging stays within battery capacity")
	var bounded_world = WorldBuilderScript.new()
	root.add_child(bounded_world)
	bounded_world.call("_configure_noise")
	bounded_world.call("load_persistent_state", {"base_power_battery_energy": 999.0})
	_check(is_equal_approx(float(bounded_world.call("get_power_battery_energy")), 180.0), "Over-capacity saved charge is clamped")
	bounded_world.call("load_persistent_state", {"base_power_battery_energy": -50.0})
	_check(is_equal_approx(float(bounded_world.call("get_power_battery_energy")), 0.0), "Negative saved charge is clamped")
	var legacy_world = WorldBuilderScript.new()
	root.add_child(legacy_world)
	legacy_world.call("_configure_noise")
	legacy_world.call("load_persistent_state", {"world_seed": 991})
	_check(is_equal_approx(float(legacy_world.call("get_power_battery_energy")), 18.0), "Legacy saves migrate to the starter battery buffer")
	_check(bool(legacy_world.call("is_power_network_enabled")), "Legacy saves default the grid to enabled")
	var player = PlayerControllerScript.new()
	root.add_child(player)
	player.set_world_source(world)
	player.call("load_persistent_state", {"resource_inventory": {"wheat_food": 8}})
	var wheat_before := int(player.call("get_carried_resource_count", "wheat_food"))
	_check(bool(player.call("mill_wheat_flour")), "Powered mill converts Wheat into Flour")
	_check(int(player.call("get_carried_resource_count", "wheat_food")) == wheat_before - 2, "Successful milling consumes exactly two Wheat")
	_check(int(player.call("get_carried_resource_count", "wheat_flour")) == 1, "Successful milling creates one Flour")
	_check(is_equal_approx(float(world.call("get_power_battery_energy")), charged_energy - 6.0), "Milling consumes six stored power units")
	player.call("add_carried_resource", "wheat_food", 8)
	if is_instance_valid(board):
		board.call("interact", player)
	_check(not bool(world.call("is_power_network_enabled")), "Board interaction disables power distribution")
	var wheat_after_shutdown := int(player.call("get_carried_resource_count", "wheat_food"))
	_check(not bool(player.call("mill_wheat_flour")), "Mill refuses work while grid is off")
	_check(int(player.call("get_carried_resource_count", "wheat_food")) == wheat_after_shutdown, "Grid-off milling leaves Wheat untouched")
	if is_instance_valid(board):
		board.call("interact", player)
	_check(bool(world.call("is_power_network_enabled")), "Board interaction re-enables power distribution")
	while float(world.call("get_power_battery_energy")) >= 6.0 and int(player.call("get_carried_resource_count", "wheat_food")) >= 2:
		player.call("mill_wheat_flour")
	_check(float(world.call("get_power_battery_energy")) < 6.0, "Repeated milling can drain the stored battery")
	var wheat_at_low_power := int(player.call("get_carried_resource_count", "wheat_food"))
	_check(not bool(player.call("mill_wheat_flour")), "Mill refuses a batch when stored power is insufficient")
	_check(int(player.call("get_carried_resource_count", "wheat_food")) == wheat_at_low_power, "Low-power failure leaves Wheat untouched")
	var saved_state: Dictionary = world.call("get_persistent_state")
	_check(saved_state.has("base_power_battery_energy"), "Battery charge is included in the world save")
	_check(bool(saved_state.get("base_power_network_enabled", false)), "Grid state is included in the world save")
	var restored_world = WorldBuilderScript.new()
	root.add_child(restored_world)
	restored_world.call("_configure_noise")
	restored_world.call("load_persistent_state", saved_state)
	_check(is_equal_approx(float(restored_world.call("get_power_battery_energy")), float(saved_state.get("base_power_battery_energy", -1.0))), "Battery energy survives save and restore")
	_check(bool(restored_world.call("is_power_network_enabled")), "Grid state survives save and restore")
	var disabled_world = WorldBuilderScript.new()
	root.add_child(disabled_world)
	disabled_world.call("_configure_noise")
	disabled_world.call("load_persistent_state", {"base_power_network_enabled": false, "base_power_battery_energy": 24.0})
	_check(not bool(disabled_world.call("is_power_network_enabled")), "Disabled distribution state restores correctly")

	var priority_world = WorldBuilderScript.new()
	root.add_child(priority_world)
	priority_world.call("_configure_noise")
	priority_world.call("load_persistent_state", {"base_power_battery_energy": 30.0})
	var priority_player = PlayerControllerScript.new()
	root.add_child(priority_player)
	priority_player.set_world_source(priority_world)
	priority_player.call("load_persistent_state", {"resource_inventory": {"iron_ore": 4, "quartz": 4, "wheat_food": 2}})
	priority_world.call("set_power_priority_mode", "grain_mill")
	var reserved_energy := float(priority_world.call("get_power_battery_energy"))
	_check(not bool(priority_player.call("fabricate_precision_component")), "Mill priority reserves battery charge from the fabricator")
	_check(is_equal_approx(float(priority_world.call("get_power_battery_energy")), reserved_energy), "Priority-blocked fabrication does not consume battery energy")
	_check(int(priority_player.call("get_carried_resource_count", "iron_ore")) == 4, "Priority-blocked fabrication leaves Iron Ore untouched")
	_check(int(priority_player.call("get_carried_resource_count", "quartz")) == 4, "Priority-blocked fabrication leaves Quartz untouched")
	if is_instance_valid(priority_selector):
		priority_selector.call("interact", priority_player)
	_check(str(priority_world.call("get_power_priority_mode")) == "field_fabricator", "Priority selector cycles from Mill to Fabricator")
	_check(bool(priority_world.call("queue_production_job", priority_player, "field_fabricator")), "Fabricator accepts a Precision Component production job")
	_check(int(priority_player.call("get_carried_resource_count", "iron_ore")) == 2, "Queued fabrication reserves two Iron Ore")
	_check(int(priority_player.call("get_carried_resource_count", "quartz")) == 2, "Queued fabrication reserves two Quartz")
	priority_world.call("toggle_production_station", "field_fabricator", priority_player)
	priority_world.call("_update_base_power", 8.0)
	_check(int(priority_world.call("get_production_output_count", "field_fabricator")) == 1, "Fabricator completes the queued Precision Component job")
	_check(bool(priority_world.call("collect_production_output", priority_player, "field_fabricator")), "Fabricator output can be collected")
	_check(int(priority_player.call("get_carried_resource_count", "precision_component")) == 1, "Collected Fabricator output reaches player inventory")
	_check(not bool(priority_player.call("mill_wheat_flour")), "Mill yields the protected reserve to Fabricator priority")
	_check(int(priority_player.call("get_carried_resource_count", "wheat_food")) == 2, "Priority-blocked milling leaves Wheat untouched")
	var priority_save: Dictionary = priority_world.call("get_persistent_state")
	_check(str(priority_save.get("base_power_priority_mode", "")) == "field_fabricator", "Power priority is included in the world save")
	var priority_restore = WorldBuilderScript.new()
	root.add_child(priority_restore)
	priority_restore.call("_configure_noise")
	priority_restore.call("load_persistent_state", priority_save)
	_check(str(priority_restore.call("get_power_priority_mode")) == "field_fabricator", "Power priority survives world save/load")
	_check(not bool(priority_restore.call("set_power_priority_mode", "unknown_load")), "Unknown power priority modes are rejected")
	var precision_save: Dictionary = priority_player.call("get_persistent_state")
	var restored_parts = PlayerControllerScript.new()
	root.add_child(restored_parts)
	restored_parts.call("load_persistent_state", precision_save)
	_check(int(restored_parts.call("get_carried_resource_count", "precision_component")) == 1, "Precision Components survive player save/load")
	_check(bool(priority_world.call("transfer_base_storage_resource", priority_player, "precision_component", "store")), "Base Storage accepts a fabricated Precision Component")
	_check(int(priority_world.call("get_base_storage_count", "precision_component")) == 1, "Base Storage retains Precision Components")
	priority_restore.call("load_persistent_state", {"world_seed": 123, "base_power_priority_mode": "unknown_mode"})
	_check(str(priority_restore.call("get_power_priority_mode")) == "balanced", "Unknown saved power priorities fall back to Balanced")
	print("POWER GENERATION SMOKE TEST SOURCE: %d checks, %d failures." % [_checks_passed, _failures.size()])
	for failure in _failures:
		push_error(failure)
	quit(0 if _failures.is_empty() else 1)


func _check(condition: bool, description: String) -> void:
	if condition:
		_checks_passed += 1
	else:
		_failures.append(description)
