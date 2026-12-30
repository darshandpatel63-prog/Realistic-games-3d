extends SceneTree

const WorldBuilderScript = preload("res://scripts/world_builder.gd")
const PlayerControllerScript = preload("res://scripts/player_controller.gd")
const SolarGeneratorScript = preload("res://scripts/solar_generator.gd")
const PowerBatteryScript = preload("res://scripts/power_battery.gd")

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
	var actor = PlayerControllerScript.new()
	root.add_child(actor)
	actor.set_world_source(world)
	actor.call("load_persistent_state", {
		"resource_inventory": {
			"iron_ore": 40, "quartz": 40, "precision_component": 20, "lumen_crystal": 8
		}
	})

	var solar: Node
	var battery: Node
	for candidate in get_nodes_in_group("interactable"):
		if candidate is SolarGeneratorScript:
			solar = candidate
		elif candidate is PowerBatteryScript:
			battery = candidate
	_check(is_instance_valid(solar), "World has an interactable solar generator")
	_check(is_instance_valid(battery), "World has an interactable power battery")
	_check(int(world.call("get_solar_generator_tier")) == 1, "New solar generator starts at tier one")
	_check(int(world.call("get_power_battery_tier")) == 1, "New battery starts at tier one")
	_check(is_equal_approx(float(world.call("get_solar_generation_rate")), 0.64), "Tier-one solar generation rate is explicit")
	_check(int(world.call("get_power_battery_capacity")) == 180, "Tier-one battery capacity is 180 units")

	var start_energy := float(world.call("get_power_battery_energy"))
	_check(bool(world.call("upgrade_solar_generator", actor)), "Solar generator accepts a valid tier-two upgrade")
	_check(int(world.call("get_solar_generator_tier")) == 2, "Solar generator tier advances to two")
	_check(is_equal_approx(float(world.call("get_solar_generation_rate")), 0.92), "Tier-two solar generation increases")
	_check(int(actor.call("get_carried_resource_count", "iron_ore")) == 32, "Solar upgrade consumes eight Iron Ore")
	_check(int(actor.call("get_carried_resource_count", "quartz")) == 35, "Solar upgrade consumes five Quartz")
	_check(int(actor.call("get_carried_resource_count", "precision_component")) == 19, "Solar upgrade consumes one Precision Component")
	_check(is_equal_approx(float(world.call("get_power_battery_energy")), start_energy), "Solar upgrade preserves battery charge")

	_check(bool(world.call("upgrade_power_battery", actor)), "Battery accepts a valid tier-two upgrade")
	_check(int(world.call("get_power_battery_tier")) == 2, "Battery tier advances to two")
	_check(int(world.call("get_power_battery_capacity")) == 300, "Tier-two battery capacity is 300 units")
	_check(is_equal_approx(float(world.call("get_power_battery_energy")), start_energy), "Battery upgrade preserves current charge")
	var bright_sky := FakeEnvironment.new()
	bright_sky.solar_factor = 1.0
	root.add_child(bright_sky)
	world.call("set_environment_source", bright_sky)
	world.call("_update_base_power", 10.0)
	_check(is_equal_approx(float(world.call("get_power_battery_energy")), start_energy + 9.2), "Tier-two solar rate increases actual daylight charging")

	actor.call("load_persistent_state", {"resource_inventory": {"iron_ore": 1}})
	var before_failed_upgrade: Dictionary = actor.call("get_persistent_state").get("resource_inventory", {}).duplicate(true)
	_check(not bool(world.call("upgrade_solar_generator", actor)), "Insufficient resources reject tier-three solar upgrade")
	_check(actor.call("get_persistent_state").get("resource_inventory", {}) == before_failed_upgrade, "Failed upgrade consumes no carried materials")
	_check(not bool(world.call("upgrade_power_battery", actor)), "Insufficient resources reject tier-three battery upgrade")
	_check(str(world.call("get_solar_upgrade_label")).contains("T3"), "Solar interaction prompt shows next tier")
	_check(str(world.call("get_power_battery_upgrade_label")).contains("T3"), "Battery interaction prompt shows next tier")

	var stored_world = WorldBuilderScript.new()
	root.add_child(stored_world)
	stored_world.call("_configure_noise")
	stored_world.call("load_persistent_state", {
		"base_power_battery_energy": 165.0,
		"base_storage_inventory": {"iron_ore": 8, "quartz": 5, "precision_component": 1}
	})
	var mixed_actor = PlayerControllerScript.new()
	root.add_child(mixed_actor)
	mixed_actor.set_world_source(stored_world)
	mixed_actor.call("load_persistent_state", {"resource_inventory": {"iron_ore": 3}})
	_check(bool(stored_world.call("upgrade_solar_generator", mixed_actor)), "Solar upgrade can combine carried and Base Storage materials")
	_check(int(mixed_actor.call("get_carried_resource_count", "iron_ore")) == 0, "Upgrade consumes carried material before drawing from Base Storage")
	_check(int(stored_world.call("get_base_storage_count", "iron_ore")) == 5, "Upgrade withdraws only the remaining Iron Ore from Base Storage")
	_check(int(stored_world.call("get_base_storage_count", "quartz")) == 0, "Upgrade removes Quartz from Base Storage")
	_check(int(stored_world.call("get_base_storage_count", "precision_component")) == 0, "Upgrade removes Precision Component from Base Storage")

	var restored = WorldBuilderScript.new()
	root.add_child(restored)
	restored.call("_configure_noise")
	restored.call("load_persistent_state", stored_world.call("get_persistent_state"))
	_check(int(restored.call("get_solar_generator_tier")) == 2, "Solar tier survives world save/load")
	_check(is_equal_approx(float(restored.call("get_solar_generation_rate")), 0.92), "Restored solar tier retains its output")
	_check(int(restored.call("get_power_battery_tier")) == 1, "Battery tier persists independently")

	var large = WorldBuilderScript.new()
	root.add_child(large)
	large.call("_configure_noise")
	large.call("load_persistent_state", {
		"solar_generator_tier": 3,
		"power_battery_tier": 3,
		"base_power_battery_energy": 9999.0
	})
	_check(int(large.call("get_power_battery_capacity")) == 480, "Tier-three battery capacity is 480 units")
	_check(is_equal_approx(float(large.call("get_power_battery_energy")), 480.0), "Tier-three restore clamps charge to upgraded capacity")
	_check(is_equal_approx(float(large.call("get_solar_generation_rate")), 1.28), "Tier-three solar rate restores correctly")
	_check(not bool(large.call("upgrade_solar_generator", actor)), "Maximum solar tier rejects further upgrades")
	_check(not bool(large.call("upgrade_power_battery", actor)), "Maximum battery tier rejects further upgrades")

	var legacy = WorldBuilderScript.new()
	root.add_child(legacy)
	legacy.call("_configure_noise")
	legacy.call("load_persistent_state", {"base_power_battery_energy": 120.0})
	_check(int(legacy.call("get_solar_generator_tier")) == 1, "Legacy saves default solar to tier one")
	_check(int(legacy.call("get_power_battery_tier")) == 1, "Legacy saves default battery to tier one")
	_check(is_equal_approx(float(legacy.call("get_power_battery_energy")), 120.0), "Tier-one legacy battery charge remains intact")

	print("POWER UPGRADE SMOKE TEST SOURCE: %d checks, %d failures." % [_checks_passed, _failures.size()])
	for failure in _failures:
		push_error(failure)
	quit(0 if _failures.is_empty() else 1)


func _check(condition: bool, description: String) -> void:
	if condition:
		_checks_passed += 1
	else:
		_failures.append(description)
