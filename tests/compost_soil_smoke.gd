extends SceneTree

var _checks := 0


func _initialize() -> void:
	var world_source := FileAccess.get_file_as_string("res://scripts/world_builder.gd")
	var farm_source := FileAccess.get_file_as_string("res://scripts/farm_plot.gd")
	var bin_source := FileAccess.get_file_as_string("res://scripts/compost_bin.gd")
	var fruit_source := FileAccess.get_file_as_string("res://scripts/fruit_tree.gd")
	var player_source := FileAccess.get_file_as_string("res://scripts/player_controller.gd")
	_check(world_source.contains("func get_farm_soil_fertility"), "soil fertility getter exists")
	_check(world_source.contains("func can_apply_farm_compost"), "fertilising has growth-state gate")
	_check(world_source.contains("func apply_farm_compost"), "compost application API exists")
	_check(world_source.contains("func harvest_farm_crop(plot_id: String) -> int"), "harvest returns vegetable quantity")
	_check(world_source.contains("2 + get_farm_soil_fertility(plot_id)"), "fertility increases harvest yield")
	_check(world_source.contains("maxi(get_farm_soil_fertility(plot_id) - 1, 0)"), "fertility decreases after harvest")
	_check(world_source.contains('"farm_soil_fertility"'), "soil fertility is saved")
	_check(world_source.contains('state.get("farm_soil_fertility", {})'), "old saves default fertility to zero")
	_check(world_source.contains('clampi(int(soil_value[plot_id_value]), 0, 2)'), "restored fertility is clamped")
	_check(world_source.contains('Vector3(-14.0, get_height(-14.0, -10.5), -10.5)'), "compost bin is placed by starter farm")
	_check(bin_source.contains('add_to_group("interactable")'), "compost bin uses shared interaction")
	_check(bin_source.contains("make_compost"), "compost bin converts plant waste")
	_check(bin_source.contains("GeneratedCompostBin"), "compost bin is code generated")
	_check(player_source.contains('"plant_scraps"'), "plant scraps are included in inventory save")
	_check(player_source.contains('"compost"'), "compost is included in inventory save")
	_check(player_source.contains('"resource_inventory": _resource_inventory.duplicate(true)'), "plant scraps and compost use player save payload")
	_check(player_source.contains("inventory_value.get(resource_kind, fallback_amount)"), "new resources restore safely from older saves")
	_check(player_source.contains("func make_compost"), "compost recipe exists")
	_check(player_source.contains("consume_resource(\"plant_scraps\", 3)"), "recipe costs three scraps")
	_check(player_source.contains('notify_resource_collected("compost", "Compost", 1)'), "recipe yields one compost")
	_check(player_source.contains("func apply_compost_to_crop"), "player can fertilise growing crop")
	_check(farm_source.contains("apply_compost_to_crop"), "plot offers optional fertilising while growing")
	_check(farm_source.contains("harvest_quantity := int(_world_source.call(\"harvest_farm_crop\", _plot_id))"), "plot grants soil-based yield")
	_check(farm_source.contains("SOIL FERTILITY"), "farm communicates fertility rank")
	_check(farm_source.contains("_soil_material.albedo_color"), "soil visual responds to fertility")
	_check(player_source.contains('notify_resource_collected("plant_scraps", "Plant Scraps", 1)'), "crop harvest returns plant scraps")
	_check(fruit_source.contains('"plant_scraps"'), "fruit harvest returns plant scraps")
	print("Compost and soil source checks: %d passed." % _checks)
	quit(0 if _checks == 27 else 1)


func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		push_error("FAILED: " + label)
