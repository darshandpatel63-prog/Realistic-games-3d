extends SceneTree

const PlayerControllerScript = preload("res://scripts/player_controller.gd")
const WorldBuilderScript = preload("res://scripts/world_builder.gd")
const GrainMillScript = preload("res://scripts/grain_mill.gd")
const KitchenRecipeBoardScript = preload("res://scripts/kitchen_recipe_board.gd")
const CookingCampfireScript = preload("res://scripts/cooking_campfire.gd")

var _checks_passed := 0
var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var mill_world = WorldBuilderScript.new()
	root.add_child(mill_world)
	var mill_player = PlayerControllerScript.new()
	root.add_child(mill_player)
	mill_player.set_world_source(mill_world)
	var power_before_milling := float(mill_world.call("get_power_battery_energy"))
	mill_player.call("load_persistent_state", {
		"resource_inventory": {"wheat_food": 2, "clean_water": 1},
		"survival_vitals": {"hunger": 35.0, "hydration": 70.0}
	})
	var mill = GrainMillScript.new()
	root.add_child(mill)
	mill.call("interact", mill_player)
	_check(int(mill_player.call("get_resource_count", "wheat_food")) == 0, "Stone Mill consumes two harvested wheat")
	_check(int(mill_player.call("get_resource_count", "wheat_flour")) == 1, "Stone Mill creates one wheat flour")
	_check(is_equal_approx(float(mill_world.call("get_power_battery_energy")), power_before_milling - 6.0), "Stone Mill consumes six stored power units per batch")
	_check(mill.is_in_group("interactable"), "Grain Mill uses the shared interaction group")

	var campfire = CookingCampfireScript.new()
	root.add_child(campfire)
	_check(campfire.is_in_group("interactable"), "Campfire remains interactable")

	var flatbread_player = PlayerControllerScript.new()
	root.add_child(flatbread_player)
	flatbread_player.call("load_persistent_state", {
		"resource_inventory": {"wheat_flour": 1, "clean_water": 1},
		"survival_vitals": {"hunger": 30.0, "hydration": 70.0}
	})
	campfire.call("interact", flatbread_player)
	_check(int(flatbread_player.call("get_resource_count", "flatbread")) == 2, "Flatbread recipe yields two servings")
	_check(int(flatbread_player.call("get_resource_count", "wheat_flour")) == 0, "Flatbread consumes one flour")
	_check(int(flatbread_player.call("get_resource_count", "clean_water")) == 0, "Flatbread consumes one clean-water portion")
	_check(str(flatbread_player.call("get_selected_plant_recipe")) == "flatbread", "New players default to a plant-based recipe")

	var restored_flatbread = PlayerControllerScript.new()
	root.add_child(restored_flatbread)
	restored_flatbread.call("load_persistent_state", flatbread_player.call("get_persistent_state"))
	_check(int(restored_flatbread.call("get_resource_count", "flatbread")) == 2, "Prepared flatbread inventory survives save/load")
	_check(int(restored_flatbread.call("get_resource_count", "wheat_flour")) == 0, "Consumed flour remains consumed after save/load")

	var stew_player = PlayerControllerScript.new()
	root.add_child(stew_player)
	stew_player.call("load_persistent_state", {
		"resource_inventory": {"farm_food": 1, "carrot_food": 1, "tomato_food": 1},
		"selected_plant_recipe": "garden_stew",
		"survival_vitals": {"hunger": 20.0, "hydration": 70.0}
	})
	campfire.call("interact", stew_player)
	_check(int(stew_player.call("get_resource_count", "garden_stew")) == 1, "Garden Stew combines vegetables into one meal")
	_check(int(stew_player.call("get_resource_count", "farm_food")) == 0, "Garden Stew consumes harvested vegetables")
	_check(int(stew_player.call("get_resource_count", "carrot_food")) == 0, "Garden Stew consumes carrots")
	_check(int(stew_player.call("get_resource_count", "tomato_food")) == 0, "Garden Stew consumes tomatoes")

	var fruit_player = PlayerControllerScript.new()
	root.add_child(fruit_player)
	fruit_player.call("load_persistent_state", {
		"resource_inventory": {"orchard_fruit": 2, "wild_food": 1},
		"selected_plant_recipe": "fruit_bowl"
	})
	campfire.call("interact", fruit_player)
	_check(int(fruit_player.call("get_resource_count", "fruit_bowl")) == 2, "Fruit Bowl yields two servings")
	_check(int(fruit_player.call("get_resource_count", "orchard_fruit")) == 0, "Fruit Bowl uses two orchard fruits")
	_check(int(fruit_player.call("get_resource_count", "wild_food")) == 0, "Fruit Bowl uses one berry portion")

	var roasted_player = PlayerControllerScript.new()
	root.add_child(roasted_player)
	roasted_player.call("load_persistent_state", {
		"resource_inventory": {"farm_food": 2, "tomato_food": 1},
		"selected_plant_recipe": "roasted_vegetables"
	})
	campfire.call("interact", roasted_player)
	_check(int(roasted_player.call("get_resource_count", "roasted_vegetables")) == 1, "Roasted Vegetables recipe creates one meal")

	var board = KitchenRecipeBoardScript.new()
	root.add_child(board)
	_check(board.is_in_group("interactable"), "Cookbook Board uses the shared interaction group")
	var board_player = PlayerControllerScript.new()
	root.add_child(board_player)
	board.call("interact", board_player)
	_check(str(board_player.call("get_selected_plant_recipe")) == "garden_stew", "Cookbook Board cycles to the next recipe")

	var eat_player = PlayerControllerScript.new()
	root.add_child(eat_player)
	eat_player.call("load_persistent_state", {
		"resource_inventory": {"garden_stew": 1, "cooked_fish": 1},
		"survival_vitals": {"hunger": 20.0, "hydration": 70.0}
	})
	eat_player.call("eat_ration")
	var vitals = eat_player.get("_survival_vitals")
	_check(int(eat_player.call("get_resource_count", "garden_stew")) == 0, "FOOD action consumes cooked plant meals first")
	_check(int(eat_player.call("get_resource_count", "cooked_fish")) == 1, "Optional fish remains untouched when a plant meal exists")
	_check(is_equal_approx(float(vitals.call("get_hunger")), 92.0), "Garden Stew restores 72 hunger points")

	var saved := board_player.call("get_persistent_state")
	var restored = PlayerControllerScript.new()
	root.add_child(restored)
	restored.call("load_persistent_state", saved)
	_check(str(restored.call("get_selected_plant_recipe")) == "garden_stew", "Selected recipe survives player save/load")

	var blocked = PlayerControllerScript.new()
	root.add_child(blocked)
	blocked.call("load_persistent_state", {"resource_inventory": {}, "selected_plant_recipe": "garden_stew"})
	_check(not bool(blocked.call("cook_selected_plant_recipe")), "Recipe refuses to cook without its ingredients")
	_check(int(blocked.call("get_resource_count", "garden_stew")) == 0, "Missing ingredients cannot create free meals")

	var optional_fish = PlayerControllerScript.new()
	root.add_child(optional_fish)
	optional_fish.call("load_persistent_state", {
		"resource_inventory": {"raw_fish": 1},
		"selected_plant_recipe": "optional_fish"
	})
	campfire.call("interact", optional_fish)
	_check(int(optional_fish.call("get_resource_count", "cooked_fish")) == 1, "Fish cooking is available as an explicit optional recipe")

	var fish_not_selected = PlayerControllerScript.new()
	root.add_child(fish_not_selected)
	fish_not_selected.call("load_persistent_state", {"resource_inventory": {"raw_fish": 1}})
	_check(not bool(fish_not_selected.call("cook_at_campfire")), "Campfire does not cook fish automatically when a plant recipe is selected")
	_check(int(fish_not_selected.call("get_resource_count", "raw_fish")) == 1, "Raw fish remains untouched unless the optional recipe is selected")

	print("PLANT-BASED COOKING SMOKE TEST SOURCE: %d checks, %d failures." % [_checks_passed, _failures.size()])
	for failure in _failures:
		push_error(failure)
	quit(0 if _failures.is_empty() else 1)


func _check(condition: bool, description: String) -> void:
	if condition:
		_checks_passed += 1
	else:
		_failures.append(description)
		push_error("FAIL: " + description)
