extends SceneTree

const WorldBuilderScript = preload("res://scripts/world_builder.gd")
const PlayerControllerScript = preload("res://scripts/player_controller.gd")
const FishingSpotScript = preload("res://scripts/fishing_spot.gd")
const CookingCampfireScript = preload("res://scripts/cooking_campfire.gd")
const SurvivalVitalsScript = preload("res://scripts/survival_vitals.gd")

var _checks_passed := 0
var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var world = WorldBuilderScript.new()
	root.add_child(world)
	world.set("world_seed", 719283)
	world.call("_configure_noise")

	var same_a: Array = world.call("get_chunk_fishing_spawns", Vector2i(7, -3), 64.0)
	var same_b: Array = world.call("get_chunk_fishing_spawns", Vector2i(7, -3), 64.0)
	_check(same_a == same_b, "Fishing source placement is deterministic for a world seed and chunk")

	var fishing_spawn: Dictionary = {}
	for chunk_x in range(-18, 19):
		for chunk_z in range(-18, 19):
			var candidates: Array = world.call("get_chunk_fishing_spawns", Vector2i(chunk_x, chunk_z), 64.0)
			if not candidates.is_empty():
				fishing_spawn = candidates[0]
				break
		if not fishing_spawn.is_empty():
			break
	_check(not fishing_spawn.is_empty(), "Seeded world scan finds at least one shore fishing source")
	if not fishing_spawn.is_empty():
		var fishing_position: Vector3 = fishing_spawn.get("local_position", Vector3.ZERO)
		_check(fishing_position.x >= 0.0 and fishing_position.x <= 64.0, "Fishing source X is inside its owning chunk")
		_check(fishing_position.z >= 0.0 and fishing_position.z <= 64.0, "Fishing source Z is inside its owning chunk")
		_check(int(fishing_spawn.get("cooldown", 0)) == 300, "Fishing source has a five-minute regrowth interval")
		_check(int(fishing_spawn.get("amount", 0)) == 2, "A successful fishing interaction yields two raw fish")

	var player = PlayerControllerScript.new()
	root.add_child(player)
	player.call("load_persistent_state", {
		"resource_inventory": {
			"food_ration": 0,
			"wild_food": 0,
			"raw_fish": 0,
			"cooked_fish": 0,
			"clean_water": 0
		},
		"selected_plant_recipe": "optional_fish",
		"survival_vitals": {"hunger": 40.0, "hydration": 70.0}
	})

	var fishing_spot = FishingSpotScript.new()
	fishing_spot.call("configure", "smoke:shore", 2, 300, world)
	root.add_child(fishing_spot)
	fishing_spot.call("interact", player)
	_check(int(player.call("get_resource_count", "raw_fish")) == 2, "Fishing adds raw fish to the player inventory")
	fishing_spot.call("interact", player)
	_check(int(player.call("get_resource_count", "raw_fish")) == 2, "A depleted fishing spot cannot be harvested again during cooldown")

	var world_state: Dictionary = world.call("get_persistent_state")
	var restored_world = WorldBuilderScript.new()
	root.add_child(restored_world)
	restored_world.call("_configure_noise")
	_check(bool(restored_world.call("load_persistent_state", world_state)), "Fishing cooldown state is restored with the world")
	_check(
		int(restored_world.call("get_renewable_resource_remaining_seconds", "smoke:shore")) > 0,
		"Fishing regrowth timer survives save and application restart"
	)

	var campfire = CookingCampfireScript.new()
	root.add_child(campfire)
	_check(campfire.is_in_group("interactable"), "Generated campfire uses the shared interaction group")
	campfire.call("interact", player)
	_check(int(player.call("get_resource_count", "cooked_fish")) == 1, "Campfire cooks one raw fish into one cooked fish")
	_check(int(player.call("get_resource_count", "raw_fish")) == 1, "Cooking consumes exactly one raw fish")

	var vitals = player.get("_survival_vitals")
	player.call("eat_ration")
	_check(int(player.call("get_resource_count", "cooked_fish")) == 0, "FOOD action consumes cooked fish before lower-value food")
	_check(is_equal_approx(float(vitals.call("get_hunger")), 92.0), "Cooked fish restores 52 hunger points")

	var saved_player: Dictionary = player.call("get_persistent_state")
	var restored_player = PlayerControllerScript.new()
	root.add_child(restored_player)
	restored_player.call("load_persistent_state", saved_player)
	_check(int(restored_player.call("get_resource_count", "raw_fish")) == 1, "Unused raw fish survives player save/load")
	_check(int(restored_player.call("get_resource_count", "cooked_fish")) == 0, "Cooked fish inventory survives player save/load")

	var no_fish_player = PlayerControllerScript.new()
	root.add_child(no_fish_player)
	no_fish_player.call("load_persistent_state", {"resource_inventory": {"raw_fish": 0, "cooked_fish": 0}})
	_check(not bool(no_fish_player.call("cook_fish")), "Cooking refuses to run when no raw fish is available")

	print("FISHING AND COOKING SMOKE TEST SOURCE: %d checks, %d failures." % [_checks_passed, _failures.size()])
	for failure in _failures:
		push_error(failure)
	quit(0 if _failures.is_empty() else 1)


func _check(condition: bool, description: String) -> void:
	if condition:
		_checks_passed += 1
	else:
		_failures.append(description)
		push_error("FAIL: " + description)
