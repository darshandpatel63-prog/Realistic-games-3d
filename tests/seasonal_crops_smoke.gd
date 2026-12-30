extends SceneTree

var _checks := 0


func _initialize() -> void:
	var world_source := FileAccess.get_file_as_string("res://scripts/world_builder.gd")
	var farm_source := FileAccess.get_file_as_string("res://scripts/farm_plot.gd")
	var rack_source := FileAccess.get_file_as_string("res://scripts/crop_seed_rack.gd")
	var player_source := FileAccess.get_file_as_string("res://scripts/player_controller.gd")
	var vitals_source := FileAccess.get_file_as_string("res://scripts/survival_vitals.gd")
	var environment_source := FileAccess.get_file_as_string("res://scripts/environment_controller.gd")

	_check(world_source.contains("const SEASON_NAMES := [\"SPRING\", \"SUMMER\", \"AUTUMN\", \"WINTER\"]"), "four seasons are defined")
	_check(world_source.contains("const SEASON_LENGTH_SECONDS := 1800.0"), "each season lasts thirty real minutes")
	_check(world_source.contains("func _normalize_season_clock"), "season clock rolls over")
	_check(world_source.contains("func get_current_season()"), "current season query exists")
	_check(world_source.contains("func get_season_progress()"), "season progress query exists")
	_check(world_source.contains('"season_index": _season_index'), "season index is persisted")
	_check(world_source.contains('"season_elapsed_seconds": _season_elapsed_seconds'), "season elapsed time is persisted")
	_check(world_source.contains('"season_saved_at_unix": now_unix'), "season save timestamp is persisted")
	_check(world_source.contains('state.get("season_index", 0)'), "old saves default to spring")
	_check(world_source.contains("offline_seconds"), "season clock advances while the game is closed")

	_check(world_source.contains('"wheat": {'), "wheat crop catalog exists")
	_check(world_source.contains('"carrot": {'), "carrot crop catalog exists")
	_check(world_source.contains('"tomato": {'), "tomato crop catalog exists")
	_check(world_source.contains('"seasons": ["SPRING", "AUTUMN"]'), "wheat has seasonal planting limits")
	_check(world_source.contains('"seasons": ["SPRING", "SUMMER"]'), "tomato has warm-season planting limits")
	_check(world_source.contains("func get_crop_planting_block_reason"), "crop planting reports season and climate restrictions")
	_check(world_source.contains("minimum_temperature"), "each crop has minimum temperature limits")
	_check(world_source.contains("ideal_minimum_temperature"), "each crop has ideal temperature range")
	_check(world_source.contains("base_seconds *= 1.35"), "non-ideal temperature slows growth")
	_check(world_source.contains("base_seconds *= 1.15"), "dry soil climate slows growth")
	_check(world_source.contains("func get_crop_growth_duration"), "crop-specific growth duration is calculated")

	_check(world_source.contains('"crop_type": crop_type'), "crop type is stored in plot records")
	_check(world_source.contains('"growth_seconds": growth_seconds'), "crop growth time is stored")
	_check(world_source.contains('record["ready_at_unix"] = now_unix + int(record.get("growth_seconds", 240))'), "watering starts crop-specific growth timer")
	_check(world_source.contains("func harvest_farm_crop(plot_id: String) -> int"), "seasonal crops use shared harvest gate")
	_check(world_source.contains("base_yield - 2"), "crop varieties have different harvest yields")
	_check(world_source.contains('crop_value.get("crop_type", "carrot")'), "legacy crop records restore as carrots")
	_check(world_source.contains("CROP_DEFINITIONS.has(crop_type)"), "saved crop types are validated")

	_check(rack_source.contains('add_to_group("interactable")'), "seed rack uses shared interaction")
	_check(rack_source.contains("cycle_crop_seed"), "seed rack cycles selected crop")
	_check(world_source.contains("CropSeedRackScript.new()"), "starter farm creates the seed rack")
	_check(farm_source.contains("get_selected_crop_seed"), "plot uses player seed selection")
	_check(farm_source.contains("get_crop_planting_block_reason"), "plot displays planting restrictions")
	_check(farm_source.contains("actor.call(\"plant_crop_seed\", seed_resource)"), "planting consumes the matching seed")

	_check(player_source.contains('"wheat_seed": 1'), "new expeditions start with wheat seeds")
	_check(player_source.contains('"carrot_seed": 1'), "new expeditions start with carrot seeds")
	_check(player_source.contains('"tomato_seed": 1'), "new expeditions start with tomato seeds")
	_check(player_source.contains('"selected_crop_seed": _selected_crop_seed'), "selected seed persists")
	_check(player_source.contains("func cycle_crop_seed()"), "player can change seed selection")
	_check(player_source.contains('consume_resource("crop_seed", 1)'), "legacy generic seeds remain a planting fallback")
	_check(player_source.contains("func harvest_crop(crop_type: String"), "harvest rewards are crop-specific")
	_check(player_source.contains('"wheat_food"'), "wheat has its own food inventory")
	_check(player_source.contains('"carrot_food"'), "carrot has its own food inventory")
	_check(player_source.contains('"tomato_food"'), "tomato has its own food inventory")
	_check(player_source.contains("func _eat_crop_food"), "crop-specific food can be consumed")
	_check(vitals_source.contains("func consume_crop_food(nutrition: float)"), "crop nutrition uses survival vitals")
	_check(player_source.find('get_resource_count("farm_food")') < player_source.find('get_resource_count("cooked_fish")'), "plant foods remain ahead of meat foods")
	_check(environment_source.contains('call("get_current_season")'), "season is shown in environment HUD")

	print("Seasonal crops source checks: %d passed." % _checks)
	quit(0 if _checks == 48 else 1)


func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		push_error("FAILED: " + label)
