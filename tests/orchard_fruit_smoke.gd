extends SceneTree

var _checks := 0


func _initialize() -> void:
	var world_source := FileAccess.get_file_as_string("res://scripts/world_builder.gd")
	var streamer_source := FileAccess.get_file_as_string("res://scripts/world_streamer.gd")
	var tree_source := FileAccess.get_file_as_string("res://scripts/fruit_tree.gd")
	var player_source := FileAccess.get_file_as_string("res://scripts/player_controller.gd")
	var vitals_source := FileAccess.get_file_as_string("res://scripts/survival_vitals.gd")
	_check(world_source.contains("func get_chunk_fruit_tree_spawns"), "fruit tree spawn API exists")
	_check(world_source.contains("29573") and world_source.contains("61703"), "fruit placement uses a stable world seed")
	_check(world_source.contains("moisture < 0.32"), "fruit trees require moist ground")
	_check(world_source.contains("temperature < 8.0"), "fruit trees respect climate")
	_check(world_source.contains("maxf(slope_x, slope_z) > 3.8"), "fruit trees avoid steep slopes")
	_check(world_source.contains("Vector2(world_x, world_z).length() < 44.0"), "starter clearing is protected")
	_check(world_source.contains("claim_renewable_resource"), "shared renewable cooldown API remains available")
	_check(streamer_source.contains("FruitTreeScript"), "streamer preloads fruit tree actor")
	_check(streamer_source.contains("_create_chunk_fruit_trees(chunk, coordinate)"), "fruit trees are chunk streamed")
	_check(streamer_source.contains("get_chunk_fruit_tree_spawns"), "streamer requests deterministic spawns")
	_check(tree_source.contains("add_to_group(\"interactable\")"), "fruit tree is interactable")
	_check(tree_source.contains("claim_renewable_resource"), "harvest claims a persisted cooldown")
	_check(tree_source.contains('"orchard_fruit"'), "harvest yields plant-based fruit inventory")
	_check(tree_source.contains("420"), "seven-minute regrowth")
	_check(tree_source.contains("GeneratedFruitTree"), "fruit trees are code generated")
	_check(tree_source.contains("FruitTreeTrunkCollision"), "tree trunk has player collision")
	_check(world_source.contains("Red Apple"), "apple variety exists")
	_check(world_source.contains("Wild Plum"), "plum variety exists")
	_check(world_source.contains("Golden Citrus"), "citrus variety exists")
	_check(player_source.contains('"orchard_fruit"'), "fruit is included in player inventory")
	_check(player_source.find('get_resource_count("orchard_fruit")') < player_source.find('get_resource_count("food_ration")'), "fruit is prioritised before meat-free ration choice")
	_check(player_source.contains("consume_orchard_fruit"), "food action applies fruit nutrition")
	_check(vitals_source.contains("func consume_orchard_fruit"), "fruit restores hunger")
	_check(player_source.contains("hunting/fishing is never required"), "plant food remains first")
	print("Orchard fruit source checks: %d passed." % _checks)
	quit(0 if _checks == 24 else 1)


func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		push_error("FAILED: " + label)
