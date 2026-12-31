extends SceneTree

const WorldBuilderScript = preload("res://scripts/world_builder.gd")
const PlayerControllerScript = preload("res://scripts/player_controller.gd")
const ProductionAutomationHubScript = preload("res://scripts/production_automation_hub.gd")

var _checks_passed := 0
var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var world = WorldBuilderScript.new()
	root.add_child(world)
	world.call("_configure_noise")
	world.call("_create_power_infrastructure")
	world.call("_create_grain_mill")
	world.call("_create_production_automation_hub")
	var player = PlayerControllerScript.new()
	root.add_child(player)
	player.set_world_source(world)
	player.call("load_persistent_state", {"resource_inventory": {}})
	world.call("load_persistent_state", {
		"base_power_battery_energy": 80.0,
		"rainwater_units": 2,
		"farm_crop_records": {
			"starter_plot_1": {
				"crop_type": "wheat",
				"planted_at_unix": int(Time.get_unix_time_from_system()) - 900,
				"watered_at_unix": int(Time.get_unix_time_from_system()) - 900,
				"growth_seconds": 300,
				"ready_at_unix": int(Time.get_unix_time_from_system()) - 600
			}
		}
	})

	var hub: Node
	for candidate in get_nodes_in_group("interactable"):
		if candidate is ProductionAutomationHubScript:
			hub = candidate
	_check(is_instance_valid(hub), "World creates a code-generated Farm + Factory Automation Hub")
	_check(not bool(world.call("get_persistent_state").get("production_automation_enabled", false)), "Automation defaults off for new and legacy saves")
	_check(not bool(world.call("is_production_station_running", "grain_mill")), "Production stations remain stopped before automation is enabled")

	_check(bool(world.call("toggle_production_automation", player)), "Automation hub enables farm and factory automation")
	_check(bool(world.call("is_production_station_running", "grain_mill")), "Automation enables the powered Grain Mill")
	_check(bool(world.call("is_production_station_running", "field_fabricator")), "Automation enables the powered Field Fabricator")
	world.call("_update_production_automation", 2.5)

	_check(not bool(world.call("get_farm_crop_record", "starter_plot_1").is_empty()), "Ready crop is automatically replanted when seed and rainwater are available")
	_check(int(world.call("get_base_storage_count", "wheat_seed")) == 0, "Automatic replant uses one stored Wheat Seed")
	_check(int(world.call("get_rainwater_units")) == 1, "Automatic replant uses the existing rainwater irrigation supply")
	_check(int(world.call("get_base_storage_count", "plant_scraps")) == 1, "Farm automation stores the harvest plant scraps")
	_check(int(world.call("get_base_storage_count", "wheat_food")) == 0, "Harvested Wheat is reserved into the automatic mill queue")
	_check(int(world.call("get_production_queue_count", "grain_mill")) == 1, "Farm output automatically queues a powered Flour batch")
	_check(is_equal_approx(float(world.call("get_power_battery_energy")), 80.0), "Queueing automation does not consume power before production starts")

	world.call("_update_base_power", 6.0)
	_check(int(world.call("get_production_output_count", "grain_mill")) == 1, "Powered automated mill finishes its queued Flour batch")
	world.call("_update_production_automation", 2.5)
	_check(int(world.call("get_production_output_count", "grain_mill")) == 0, "Automation moves finished output out of the mill buffer")
	_check(int(world.call("get_base_storage_count", "wheat_flour")) == 1, "Finished Flour is routed back into Base Storage")

	var saved: Dictionary = world.call("get_persistent_state")
	_check(bool(saved.get("production_automation_enabled", false)), "Automation enabled state is included in the world save")
	var restored = WorldBuilderScript.new()
	root.add_child(restored)
	restored.call("_configure_noise")
	restored.call("load_persistent_state", saved)
	_check(bool(restored.call("get_production_automation_status").contains("AUTO ON")), "Automation state restores as enabled")
	_check(bool(restored.call("is_production_station_running", "grain_mill")), "Restored automation resumes its powered station")
	_check(int(restored.call("get_base_storage_count", "wheat_flour")) == 1, "Automated Flour stock survives save/load")

	var storage_full = WorldBuilderScript.new()
	root.add_child(storage_full)
	storage_full.call("_configure_noise")
	storage_full.call("load_persistent_state", {
		"base_storage_inventory": {"plant_scraps": 120},
		"farm_crop_records": {
			"starter_plot_1": {
				"crop_type": "wheat",
				"planted_at_unix": int(Time.get_unix_time_from_system()) - 900,
				"watered_at_unix": int(Time.get_unix_time_from_system()) - 900,
				"growth_seconds": 300,
				"ready_at_unix": int(Time.get_unix_time_from_system()) - 600
			}
		}
	})
	storage_full.call("toggle_production_automation")
	storage_full.call("_update_production_automation", 2.5)
	_check(int(storage_full.call("get_farm_crop_remaining_seconds", "starter_plot_1")) == 0, "Full Base Storage leaves a mature crop on its plot")
	_check(storage_full.call("get_farm_crop_record", "starter_plot_1").size() > 0, "Storage-full automation never deletes an uncollected crop")
	_check(int(storage_full.call("get_base_storage_used_units")) == 120, "Storage-full automation does not overflow Base Storage")

	var fabricator_auto = WorldBuilderScript.new()
	root.add_child(fabricator_auto)
	fabricator_auto.call("_configure_noise")
	fabricator_auto.call("load_persistent_state", {
		"base_power_battery_energy": 50.0,
		"base_storage_inventory": {"iron_ore": 6, "quartz": 6},
		"production_automation_enabled": true
	})
	_check(bool(fabricator_auto.call("is_production_station_running", "field_fabricator")), "Automation starts the Field Fabricator from a saved state")
	fabricator_auto.call("_update_production_automation", 2.5)
	_check(int(fabricator_auto.call("get_production_queue_count", "field_fabricator")) == 1, "Automation queues fabrication directly from Base Storage")
	_check(int(fabricator_auto.call("get_base_storage_count", "iron_ore")) == 4, "Automatic fabricator reserves Iron Ore from Base Storage")
	_check(int(fabricator_auto.call("get_base_storage_count", "quartz")) == 4, "Automatic fabricator reserves Quartz from Base Storage")
	fabricator_auto.call("_update_base_power", 8.0)
	_check(int(fabricator_auto.call("get_production_output_count", "field_fabricator")) == 1, "Automated Field Fabricator completes its power-gated job")
	fabricator_auto.call("_update_production_automation", 2.5)
	_check(int(fabricator_auto.call("get_production_output_count", "field_fabricator")) == 0, "Automation clears completed Fabricator output")
	_check(int(fabricator_auto.call("get_base_storage_count", "precision_component")) == 1, "Automatic Fabricator output returns to Base Storage")

	var invalid = WorldBuilderScript.new()
	root.add_child(invalid)
	invalid.call("_configure_noise")
	invalid.call("load_persistent_state", {"production_automation_enabled": true})
	_check(bool(invalid.call("is_production_station_running", "grain_mill")), "Saved automation enables its station after migration")
	_check(int(invalid.call("get_production_queue_count", "grain_mill")) == 0, "Automation restore retains valid empty queues")

	print("AUTOMATED PRODUCTION SMOKE TEST SOURCE: %d checks, %d failures." % [_checks_passed, _failures.size()])
	for failure in _failures:
		push_error(failure)
	quit(0 if _failures.is_empty() else 1)


func _check(condition: bool, description: String) -> void:
	if condition:
		_checks_passed += 1
	else:
		_failures.append(description)
