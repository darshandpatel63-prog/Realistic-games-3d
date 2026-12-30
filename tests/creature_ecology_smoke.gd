extends SceneTree

const WorldBuilderScript = preload("res://scripts/world_builder.gd")
const CreatureAgentScript = preload("res://scripts/creature_agent.gd")
const PlayerControllerScript = preload("res://scripts/player_controller.gd")

var _checks_passed := 0
var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var world = WorldBuilderScript.new()
	root.add_child(world)
	world.call("_configure_noise")
	_check(is_instance_valid(world), "WorldBuilder can be instantiated and configured")

	var total_spawns := 0
	var seen_ids: Dictionary = {}
	var first_spawn: Dictionary = {}
	var first_coordinate := Vector2i.ZERO

	for chunk_x in range(-8, 9):
		for chunk_z in range(-8, 9):
			var coordinate := Vector2i(chunk_x, chunk_z)
			var generated: Array = world.call("get_chunk_creature_spawns", coordinate, 64.0)
			var repeated: Array = world.call("get_chunk_creature_spawns", coordinate, 64.0)
			_check(generated == repeated, "Creature spawn is deterministic for chunk %s" % [coordinate])
			_check(generated.size() <= 1, "Mossback density is bounded to one per chunk %s" % [coordinate])

			for spawn in generated:
				var creature_id := str(spawn.get("id", ""))
				_check(not creature_id.is_empty(), "Spawn has a stable creature ID")
				_check(not seen_ids.has(creature_id), "Creature IDs are unique across sampled chunks")
				seen_ids[creature_id] = true

				var local_position: Vector3 = spawn.get("local_position", Vector3.ZERO)
				var world_x := float(coordinate.x) * 64.0 + local_position.x
				var world_z := float(coordinate.y) * 64.0 + local_position.z
				var anchor_distance := Vector2(world_x - 42.0, world_z + 52.0).length()
				_check(Vector2(world_x, world_z).length() >= 34.0, "Spawn avoids the protected player start")
				_check(anchor_distance >= 20.0, "Spawn avoids the Rift Anchor clearing")
				_check(local_position.y >= 0.0 and local_position.y <= 27.0, "Spawn elevation is in Mossback habitat range")
				_check(local_position.x >= 9.0 and local_position.x <= 55.0, "Spawn stays within chunk X bounds")
				_check(local_position.z >= 9.0 and local_position.z <= 55.0, "Spawn stays within chunk Z bounds")

				total_spawns += 1
				if first_spawn.is_empty():
					first_spawn = spawn
					first_coordinate = coordinate

	_check(total_spawns > 0, "Sampled world contains at least one valid Mossback habitat")

	if not first_spawn.is_empty():
		var chunk := Node3D.new()
		chunk.position = Vector3(float(first_coordinate.x) * 64.0, 0.0, float(first_coordinate.y) * 64.0)
		root.add_child(chunk)

		var player_target := Node3D.new()
		player_target.position = Vector3(800.0, 80.0, 800.0)
		root.add_child(player_target)

		var creature = CreatureAgentScript.new()
		creature.call(
			"configure",
			"smoke_test:mossback",
			first_spawn.get("local_position", Vector3.ZERO),
			18421,
			world,
			player_target
		)
		chunk.add_child(creature)
		await process_frame

		_check(creature.is_in_group("interactable"), "Mossback joins the existing interaction group")
		_check(creature.call("get_interaction_label") == "Observe Mossback", "Mossback exposes an observation prompt")
		_check(
			float(creature.call("get_interaction_range")) > float(creature.get("alert_radius")),
			"Observation range is longer than the flee alert radius"
		)

		var interaction_probe = PlayerControllerScript.new()
		interaction_probe.global_position = creature.global_position + Vector3(10.0, 0.0, 0.0)
		interaction_probe.set("_nearest_interactable", creature)
		_check(
			is_equal_approx(float(interaction_probe.call("_get_interactable_range", creature)), 16.0),
			"Player controller reads per-object interaction range"
		)
		interaction_probe.call("try_interact")
		_check(int(world.call("get_discovered_creature_count")) == 1, "Observation creates one Field Notes record")
		interaction_probe.call("try_interact")
		_check(int(world.call("get_discovered_creature_count")) == 1, "Repeat observation does not duplicate a species record")

		player_target.global_position = creature.global_position + Vector3(3.0, 0.0, 0.0)
		creature.call("_update_behavior", 0.016)
		_check(int(creature.get("_state")) == 2, "Mossback enters flee state when the player approaches")

	print("CREATURE ECOLOGY SMOKE TEST: %d checks passed, %d failed." % [_checks_passed, _failures.size()])
	for failure in _failures:
		push_error(failure)
	quit(0 if _failures.is_empty() else 1)


func _check(condition: bool, description: String) -> void:
	if condition:
		_checks_passed += 1
	else:
		_failures.append(description)
		push_error("FAIL: " + description)
