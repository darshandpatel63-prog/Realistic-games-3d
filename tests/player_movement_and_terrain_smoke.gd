extends SceneTree

const WorldBuilderScript = preload("res://scripts/world_builder.gd")
const PlayerControllerScript = preload("res://scripts/player_controller.gd")
const MobileControlsScript = preload("res://scripts/mobile_controls.gd")

var _checks_passed := 0
var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var controls = MobileControlsScript.new()
	controls.call("_apply_virtual_movement", Vector2(0.0, -1.0))
	_check(Input.is_action_pressed("move_forward"), "Android joystick forward drives the move_forward InputMap action")
	_check(not Input.is_action_pressed("move_back"), "Forward joystick does not also press backward")
	controls.call("_apply_virtual_movement", Vector2(0.0, 1.0))
	_check(Input.is_action_pressed("move_back"), "Android joystick backward drives the move_back InputMap action")
	_check(not Input.is_action_pressed("move_forward"), "Backward joystick releases forward")
	controls.call("_reset_virtual_movement")

	var world = WorldBuilderScript.new()
	root.add_child(world)
	world.world_seed = 140126
	world.call("build_world")
	for _frame in range(3):
		await physics_frame

	_check(world.get_node_or_null("CodeGeneratedTerrain") != null, "Continuous terrain mesh is added to the live world")
	var terrain_body := world.get_node_or_null("TerrainCollision") as StaticBody3D
	_check(is_instance_valid(terrain_body), "Continuous terrain static body is added to the live world")
	if is_instance_valid(terrain_body):
		var terrain_shape := terrain_body.get_node_or_null("CollisionShape3D") as CollisionShape3D
		_check(is_instance_valid(terrain_shape) and terrain_shape.shape is ConcavePolygonShape3D, "Terrain body owns a triangle collision shape")
		if is_instance_valid(terrain_shape) and terrain_shape.shape is ConcavePolygonShape3D:
			_check((terrain_shape.shape as ConcavePolygonShape3D).get_faces().size() > 1000, "Terrain collision contains generated faces")
			_check((terrain_shape.shape as ConcavePolygonShape3D).backface_collision, "Terrain collision accepts contacts from either face side")

	var ray_origin := Vector3(2.0, 30.0, 2.0)
	var ray_end := Vector3(2.0, -20.0, 2.0)
	var query := PhysicsRayQueryParameters3D.create(ray_origin, ray_end)
	var ground_hit: Dictionary = world.get_world_3d().direct_space_state.intersect_ray(query)
	_check(not ground_hit.is_empty(), "Continuous starter terrain has a working ground collider at player spawn")
	print("STARTER TERRAIN RAY HIT: ", ground_hit)
	if not ground_hit.is_empty():
		var hit_position: Vector3 = ground_hit.get("position", Vector3.ZERO)
		_check(absf(hit_position.y - float(world.call("get_height", 2.0, 2.0))) < 0.35, "Ground collider matches the procedural terrain height")

	var player = PlayerControllerScript.new()
	player.name = "MovementPhysicsProbe"
	root.add_child(player)
	player.call("set_world_source", world)
	var ground_height := float(world.call("get_height", 2.0, 2.0))
	player.global_position = Vector3(2.0, ground_height + 0.12, 2.0)
	await physics_frame
	var start_position: Vector3 = player.global_position
	player.call("set_mobile_movement", Vector2(0.0, -1.0))
	for _frame in range(60):
		await physics_frame
	var forward_position: Vector3 = player.global_position
	print("PLAYER MOVEMENT DEBUG: start=", start_position, " forward=", forward_position, " velocity=", player.velocity, " slide_collisions=", player.get_slide_collision_count())
	for collision_index in range(player.get_slide_collision_count()):
		var slide_collision := player.get_slide_collision(collision_index)
		print("PLAYER SLIDE COLLISION: ", slide_collision.get_collider(), " normal=", slide_collision.get_normal())
	_check(forward_position.z < start_position.z - 0.8, "Player actually walks forward across the terrain")
	_check(absf(player.velocity.z) > 0.5, "Forward movement produces horizontal velocity")
	var forward_facing := float(player.get_node("CodeGeneratedExplorer").rotation.y)
	_check(absf(wrapf(forward_facing, -PI, PI)) < 0.30, "Player chest/visor faces the forward travel direction")

	player.call("set_mobile_movement", Vector2(0.0, 1.0))
	for _frame in range(60):
		await physics_frame
	var backward_position: Vector3 = player.global_position
	_check(backward_position.z > forward_position.z + 0.5, "Player actually walks backward when joystick is pulled down")
	var backward_facing := absf(wrapf(float(player.get_node("CodeGeneratedExplorer").rotation.y), -PI, PI))
	_check(backward_facing > 2.7, "Player chest/visor turns to face backward travel direction")
	player.call("set_mobile_movement", Vector2.ZERO)

	# Verify controller input independently from world geometry as a diagnostic
	# guard: the player should still translate across an ordinary floor collider.
	player.queue_free()
	world.queue_free()
	for _frame in range(3):
		await physics_frame
	var test_floor := StaticBody3D.new()
	test_floor.position = Vector3(0.0, -0.5, 0.0)
	var floor_collision := CollisionShape3D.new()
	var floor_shape := BoxShape3D.new()
	floor_shape.size = Vector3(80.0, 1.0, 80.0)
	floor_collision.shape = floor_shape
	test_floor.add_child(floor_collision)
	root.add_child(test_floor)
	var clean_player = PlayerControllerScript.new()
	root.add_child(clean_player)
	clean_player.global_position = Vector3(0.0, 0.12, 0.0)
	await physics_frame
	clean_player.call("set_mobile_movement", Vector2(0.0, -1.0))
	for _frame in range(60):
		await physics_frame
	_check(clean_player.global_position.z < -0.8, "Mobile movement moves the player on a known-good floor collider")
	clean_player.call("set_mobile_movement", Vector2.ZERO)

	print("PLAYER MOVEMENT + TERRAIN PHYSICS TEST: %d checks passed, %d failures." % [_checks_passed, _failures.size()])
	for failure in _failures:
		push_error(failure)
	quit(0 if _failures.is_empty() else 1)


func _check(condition: bool, description: String) -> void:
	if condition:
		_checks_passed += 1
	else:
		_failures.append(description)
