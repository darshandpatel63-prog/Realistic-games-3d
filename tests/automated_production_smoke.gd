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
	world.call("_create_factory_conveyor_network")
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
	var conveyor = world.get_node_or_null("FactoryConveyorNetwork")
	_check(is_instance_valid(conveyor), "World creates its physical factory conveyor network")
	_check(int(conveyor.call("get_route_count")) == 2, "Separate Grain Mill and Fabricator belts route toward Base Storage")

	_check(bool(world.call("toggle_production_automation", player)), "Automation hub enables farm and factory automation")
	_check(bool(world.call("is_production_station_running", "grain_mill")), "Automation enables the powered Grain Mill")
	_check(bool(world.call("is_production_station_running", "field_fabricator")), "Automation enables the powered Field Fabricator")
	world.call("_update_production_automation", 2.5)

	_check(not bool(world.call("get_farm_crop_record", "starter_plot_1").is_empty()), "Ready crop is automatically replanted when seed and rainwater are available")
	_check(int(world.call("get_base_storage_count", "wheat_seed")) == 0, "Automatic replant uses one stored Wheat Seed")
	_check(int(world.call("get_rainwater_units")) == 1, "Automatic replant uses the existing rainwater irrigation supply")
	_check(int(world.call("get_base_storage_count", "plant_scraps")) == 1, "Farm automation stores the harvest plant scraps")
	_check(int(world.call("get_base_storage_count", "wheat_food")) == 0, "Harvested Wheat leaves Base Storage when its input cargo is dispatched")
	_check(int(world.call("get_production_queue_count", "grain_mill")) == 0, "Flour job waits until the Wheat cargo reaches the mill")
	_check(int(world.call("get_factory_conveyor_cargo_count")) == 1, "Two Wheat portions travel as one tracked mill input crate")
	_check(int(world.call("get_production_input_used_units", "grain_mill")) == 2, "In-transit Wheat occupies the Grain Mill input capacity")
	_check(int(world.call("get_factory_conveyor_reserved_units")) == 0, "Input cargo does not reserve Base Storage return capacity")
	_check(is_equal_approx(float(world.call("get_power_battery_energy")), 80.0), "Dispatching ingredients does not consume power before production starts")
	world.call("_update_factory_conveyors", 3.6)
	_check(int(world.call("get_production_queue_count", "grain_mill")) == 1, "Mill queues its recipe only after the input belt delivers Wheat")

	world.call("_update_base_power", 6.0)
	_check(int(world.call("get_production_output_count", "grain_mill")) == 1, "Powered automated mill finishes its queued Flour batch")
	world.call("_update_production_automation", 2.5)
	_check(int(world.call("get_production_output_count", "grain_mill")) == 0, "Finished Flour leaves the mill output buffer for its belt")
	_check(int(world.call("get_factory_conveyor_cargo_count")) == 1, "Flour is represented by a real saved in-transit cargo record")
	_check(int(world.call("get_base_storage_count", "wheat_flour")) == 0, "In-transit Flour is not counted in Base Storage before arrival")
	_check(int(world.call("get_factory_conveyor_reserved_units")) == 1, "Conveyor cargo reserves the Flour's destination capacity")
	world.call("_update_factory_conveyors", 1.5)
	_check(int(conveyor.call("get_active_cargo_visual_count")) == 1, "A moving Flour crate is rendered on the output belt")

	var saved: Dictionary = world.call("get_persistent_state")
	_check(bool(saved.get("production_automation_enabled", false)), "Automation enabled state is included in the world save")
	_check(saved.get("factory_conveyor_cargo", []).size() == 1, "Mid-route cargo progress is included in the world save")
	var restored = WorldBuilderScript.new()
	root.add_child(restored)
	restored.call("_configure_noise")
	restored.call("load_persistent_state", saved)
	restored.call("_create_factory_conveyor_network")
	_check(bool(restored.call("get_production_automation_status").contains("AUTO ON")), "Automation state restores as enabled")
	_check(bool(restored.call("is_production_station_running", "grain_mill")), "Restored automation resumes its powered station")
	_check(int(restored.call("get_factory_conveyor_cargo_count")) == 1, "In-transit cargo restores without returning to its source buffer")
	_check(int(restored.call("get_base_storage_count", "wheat_flour")) == 0, "Restored cargo is not duplicated into storage early")
	restored.call("_update_factory_conveyors", 3.1)
	_check(int(restored.call("get_factory_conveyor_cargo_count")) == 0, "Restored cargo completes its remaining travel time")
	_check(int(restored.call("get_base_storage_count", "wheat_flour")) == 1, "Conveyor arrival deposits exactly one Flour into Base Storage")
	_check(int(restored.call("get_base_storage_used_units")) <= 120, "Conveyor arrival respects weighted storage capacity")
	world.call("_update_factory_conveyors", 4.6)
	_check(int(world.call("get_base_storage_count", "wheat_flour")) == 1, "Original in-transit Flour also arrives exactly once")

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
	fabricator_auto.call("_create_factory_conveyor_network")
	fabricator_auto.call("load_persistent_state", {
		"base_power_battery_energy": 50.0,
		"base_storage_inventory": {"iron_ore": 2, "quartz": 2},
		"production_automation_enabled": true
	})
	_check(bool(fabricator_auto.call("is_production_station_running", "field_fabricator")), "Automation starts the Field Fabricator from a saved state")
	fabricator_auto.call("_update_production_automation", 2.5)
	_check(int(fabricator_auto.call("get_production_queue_count", "field_fabricator")) == 0, "Fabricator waits for both raw material belts to arrive")
	_check(int(fabricator_auto.call("get_factory_conveyor_cargo_count")) == 2, "Iron Ore and Quartz travel on separate input cargo crates")
	_check(int(fabricator_auto.call("get_base_storage_count", "iron_ore")) == 0, "Iron Ore is transferred out of Base Storage at dispatch")
	_check(int(fabricator_auto.call("get_base_storage_count", "quartz")) == 0, "Quartz is transferred out of Base Storage at dispatch")
	_check(int(fabricator_auto.call("get_production_input_used_units", "field_fabricator")) == 8, "Both in-transit fabricator ingredients reserve input capacity")
	fabricator_auto.call("_update_factory_conveyors", 3.6)
	_check(int(fabricator_auto.call("get_production_queue_count", "field_fabricator")) == 1, "Fabricator queues only after iron and quartz reach its input buffer")
	fabricator_auto.call("_update_base_power", 8.0)
	_check(int(fabricator_auto.call("get_production_output_count", "field_fabricator")) == 1, "Automated Field Fabricator completes its power-gated job")
	fabricator_auto.call("_update_production_automation", 2.5)
	_check(int(fabricator_auto.call("get_production_output_count", "field_fabricator")) == 0, "Fabricator output enters the conveyor network")
	_check(int(fabricator_auto.call("get_factory_conveyor_cargo_count")) == 1, "Precision Component travels as a tracked belt cargo")
	_check(int(fabricator_auto.call("get_base_storage_count", "precision_component")) == 0, "Precision Component is not stored before belt arrival")
	fabricator_auto.call("_update_factory_conveyors", 4.6)
	_check(int(fabricator_auto.call("get_base_storage_count", "precision_component")) == 1, "Fabricator belt delivers its component to Base Storage")

	var capacity_reserved = WorldBuilderScript.new()
	root.add_child(capacity_reserved)
	capacity_reserved.call("_configure_noise")
	capacity_reserved.call("load_persistent_state", {
		"base_storage_inventory": {"plant_scraps": 118},
		"production_stations": {
			"grain_mill": {"output_buffer": {"wheat_flour": 1}}
		}
	})
	_check(bool(capacity_reserved.call("_dispatch_one_production_output", "grain_mill")), "Output dispatch succeeds when the chest has one reserved unit available")
	_check(int(capacity_reserved.call("get_factory_conveyor_reserved_units")) == 1, "In-transit Flour holds one weighted storage unit")
	_check(not bool(capacity_reserved.call("_store_base_resources_preview_fits", {"precision_component": 1})), "Other deposits cannot consume capacity reserved for conveyor cargo")
	capacity_reserved.call("_update_factory_conveyors", 4.6)
	_check(int(capacity_reserved.call("get_base_storage_count", "wheat_flour")) == 1, "Reserved capacity is released into storage when cargo arrives")

	var blocked_output = WorldBuilderScript.new()
	root.add_child(blocked_output)
	blocked_output.call("_configure_noise")
	blocked_output.call("load_persistent_state", {
		"base_storage_inventory": {"plant_scraps": 120},
		"production_stations": {
			"grain_mill": {"output_buffer": {"wheat_flour": 1}}
		}
	})
	_check(not bool(blocked_output.call("_dispatch_one_production_output", "grain_mill")), "Full storage prevents output from leaving the machine")
	_check(int(blocked_output.call("get_production_output_count", "grain_mill")) == 1, "Blocked output remains safely in the machine buffer")
	_check(int(blocked_output.call("get_factory_conveyor_cargo_count")) == 0, "Blocked output creates no phantom cargo")


	var sorter_world = WorldBuilderScript.new()
	root.add_child(sorter_world)
	sorter_world.call("_configure_noise")
	sorter_world.call("load_persistent_state", {
		"base_storage_inventory": {"wheat_food": 2, "iron_ore": 2, "quartz": 2},
		"production_automation_enabled": true,
		"factory_sort_mode": "field_fabricator_priority"
	})
	sorter_world.call("_create_factory_conveyor_network")
	var sorter = sorter_world.get_node_or_null("FactoryConveyorSorter")
	_check(is_instance_valid(sorter), "A physical interactable factory sorter is placed at the conveyor junction")
	_check(str(sorter_world.call("get_factory_sort_mode_label")) == "FABRICATOR PRIORITY", "Saved sorter mode restores the Fabricator Priority profile")
	sorter_world.call("_update_production_automation", 2.5)
	var sorter_cargo: Array = sorter_world.call("get_persistent_state").get("factory_conveyor_cargo", [])
	_check(sorter_cargo.size() == 2, "Fabricator priority dispatches both ingredients as one batch")
	_check(str(sorter_cargo[0].get("station_id", "")) == "field_fabricator", "Sorter sends the priority recipe onto its assigned station route first")
	_check(str(sorter_cargo[0].get("direction", "")) == "input", "Raw materials use the inward conveyor lane")
	_check(int(sorter_world.call("get_factory_conveyor_reserved_units")) == 0, "Input sorter cargo leaves Base Storage capacity available")
	var sorter_saved: Dictionary = sorter_world.call("get_persistent_state")
	var sorter_restored = WorldBuilderScript.new()
	root.add_child(sorter_restored)
	sorter_restored.call("_configure_noise")
	sorter_restored.call("load_persistent_state", sorter_saved)
	_check(str(sorter_restored.call("get_factory_sort_mode_label")) == "FABRICATOR PRIORITY", "Factory sorting preference survives world save and restore")
	sorter.call("interact", null)
	_check(str(sorter_world.call("get_factory_sort_mode_label")) == "BALANCED", "Sorter interaction cycles from priority routing to Balanced mode")
	sorter.call("interact", null)
	_check(str(sorter_world.call("get_factory_sort_mode_label")) == "GRAIN MILL PRIORITY", "Sorter interaction exposes Grain Mill Priority mode")

	var input_full = WorldBuilderScript.new()
	root.add_child(input_full)
	input_full.call("_configure_noise")
	input_full.call("load_persistent_state", {
		"base_storage_inventory": {"iron_ore": 2, "quartz": 2},
		"production_stations": {
			"field_fabricator": {
				"jobs": ["precision_component", "precision_component", "precision_component"],
				"running": true
			}
		},
		"production_automation_enabled": true
	})
	input_full.call("_update_production_automation", 2.5)
	_check(int(input_full.call("get_factory_conveyor_cargo_count")) == 0, "Full machine input capacity blocks additional raw material shipments")
	_check(int(input_full.call("get_base_storage_count", "iron_ore")) == 2, "Blocked input shipment preserves stored Iron Ore")
	_check(int(input_full.call("get_base_storage_count", "quartz")) == 2, "Blocked input shipment preserves stored Quartz")

	var invalid = WorldBuilderScript.new()
	root.add_child(invalid)
	invalid.call("_configure_noise")
	invalid.call("load_persistent_state", {"production_automation_enabled": true})
	_check(bool(invalid.call("is_production_station_running", "grain_mill")), "Saved automation enables its station after migration")
	_check(int(invalid.call("get_production_queue_count", "grain_mill")) == 0, "Automation restore retains valid empty queues")
	_check(int(invalid.call("get_factory_conveyor_cargo_count")) == 0, "Legacy saves default to an empty conveyor network")

	print("AUTOMATED PRODUCTION + FACTORY CONVEYOR SMOKE TEST SOURCE: %d checks, %d failures." % [_checks_passed, _failures.size()])
	for failure in _failures:
		push_error(failure)
	quit(0 if _failures.is_empty() else 1)


func _check(condition: bool, description: String) -> void:
	if condition:
		_checks_passed += 1
	else:
		_failures.append(description)
