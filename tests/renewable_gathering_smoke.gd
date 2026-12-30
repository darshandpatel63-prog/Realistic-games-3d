extends SceneTree

const WorldBuilderScript = preload("res://scripts/world_builder.gd")
const PlayerControllerScript = preload("res://scripts/player_controller.gd")
const RenewableGatherableScript = preload("res://scripts/renewable_gatherable.gd")

var _checks_passed := 0
var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var world = WorldBuilderScript.new()
	root.add_child(world)
	world.set("world_seed", 827361)
	world.call("_configure_noise")

	var deterministic_a: Array = world.call("get_chunk_gatherable_spawns", Vector2i(3, -2), 64.0)
	var deterministic_b: Array = world.call("get_chunk_gatherable_spawns", Vector2i(3, -2), 64.0)
	_check(deterministic_a == deterministic_b, "Gatherable IDs, types, quantities, and positions are deterministic")

	var found_food := false
	var found_spring := false
	for chunk_x in range(-12, 13, 2):
		for chunk_z in range(-12, 13, 2):
			var spawns: Array = world.call("get_chunk_gatherable_spawns", Vector2i(chunk_x, chunk_z), 64.0)
			for spawn in spawns:
				if not spawn is Dictionary:
					continue
				var resource_id := str(spawn.get("id", ""))
				var kind := str(spawn.get("kind", ""))
				var local_position: Vector3 = spawn.get("local_position", Vector3.ZERO)
				_check(not resource_id.is_empty(), "Every gatherable has a stable deterministic ID")
				_check(local_position.x >= 0.0 and local_position.x <= 64.0, "Gatherable X position stays inside its chunk")
				_check(local_position.z >= 0.0 and local_position.z <= 64.0, "Gatherable Z position stays inside its chunk")
				if kind == "wild_food":
					found_food = true
					_check(int(spawn.get("amount", 0)) >= 2, "Berry bushes yield multiple food portions")
					_check(int(spawn.get("cooldown", 0)) == 240, "Berry regrowth uses its source cooldown")
				elif kind == "clean_water":
					found_spring = true
					_check(str(spawn.get("label", "")) == "Clear Spring", "Only the explicit clear spring is a clean-water source")
					_check(int(spawn.get("cooldown", 0)) == 360, "Spring refill uses its source cooldown")
	_check(found_food, "Seeded frontier scan finds renewable wild-food forage")
	_check(found_spring, "Seeded frontier scan finds a rare safe spring")

	_check(bool(world.call("claim_renewable_resource", "smoke:spring", 360)), "A ready spring can be harvested")
	_check(not bool(world.call("claim_renewable_resource", "smoke:spring", 360)), "A harvested spring cannot be immediately harvested twice")
	_check(int(world.call("get_renewable_resource_remaining_seconds", "smoke:spring")) > 0, "Spring cooldown reports its remaining time")

	var world_state: Dictionary = world.call("get_persistent_state")
	var restored_world = WorldBuilderScript.new()
	root.add_child(restored_world)
	restored_world.call("_configure_noise")
	_check(bool(restored_world.call("load_persistent_state", world_state)), "World restores renewable source cooldown records")
	_check(not bool(restored_world.call("claim_renewable_resource", "smoke:spring", 360)), "Restored spring cooldown prevents duplicate gathering")

	var player = PlayerControllerScript.new()
	root.add_child(player)
	player.call("load_persistent_state", {
		"resource_inventory": {"food_ration": 0, "wild_food": 0, "clean_water": 0},
		"survival_vitals": {"hunger": 50.0, "hydration": 50.0}
	})
	var berry_node = RenewableGatherableScript.new()
	berry_node.call("configure", "smoke:berries", "wild_food", "Wild Berry Bush", 2, 240, world)
	root.add_child(berry_node)
	berry_node.call("interact", player)
	_check(int(player.call("get_resource_count", "wild_food")) == 2, "Interacting with a berry bush adds wild food to the pouch")
	player.call("eat_ration")
	_check(int(player.call("get_resource_count", "wild_food")) == 1, "FOOD action consumes a wild berry portion when rations are empty")
	var vitals: RefCounted = player.get("_survival_vitals")
	_check(is_equal_approx(float(vitals.call("get_hunger")), 78.0), "Wild berries restore 28 hunger points")

	var spring_node = RenewableGatherableScript.new()
	spring_node.call("configure", "smoke:clear-spring", "clean_water", "Clear Spring", 2, 360, world)
	root.add_child(spring_node)
	spring_node.call("interact", player)
	_check(int(player.call("get_resource_count", "clean_water")) == 2, "Interacting with a clear spring refills two clean-water portions")

	var saved_player: Dictionary = player.call("get_persistent_state")
	var restored_player = PlayerControllerScript.new()
	root.add_child(restored_player)
	restored_player.call("load_persistent_state", saved_player)
	_check(int(restored_player.call("get_resource_count", "wild_food")) == 1, "Wild-food inventory survives player save/load")
	_check(int(restored_player.call("get_resource_count", "clean_water")) == 2, "Refilled clean water survives player save/load")

	print("RENEWABLE GATHERING SMOKE TEST SOURCE: %d checks, %d failures." % [_checks_passed, _failures.size()])
	for failure in _failures:
		push_error(failure)
	quit(0 if _failures.is_empty() else 1)


func _check(condition: bool, description: String) -> void:
	if condition:
		_checks_passed += 1
	else:
		_failures.append(description)
		push_error("FAIL: " + description)
