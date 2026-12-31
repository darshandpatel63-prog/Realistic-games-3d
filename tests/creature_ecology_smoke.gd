extends SceneTree

const WorldBuilderScript = preload("res://scripts/world_builder.gd")
const CreatureAgentScript = preload("res://scripts/creature_agent.gd")
const CreatureHerdScript = preload("res://scripts/creature_herd.gd")
const CreatureFoodPatchScript = preload("res://scripts/creature_food_patch.gd")
const CreaturePredatorScript = preload("res://scripts/creature_predator.gd")
const PlayerControllerScript = preload("res://scripts/player_controller.gd")
const WorldStreamerScript = preload("res://scripts/world_streamer.gd")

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
	var total_predators := 0
	var seen_predator_ids: Dictionary = {}
	var seen_ids: Dictionary = {}
	var first_spawn: Dictionary = {}
	var first_coordinate := Vector2i.ZERO

	for chunk_x in range(-8, 9):
		for chunk_z in range(-8, 9):
			var coordinate := Vector2i(chunk_x, chunk_z)
			var generated: Array = world.call("get_chunk_creature_spawns", coordinate, 64.0)
			var repeated: Array = world.call("get_chunk_creature_spawns", coordinate, 64.0)
			_check(generated == repeated, "Creature spawn is deterministic for chunk %s" % [coordinate])
			_check(generated.size() <= 2, "Creature group density is bounded to two per chunk %s" % [coordinate])

			var predator_spawns: Array = world.call("get_chunk_predator_spawns", coordinate, 64.0)
			var repeated_predators: Array = world.call("get_chunk_predator_spawns", coordinate, 64.0)
			_check(predator_spawns == repeated_predators, "Predator spawn is deterministic for chunk %s" % [coordinate])
			_check(predator_spawns.size() <= 1, "Predator density is bounded to one per chunk %s" % [coordinate])
			for predator_spawn in predator_spawns:
				var predator_id := str(predator_spawn.get("id", ""))
				var predator_position: Vector3 = predator_spawn.get("local_position", Vector3.ZERO)
				_check(not predator_id.is_empty(), "Predator has a stable ID")
				_check(not seen_predator_ids.has(predator_id), "Predator IDs are unique across sampled chunks")
				_check(str(predator_spawn.get("species", "")) == "shadeprowler", "Predator uses the Shadeprowler species")
				seen_predator_ids[predator_id] = true
				var prey_position: Vector3 = generated[0].get("local_position", Vector3.ZERO)
				var predator_prey_distance := Vector2(predator_position.x - prey_position.x, predator_position.z - prey_position.z).length()
				_check(predator_prey_distance >= 9.0 and predator_prey_distance <= 22.0, "Predator spawns within its local hunting territory")
				_check(predator_position.x >= 8.0 and predator_position.x <= 56.0, "Predator stays within chunk X bounds")
				_check(predator_position.z >= 8.0 and predator_position.z <= 56.0, "Predator stays within chunk Z bounds")
				total_predators += 1


			var chunk_species := ""
			var first_group_position := Vector3.ZERO
			for spawn in generated:
				var creature_id := str(spawn.get("id", ""))
				var species_id := str(spawn.get("species", ""))
				_check(not creature_id.is_empty(), "Spawn has a stable creature ID")
				_check(not seen_ids.has(creature_id), "Creature IDs are unique across sampled chunks")
				_check(species_id in ["mossback", "ridgehorn"], "Spawn uses a known creature species")
				seen_ids[creature_id] = true

				if chunk_species.is_empty():
					chunk_species = species_id
				else:
					_check(chunk_species == species_id, "One chunk group contains one species")

				var local_position: Vector3 = spawn.get("local_position", Vector3.ZERO)
				var world_x := float(coordinate.x) * 64.0 + local_position.x
				var world_z := float(coordinate.y) * 64.0 + local_position.z
				var anchor_distance := Vector2(world_x - 42.0, world_z + 52.0).length()
				_check(Vector2(world_x, world_z).length() >= 34.0, "Spawn avoids the protected player start")
				_check(anchor_distance >= 20.0, "Spawn avoids the Rift Anchor clearing")
				_check(local_position.x >= 9.0 and local_position.x <= 55.0, "Spawn stays within chunk X bounds")
				_check(local_position.z >= 9.0 and local_position.z <= 55.0, "Spawn stays within chunk Z bounds")

				var temperature := float(world.call("get_temperature_celsius", world_x, local_position.y, world_z))
				if species_id == "ridgehorn":
					_check(local_position.y >= 12.0 and local_position.y <= 48.0, "Ridgehorn uses highland elevation")
					_check(temperature >= 2.0 and temperature <= 24.0, "Ridgehorn uses cool highland temperature")
				else:
					_check(local_position.y >= -0.1 and local_position.y <= 32.0, "Mossback uses lowland elevation")
					_check(temperature >= 7.0 and temperature <= 31.0, "Mossback uses temperate habitat")

				if generated.size() > 1:
					if first_group_position == Vector3.ZERO:
						first_group_position = local_position
					_check(local_position.distance_to(generated[0].get("local_position", Vector3.ZERO)) <= 9.0, "Group members spawn close enough for herd response")

				total_spawns += 1
				if first_spawn.is_empty():
					first_spawn = spawn
					first_coordinate = coordinate

	_check(total_spawns > 0, "Sampled world contains at least one valid creature habitat")
	_check(total_predators > 0, "Sampled world contains at least one valid predator territory")

	if not first_spawn.is_empty():
		var herd_species := str(first_spawn.get("species", "mossback"))
		var herd_home: Vector3 = first_spawn.get("local_position", Vector3.ZERO)
		var food_spawns: Array = world.call("get_chunk_food_spawns", first_coordinate, 64.0, herd_species, herd_home)
		var repeated_food_spawns: Array = world.call("get_chunk_food_spawns", first_coordinate, 64.0, herd_species, herd_home)
		_check(food_spawns == repeated_food_spawns, "Grazing patch placement is deterministic")
		_check(food_spawns.size() >= 1 and food_spawns.size() <= 2, "A populated herd receives a bounded food supply")
		for food_spawn in food_spawns:
			var food_kind := str(food_spawn.get("kind", ""))
			_check(
				(food_kind == "grass" and herd_species == "mossback") or (food_kind == "alpine_moss" and herd_species == "ridgehorn"),
				"Food type matches its herbivore species"
			)

		var chunk := Node3D.new()
		chunk.position = Vector3(float(first_coordinate.x) * 64.0, 0.0, float(first_coordinate.y) * 64.0)
		root.add_child(chunk)

		var player_target := Node3D.new()
		player_target.position = Vector3(800.0, 80.0, 800.0)
		root.add_child(player_target)

		var herd_manager = CreatureHerdScript.new()
		herd_manager.name = "SmokeTestHerd"
		chunk.add_child(herd_manager)

		var creature = CreatureAgentScript.new()
		creature.call(
			"configure",
			"smoke_test:mossback",
			first_spawn.get("local_position", Vector3.ZERO),
			18421,
			world,
			player_target,
			"mossback",
			herd_manager
		)
		chunk.add_child(creature)

		var herd_peer_position: Vector3 = first_spawn.get("local_position", Vector3.ZERO)
		var herd_peer_offset := -4.0 if herd_peer_position.x > 51.0 else 4.0
		herd_peer_position.x = clampf(herd_peer_position.x + herd_peer_offset, 9.0, 55.0)
		var herd_peer = CreatureAgentScript.new()
		herd_peer.call(
			"configure",
			"smoke_test:mossback_peer",
			herd_peer_position,
			18422,
			world,
			player_target,
			"mossback",
			herd_manager
		)
		chunk.add_child(herd_peer)

		var test_food_patch = CreatureFoodPatchScript.new()
		test_food_patch.call("configure", "smoke_test:grass_patch", "grass", herd_manager)
		test_food_patch.position = creature.position + Vector3(4.0, 0.0, 0.0)
		chunk.add_child(test_food_patch)

		var ridgehorn_position: Vector3 = first_spawn.get("local_position", Vector3.ZERO)
		var ridgehorn_offset := -8.0 if ridgehorn_position.z > 47.0 else 8.0
		ridgehorn_position.z = clampf(ridgehorn_position.z + ridgehorn_offset, 9.0, 55.0)
		var ridgehorn = CreatureAgentScript.new()
		ridgehorn.call(
			"configure",
			"smoke_test:ridgehorn",
			ridgehorn_position,
			18423,
			world,
			player_target,
			"ridgehorn"
		)
		chunk.add_child(ridgehorn)
		await process_frame

		_check(creature.is_in_group("interactable"), "Mossback joins the existing interaction group")
		_check(creature.call("get_interaction_label") == "Offer Lumen Crystal to Mossback (0/2)", "Mossback exposes its Lumen bonding prompt")
		_check(ridgehorn.call("get_interaction_label") == "Offer Lumen Crystal to Ridgehorn (0/3)", "Ridgehorn exposes its Lumen bonding prompt")
		_check(
			float(creature.call("get_interaction_range")) > float(creature.get("alert_radius")),
			"Mossback observation range is longer than its flee alert radius"
		)
		_check(
			float(ridgehorn.call("get_interaction_range")) > float(ridgehorn.get("alert_radius")),
			"Ridgehorn observation range is longer than its flee alert radius"
		)
		_check(int(herd_manager.call("get_member_count")) == 2, "Chunk herd coordinator registers the Mossback pair")
		_check(int(herd_manager.call("get_food_source_count")) == 1, "Chunk herd coordinator registers its grazing patch")
		_check(
			herd_manager.call("find_nearest_food", "mossback", creature.global_position, 12.0) == test_food_patch,
			"Mossback can locate a nearby grass patch"
		)
		_check(
			herd_manager.call("find_nearest_food", "ridgehorn", creature.global_position, 12.0) == null,
			"Ridgehorn does not select a Mossback-only grass patch"
		)
		creature.set("_hunger", 0.95)
		creature.set("_food_search_timer", 0.0)
		creature.call("_update_behavior", 0.016)
		_check(int(creature.get("_state")) == 3, "Hungry Mossback enters the seek-food state")
		_check(creature.get("_food_target") == test_food_patch, "Hungry Mossback targets the matching food patch")
		_check(bool(test_food_patch.call("consume_for", "mossback")), "Mossback can consume a grass serving")
		_check(int(test_food_patch.call("get_remaining_servings")) == 2, "Eating reduces the patch serving count")
		_check(not bool(test_food_patch.call("consume_for", "ridgehorn")), "Wrong species cannot consume a food patch")
		_check(bool(test_food_patch.call("consume_for", "mossback")), "A second serving remains available")
		_check(bool(test_food_patch.call("consume_for", "mossback")), "The final serving can be consumed")
		_check(not bool(test_food_patch.call("is_available")), "An empty patch becomes temporarily depleted")
		_check(
			herd_manager.call("find_nearest_food", "mossback", creature.global_position, 12.0) == null,
			"Depleted food is not returned by the herd food search"
		)

		var interaction_probe = PlayerControllerScript.new()
		root.add_child(interaction_probe)
		interaction_probe.call("set_world_source", world)
		interaction_probe.global_position = creature.global_position + Vector3(10.0, 0.0, 0.0)
		interaction_probe.set("_nearest_interactable", creature)
		_check(
			is_equal_approx(float(interaction_probe.call("_get_interactable_range", creature)), 16.0),
			"Player controller reads Mossback observation range"
		)
		interaction_probe.call("try_interact")
		_check(int(world.call("get_discovered_creature_count")) == 1, "Mossback observation creates one Field Notes record")
		interaction_probe.call("try_interact")
		_check(int(world.call("get_discovered_creature_count")) == 1, "Repeat observation does not duplicate a species record")

		interaction_probe.global_position = ridgehorn.global_position + Vector3(12.0, 0.0, 0.0)
		interaction_probe.set("_nearest_interactable", ridgehorn)
		_check(
			is_equal_approx(float(interaction_probe.call("_get_interactable_range", ridgehorn)), 20.0),
			"Player controller reads Ridgehorn observation range"
		)
		interaction_probe.call("try_interact")
		_check(int(world.call("get_discovered_creature_count")) == 2, "Ridgehorn gets a separate Field Notes record")

		var bond_probe = PlayerControllerScript.new()
		root.add_child(bond_probe)
		bond_probe.call("set_world_source", world)
		bond_probe.global_position = creature.global_position
		bond_probe.call("notify_resource_collected", "lumen_crystal", "Lumen Crystal", 2)
		creature.call("interact", bond_probe)
		_check(int(creature.call("get_bond_progress")) == 1, "First Lumen offering builds Mossback trust")
		_check(int(bond_probe.call("get_resource_count", "lumen_crystal")) == 1, "First bonding attempt consumes one Lumen Crystal")
		creature.call("interact", bond_probe)
		_check(bool(creature.call("is_tamed")), "Second Lumen offering bonds a Mossback")
		_check(bool(world.call("is_creature_tamed", "smoke_test:mossback")), "World session records the bonded creature by stable ID")
		_check(int(world.call("get_tamed_creature_count")) == 1, "World session counts one bonded companion")
		_check(int(bond_probe.call("get_resource_count", "lumen_crystal")) == 0, "Successful bonding consumes the required Lumen crystals")
		_check(not bool(creature.call("is_available_prey")), "Bonded Mossback is excluded from predator prey selection")

		var training_probe = PlayerControllerScript.new()
		root.add_child(training_probe)
		training_probe.call("set_world_source", world)
		training_probe.global_position = creature.global_position + Vector3(2.0, 0.0, 0.0)
		training_probe.call("notify_resource_collected", "quartz", "Quartz", 5)
		_check(bool(creature.call("train_companion", training_probe)), "Bonded companion accepts its first Trail Training rank")
		_check(int(creature.call("get_training_level")) == 1, "First training rank is recorded on the companion")
		_check(int(training_probe.call("get_resource_count", "quartz")) == 3, "First training rank consumes two Quartz")
		_check(is_equal_approx(float(creature.call("get_companion_follow_speed")), 3.05), "First rank increases companion follow speed")
		_check(is_equal_approx(float(creature.call("get_companion_follow_distance")), 2.0), "First rank tightens the companion trail gap")
		_check(bool(creature.call("train_companion", training_probe)), "Bonded companion accepts its second Trail Training rank")
		_check(int(creature.call("get_training_level")) == 2, "Second training rank reaches the training cap")
		_check(int(training_probe.call("get_resource_count", "quartz")) == 0, "Second training rank consumes three Quartz")
		_check(is_equal_approx(float(creature.call("get_companion_follow_speed")), 3.6), "Second rank grants maximum follow speed")
		_check(is_equal_approx(float(creature.call("get_companion_follow_distance")), 1.65), "Second rank grants the closest companion trail gap")
		_check(not bool(creature.call("train_companion", training_probe)), "Companion cannot exceed the two-rank training cap")

		_check(creature.call("get_interaction_label") == "Ask Mossback to stay", "Following companion prompt offers the Stay command")
		creature.call("interact", bond_probe)
		_check(bool(creature.call("is_companion_staying")), "Companion interaction switches Follow to Stay")
		_check(int(creature.get("_state")) == 6, "Stay command enters the dedicated STAY behavior")
		_check(creature.call("get_interaction_label") == "Ask Mossback to follow", "Staying companion prompt offers the Follow command")
		player_target.global_position = creature.global_position + Vector3(5.0, 0.0, 0.0)
		var stay_origin := Vector2(creature.position.x, creature.position.z)
		creature.call("_update_behavior", 0.016)
		_check(int(creature.get("_state")) == 6, "A Stay companion remains in the STAY behavior while the player moves nearby")
		_check(Vector2(creature.position.x, creature.position.z).distance_to(stay_origin) <= 0.001, "Stay command prevents horizontal companion movement")
		creature.call("interact", bond_probe)
		_check(not bool(creature.call("is_companion_staying")), "Second companion interaction switches Stay back to Follow")
		_check(creature.call("get_interaction_label") == "Ask Mossback to stay", "Following companion prompt updates after the command toggle")
		var follow_origin := Vector2(creature.position.x, creature.position.z)
		creature.call("_update_behavior", 0.016)
		_check(int(creature.get("_state")) == 5, "Follow command restores the FOLLOW behavior")
		_check(Vector2(creature.position.x, creature.position.z).distance_to(follow_origin) > 0.0, "Follow command moves the companion toward the player")

		var ridge_bond_probe = PlayerControllerScript.new()
		root.add_child(ridge_bond_probe)
		ridge_bond_probe.call("set_world_source", world)
		ridge_bond_probe.global_position = ridgehorn.global_position
		ridge_bond_probe.call("notify_resource_collected", "lumen_crystal", "Lumen Crystal", 2)
		ridgehorn.call("interact", ridge_bond_probe)
		ridgehorn.call("interact", ridge_bond_probe)
		_check(int(ridgehorn.call("get_required_bond_feeds")) == 3, "Ridgehorn requires three Lumen offerings")
		_check(int(ridgehorn.call("get_bond_progress")) == 2, "Two Lumen offerings build partial Ridgehorn trust")
		_check(not bool(ridgehorn.call("is_tamed")), "Ridgehorn is not bonded before its third offering")
		ridge_bond_probe.call("notify_resource_collected", "lumen_crystal", "Lumen Crystal", 1)
		ridgehorn.call("interact", ridge_bond_probe)
		_check(bool(ridgehorn.call("is_tamed")), "Third Lumen offering bonds a Ridgehorn")
		_check(int(world.call("get_tamed_creature_count")) == 2, "World session records both bonded species")

		var restored_companion = CreatureAgentScript.new()
		restored_companion.call(
			"configure",
			"smoke_test:mossback",
			creature.position + Vector3(0.0, 0.0, 2.0),
			18425,
			world,
			player_target,
			"mossback",
			herd_manager
		)
		chunk.add_child(restored_companion)
		await process_frame
		_check(bool(restored_companion.call("is_tamed")), "Tamed ownership is restored when a chunk recreates its creature")
		_check(not bool(restored_companion.call("is_available_prey")), "Restored companion remains protected from predator targeting")
		_check(not bool(restored_companion.call("is_companion_staying")), "A recreated companion safely defaults to Follow mode")
		_check(int(restored_companion.call("get_training_level")) == 2, "A recreated companion restores both training ranks from the world session")
		_check(is_equal_approx(float(restored_companion.call("get_companion_follow_speed")), 3.6), "Restored companion keeps its trained follow speed")

		player_target.global_position = creature.global_position + Vector3(5.0, 0.0, 0.0)
		creature.call("_update_behavior", 0.016)
		_check(int(creature.get("_state")) == 5, "Bonded Mossback enters companion follow behaviour")
		player_target.global_position = herd_peer.global_position + Vector3(3.0, 0.0, 0.0)
		herd_peer.call("_update_behavior", 0.016)
		_check(int(herd_peer.get("_state")) == 2, "Wild Mossback still flees when the player approaches")
		_check(int(creature.get("_state")) != 2, "Bonded Mossback stays calm during the herd alarm")

		var predator = CreaturePredatorScript.new()
		predator.call("configure", "smoke_test:shadeprowler", creature.position + Vector3(6.0, 0.0, 0.0), 18424, herd_manager, world)
		chunk.add_child(predator)
		await process_frame
		var hunted_prey = predator.call("select_prey_target") as Node3D
		_check(is_instance_valid(hunted_prey), "Shadeprowler finds a nearby registered herbivore")
		_check(
			hunted_prey == herd_peer,
			"Shadeprowler selects the remaining wild herd member, not the bonded companion"
		)
		if is_instance_valid(hunted_prey):
			_check(is_equal_approx(float(hunted_prey.get("_health")), 3.0), "Herbivore begins with three health points")
			hunted_prey.call("receive_predator_attack", predator.global_position, 1.0)
			_check(is_equal_approx(float(hunted_prey.get("_health")), 2.0), "Predator bite removes one health point")
			_check(int(hunted_prey.get("_state")) == 2, "Wounded prey flees from the predator")
			hunted_prey.call("receive_predator_attack", predator.global_position, 1.0)
			hunted_prey.call("receive_predator_attack", predator.global_position, 1.0)
			_check(bool(hunted_prey.get("_is_dead")), "Three predator bites defeat a herbivore")
			await process_frame
			_check(not is_instance_valid(hunted_prey), "Defeated prey leaves the active chunk scene")



		var transport_species := str(first_spawn.get("species", "mossback"))
		var transport_creature_id := "smoke_test:transport_%s" % transport_species
		var transport_origin: Vector3 = chunk.to_global(first_spawn.get("local_position", Vector3.ZERO))
		var transport_target = CreatureAgentScript.new()
		transport_target.call(
			"configure",
			transport_creature_id,
			first_spawn.get("local_position", Vector3.ZERO) + Vector3(0.0, 0.0, 4.0),
			18426,
			world,
			player_target,
			transport_species,
			herd_manager
		)
		chunk.add_child(transport_target)
		await process_frame
		var capture_probe = PlayerControllerScript.new()
		root.add_child(capture_probe)
		capture_probe.call("set_world_source", world)
		capture_probe.global_position = transport_target.global_position + Vector3(2.0, 0.0, 0.0)
		capture_probe.call("notify_resource_collected", "quartz", "Quartz", 1)
		_check(not bool(transport_target.call("capture_for_transport", capture_probe)), "Wild creature cannot be captured before Lumen calming")
		_check(int(capture_probe.call("get_resource_count", "quartz")) == 1, "Failed capture attempt does not consume Quartz")
		capture_probe.call("notify_resource_collected", "lumen_crystal", "Lumen Crystal", 1)
		transport_target.call("interact", capture_probe)
		_check(int(transport_target.call("get_bond_progress")) == 1, "One Lumen offering calms the wild creature for capture")
		_check(is_equal_approx(float(transport_target.get("_health")), 3.0), "Non-lethal capture target remains at full health")
		capture_probe.global_position = transport_target.global_position + Vector3(8.0, 0.0, 0.0)
		_check(not bool(transport_target.call("capture_for_transport", capture_probe)), "Field Capsule requires close-range contact")
		_check(int(capture_probe.call("get_resource_count", "quartz")) == 1, "Out-of-range capture does not consume Quartz")
		capture_probe.global_position = transport_target.global_position + Vector3(2.0, 0.0, 0.0)
		capture_probe.set("_nearest_interactable", transport_target)
		capture_probe.call("try_capture_or_release")
		_check(bool(capture_probe.call("has_carried_creature")), "Calm wild creature is secured in the player's Field Capsule")
		_check(int(capture_probe.call("get_resource_count", "quartz")) == 0, "Successful capture consumes one Quartz stabilizer")
		_check(bool(world.call("is_creature_origin_suppressed", transport_creature_id)), "Captured creature is suppressed at its original habitat")
		_check(not bool(world.call("is_creature_tamed", transport_creature_id)), "Transport capture does not mark a creature as a bonded companion")
		_check(str(capture_probe.call("get_carried_creature_record").get("species_id", "")) == transport_species, "Field Capsule retains the captured species record")
		capture_probe.global_position = transport_origin + Vector3(0.0, 0.0, 3.2)
		capture_probe.call("try_capture_or_release")
		_check(not bool(capture_probe.call("has_carried_creature")), "Release action empties the Field Capsule after safe relocation")
		var relocated_world_position: Vector3 = world.call("get_safe_creature_release_position", transport_species, transport_origin)
		var destination_chunk := Vector2i(floori(relocated_world_position.x / 64.0), floori(relocated_world_position.z / 64.0))
		var relocated_spawns: Array = world.call("get_chunk_transported_creature_spawns", destination_chunk, 64.0)
		_check(relocated_spawns.size() == 1, "Released creature appears in its destination chunk spawn list")
		if not relocated_spawns.is_empty():
			_check(str(relocated_spawns[0].get("id", "")) == transport_creature_id, "Relocated creature keeps its stable wildlife ID")
			_check(str(relocated_spawns[0].get("species", "")) == transport_species, "Relocated creature keeps its species")
		_check(int(world.call("get_transported_creature_count")) == 1, "World session tracks the relocated creature record")

		var companion_id := "smoke_test:mossback"
		var companion_origin: Vector3 = creature.global_position
		creature.call("interact", bond_probe)
		_check(bool(creature.call("is_companion_staying")), "Stay command is active before cross-chunk persistence checks")
		var stay_record: Dictionary = world.call("get_tamed_creature_record", companion_id)
		_check(bool(stay_record.get("stays", false)), "World session stores the companion Stay command")
		creature.call("interact", bond_probe)

		var transfer_streamer = WorldStreamerScript.new()
		root.add_child(transfer_streamer)
		transfer_streamer.set("_world_source", world)
		transfer_streamer.set("_target", player_target)
		var source_chunk := Node3D.new()
		source_chunk.name = "TransferSourceChunk"
		transfer_streamer.add_child(source_chunk)
		transfer_streamer.set("_chunks", {Vector2i.ZERO: source_chunk})
		var transfer_position := Vector3(66.0, companion_origin.y, 18.0)
		var previous_chunk = creature.get_parent()
		previous_chunk.remove_child(creature)
		source_chunk.add_child(creature)
		creature.global_position = transfer_position
		creature.call("set_chunk_context", transfer_streamer.call("_get_or_create_herd_manager", source_chunk))
		var immediate_transfer := bool(transfer_streamer.call("transfer_tamed_companion", creature))
		_check(not immediate_transfer, "Companion transfer waits when its destination chunk has not streamed yet")
		_check(transfer_streamer.get("_pending_companion_transfers").has(companion_id), "Pending cross-chunk transfer retains the live companion")
		_check(transfer_streamer.get("_pending").has(Vector2i(1, 0)), "Missing destination chunk is queued for streaming")

		var destination_chunk_node := Node3D.new()
		destination_chunk_node.name = "TransferDestinationChunk"
		destination_chunk_node.position = Vector3(64.0, 0.0, 0.0)
		transfer_streamer.add_child(destination_chunk_node)
		transfer_streamer.set("_chunks", {
			Vector2i.ZERO: source_chunk,
			Vector2i(1, 0): destination_chunk_node
		})
		transfer_streamer.call("_service_pending_companion_transfers")
		_check(creature.get_parent() == destination_chunk_node, "Live companion is reparented into the destination chunk")
		_check(creature.global_position.distance_to(transfer_position) <= 0.001, "Cross-chunk transfer preserves exact world position")
		_check(not source_chunk.get_children().has(creature), "Source chunk no longer owns the transferred companion")

		var restored_travel_spawns: Array = world.call("get_chunk_tamed_creature_spawns", Vector2i(1, 0), 64.0)
		var restored_companion_spawn: Dictionary = {}
		for travel_spawn in restored_travel_spawns:
			if str(travel_spawn.get("id", "")) == companion_id:
				restored_companion_spawn = travel_spawn
				break
		_check(not restored_companion_spawn.is_empty(), "Destination chunk spawn list restores the companion's stable ID")
		if not restored_companion_spawn.is_empty():
			_check(restored_companion_spawn.get("local_position", Vector3.ZERO).distance_to(Vector3(2.0, transfer_position.y, 18.0)) <= 0.001, "Restored spawn stores destination-local position")
			_check(not bool(restored_companion_spawn.get("stays", true)), "Follow command remains Follow after chunk travel")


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
