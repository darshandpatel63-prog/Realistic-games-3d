extends Node3D

const WorldBuilderScript = preload("res://scripts/world_builder.gd")
const PlayerControllerScript = preload("res://scripts/player_controller.gd")
const GameHUDScript = preload("res://scripts/game_hud.gd")
const EnvironmentControllerScript = preload("res://scripts/environment_controller.gd")
const SaveManagerScript = preload("res://scripts/save_manager.gd")

var _save_manager: Node

func _ready() -> void:
	_save_manager = SaveManagerScript.new()
	_save_manager.name = "LocalSaveManager"
	add_child(_save_manager)
	var load_result: Dictionary = _save_manager.call("read_existing_save")
	var has_saved_game := bool(load_result.get("ok", false))
	var saved_payload: Dictionary = load_result.get("data", {}) if has_saved_game else {}

	var environment_controller = EnvironmentControllerScript.new()
	environment_controller.name = "LivingEnvironment"
	add_child(environment_controller)

	var world = WorldBuilderScript.new()
	world.name = "ProceduralFrontier"
	add_child(world)
	if has_saved_game and saved_payload.get("world", null) is Dictionary:
		world.call("load_persistent_state", saved_payload.get("world", {}))
	world.set_wildlife_audio(environment_controller)
	world.build_world()
	environment_controller.set_world_reference(world)

	var anchor_position := Vector3(42.0, world.get_height(42.0, -52.0), -52.0)
	var anchor = world.spawn_rift_anchor(anchor_position)
	if bool(world.call("is_rift_anchor_activated")):
		anchor.call("set_activated", true)

	var player = PlayerControllerScript.new()
	player.name = "Player"
	add_child(player)
	player.set_world_source(world)
	if has_saved_game and saved_payload.get("player", null) is Dictionary:
		player.call("load_persistent_state", saved_payload.get("player", {}))
	else:
		player.global_position = Vector3(0.0, world.get_height(0.0, 0.0) + 2.2, 0.0)
	world.set_streaming_target(player)
	environment_controller.set_follow_target(player)
	environment_controller.wind_changed.connect(world.set_environment_wind)
	world.set_environment_wind(
		environment_controller.get_wind_strength(),
		environment_controller.get_wind_direction()
	)

	var hud = GameHUDScript.new()
	hud.name = "GameHUD"
	add_child(hud)
	player.set_hud(hud)
	_save_manager.call("configure", world, player, hud)
	hud.save_requested.connect(func(): _save_manager.call("save_game", true))
	environment_controller.environment_status_changed.connect(hud.set_environment_status)
	hud.set_environment_status(environment_controller.get_status_text())

	hud.movement_changed.connect(player.set_mobile_movement)
	hud.jump_requested.connect(player.request_jump)
	hud.interact_requested.connect(player.try_interact)
	hud.capsule_action_requested.connect(player.try_capture_or_release)
	hud.training_requested.connect(player.train_nearest_companion)
	hud.sprint_changed.connect(player.set_mobile_sprinting)
	hud.view_toggle_requested.connect(player.toggle_camera_mode)
	hud.sensitivity_step_requested.connect(player.adjust_look_sensitivity)

	anchor.activated.connect(_on_rift_activated.bind(hud, world))
	if bool(world.call("is_rift_anchor_activated")):
		hud.set_objective("OBJECTIVE COMPLETE  /  The Rift Anchor is online")
	else:
		hud.set_objective("OBJECTIVE 01  /  Find and activate the Rift Anchor")
	if has_saved_game:
		var restore_message := "SAVE RESTORED  /  YOUR FRONTIER CONTINUES"
		if bool(load_result.get("recovered_backup", false)):
			restore_message = "BACKUP RESTORED  /  YOUR FRONTIER CONTINUES"
		hud.show_message(restore_message)
	else:
		hud.show_message("FRONTIER SECTOR 01  —  Welcome, explorer")

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F5:
		if is_instance_valid(_save_manager):
			_save_manager.call("save_game", true)

func _on_rift_activated(hud: Node, world: Node) -> void:
	world.call("set_rift_anchor_activated", true)
	hud.set_objective("OBJECTIVE COMPLETE  /  The Rift Anchor is online")
	hud.show_message("RIFT ANCHOR ACTIVATED  —  A new signal has awakened")