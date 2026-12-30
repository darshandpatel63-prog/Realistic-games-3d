extends SceneTree

const PlayerControllerScript = preload("res://scripts/player_controller.gd")
const FoodDryingRackScript = preload("res://scripts/food_drying_rack.gd")
const FoodPreservationBoardScript = preload("res://scripts/food_preservation_board.gd")

var _checks_passed := 0
var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var rack = FoodDryingRackScript.new()
	root.add_child(rack)
	_check(rack.is_in_group("interactable"), "Drying Rack joins the shared interactable group")

	var berry_player = PlayerControllerScript.new()
	root.add_child(berry_player)
	berry_player.call("load_persistent_state", {"resource_inventory": {"wild_food": 3}})
	rack.call("interact", berry_player)
	_check(int(berry_player.call("get_resource_count", "wild_food")) == 0, "Berry drying consumes three fresh berry portions")
	_check(int(berry_player.call("get_resource_count", "dried_berries")) == 2, "Berry drying creates two preserved servings")
	_check(str(berry_player.call("get_selected_preservation_recipe")) == "dried_berries", "New expeditions default to a plant-based preservation recipe")

	var board = FoodPreservationBoardScript.new()
	root.add_child(board)
	_check(board.is_in_group("interactable"), "Preservation Board joins the shared interaction group")
	var selector_player = PlayerControllerScript.new()
	root.add_child(selector_player)
	board.call("interact", selector_player)
	_check(str(selector_player.call("get_selected_preservation_recipe")) == "dried_fruit", "Preservation Board cycles to dried fruit")

	var fruit_player = PlayerControllerScript.new()
	root.add_child(fruit_player)
	fruit_player.call("load_persistent_state", {
		"resource_inventory": {"orchard_fruit": 2},
		"selected_preservation_recipe": "dried_fruit"
	})
	rack.call("interact", fruit_player)
	_check(int(fruit_player.call("get_resource_count", "orchard_fruit")) == 0, "Fruit drying consumes the selected orchard fruit")
	_check(int(fruit_player.call("get_resource_count", "dried_fruit")) == 2, "Fruit drying creates two shelf-stable servings")

	var vegetable_player = PlayerControllerScript.new()
	root.add_child(vegetable_player)
	vegetable_player.call("load_persistent_state", {
		"resource_inventory": {"farm_food": 1, "carrot_food": 1, "tomato_food": 1},
		"selected_preservation_recipe": "dried_vegetables"
	})
	rack.call("interact", vegetable_player)
	_check(int(vegetable_player.call("get_resource_count", "dried_vegetables")) == 2, "Vegetable drying creates two preserved servings")
	_check(int(vegetable_player.call("get_resource_count", "farm_food")) == 0, "Vegetable drying consumes generic vegetables")
	_check(int(vegetable_player.call("get_resource_count", "carrot_food")) == 0, "Vegetable drying consumes carrots")
	_check(int(vegetable_player.call("get_resource_count", "tomato_food")) == 0, "Vegetable drying consumes tomatoes")

	var saved_state: Dictionary = fruit_player.call("get_persistent_state")
	var restored = PlayerControllerScript.new()
	root.add_child(restored)
	restored.call("load_persistent_state", saved_state)
	_check(str(restored.call("get_selected_preservation_recipe")) == "dried_fruit", "Selected preservation recipe survives save/load")
	_check(int(restored.call("get_resource_count", "dried_fruit")) == 2, "Preserved inventory survives save/load")

	var blocked = PlayerControllerScript.new()
	root.add_child(blocked)
	blocked.call("load_persistent_state", {"resource_inventory": {"wild_food": 2}})
	_check(not bool(blocked.call("preserve_selected_food")), "Drying refuses a batch with missing ingredients")
	_check(int(blocked.call("get_resource_count", "wild_food")) == 2, "A failed batch does not consume partial ingredients")
	_check(int(blocked.call("get_resource_count", "dried_berries")) == 0, "A failed batch cannot create free preserved food")

	var eat_player = PlayerControllerScript.new()
	root.add_child(eat_player)
	eat_player.call("load_persistent_state", {
		"resource_inventory": {"dried_vegetables": 1, "farm_food": 1},
		"survival_vitals": {"hunger": 20.0, "hydration": 70.0}
	})
	eat_player.call("eat_ration")
	var vitals = eat_player.get("_survival_vitals")
	_check(int(eat_player.call("get_resource_count", "dried_vegetables")) == 0, "FOOD action consumes preserved provisions before fresh ingredients")
	_check(int(eat_player.call("get_resource_count", "farm_food")) == 1, "Preserved-food priority leaves fresh vegetables untouched")
	_check(is_equal_approx(float(vitals.call("get_hunger")), 66.0), "Dried vegetables restore 46 hunger points")

	print("FOOD PRESERVATION SMOKE TEST SOURCE: %d checks, %d failures." % [_checks_passed, _failures.size()])
	for failure in _failures:
		push_error(failure)
	quit(0 if _failures.is_empty() else 1)


func _check(condition: bool, description: String) -> void:
	if condition:
		_checks_passed += 1
	else:
		_failures.append(description)
		push_error("FAIL: " + description)
