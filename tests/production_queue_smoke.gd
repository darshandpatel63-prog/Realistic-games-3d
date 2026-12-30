extends SceneTree

const WorldBuilderScript = preload("res://scripts/world_builder.gd")
const PlayerControllerScript = preload("res://scripts/player_controller.gd")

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
	world.call("load_persistent_state", {"base_power_battery_energy": 80.0})
	var player = PlayerControllerScript.new()
	root.add_child(player)
	player.set_world_source(world)
	player.call("load_persistent_state", {
		"resource_inventory": {"wheat_food": 10, "iron_ore": 8, "quartz": 8}
	})

	_check(int(world.call("get_production_queue_count", "grain_mill")) == 0, "New world begins with an empty Grain Mill queue")
	_check(not bool(world.call("is_production_station_running", "grain_mill")), "New production stations begin stopped")
	_check(bool(world.call("queue_production_job", player, "grain_mill")), "Mill queues a valid Wheat-to-Flour batch")
	_check(int(player.call("get_carried_resource_count", "wheat_food")) == 8, "Queueing reserves exactly two Wheat from the pack")
	_check(int(world.call("get_production_input_used_units", "grain_mill")) == 2, "Reserved recipe inputs count toward input-buffer capacity")
	_check(int(world.call("get_production_queue_count", "grain_mill")) == 1, "One accepted batch creates one queued job")

	var reserved_power := float(world.call("get_power_battery_energy"))
	_check(bool(world.call("toggle_production_station", "grain_mill", player)), "Mill control switch starts the queue")
	_check(bool(world.call("is_production_station_running", "grain_mill")), "Mill enters running state")
	world.call("_update_base_power", 2.0)
	var saved_mid_job: Dictionary = world.call("get_persistent_state")
	var saved_station: Dictionary = saved_mid_job.get("production_stations", {}).get("grain_mill", {})
	_check(float(saved_station.get("progress_seconds", 0.0)) > 0.0, "Running production advances persisted progress")
	_check(bool(saved_station.get("power_paid", false)), "Power is charged once when a job begins")
	var mill_progress := float(saved_station.get("progress_seconds", 0.0))
	world.call("toggle_production_station", "grain_mill", player)
	world.call("_update_base_power", 3.0)
	var paused_state: Dictionary = world.call("get_persistent_state").get("production_stations", {}).get("grain_mill", {})
	_check(is_equal_approx(float(paused_state.get("progress_seconds", 0.0)), mill_progress), "Stop pauses progress without discarding the job")
	world.call("toggle_production_station", "grain_mill", player)
	world.call("_update_base_power", 4.0)
	_check(int(world.call("get_production_output_count", "grain_mill")) == 1, "Completed mill job enters the output buffer")
	_check(int(world.call("get_production_queue_count", "grain_mill")) == 0, "Completed mill job leaves the queue")
	_check(float(world.call("get_power_battery_energy")) < reserved_power, "Production consumes stored power once")
	var flour_before := int(player.call("get_carried_resource_count", "wheat_flour"))
	_check(bool(world.call("collect_production_output", player, "grain_mill")), "Mill collects a ready output")
	_check(int(player.call("get_carried_resource_count", "wheat_flour")) == flour_before + 1, "Collected Flour reaches the player pack")
	_check(int(world.call("get_production_output_count", "grain_mill")) == 0, "Output decreases after successful collection")

	world.call("load_persistent_state", {
		"base_power_battery_energy": 80.0,
		"base_storage_inventory": {"wheat_food": 2}
	})
	player.call("load_persistent_state", {"resource_inventory": {"wheat_food": 1}})
	_check(bool(world.call("queue_production_job", player, "grain_mill")), "Mill can combine carried and Base Storage inputs")
	_check(int(player.call("get_carried_resource_count", "wheat_food")) == 0, "Carried input is consumed first")
	_check(int(world.call("get_base_storage_count", "wheat_food")) == 1, "Only the missing input is withdrawn from Base Storage")

	player.call("load_persistent_state", {"resource_inventory": {"iron_ore": 8, "quartz": 8}})
	_check(bool(world.call("queue_production_job", player, "field_fabricator")), "Fabricator queues first valid Precision Component job")
	_check(bool(world.call("queue_production_job", player, "field_fabricator")), "Fabricator accepts a second job within input capacity")
	_check(bool(world.call("queue_production_job", player, "field_fabricator")), "Fabricator accepts a third job at the 24-unit input limit")
	_check(not bool(world.call("queue_production_job", player, "field_fabricator")), "Fabricator rejects a fourth job beyond input capacity")
	_check(int(world.call("get_production_input_used_units", "field_fabricator")) == 24, "Fabricator input buffer never exceeds 24 weighted units")
	_check(int(world.call("get_production_queue_count", "field_fabricator")) == 3, "Rejected jobs do not alter the queue")

	var save_payload: Dictionary = world.call("get_persistent_state")
	_check(save_payload.has("production_stations"), "World save includes production queue state")
	var restored = WorldBuilderScript.new()
	root.add_child(restored)
	restored.call("_configure_noise")
	restored.call("load_persistent_state", save_payload)
	_check(int(restored.call("get_production_queue_count", "field_fabricator")) == 3, "Reserved production jobs survive save/load")
	_check(int(restored.call("get_production_input_used_units", "field_fabricator")) == 24, "Restored input use stays within capacity")
	_check(not bool(restored.call("is_production_station_running", "field_fabricator")), "Stopped state restores correctly")
	var legacy = WorldBuilderScript.new()
	root.add_child(legacy)
	legacy.call("_configure_noise")
	legacy.call("load_persistent_state", {"world_seed": 778})
	_check(int(legacy.call("get_production_queue_count", "grain_mill")) == 0, "Legacy saves migrate to empty production queues")
	_check(not bool(legacy.call("is_production_station_running", "grain_mill")), "Legacy saves default production to stopped")

	var full_output = WorldBuilderScript.new()
	root.add_child(full_output)
	full_output.call("_configure_noise")
	full_output.call("load_persistent_state", {
		"base_power_battery_energy": 60.0,
		"production_stations": {
			"grain_mill": {
				"running": true,
				"jobs": ["wheat_to_flour"],
				"progress_seconds": 0.0,
				"power_paid": false,
				"output_buffer": {"wheat_flour": 8}
			}
		}
	})
	var energy_before_full := float(full_output.call("get_power_battery_energy"))
	full_output.call("_update_base_power", 10.0)
	_check(is_equal_approx(float(full_output.call("get_power_battery_energy")), energy_before_full), "Full output buffer blocks work before power is consumed")
	_check(int(full_output.call("get_production_queue_count", "grain_mill")) == 1, "Output-full pause keeps the reserved job queued")
	_check(int(full_output.call("get_production_output_used_units", "grain_mill")) == 8, "Output restore respects its eight-unit capacity")

	var invalid = WorldBuilderScript.new()
	root.add_child(invalid)
	invalid.call("_configure_noise")
	invalid.call("load_persistent_state", {
		"production_stations": {
			"grain_mill": {
				"running": true,
				"jobs": ["unknown_recipe", "wheat_to_flour", "wheat_to_flour", "wheat_to_flour", "wheat_to_flour", "wheat_to_flour", "wheat_to_flour"],
				"progress_seconds": 999.0,
				"power_paid": true,
				"output_buffer": {"wheat_flour": 999}
			}
		}
	})
	_check(int(invalid.call("get_production_queue_count", "grain_mill")) == 5, "Restore rejects unknown recipes and caps queue length")
	_check(int(invalid.call("get_production_input_used_units", "grain_mill")) <= 24, "Restore clamps queued input reservations")
	_check(int(invalid.call("get_production_output_used_units", "grain_mill")) <= 8, "Restore clamps output capacity")
	_check(float(invalid.call("get_persistent_state").get("production_stations", {}).get("grain_mill", {}).get("progress_seconds", 999.0)) <= 6.0, "Restore clamps progress to recipe duration")

	print("PRODUCTION QUEUE SMOKE TEST SOURCE: %d checks, %d failures." % [_checks_passed, _failures.size()])
	for failure in _failures:
		push_error(failure)
	quit(0 if _failures.is_empty() else 1)


func _check(condition: bool, description: String) -> void:
	if condition:
		_checks_passed += 1
	else:
		_failures.append(description)
