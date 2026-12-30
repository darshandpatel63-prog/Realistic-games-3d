extends SceneTree

const WorldBuilderScript = preload("res://scripts/world_builder.gd")
const PlayerControllerScript = preload("res://scripts/player_controller.gd")
const BuildingPieceScript = preload("res://scripts/building_piece.gd")

var _checks_passed := 0
var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var world = WorldBuilderScript.new()
	root.add_child(world)
	world.set("world_seed", 918273)
	world.call("_configure_noise")

	var player = PlayerControllerScript.new()
	root.add_child(player)
	player.set_world_source(world)
	player.global_position = Vector3(0.0, world.call("get_height", 0.0, 0.0) + 2.2, 0.0)
	player.call("load_persistent_state", {
		"resource_inventory": {
			"plant_scraps": 24,
			"iron_ore": 12,
			"quartz": 6
		}
	})
	_check(str(player.call("get_selected_build_piece")) == "foundation", "New expedition starts with the Foundation blueprint selected")

	var scraps_before := int(player.call("get_resource_count", "plant_scraps"))
	_check(bool(player.call("place_selected_building")), "Player build action reports a successful foundation placement")
	_check(int(world.call("get_placed_building_count")) == 1, "Build action places the selected foundation")
	_check(int(player.call("get_resource_count", "plant_scraps")) == scraps_before - 3, "Foundation consumes its plant-scrap cost")
	_check(int(player.call("get_resource_count", "iron_ore")) == 11, "Foundation consumes one iron ore")

	var placed_records: Array = world.call("get_placed_building_records")
	_check(placed_records.size() == 1, "World stores a record for each player-built piece")
	_check(str(placed_records[0].get("type", "")) == "foundation", "Saved record identifies the placed foundation")
	_check(int(placed_records[0].get("cell_x", 999)) == 0, "First piece snaps to the world grid on X")
	_check(int(placed_records[0].get("cell_z", 999)) == -2, "First piece snaps to a two-metre grid on Z")

	var poor_builder = PlayerControllerScript.new()
	root.add_child(poor_builder)
	poor_builder.set_world_source(world)
	poor_builder.global_position = Vector3(2.0, world.call("get_height", 2.0, 0.0) + 2.2, 0.0)
	poor_builder.call("load_persistent_state", {"resource_inventory": {"plant_scraps": 1}})
	_check(not bool(world.call("place_building_piece", "pillar", poor_builder)), "Insufficient materials reject a new construction cell")
	_check(int(poor_builder.call("get_resource_count", "plant_scraps")) == 1, "Failed material validation consumes no partial ingredients")

	var scraps_after_foundation := int(player.call("get_resource_count", "plant_scraps"))
	var iron_after_foundation := int(player.call("get_resource_count", "iron_ore"))
	world.call("place_building_piece", "foundation", player)
	_check(int(world.call("get_placed_building_count")) == 1, "Duplicate foundation placement in the same cell is rejected")
	_check(int(player.call("get_resource_count", "plant_scraps")) == scraps_after_foundation, "Rejected duplicate placement consumes no plant scraps")
	_check(int(player.call("get_resource_count", "iron_ore")) == iron_after_foundation, "Rejected duplicate placement consumes no ore")

	player.call("cycle_build_piece")
	_check(str(player.call("get_selected_build_piece")) == "wall", "NEXT cycles from Foundation to Wall")
	player.global_position = Vector3(4.0, world.call("get_height", 4.0, 0.0) + 2.2, 0.0)
	player.get_node("CameraPivot").rotation.y = PI * 0.5
	var wall_result: bool = world.call("place_building_piece", "wall", player)
	_check(wall_result, "Wall can be placed on a different snapped grid cell")
	_check(int(world.call("get_placed_building_count")) == 2, "Wall placement increments the saved base-piece count")
	var wall_records: Array = world.call("get_placed_building_records")
	_check(int(wall_records[1].get("rotation_step", -1)) == 1, "Wall orientation snaps to a quarter-turn")

	player.call("cycle_build_piece")
	_check(str(player.call("get_selected_build_piece")) == "roof", "NEXT cycles to Roof")
	player.global_position = Vector3(8.0, world.call("get_height", 8.0, 0.0) + 2.2, 0.0)
	var roof_result: bool = world.call("place_building_piece", "roof", player)
	_check(roof_result, "Roof can be placed on a third grid cell")
	_check(int(world.call("get_placed_building_count")) == 3, "Three modular base pieces are stored")

	player.call("cycle_build_piece")
	_check(str(player.call("get_selected_build_piece")) == "pillar", "NEXT cycles to Pillar")
	var saved_player: Dictionary = player.call("get_persistent_state")
	_check(str(saved_player.get("selected_build_piece", "")) == "pillar", "Selected construction blueprint is persisted with the player")

	var mobile_world = WorldBuilderScript.new()
	root.add_child(mobile_world)
	mobile_world.call("_configure_noise")
	var mobile_builder = PlayerControllerScript.new()
	root.add_child(mobile_builder)
	mobile_builder.set_world_source(mobile_world)
	mobile_builder.global_position = Vector3(0.0, mobile_world.call("get_height", 0.0, 4.0) + 2.2, 4.0)
	mobile_builder.call("load_persistent_state", {
		"resource_inventory": {"plant_scraps": 12, "iron_ore": 5, "quartz": 2}
	})
	for piece_index in range(4):
		mobile_builder.global_position = Vector3(float(piece_index) * 2.0, mobile_world.call("get_height", float(piece_index) * 2.0, 4.0) + 2.2, 4.0)
		_check(bool(mobile_builder.call("place_next_building")), "Touch BUILD places the next available piece in sequence %d" % piece_index)
	_check(str(mobile_builder.call("get_selected_build_piece")) == "foundation", "Touch BUILD cycles through all four blueprints and returns to Foundation")
	_check(int(mobile_world.call("get_placed_building_count")) == 4, "Touch BUILD supports all four modular piece types")

	var saved_world: Dictionary = world.call("get_persistent_state")
	var saved_buildings: Array = saved_world.get("placed_buildings", [])
	_check(saved_buildings.size() == 3, "Placed structures are included in the world save")

	var restored_world = WorldBuilderScript.new()
	root.add_child(restored_world)
	restored_world.call("_configure_noise")
	_check(bool(restored_world.call("load_persistent_state", saved_world)), "World accepts the saved player-built structures")
	restored_world.call("_restore_placed_buildings")
	_check(int(restored_world.call("get_placed_building_count")) == 3, "World restores every saved structure record")
	var restored_piece_count := 0
	for child in restored_world.get_children():
		if child is BuildingPieceScript:
			restored_piece_count += 1
	_check(restored_piece_count == 3, "Restoration recreates three physical code-generated building pieces")
	var legacy_world = WorldBuilderScript.new()
	root.add_child(legacy_world)
	legacy_world.call("_configure_noise")
	legacy_world.call("load_persistent_state", {"world_seed": 123})
	_check(int(legacy_world.call("get_placed_building_count")) == 0, "Legacy world saves default to no player-built pieces")

	var invalid_world = WorldBuilderScript.new()
	root.add_child(invalid_world)
	invalid_world.call("_configure_noise")
	invalid_world.call("load_persistent_state", {
		"placed_buildings": [
			{"type": "unknown", "cell_x": 0, "cell_z": 0},
			{"type": "wall", "cell_x": 1, "cell_z": 1, "rotation_step": 9},
			{"type": "wall", "cell_x": 1, "cell_z": 1, "rotation_step": 2}
		]
	})
	var invalid_records: Array = invalid_world.call("get_placed_building_records")
	_check(invalid_records.size() == 1, "Invalid and duplicate saved construction records are discarded")
	_check(int(invalid_records[0].get("rotation_step", -1)) == 1, "Saved structure rotations are normalized to four directions")

	print("BUILDING SYSTEM SMOKE TEST SOURCE: %d checks, %d failures." % [_checks_passed, _failures.size()])
	for failure in _failures:
		push_error(failure)
	quit(0 if _failures.is_empty() else 1)


func _check(condition: bool, description: String) -> void:
	if condition:
		_checks_passed += 1
	else:
		_failures.append(description)
