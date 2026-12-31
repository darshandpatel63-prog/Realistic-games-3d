extends SceneTree

const MobileControlsScript = preload("res://scripts/mobile_controls.gd")
const WorldStreamerScript = preload("res://scripts/world_streamer.gd")

var _checks_passed := 0
var _failures: Array[String] = []


class FlatWorldSource:
	extends Node3D

	func get_height(_x: float, _z: float) -> float:
		return 1.0

	func _terrain_color(_height: float, _normal: Vector3, _x: float = 0.0, _z: float = 0.0) -> Color:
		return Color(0.22, 0.34, 0.20)

	func get_nature_assets() -> Dictionary:
		return {}

	func get_chunk_nature_spawns(_coordinate: Vector2i, _chunk_size: float) -> Dictionary:
		var trees: Array[Dictionary] = []
		var rocks: Array[Dictionary] = []
		return {"trees": trees, "rocks": rocks}

	func get_chunk_wildlife_spawns(_coordinate: Vector2i, _chunk_size: float) -> Array:
		return []

	func get_wildlife_audio() -> Node:
		return self

	func get_chunk_resource_spawns(_coordinate: Vector2i, _chunk_size: float) -> Array:
		return []

	func get_chunk_gatherable_spawns(_coordinate: Vector2i, _chunk_size: float) -> Array:
		return []

	func get_chunk_fishing_spawns(_coordinate: Vector2i, _chunk_size: float) -> Array:
		return []

	func get_chunk_fruit_tree_spawns(_coordinate: Vector2i, _chunk_size: float) -> Array:
		return []

	func get_chunk_creature_spawns(_coordinate: Vector2i, _chunk_size: float) -> Array:
		return []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var controls = MobileControlsScript.new()
	_check(controls.get_stick_vector(Vector2(92.0, 92.0)).length() < 0.001, "Joystick centre produces zero movement")
	_check(controls.get_stick_vector(Vector2(92.0, 27.0)).is_equal_approx(Vector2(0.0, -1.0)), "Joystick top edge moves forward")
	_check(controls.get_stick_vector(Vector2(157.0, 92.0)).is_equal_approx(Vector2(1.0, 0.0)), "Joystick right edge moves right")
	var diagonal: Vector2 = controls.get_stick_vector(Vector2(157.0, 27.0))
	_check(absf(diagonal.length() - 1.0) < 0.001, "Joystick diagonal is normalized and clamped")

	var controls_source := FileAccess.get_file_as_string("res://scripts/mobile_controls.gd")
	_check(controls_source.contains('func set_context_action(label: String, action_key: String)'), "Mobile controls expose one contextual action slot")
	_check(controls_source.contains('_context_button.visible = not action_key.is_empty()'), "Context action hides when no nearby interaction is available")
	_check(controls_source.contains('_menu_panel.visible = false'), "Secondary actions start hidden in the quick menu")
	_check(controls_source.contains('func _screen_to_local(screen_position: Vector2)'), "Touch coordinates are converted into joystick-local space")

	_check(int(ProjectSettings.get_setting("display/window/handheld/orientation", -1)) == 0, "Android handheld orientation is landscape")
	_check(str(ProjectSettings.get_setting("display/window/stretch/aspect", "")) == "expand", "Landscape canvas expands to fill phone aspect ratios")

	var source := FlatWorldSource.new()
	root.add_child(source)
	var streamer = WorldStreamerScript.new()
	root.add_child(streamer)
	streamer.call("setup", source)
	_check(int(streamer.call("get_loaded_chunk_count")) == 4, "Four terrain chunks are ready before the player starts")
	for coordinate in [Vector2i(-1, -1), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(0, 0)]:
		var chunk_name := "TerrainChunk_%d_%d" % [coordinate.x, coordinate.y]
		_check(streamer.get_node_or_null(NodePath(chunk_name)) != null, "Starting terrain tile exists: " + chunk_name)

	var main_source := FileAccess.get_file_as_string("res://scripts/main.gd")
	_check(main_source.contains('Vector3(3.0, world.get_height(3.0, 3.0) + 0.12, 3.0)'), "New player spawns above ground away from the four-chunk corner")
	_check(main_source.contains('if restored_position.y < ground_height + 0.12'), "Older saves are lifted above the rebuilt terrain surface")

	print("MOBILE GAMEPLAY CONTROLS SMOKE TEST: %d checks passed, %d failures." % [_checks_passed, _failures.size()])
	for failure in _failures:
		push_error(failure)
	quit(0 if _failures.is_empty() else 1)


func _check(condition: bool, description: String) -> void:
	if condition:
		_checks_passed += 1
	else:
		_failures.append(description)
