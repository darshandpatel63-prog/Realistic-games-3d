extends Node3D

const WorldBuilderScript = preload("res://scripts/world_builder.gd")
const PlayerControllerScript = preload("res://scripts/player_controller.gd")
const GameHUDScript = preload("res://scripts/game_hud.gd")
const EnvironmentControllerScript = preload("res://scripts/environment_controller.gd")
const SaveManagerScript = preload("res://scripts/save_manager.gd")
const MainMenuScript = preload("res://scripts/main_menu.gd")

var _save_manager: Node
var _main_menu


func _ready() -> void:
	_save_manager = SaveManagerScript.new()
	_save_manager.name = "LocalSaveManager"
	add_child(_save_manager)

	_main_menu = MainMenuScript.new()
	_main_menu.name = "ExpeditionMenu"
	add_child(_main_menu)
	_main_menu.continue_requested.connect(_on_continue_requested)
	_main_menu.new_expedition_requested.connect(_on_new_expedition_requested)
	_main_menu.delete_slot_requested.connect(_on_delete_slot_requested)
	_refresh_menu()


func _refresh_menu(message: String = "") -> void:
	if not is_instance_valid(_main_menu) or not is_instance_valid(_save_manager):
		return
	var slots: Array = _save_manager.call("list_slots")
	var latest_slot_id := int(_save_manager.call("get_latest_slot_id"))
	_main_menu.call("configure", slots, latest_slot_id)
	if not message.is_empty():
		_main_menu.call("show_error", message)


func _on_continue_requested(slot_id: int) -> void:
	var result: Dictionary = _save_manager.call("load_slot", slot_id)
	if not bool(result.get("ok", false)):
		_refresh_menu(str(result.get("message", "Could not load this expedition.")))
		return
	_start_expedition(slot_id, result.get("data", {}), bool(result.get("recovered_backup", false)))


func _on_new_expedition_requested(slot_id: int) -> void:
	if not bool(_save_manager.call("begin_new_expedition", slot_id)):
		_refresh_menu("Choose a valid save slot.")
		return
	_start_expedition(slot_id, {}, false)


func _on_delete_slot_requested(slot_id: int) -> void:
	var deleted := bool(_save_manager.call("delete_slot", slot_id))
	var message := "SLOT %d DELETED" % slot_id if deleted else "SLOT %d COULD NOT BE DELETED" % slot_id
	_refresh_menu(message)


func _start_expedition(slot_id: int, saved_payload: Dictionary, recovered_backup: bool) -> void:
	if is_instance_valid(_main_menu):
		_main_menu.queue_free()

	var has_saved_game := not saved_payload.is_empty()
	var environment_controller = EnvironmentControllerScript.new()
	environment_controller.name = "LivingEnvironment"
	add_child(environment_controller)

	var world = WorldBuilderScript.new()
	world.name = "ProceduralFrontier"
	if has_saved_game:
		world.call("load_persistent_state", saved_payload.get("world", {}))
	else:
		var seed_generator := RandomNumberGenerator.new()
		seed_generator.randomize()
		world.world_seed = seed_generator.randi() & 0x7fffffff
	add_child(world)
	world.set_wildlife_audio(environment_controller)
	world.set_environment_source(environment_controller)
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
	player.set_environment_source(environment_controller)
	if has_saved_game:
		player.call("load_persistent_state", saved_payload.get("player", {}))
	else:
		# Spawn inside one terrain cell, not exactly on the four-chunk corner.
		player.global_position = Vector3(3.0, world.get_height(3.0, 3.0) + 0.12, 3.0)
	# Older saves may have been recorded while the terrain collider was missing.
	# Never resume below the new ground surface.
	var restored_position: Vector3 = player.global_position
	var ground_height := float(world.call("get_height", restored_position.x, restored_position.z))
	if restored_position.y < ground_height + 0.12:
		restored_position.y = ground_height + 0.12
		player.global_position = restored_position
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
	_save_manager.call("configure", world, player, hud, slot_id)
	world.power_status_changed.connect(hud.set_power_status)
	hud.set_power_status(world.get_power_system_status())
	hud.save_requested.connect(func(): _save_manager.call("save_game", true))
	hud.eat_requested.connect(player.eat_ration)
	hud.drink_requested.connect(player.drink_water)
	hud.building_requested.connect(player.place_next_building)
	environment_controller.environment_status_changed.connect(hud.set_environment_status)
	hud.set_environment_status(environment_controller.get_status_text())

	hud.movement_changed.connect(player.set_mobile_movement)
	hud.jump_requested.connect(player.request_jump)
	hud.interact_requested.connect(player.try_interact)
	hud.context_action_requested.connect(func(action_key: String):
		match action_key:
			"capsule":
				player.try_capture_or_release()
			"training":
				player.train_nearest_companion()
			_:
				player.try_interact()
	)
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
		var restore_message := "SAVE RESTORED  /  SLOT %d" % slot_id
		if recovered_backup:
			restore_message = "BACKUP RESTORED  /  SLOT %d" % slot_id
		hud.show_message(restore_message)
	else:
		hud.show_message("NEW FRONTIER  /  SLOT %d  —  Welcome, explorer" % slot_id)
	_save_manager.call("save_game", false)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F5:
		if is_instance_valid(_save_manager):
			_save_manager.call("save_game", true)


func _on_rift_activated(hud: Node, world: Node) -> void:
	world.call("set_rift_anchor_activated", true)
	hud.set_objective("OBJECTIVE COMPLETE  /  The Rift Anchor is online")
	hud.show_message("RIFT ANCHOR ACTIVATED  —  A new signal has awakened")
