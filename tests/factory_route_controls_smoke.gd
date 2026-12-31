extends SceneTree

const WorldBuilderScript = preload("res://scripts/world_builder.gd")
const FactoryRouteSwitchScript = preload("res://scripts/factory_route_switch.gd")

var _checks_passed := 0
var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var world = WorldBuilderScript.new()
	root.add_child(world)
	world.call("_configure_noise")
	world.call("_create_factory_conveyor_network")
	world.call("load_persistent_state", {
		"base_storage_inventory": {
			"wheat_food": 2,
			"iron_ore": 2,
			"quartz": 2
		},
		"production_automation_enabled": true,
		"factory_sort_mode": "grain_mill_priority"
	})
	var network = world.get_node_or_null("FactoryConveyorNetwork")
	var mill_input_switch = world.get_node_or_null("FactoryRouteSwitch_grain_mill_input")
	var fab_output_switch = world.get_node_or_null("FactoryRouteSwitch_field_fabricator_output")
	_check(is_instance_valid(network), "Factory routes have a visible 3D conveyor network")
	_check(is_instance_valid(mill_input_switch) and mill_input_switch is FactoryRouteSwitchScript, "The Grain Mill input has a dedicated interactable route switch")
	_check(is_instance_valid(fab_output_switch), "The Fabricator output has a dedicated interactable route switch")
	_check(bool(world.call("is_factory_route_enabled", "grain_mill", "input")), "Legacy route controls default to OPEN")
	_check(str(world.call("get_factory_route_filter_label", "grain_mill", "input")) == "WHEAT", "Grain Mill input filter only accepts Wheat")
	_check(str(world.call("get_factory_route_filter_label", "field_fabricator", "input")) == "IRON ORE + QUARTZ", "Fabricator input filter only accepts both recipe minerals")

	_check(not bool(world.call("toggle_factory_route", "grain_mill", "input")), "Closing the Mill input route persists its paused state")
	_check(not bool(world.call("_queue_production_job_from_base_storage", "grain_mill")), "A paused input route blocks dispatch")
	_check(int(world.call("get_base_storage_count", "wheat_food")) == 2, "Paused input route keeps Wheat safely in Base Storage")
	_check(int(world.call("get_factory_conveyor_cargo_count")) == 0, "Paused input route creates no phantom cargo")
	_check(str(mill_input_switch.call("get_interaction_label")).contains("PAUSED"), "Route switch reports its closed state")
	_check(bool(world.call("toggle_factory_route", "grain_mill", "input")), "Re-opening the Mill input route enables shipments")
	_check(bool(world.call("_queue_production_job_from_base_storage", "grain_mill")), "Open Mill route dispatches Wheat onto the inbound belt")
	_check(int(world.call("get_base_storage_count", "wheat_food")) == 0, "Wheat leaves storage only after route dispatch succeeds")
	_check(int(world.call("get_production_queue_count", "grain_mill")) == 0, "Input cargo does not start a job before arrival")
	world.call("_update_factory_conveyors", 3.6)
	_check(int(world.call("get_production_queue_count", "grain_mill")) == 1, "Complete Wheat delivery assembles the mill recipe")

	world.call("load_persistent_state", {
		"base_storage_inventory": {},
		"production_stations": {
			"field_fabricator": {
				"running": true,
				"output_buffer": {"precision_component": 1}
			}
		},
		"factory_route_enabled": {"field_fabricator_output": false}
	})
	_check(not bool(world.call("_dispatch_one_production_output", "field_fabricator")), "Paused output route leaves finished goods in the machine")
	_check(int(world.call("get_production_output_count", "field_fabricator")) == 1, "Blocked output stays safely buffered")
	_check(bool(world.call("toggle_factory_route", "field_fabricator", "output")), "Output lane can be re-opened without changing the input lane")
	_check(bool(world.call("_dispatch_one_production_output", "field_fabricator")), "Re-opened output route dispatches its component")
	_check(int(world.call("get_factory_conveyor_reserved_units")) == 2, "Component output reserves its weighted Base Storage return capacity")
	_check(not bool(world.call("toggle_factory_route", "grain_mill", "input")), "A route can be closed independently after other routes continue working")

	var saved: Dictionary = world.call("get_persistent_state")
	_check(bool(saved.get("factory_route_enabled", {}).get("field_fabricator_output", true)), "Opened route state is saved")
	_check(not bool(saved.get("factory_route_enabled", {}).get("grain_mill_input", true)), "Paused route state is saved")
	var restored = WorldBuilderScript.new()
	root.add_child(restored)
	restored.call("_configure_noise")
	restored.call("load_persistent_state", saved)
	restored.call("_create_factory_conveyor_network")
	_check(bool(restored.call("is_factory_route_enabled", "field_fabricator", "output")), "Route state restores from world save")
	_check(not bool(restored.call("is_factory_route_enabled", "grain_mill", "input")), "Independent paused route states restore without affecting each other")
	var restored_mill_switch = restored.get_node_or_null("FactoryRouteSwitch_grain_mill_input")
	_check(str(restored_mill_switch.call("get_interaction_label")).contains("PAUSED"), "Restored route switch reflects its saved paused state")
	_check(not bool(restored.call("is_factory_route_enabled", "unknown_station", "output")), "Unknown station routes are safely rejected")

	var legacy = WorldBuilderScript.new()
	root.add_child(legacy)
	legacy.call("_configure_noise")
	legacy.call("load_persistent_state", {"base_storage_inventory": {"wheat_food": 2}})
	_check(bool(legacy.call("is_factory_route_enabled", "grain_mill", "input")), "Old saves retain open default routes")
	_check(bool(legacy.call("is_factory_route_enabled", "grain_mill", "output")), "Old saves retain output-route compatibility")
	_check(not bool(legacy.call("is_factory_route_enabled", "grain_mill", "invalid")), "Unknown route directions are rejected")

	print("FACTORY ROUTE CONTROL SMOKE TEST SOURCE: %d checks, %d failures." % [_checks_passed, _failures.size()])
	for failure in _failures:
		push_error(failure)
	quit(0 if _failures.is_empty() else 1)


func _check(condition: bool, description: String) -> void:
	if condition:
		_checks_passed += 1
	else:
		_failures.append(description)
