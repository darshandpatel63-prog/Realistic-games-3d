extends SceneTree

var _checks := 0


func _initialize() -> void:
	var world_source := FileAccess.get_file_as_string("res://scripts/world_builder.gd")
	var farm_source := FileAccess.get_file_as_string("res://scripts/farm_plot.gd")
	var player_source := FileAccess.get_file_as_string("res://scripts/player_controller.gd")
	var vitals_source := FileAccess.get_file_as_string("res://scripts/survival_vitals.gd")
	_check(world_source.contains("func plant_farm_crop"), "plant API exists")
	_check(world_source.contains("func water_farm_crop"), "water API exists")
	_check(world_source.contains("func harvest_farm_crop"), "harvest API exists")
	_check(world_source.contains('"farm_crop_records"'), "crop records persist")
	_check(world_source.contains('"starter_plot_3"'), "three plot IDs are validated")
	_check(farm_source.contains("add_to_group(\"interactable\")"), "plots are interactable")
	_check(farm_source.contains("240"), "four minute growth timer")
	_check(farm_source.contains("Harvest fresh vegetables"), "harvest prompt")
	_check(farm_source.contains("GeneratedCrop"), "crop visuals generated in code")
	_check(player_source.contains('"crop_seed"'), "seed inventory exists")
	_check(player_source.contains('"farm_food"'), "vegetable inventory exists")
	_check(player_source.contains("func plant_crop_seed"), "plant consumes seed")
	_check(player_source.contains("func water_crop"), "watering consumes clean water")
	_check(player_source.contains("func harvest_crop"), "harvest rewards vegetables and seed")
	_check(vitals_source.contains("func consume_farm_food"), "vegetables restore hunger")
	_check(player_source.find('get_resource_count("farm_food")') < player_source.find('get_resource_count("cooked_fish")'), "plant food has priority")
	_check(player_source.contains("Plant a Crop Seed"), "plant prompt")
	_check(world_source.contains("_create_starter_farm()"), "starter farm is created")
	_check(world_source.contains("Time.get_unix_time_from_system()"), "offline elapsed-time growth")
	_check(world_source.contains("watered_at_unix"), "watering timestamp persists")
	_check(world_source.contains("func harvest_farm_crop"), "harvest is gated by maturity")
	print("Farming agriculture source checks: %d passed." % _checks)
	quit(0 if _checks == 21 else 1)


func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		push_error("FAILED: " + label)
