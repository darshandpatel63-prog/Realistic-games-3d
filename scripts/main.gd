extends Node3D

const WorldBuilderScript = preload("res://scripts/world_builder.gd")
const PlayerControllerScript = preload("res://scripts/player_controller.gd")
const GameHUDScript = preload("res://scripts/game_hud.gd")

func _ready() -> void:
	_build_atmosphere()

	var world = WorldBuilderScript.new()
	world.name = "ProceduralFrontier"
	add_child(world)
	world.build_world()

	var anchor_position := Vector3(42.0, world.get_height(42.0, -52.0), -52.0)
	var anchor = world.spawn_rift_anchor(anchor_position)

	var player = PlayerControllerScript.new()
	player.name = "Player"
	add_child(player)
	player.global_position = Vector3(0.0, world.get_height(0.0, 0.0) + 2.2, 0.0)
	world.set_streaming_target(player)

	var hud = GameHUDScript.new()
	hud.name = "GameHUD"
	add_child(hud)
	player.set_hud(hud)

	hud.movement_changed.connect(player.set_mobile_movement)
	hud.jump_requested.connect(player.request_jump)
	hud.interact_requested.connect(player.try_interact)
	hud.sprint_changed.connect(player.set_mobile_sprinting)
	hud.view_toggle_requested.connect(player.toggle_camera_mode)
	hud.sensitivity_step_requested.connect(player.adjust_look_sensitivity)

	anchor.activated.connect(_on_rift_activated.bind(hud))
	hud.set_objective("OBJECTIVE 01  /  Find and activate the Rift Anchor")
	hud.show_message("FRONTIER SECTOR 01  —  Welcome, explorer")

func _build_atmosphere() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY

	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.12, 0.25, 0.40)
	sky_material.sky_horizon_color = Color(0.69, 0.76, 0.78)
	sky_material.ground_bottom_color = Color(0.12, 0.15, 0.13)
	sky_material.ground_horizon_color = Color(0.48, 0.55, 0.52)
	sky_material.sun_angle_max = 18.0
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.72
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.66, 0.74, 0.77)
	environment.fog_density = 0.0028

	var world_environment := WorldEnvironment.new()
	world_environment.environment = environment
	add_child(world_environment)

	var sun := DirectionalLight3D.new()
	sun.name = "ProceduralSun"
	sun.rotation_degrees = Vector3(-42.0, -28.0, 0.0)
	sun.light_color = Color(1.0, 0.91, 0.77)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 150.0
	add_child(sun)

func _on_rift_activated(hud: Node) -> void:
	hud.set_objective("OBJECTIVE COMPLETE  /  The Rift Anchor is online")
	hud.show_message("RIFT ANCHOR ACTIVATED  —  A new signal has awakened")