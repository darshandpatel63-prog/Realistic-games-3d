extends SceneTree

const PlayerControllerScript = preload("res://scripts/player_controller.gd")
const PortablePantryDockScript = preload("res://scripts/portable_pantry_dock.gd")
const PantryManifestBoardScript = preload("res://scripts/pantry_manifest_board.gd")
const PantryModeSwitchScript = preload("res://scripts/pantry_mode_switch.gd")

var _checks_passed := 0
var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var pantry = PortablePantryDockScript.new()
	root.add_child(pantry)
	_check(pantry.is_in_group("interactable"), "Portable Pantry Dock joins the shared interactable group")

	var manifest = PantryManifestBoardScript.new()
	root.add_child(manifest)
	_check(manifest.is_in_group("interactable"), "Pantry Manifest Board joins the shared interactable group")

	var mode_switch = PantryModeSwitchScript.new()
	root.add_child(mode_switch)
	_check(mode_switch.is_in_group("interactable"), "Pantry Mode Switch joins the shared interactable group")

	var player = PlayerControllerScript.new()
	root.add_child(player)
	player.call("load_persistent_state", {"resource_inventory": {"dried_berries": 3, "food_ration": 2}})
	_check(int(player.call("get_pantry_capacity_units")) == 24, "Portable pantry has a 24-unit capacity")
	_check(int(player.call("get_pantry_used_units")) == 0, "New pantry starts empty")
	manifest.call("interact", player)
	_check(str(player.call("get_selected_pantry_resource")) == "dried_berries", "Manifest selects an available food type")
	pantry.call("interact", player)
	_check(int(player.call("get_pantry_resource_count", "dried_berries")) == 1, "Dock stores one selected food item")
	_check(int(player.call("get_pantry_used_units")) == 1, "Stored berry portions use one capacity unit")
	_check(int(player.call("get_resource_count", "dried_berries")) == 3, "Total food count includes carried and stored portions")

	mode_switch.call("interact", player)
	_check(str(player.call("get_pantry_transfer_mode")) == "take", "Mode switch changes transfer to Take")
	pantry.call("interact", player)
	_check(int(player.call("get_pantry_resource_count", "dried_berries")) == 0, "Dock withdraws one selected item")
	_check(int(player.call("get_resource_count", "dried_berries")) == 3, "Withdraw keeps the total quantity unchanged")
	mode_switch.call("interact", player)
	pantry.call("interact", player)
	_check(int(player.call("get_pantry_resource_count", "dried_berries")) == 1, "Store mode can put the selected item back into the portable pantry")
	mode_switch.call("interact", player)

	var saved: Dictionary = player.call("get_persistent_state")
	var restored = PlayerControllerScript.new()
	root.add_child(restored)
	restored.call("load_persistent_state", saved)
	_check(str(restored.call("get_selected_pantry_resource")) == "dried_berries", "Selected pantry food survives save/load")
	_check(str(restored.call("get_pantry_transfer_mode")) == "take", "Transfer mode survives save/load")
	_check(int(restored.call("get_pantry_resource_count", "dried_berries")) == 1, "Pantry contents survive save/load")

	var storage_player = PlayerControllerScript.new()
	root.add_child(storage_player)
	storage_player.call("load_persistent_state", {
		"resource_inventory": {"flatbread": 20},
		"selected_pantry_resource": "flatbread",
		"pantry_transfer_mode": "store"
	})
	for _i in range(12):
		_check(bool(storage_player.call("store_selected_food_in_pantry")), "Weighted food item fits while pantry has room")
	_check(int(storage_player.call("get_pantry_used_units")) == 24, "Heavy servings fill the exact weighted capacity")
	_check(not bool(storage_player.call("store_selected_food_in_pantry")), "Pantry rejects items beyond its capacity")
	_check(int(storage_player.call("get_pantry_resource_count", "flatbread")) == 12, "Capacity limit does not overfill stored stock")
	_check(int(storage_player.call("get_resource_count", "flatbread")) == 20, "Rejected storage leaves total carried plus stored stock unchanged")

	var remote_food_player = PlayerControllerScript.new()
	root.add_child(remote_food_player)
	remote_food_player.call("load_persistent_state", {
		"resource_inventory": {},
		"pantry_inventory": {"dried_vegetables": 1},
		"survival_vitals": {"hunger": 20.0, "hydration": 70.0}
	})
	remote_food_player.call("eat_ration")
	var vitals = remote_food_player.get("_survival_vitals")
	_check(int(remote_food_player.call("get_pantry_resource_count", "dried_vegetables")) == 0, "FOOD action can consume provisions from the portable pantry away from camp")
	_check(is_equal_approx(float(vitals.call("get_hunger")), 66.0), "Pantry food restores the normal hunger value")

	var recipe_player = PlayerControllerScript.new()
	root.add_child(recipe_player)
	recipe_player.call("load_persistent_state", {
		"resource_inventory": {},
		"pantry_inventory": {"wheat_flour": 1, "clean_water": 1},
		"selected_plant_recipe": "flatbread"
	})
	_check(bool(recipe_player.call("cook_selected_plant_recipe")), "Cooking can use ingredients from the portable pantry")
	_check(int(recipe_player.call("get_resource_count", "flatbread")) == 2, "Pantry ingredients create the normal flatbread servings")
	_check(int(recipe_player.call("get_pantry_used_units")) == 0, "Consumed pantry ingredients free their storage capacity")

	var bounded_restore = PlayerControllerScript.new()
	root.add_child(bounded_restore)
	bounded_restore.call("load_persistent_state", {
		"resource_inventory": {},
		"pantry_inventory": {"flatbread": 99}
	})
	_check(int(bounded_restore.call("get_pantry_used_units")) == 24, "Malformed or oversized save data is clamped to pantry capacity")
	_check(int(bounded_restore.call("get_pantry_resource_count", "flatbread")) == 12, "Restored heavy portions are capped by weighted capacity")

	var water_player = PlayerControllerScript.new()
	root.add_child(water_player)
	water_player.call("load_persistent_state", {
		"resource_inventory": {},
		"pantry_inventory": {"clean_water": 1},
		"survival_vitals": {"hunger": 70.0, "hydration": 20.0}
	})
	water_player.call("drink_water")
	var water_vitals = water_player.get("_survival_vitals")
	_check(int(water_player.call("get_pantry_resource_count", "clean_water")) == 0, "WATER action can draw clean water from the portable pantry")
	_check(is_equal_approx(float(water_vitals.call("get_hydration")), 66.0), "Pantry water restores the normal hydration value")

	var fish_player = PlayerControllerScript.new()
	root.add_child(fish_player)
	fish_player.call("load_persistent_state", {
		"resource_inventory": {},
		"pantry_inventory": {"raw_fish": 1},
		"selected_plant_recipe": "optional_fish"
	})
	_check(bool(fish_player.call("cook_selected_plant_recipe")), "Explicit optional fish recipe can use pantry ingredients")
	_check(int(fish_player.call("get_pantry_resource_count", "raw_fish")) == 0, "Optional fish recipe consumes its stored ingredient")
	_check(int(fish_player.call("get_resource_count", "cooked_fish")) == 1, "Optional fish recipe creates the usual cooked output")

	var legacy = PlayerControllerScript.new()
	root.add_child(legacy)
	legacy.call("load_persistent_state", {"resource_inventory": {"food_ration": 1}})
	_check(int(legacy.call("get_pantry_used_units")) == 0, "Legacy saves without pantry data load with an empty pantry")

	print("PORTABLE PANTRY SMOKE TEST SOURCE: %d checks, %d failures." % [_checks_passed, _failures.size()])
	for failure in _failures:
		push_error(failure)
	quit(0 if _failures.is_empty() else 1)


func _check(condition: bool, description: String) -> void:
	if condition:
		_checks_passed += 1
	else:
		_failures.append(description)
		push_error("FAIL: " + description)
