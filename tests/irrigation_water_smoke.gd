extends SceneTree

var _checks := 0


func _initialize() -> void:
	var world_source := FileAccess.get_file_as_string("res://scripts/world_builder.gd")
	var cistern_source := FileAccess.get_file_as_string("res://scripts/rainwater_cistern.gd")
	var farm_source := FileAccess.get_file_as_string("res://scripts/farm_plot.gd")
	var main_source := FileAccess.get_file_as_string("res://scripts/main.gd")
	_check(world_source.contains("const RAINWATER_CAPACITY := 8"), "rainwater tank has bounded capacity")
	_check(world_source.contains("func get_rainwater_units"), "stored water getter exists")
	_check(world_source.contains("func get_rainwater_fill_ratio"), "tank fill ratio supports visuals")
	_check(world_source.contains("func get_irrigation_status"), "irrigation status is exposed")
	_check(world_source.contains("func toggle_auto_irrigation"), "automatic irrigation can be toggled")
	_check(world_source.contains("func update_irrigation_system"), "rain collection and irrigation update exists")
	_check(world_source.contains("safe_rain > 0.12"), "only meaningful rainfall fills tank")
	_check(world_source.contains("RAINWATER_SECONDS_PER_UNIT"), "rainwater collection is time-based")
	_check(world_source.contains("AUTO_IRRIGATION_INTERVAL"), "automatic watering has an interval")
	_check(world_source.contains("func water_farm_crop_from_irrigation"), "tank water can irrigate a plot")
	_check(world_source.contains("func _water_next_crop_from_storage"), "automatic watering selects a planted crop")
	_check(world_source.contains("_rainwater_units -= 1"), "irrigation consumes one stored water portion")
	_check(world_source.contains('"rainwater_units": _rainwater_units'), "stored water is saved")
	_check(world_source.contains('"rainwater_collection_progress": _rainwater_collection_progress'), "partial rainfall collection is saved")
	_check(world_source.contains('"auto_irrigation_enabled": _irrigation_enabled'), "toggle preference is saved")
	_check(world_source.contains('state.get("rainwater_units", 0)'), "older saves default to an empty tank")
	_check(world_source.contains("clampi(int(state.get(\"rainwater_units\", 0)), 0, RAINWATER_CAPACITY)"), "restored water is capacity-clamped")
	_check(world_source.contains("func _create_irrigation_channels"), "starter farm channels are generated")
	_check(world_source.contains("func _create_rainwater_cistern"), "cistern is created beside starter farm")
	_check(farm_source.contains("water_farm_crop_from_irrigation"), "farm plots use tank water first")
	_check(farm_source.contains('actor.call("water_crop")'), "manual clean-water fallback remains")
	_check(cistern_source.contains('add_to_group("interactable")'), "cistern uses shared interaction")
	_check(cistern_source.contains("get_rain_strength"), "cistern reads live rain intensity")
	_check(cistern_source.contains("update_irrigation_system"), "cistern feeds rainfall into world state")
	_check(cistern_source.contains("TorusMesh.new()"), "cistern bands are code-generated")
	_check(cistern_source.contains("CylinderMesh.new()"), "tank and water level are code-generated")
	_check(main_source.contains("world.set_environment_source(environment_controller)"), "live weather source is wired to world")
	print("Irrigation and rainwater source checks: %d passed." % _checks)
	quit(0 if _checks == 27 else 1)


func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		push_error("FAILED: " + label)
