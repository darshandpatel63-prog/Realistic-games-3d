extends Node3D

signal power_status_changed(status: String)

const RiftAnchorScript = preload("res://scripts/rift_anchor.gd")
const WorldStreamerScript = preload("res://scripts/world_streamer.gd")
const ToolWorkbenchScript = preload("res://scripts/tool_workbench.gd")
const ArmorWorkbenchScript = preload("res://scripts/armor_workbench.gd")
const CookingCampfireScript = preload("res://scripts/cooking_campfire.gd")
const FarmPlotScript = preload("res://scripts/farm_plot.gd")
const CompostBinScript = preload("res://scripts/compost_bin.gd")
const RainwaterCisternScript = preload("res://scripts/rainwater_cistern.gd")
const CropSeedRackScript = preload("res://scripts/crop_seed_rack.gd")
const GrainMillScript = preload("res://scripts/grain_mill.gd")
const KitchenRecipeBoardScript = preload("res://scripts/kitchen_recipe_board.gd")
const FoodDryingRackScript = preload("res://scripts/food_drying_rack.gd")
const FoodPreservationBoardScript = preload("res://scripts/food_preservation_board.gd")
const PortablePantryDockScript = preload("res://scripts/portable_pantry_dock.gd")
const PantryManifestBoardScript = preload("res://scripts/pantry_manifest_board.gd")
const PantryModeSwitchScript = preload("res://scripts/pantry_mode_switch.gd")
const BuildingPieceScript = preload("res://scripts/building_piece.gd")
const BaseStorageChestScript = preload("res://scripts/base_storage_chest.gd")
const BaseStorageManifestScript = preload("res://scripts/base_storage_manifest.gd")
const BaseStorageModeSwitchScript = preload("res://scripts/base_storage_mode_switch.gd")
const WaterUtilityStationScript = preload("res://scripts/water_utility_station.gd")
const SolarGeneratorScript = preload("res://scripts/solar_generator.gd")
const PowerBatteryScript = preload("res://scripts/power_battery.gd")
const PowerDistributionBoardScript = preload("res://scripts/power_distribution_board.gd")
const PowerPrioritySelectorScript = preload("res://scripts/power_priority_selector.gd")
const PowerFabricatorScript = preload("res://scripts/power_fabricator.gd")
const ProductionControlSwitchScript = preload("res://scripts/production_control_switch.gd")
const ProductionAutomationHubScript = preload("res://scripts/production_automation_hub.gd")
const FactoryConveyorNetworkScript = preload("res://scripts/factory_conveyor_network.gd")
const FactoryConveyorSorterScript = preload("res://scripts/factory_conveyor_sorter.gd")
const FactoryRouteSwitchScript = preload("res://scripts/factory_route_switch.gd")

const BASE_STORAGE_CAPACITY_UNITS := 120
const FACTORY_CONVEYOR_MAX_CARGO := 16
const FACTORY_CONVEYOR_TRAVEL_SECONDS := 4.5
const FACTORY_INPUT_CONVEYOR_TRAVEL_SECONDS := 3.5
const FACTORY_SORT_MODES := ["balanced", "grain_mill_priority", "field_fabricator_priority"]
const BASE_STORAGE_RESOURCE_ORDER := [
	"iron_ore", "quartz", "lumen_crystal", "precision_component", "food_ration", "wild_food",
	"raw_fish", "cooked_fish", "clean_water", "crop_seed", "wheat_seed",
	"carrot_seed", "tomato_seed", "farm_food", "wheat_food", "carrot_food",
	"tomato_food", "orchard_fruit", "plant_scraps", "compost", "wheat_flour",
	"flatbread", "garden_stew", "fruit_bowl", "roasted_vegetables",
	"dried_berries", "dried_fruit", "dried_vegetables"
]
const BASE_STORAGE_RESOURCE_WEIGHTS := {
	"iron_ore": 2, "quartz": 2, "lumen_crystal": 3,
	"food_ration": 1, "wild_food": 1, "raw_fish": 1, "cooked_fish": 1, "clean_water": 1,
	"crop_seed": 1, "wheat_seed": 1, "carrot_seed": 1, "tomato_seed": 1,
	"farm_food": 1, "wheat_food": 1, "carrot_food": 1, "tomato_food": 1,
	"orchard_fruit": 1, "plant_scraps": 1, "compost": 1, "wheat_flour": 1,
	"flatbread": 2, "garden_stew": 2, "fruit_bowl": 1, "roasted_vegetables": 1,
	"dried_berries": 1, "dried_fruit": 1, "dried_vegetables": 1,
	"precision_component": 2
}
const RAINWATER_CAPACITY_BY_TIER := {1: 8, 2: 16}
const RAINWATER_UPGRADE_COSTS := {"iron_ore": 6, "quartz": 3}

const BUILD_GRID_SIZE := 2.0
const MAX_PLAYER_BUILDINGS := 120
const BUILDING_COSTS := {
	"foundation": {"plant_scraps": 3, "iron_ore": 1},
	"wall": {"plant_scraps": 2, "iron_ore": 1},
	"roof": {"plant_scraps": 2, "quartz": 1},
	"pillar": {"plant_scraps": 2, "iron_ore": 1}
}

const SEASON_NAMES := ["SPRING", "SUMMER", "AUTUMN", "WINTER"]
const SEASON_LENGTH_SECONDS := 1800.0
const CROP_DEFINITIONS := {
	"wheat": {
		"label": "Wheat",
		"seed_resource": "wheat_seed",
		"food_resource": "wheat_food",
		"food_label": "Wheat",
		"seasons": ["SPRING", "AUTUMN"],
		"minimum_temperature": 5.0,
		"maximum_temperature": 30.0,
		"ideal_minimum_temperature": 12.0,
		"ideal_maximum_temperature": 24.0,
		"growth_seconds": 300,
		"base_yield": 2,
		"nutrition": 36.0
	},
	"carrot": {
		"label": "Carrot",
		"seed_resource": "carrot_seed",
		"food_resource": "carrot_food",
		"food_label": "Carrots",
		"seasons": ["SPRING", "AUTUMN", "WINTER"],
		"minimum_temperature": 2.0,
		"maximum_temperature": 30.0,
		"ideal_minimum_temperature": 8.0,
		"ideal_maximum_temperature": 22.0,
		"growth_seconds": 240,
		"base_yield": 3,
		"nutrition": 40.0
	},
	"tomato": {
		"label": "Tomato",
		"seed_resource": "tomato_seed",
		"food_resource": "tomato_food",
		"food_label": "Tomatoes",
		"seasons": ["SPRING", "SUMMER"],
		"minimum_temperature": 15.0,
		"maximum_temperature": 38.0,
		"ideal_minimum_temperature": 20.0,
		"ideal_maximum_temperature": 32.0,
		"growth_seconds": 360,
		"base_yield": 3,
		"nutrition": 38.0
	}
}

const RAINWATER_SECONDS_PER_UNIT := 34.0
const AUTO_IRRIGATION_INTERVAL := 22.0
const BASE_POWER_STARTING_CHARGE := 18.0
const SOLAR_GENERATION_RATE_BY_TIER := {1: 0.64, 2: 0.92, 3: 1.28}
const POWER_BATTERY_CAPACITY_BY_TIER := {1: 180, 2: 300, 3: 480}
const SOLAR_GENERATOR_MAX_TIER := 3
const POWER_BATTERY_MAX_TIER := 3
const SOLAR_GENERATOR_UPGRADE_COSTS := {
	2: {"iron_ore": 8, "quartz": 5, "precision_component": 1},
	3: {"iron_ore": 12, "quartz": 8, "precision_component": 3, "lumen_crystal": 1}
}
const POWER_BATTERY_UPGRADE_COSTS := {
	2: {"iron_ore": 6, "quartz": 8, "precision_component": 1},
	3: {"iron_ore": 10, "quartz": 10, "precision_component": 2, "lumen_crystal": 2}
}
const MILLING_POWER_COST := 6.0
const FABRICATOR_POWER_COST := 10.0
const POWER_PRIORITY_RESERVE := 24.0
const POWER_PRIORITY_MODES := ["balanced", "grain_mill", "field_fabricator"]
const PRODUCTION_STATION_IDS := ["grain_mill", "field_fabricator"]
const PRODUCTION_JOB_LIMIT := 5
const PRODUCTION_INPUT_CAPACITY_UNITS := 24
const PRODUCTION_OUTPUT_CAPACITY_UNITS := 8
const PRODUCTION_AUTOMATION_INTERVAL := 2.5
const STARTER_FARM_PLOT_IDS := ["starter_plot_1", "starter_plot_2", "starter_plot_3"]
const PRODUCTION_RECIPES := {
	"grain_mill": {
		"recipe_id": "wheat_to_flour",
		"inputs": {"wheat_food": 2},
		"output": "wheat_flour",
		"power_cost": 6.0,
		"duration_seconds": 6.0,
		"consumer_id": "grain_mill"
	},
	"field_fabricator": {
		"recipe_id": "precision_component",
		"inputs": {"iron_ore": 2, "quartz": 2},
		"output": "precision_component",
		"power_cost": 10.0,
		"duration_seconds": 8.0,
		"consumer_id": "field_fabricator"
	}
}

@export var world_seed: int = 6042026
@export var world_size: float = 256.0
@export_range(33, 193, 8) var grid_resolution: int = 129
@export_range(0, 500, 10) var tree_count: int = 165
@export_range(0, 200, 5) var rock_count: int = 62

var _height_noise: FastNoiseLite
var _detail_noise: FastNoiseLite
var _ridge_noise: FastNoiseLite
var _climate_noise: FastNoiseLite
var _world_streamer: Node3D
var _foliage_material: ShaderMaterial
var _nature_assets: Dictionary = {}
var _wildlife_audio: Node
var _collected_resource_ids: Dictionary = {}
var _resource_mining_hits: Dictionary = {}
var _renewable_resource_ready_at: Dictionary = {}
var _farm_crop_records: Dictionary = {}
var _farm_soil_fertility: Dictionary = {}
var _rainwater_units := 0
var _rainwater_capacity_tier := 1
var _rainwater_collection_progress := 0.0
var _irrigation_enabled := true
var _auto_irrigation_elapsed := 0.0
var _environment_source: Node
var _season_index := 0
var _season_elapsed_seconds := 0.0
var _discovered_creatures: Dictionary = {}
var _tamed_creature_records: Dictionary = {}
var _transported_creature_records: Dictionary = {}
var _rift_anchor_activated := false
var _survival_shelter_center := Vector3.ZERO
var _has_survival_shelter := false
var _placed_building_records: Array[Dictionary] = []
var _base_storage_inventory: Dictionary = {}
var _solar_generator_tier := 1
var _power_battery_tier := 1
var _power_battery_energy := BASE_POWER_STARTING_CHARGE
var _power_network_enabled := true
var _power_priority_mode := "balanced"
var _power_status_elapsed := 0.0
var _production_automation_enabled := false
var _production_automation_elapsed := 0.0
var _factory_conveyor_cargo: Array[Dictionary] = []
var _next_factory_conveyor_cargo_id := 1
var _factory_conveyor_network: Node3D
var _factory_sort_mode := "balanced"
var _factory_sort_next_station := "grain_mill"
var _factory_route_enabled: Dictionary = {
	"grain_mill_input": true,
	"grain_mill_output": true,
	"field_fabricator_input": true,
	"field_fabricator_output": true
}
var _production_station_state: Dictionary = {
	"grain_mill": {"running": false, "jobs": [], "progress_seconds": 0.0, "power_paid": false, "input_buffer": {}, "pending_input_jobs": 0, "output_buffer": {}},
	"field_fabricator": {"running": false, "jobs": [], "progress_seconds": 0.0, "power_paid": false, "input_buffer": {}, "pending_input_jobs": 0, "output_buffer": {}}
}

func _process(delta: float) -> void:
	var safe_delta := maxf(delta, 0.0)
	_season_elapsed_seconds += safe_delta
	_normalize_season_clock()
	_update_base_power(safe_delta)
	_update_production_automation(safe_delta)
	_update_factory_conveyors(safe_delta)


func _normalize_season_clock() -> void:
	if _season_elapsed_seconds < SEASON_LENGTH_SECONDS:
		return
	var seasons_advanced := int(floor(_season_elapsed_seconds / SEASON_LENGTH_SECONDS))
	_season_elapsed_seconds = fposmod(_season_elapsed_seconds, SEASON_LENGTH_SECONDS)
	_season_index = posmod(_season_index + seasons_advanced, SEASON_NAMES.size())


func get_current_season() -> String:
	return str(SEASON_NAMES[_season_index])


func get_season_progress() -> float:
	return clampf(_season_elapsed_seconds / SEASON_LENGTH_SECONDS, 0.0, 1.0)


func get_crop_types() -> Array[String]:
	return ["wheat", "carrot", "tomato"]


func get_crop_definition(crop_type: String) -> Dictionary:
	var definition = CROP_DEFINITIONS.get(crop_type, {})
	if definition is Dictionary:
		return definition.duplicate(true)
	return {}


func get_crop_seed_resource(crop_type: String) -> String:
	return str(CROP_DEFINITIONS.get(crop_type, {}).get("seed_resource", ""))


func get_crop_planting_block_reason(plot_id: String, crop_type: String) -> String:
	if plot_id not in ["starter_plot_1", "starter_plot_2", "starter_plot_3"]:
		return "UNKNOWN FARM PLOT"
	if _farm_crop_records.has(plot_id):
		return "THIS PLOT ALREADY HAS A CROP"
	if not CROP_DEFINITIONS.has(crop_type):
		return "SELECT A VALID CROP SEED"
	var definition: Dictionary = CROP_DEFINITIONS[crop_type]
	var season := get_current_season()
	var allowed_seasons: Array = definition.get("seasons", [])
	if not allowed_seasons.has(season):
		return "%s IS OUT OF SEASON  /  CURRENT SEASON %s" % [str(definition.get("label", crop_type)).to_upper(), season]
	var plot_position := _get_farm_plot_world_position(plot_id)
	var local_temperature := get_temperature_celsius(plot_position.x, get_height(plot_position.x, plot_position.z), plot_position.z)
	if local_temperature < float(definition.get("minimum_temperature", -100.0)):
		return "%s NEEDS WARMER WEATHER  /  %.1f°C HERE" % [str(definition.get("label", crop_type)).to_upper(), local_temperature]
	if local_temperature > float(definition.get("maximum_temperature", 100.0)):
		return "%s NEEDS COOLER WEATHER  /  %.1f°C HERE" % [str(definition.get("label", crop_type)).to_upper(), local_temperature]
	return ""


func can_plant_farm_crop(plot_id: String, crop_type: String) -> bool:
	return get_crop_planting_block_reason(plot_id, crop_type).is_empty()


func get_crop_growth_duration(plot_id: String, crop_type: String) -> int:
	var definition: Dictionary = CROP_DEFINITIONS.get(crop_type, {})
	if definition.is_empty():
		return 240
	var base_seconds := float(definition.get("growth_seconds", 240))
	var plot_position := _get_farm_plot_world_position(plot_id)
	var local_temperature := get_temperature_celsius(plot_position.x, get_height(plot_position.x, plot_position.z), plot_position.z)
	var ideal_min := float(definition.get("ideal_minimum_temperature", -100.0))
	var ideal_max := float(definition.get("ideal_maximum_temperature", 100.0))
	if local_temperature < ideal_min or local_temperature > ideal_max:
		base_seconds *= 1.35
	if get_moisture(plot_position.x, plot_position.z) < 0.32:
		base_seconds *= 1.15
	return clampi(roundi(base_seconds), 120, 900)


func get_farm_crop_remaining_seconds(plot_id: String) -> int:
	var record: Dictionary = _farm_crop_records.get(plot_id, {})
	if record.is_empty() or int(record.get("watered_at_unix", 0)) <= 0:
		return -1
	var ready_at := int(record.get("ready_at_unix", int(record.get("watered_at_unix", 0)) + int(record.get("growth_seconds", 240))))
	return maxi(ready_at - int(Time.get_unix_time_from_system()), 0)


func _get_farm_plot_world_position(plot_id: String) -> Vector3:
	var plot_index := ["starter_plot_1", "starter_plot_2", "starter_plot_3"].find(plot_id)
	if plot_index < 0:
		return Vector3.ZERO
	var x := -11.0 + float(plot_index) * 2.35
	var z := -8.9
	return Vector3(x, get_height(x, z), z)


func build_world() -> void:
	_configure_noise()
	# Build one continuous, collision-backed terrain surface before camp props.
	# Chunk streaming then supplies extra terrain only beyond this starter world.
	_create_terrain()
	_create_water()
	_create_nature_assets()
	_create_survival_shelter()
	_create_tool_workbench()
	_create_armor_workbench()
	_create_cooking_campfire()
	_create_starter_farm()
	_create_compost_bin()
	_create_base_storage_stations()
	_create_water_utility_station()
	_create_power_infrastructure()
	_create_production_automation_hub()
	_create_factory_conveyor_network()
	_world_streamer = WorldStreamerScript.new()
	_world_streamer.name = "StreamingTerrain"
	add_child(_world_streamer)
	_world_streamer.call("setup", self)
	_restore_placed_buildings()

func set_streaming_target(target: Node3D) -> void:
	if is_instance_valid(_world_streamer):
		_world_streamer.call("set_target", target)

func get_loaded_chunk_count() -> int:
	if is_instance_valid(_world_streamer):
		return int(_world_streamer.call("get_loaded_chunk_count"))
	return 0


func get_chunk_resource_spawns(coordinate: Vector2i, chunk_size: float) -> Array[Dictionary]:
	var spawns: Array[Dictionary] = []
	var rng := RandomNumberGenerator.new()
	var chunk_seed := world_seed + coordinate.x * 73856093 + coordinate.y * 19349663
	rng.seed = int(abs(chunk_seed))
	var target_count := rng.randi_range(1, 3)
	var origin_x := float(coordinate.x) * chunk_size
	var origin_z := float(coordinate.y) * chunk_size
	var attempts := 0
	var candidate_index := 0
	var valid_spawn_count := 0

	while valid_spawn_count < target_count and attempts < target_count * 16:
		attempts += 1
		var local_x := rng.randf_range(5.0, 59.0)
		var local_z := rng.randf_range(5.0, 59.0)
		var world_x := origin_x + local_x
		var world_z := origin_z + local_z
		var resource_id := "%d:%d:%d" % [coordinate.x, coordinate.y, candidate_index]
		candidate_index += 1
		if Vector2(world_x, world_z).length() < 19.0:
			continue
		if Vector2(world_x - 42.0, world_z + 52.0).length() < 11.0:
			continue

		var height := get_height(world_x, world_z)
		if height < -0.7 or height > 42.0:
			continue
		var slope_x := absf(get_height(world_x + 1.5, world_z) - get_height(world_x - 1.5, world_z))
		var slope_z := absf(get_height(world_x, world_z + 1.5) - get_height(world_x, world_z - 1.5))
		if maxf(slope_x, slope_z) > 6.5:
			continue

		var temperature := get_temperature_celsius(world_x, height, world_z)
		var roll := rng.randf()
		var resource_kind := "iron_ore"
		var display_name := "Iron Ore"
		var amount := rng.randi_range(1, 3)
		if height > 17.0 or temperature < 10.0:
			resource_kind = "quartz"
			display_name = "Quartz"
			amount = rng.randi_range(1, 2)
		elif roll > 0.88:
			resource_kind = "lumen_crystal"
			display_name = "Lumen Crystal"
			amount = 1
		elif roll > 0.64:
			resource_kind = "quartz"
			display_name = "Quartz"
			amount = rng.randi_range(1, 2)

		valid_spawn_count += 1
		if is_resource_collected(resource_id):
			continue

		spawns.append({
			"id": resource_id,
			"kind": resource_kind,
			"label": display_name,
			"amount": amount,
			"local_position": Vector3(local_x, height, local_z)
		})

	return spawns


func get_chunk_gatherable_spawns(coordinate: Vector2i, chunk_size: float) -> Array[Dictionary]:
	var spawns: Array[Dictionary] = []
	var rng := RandomNumberGenerator.new()
	var seed_value := world_seed + coordinate.x * 12161 + coordinate.y * 23117 + 704711
	rng.seed = int(abs(seed_value))
	var origin_x := float(coordinate.x) * chunk_size
	var origin_z := float(coordinate.y) * chunk_size

	# Wild berry bushes grow in suitable moist lowlands.
	for attempt in range(22):
		var local_x := rng.randf_range(8.0, chunk_size - 8.0)
		var local_z := rng.randf_range(8.0, chunk_size - 8.0)
		var world_x := origin_x + local_x
		var world_z := origin_z + local_z
		if Vector2(world_x, world_z).length() < 28.0:
			continue
		if Vector2(world_x - 42.0, world_z + 52.0).length() < 17.0:
			continue
		var height := get_height(world_x, world_z)
		var temperature := get_temperature_celsius(world_x, height, world_z)
		var moisture := get_moisture(world_x, world_z)
		var slope_x := absf(get_height(world_x + 1.2, world_z) - get_height(world_x - 1.2, world_z))
		var slope_z := absf(get_height(world_x, world_z + 1.2) - get_height(world_x, world_z - 1.2))
		if height < -0.15 or height > 30.0 or temperature < 4.0 or temperature > 34.0:
			continue
		if moisture < 0.31 or maxf(slope_x, slope_z) > 5.0:
			continue
		spawns.append({
			"id": "%d:%d:forage:berries" % [coordinate.x, coordinate.y],
			"kind": "wild_food",
			"label": "Wild Berry Bush",
			"amount": rng.randi_range(2, 3),
			"cooldown": 240,
			"local_position": Vector3(local_x, height, local_z)
		})
		break

	# Clear springs are rarer and prefer cool, gentle, moist ground.
	if rng.randf() < 0.29:
		for attempt in range(26):
			var local_x := rng.randf_range(9.0, chunk_size - 9.0)
			var local_z := rng.randf_range(9.0, chunk_size - 9.0)
			var world_x := origin_x + local_x
			var world_z := origin_z + local_z
			if Vector2(world_x, world_z).length() < 32.0:
				continue
			if Vector2(world_x - 42.0, world_z + 52.0).length() < 19.0:
				continue
			var height := get_height(world_x, world_z)
			var temperature := get_temperature_celsius(world_x, height, world_z)
			var moisture := get_moisture(world_x, world_z)
			var slope_x := absf(get_height(world_x + 1.0, world_z) - get_height(world_x - 1.0, world_z))
			var slope_z := absf(get_height(world_x, world_z + 1.0) - get_height(world_x, world_z - 1.0))
			if height < -0.1 or height > 16.0 or temperature < 3.0 or moisture < 0.48:
				continue
			if maxf(slope_x, slope_z) > 3.2:
				continue
			spawns.append({
				"id": "%d:%d:spring:clear" % [coordinate.x, coordinate.y],
				"kind": "clean_water",
				"label": "Clear Spring",
				"amount": 2,
				"cooldown": 360,
				"local_position": Vector3(local_x, height, local_z)
			})
			break

	return spawns



func get_chunk_fishing_spawns(coordinate: Vector2i, chunk_size: float) -> Array[Dictionary]:
	var spawns: Array[Dictionary] = []
	var rng := RandomNumberGenerator.new()
	var seed_value := world_seed + coordinate.x * 17863 + coordinate.y * 31991 + 918233
	rng.seed = int(abs(seed_value))
	var origin_x := float(coordinate.x) * chunk_size
	var origin_z := float(coordinate.y) * chunk_size

	# Place fishing access on gentle land just above the generated sea plane.
	for attempt in range(42):
		var local_x := rng.randf_range(7.0, chunk_size - 7.0)
		var local_z := rng.randf_range(7.0, chunk_size - 7.0)
		var world_x := origin_x + local_x
		var world_z := origin_z + local_z
		if Vector2(world_x, world_z).length() < 38.0:
			continue
		if Vector2(world_x - 42.0, world_z + 52.0).length() < 21.0:
			continue
		var height := get_height(world_x, world_z)
		if height < -3.55 or height > 1.2:
			continue
		if get_moisture(world_x, world_z) < 0.28:
			continue
		var slope_x := absf(get_height(world_x + 1.4, world_z) - get_height(world_x - 1.4, world_z))
		var slope_z := absf(get_height(world_x, world_z + 1.4) - get_height(world_x, world_z - 1.4))
		if maxf(slope_x, slope_z) > 2.8:
			continue
		spawns.append({
			"id": "%d:%d:fishing:shore" % [coordinate.x, coordinate.y],
			"amount": 2,
			"cooldown": 300,
			"local_position": Vector3(local_x, height + 0.08, local_z)
		})
		break

	return spawns


func get_chunk_fruit_tree_spawns(coordinate: Vector2i, chunk_size: float) -> Array[Dictionary]:
	var spawns: Array[Dictionary] = []
	var rng := RandomNumberGenerator.new()
	var seed_value := world_seed + coordinate.x * 29573 + coordinate.y * 61703 + 482117
	rng.seed = int(abs(seed_value))
	if rng.randf() > 0.52:
		return spawns

	var origin_x := float(coordinate.x) * chunk_size
	var origin_z := float(coordinate.y) * chunk_size
	for attempt in range(28):
		var local_x := rng.randf_range(8.0, chunk_size - 8.0)
		var local_z := rng.randf_range(8.0, chunk_size - 8.0)
		var world_x := origin_x + local_x
		var world_z := origin_z + local_z
		if Vector2(world_x, world_z).length() < 44.0:
			continue
		if Vector2(world_x - 42.0, world_z + 52.0).length() < 25.0:
			continue

		var height := get_height(world_x, world_z)
		var temperature := get_temperature_celsius(world_x, height, world_z)
		var moisture := get_moisture(world_x, world_z)
		var slope_x := absf(get_height(world_x + 1.5, world_z) - get_height(world_x - 1.5, world_z))
		var slope_z := absf(get_height(world_x, world_z + 1.5) - get_height(world_x, world_z - 1.5))
		if height < 0.0 or height > 26.0 or temperature < 8.0 or temperature > 36.0:
			continue
		if moisture < 0.32 or maxf(slope_x, slope_z) > 3.8:
			continue

		var fruit_label := "Red Apple"
		var fruit_color := Color(0.72, 0.12, 0.10)
		if temperature >= 26.0:
			fruit_label = "Golden Citrus"
			fruit_color = Color(0.96, 0.62, 0.10)
		elif temperature >= 18.0:
			fruit_label = "Wild Plum"
			fruit_color = Color(0.40, 0.18, 0.55)
		spawns.append({
			"id": "%d:%d:orchard:fruit" % [coordinate.x, coordinate.y],
			"label": fruit_label,
			"fruit_color": fruit_color,
			"amount": 2,
			"cooldown": 420,
			"local_position": Vector3(local_x, height, local_z)
		})
		break

	return spawns


func set_environment_source(environment_source: Node) -> void:
	_environment_source = environment_source


func set_wildlife_audio(audio_controller: Node) -> void:
	_wildlife_audio = audio_controller


func get_wildlife_audio() -> Node:
	return _wildlife_audio


func get_chunk_wildlife_spawns(coordinate: Vector2i, chunk_size: float) -> Array[Dictionary]:
	var spawns: Array[Dictionary] = []
	var rng := RandomNumberGenerator.new()
	var seed_value := world_seed + coordinate.x * 83492791 + coordinate.y * 97531 + 91357
	rng.seed = int(abs(seed_value))
	var origin_x := float(coordinate.x) * chunk_size
	var origin_z := float(coordinate.y) * chunk_size
	var moisture := (_detail_noise.get_noise_2d(origin_x * 0.28 + 190.0, origin_z * 0.28 - 80.0) + 1.0) * 0.5
	if rng.randf() > clampf(0.18 + moisture * 0.58, 0.18, 0.76):
		return spawns

	var target_count := 1
	if moisture > 0.68 and rng.randf() > 0.82:
		target_count = 2
	var attempts := 0
	while spawns.size() < target_count and attempts < target_count * 8:
		attempts += 1
		var local_x := rng.randf_range(7.0, chunk_size - 7.0)
		var local_z := rng.randf_range(7.0, chunk_size - 7.0)
		var world_x := origin_x + local_x
		var world_z := origin_z + local_z
		if Vector2(world_x, world_z).length() < 23.0:
			continue
		if Vector2(world_x - 42.0, world_z + 52.0).length() < 15.0:
			continue
		var height := get_height(world_x, world_z)
		var temperature := get_temperature_celsius(world_x, height, world_z)
		if height < -0.2 or height > 34.0 or temperature < 5.0:
			continue

		var bird_id := "%d:%d:bird:%d" % [coordinate.x, coordinate.y, spawns.size()]
		spawns.append({
			"id": bird_id,
			"seed": rng.randi(),
			"position": Vector3(local_x, height + rng.randf_range(4.0, 6.5), local_z)
		})

	return spawns


func get_chunk_creature_spawns(coordinate: Vector2i, chunk_size: float) -> Array[Dictionary]:
	var spawns: Array[Dictionary] = []
	var rng := RandomNumberGenerator.new()
	var seed_value := world_seed + coordinate.x * 6151 + coordinate.y * 7919 + 480281
	rng.seed = int(abs(seed_value))
	var origin_x := float(coordinate.x) * chunk_size
	var origin_z := float(coordinate.y) * chunk_size
	var center_x := origin_x + chunk_size * 0.5
	var center_z := origin_z + chunk_size * 0.5
	var regional_moisture := get_moisture(center_x, center_z)
	if rng.randf() > clampf(0.24 + regional_moisture * 0.42, 0.24, 0.66):
		return spawns

	var regional_height := get_height(center_x, center_z)
	var regional_temperature := get_temperature_celsius(center_x, regional_height, center_z)
	var ridgehorn_chance := clampf((regional_height - 5.0) / 24.0, 0.0, 0.48)
	if regional_temperature < 13.0:
		ridgehorn_chance = minf(ridgehorn_chance + 0.16, 0.62)
	var species_id := "ridgehorn" if rng.randf() < ridgehorn_chance else "mossback"
	var target_count := 1
	if regional_moisture > 0.50 and rng.randf() > 0.78:
		target_count = 2

	for creature_index in range(target_count):
		var placed := false
		for attempt in range(12):
			var local_x: float
			var local_z: float
			if spawns.is_empty():
				local_x = rng.randf_range(9.0, chunk_size - 9.0)
				local_z = rng.randf_range(9.0, chunk_size - 9.0)
			else:
				var leader_position: Vector3 = spawns[0].get("local_position", Vector3.ZERO)
				local_x = clampf(leader_position.x + rng.randf_range(-6.0, 6.0), 9.0, chunk_size - 9.0)
				local_z = clampf(leader_position.z + rng.randf_range(-6.0, 6.0), 9.0, chunk_size - 9.0)

			var world_x := origin_x + local_x
			var world_z := origin_z + local_z
			if Vector2(world_x, world_z).length() < 34.0:
				continue
			if Vector2(world_x - 42.0, world_z + 52.0).length() < 20.0:
				continue

			var height := get_height(world_x, world_z)
			var temperature := get_temperature_celsius(world_x, height, world_z)
			var moisture := get_moisture(world_x, world_z)
			var min_height := 12.0 if species_id == "ridgehorn" else -0.1
			var max_height := 48.0 if species_id == "ridgehorn" else 32.0
			var min_temperature := 2.0 if species_id == "ridgehorn" else 7.0
			var max_temperature := 24.0 if species_id == "ridgehorn" else 31.0
			var min_moisture := 0.0 if species_id == "ridgehorn" else 0.22
			var max_slope := 7.2 if species_id == "ridgehorn" else 4.2
			if height < min_height or height > max_height:
				continue
			if temperature < min_temperature or temperature > max_temperature:
				continue
			if moisture < min_moisture:
				continue

			var slope_x := absf(get_height(world_x + 2.0, world_z) - get_height(world_x - 2.0, world_z))
			var slope_z := absf(get_height(world_x, world_z + 2.0) - get_height(world_x, world_z - 2.0))
			if maxf(slope_x, slope_z) > max_slope:
				continue

			spawns.append({
				"id": "%d:%d:%s:%d" % [coordinate.x, coordinate.y, species_id, creature_index],
				"species": species_id,
				"seed": rng.randi(),
				"local_position": Vector3(local_x, height, local_z)
			})
			placed = true
			break

		if not placed and spawns.is_empty():
			return spawns

	return spawns

func get_chunk_food_spawns(
	coordinate: Vector2i,
	chunk_size: float,
	species_id: String,
	herd_center: Vector3
) -> Array[Dictionary]:
	var spawns: Array[Dictionary] = []
	if species_id not in ["mossback", "ridgehorn"]:
		return spawns

	var rng := RandomNumberGenerator.new()
	var seed_value := world_seed + coordinate.x * 47231 + coordinate.y * 92821 + 318773
	rng.seed = int(abs(seed_value))
	var origin_x := float(coordinate.x) * chunk_size
	var origin_z := float(coordinate.y) * chunk_size
	var min_height := 12.0 if species_id == "ridgehorn" else -0.1
	var max_height := 48.0 if species_id == "ridgehorn" else 32.0
	var min_temperature := 2.0 if species_id == "ridgehorn" else 7.0
	var max_temperature := 24.0 if species_id == "ridgehorn" else 31.0
	var min_moisture := 0.0 if species_id == "ridgehorn" else 0.22
	var max_slope := 7.2 if species_id == "ridgehorn" else 4.2
	var food_kind := "alpine_moss" if species_id == "ridgehorn" else "grass"

	for patch_index in range(2):
		var placed := false
		for attempt in range(14):
			var local_x := clampf(herd_center.x + rng.randf_range(-14.0, 14.0), 7.0, chunk_size - 7.0)
			var local_z := clampf(herd_center.z + rng.randf_range(-14.0, 14.0), 7.0, chunk_size - 7.0)
			var world_x := origin_x + local_x
			var world_z := origin_z + local_z
			if Vector2(world_x, world_z).length() < 34.0:
				continue
			if Vector2(world_x - 42.0, world_z + 52.0).length() < 20.0:
				continue

			var height := get_height(world_x, world_z)
			if height < min_height or height > max_height:
				continue
			var temperature := get_temperature_celsius(world_x, height, world_z)
			if temperature < min_temperature or temperature > max_temperature:
				continue
			if get_moisture(world_x, world_z) < min_moisture:
				continue

			var slope_x := absf(get_height(world_x + 2.0, world_z) - get_height(world_x - 2.0, world_z))
			var slope_z := absf(get_height(world_x, world_z + 2.0) - get_height(world_x, world_z - 2.0))
			if maxf(slope_x, slope_z) > max_slope:
				continue

			spawns.append({
				"id": "%d:%d:%s:food:%d" % [coordinate.x, coordinate.y, species_id, patch_index],
				"kind": food_kind,
				"local_position": Vector3(local_x, height, local_z)
			})
			placed = true
			break

		if not placed and spawns.is_empty():
			var fallback_x := clampf(herd_center.x, 7.0, chunk_size - 7.0)
			var fallback_z := clampf(herd_center.z, 7.0, chunk_size - 7.0)
			var fallback_world_x := origin_x + fallback_x
			var fallback_world_z := origin_z + fallback_z
			spawns.append({
				"id": "%d:%d:%s:food:fallback" % [coordinate.x, coordinate.y, species_id],
				"kind": food_kind,
				"local_position": Vector3(fallback_x, get_height(fallback_world_x, fallback_world_z), fallback_z)
			})
			return spawns

	return spawns



func get_chunk_predator_spawns(coordinate: Vector2i, chunk_size: float) -> Array[Dictionary]:
	var spawns: Array[Dictionary] = []
	var prey_spawns: Array[Dictionary] = get_chunk_creature_spawns(coordinate, chunk_size)
	if prey_spawns.is_empty():
		return spawns

	var rng := RandomNumberGenerator.new()
	var seed_value := world_seed + coordinate.x * 39119 + coordinate.y * 72431 + 660451
	rng.seed = int(abs(seed_value))
	if rng.randf() > 0.38:
		return spawns

	var origin_x := float(coordinate.x) * chunk_size
	var origin_z := float(coordinate.y) * chunk_size
	var prey_home: Vector3 = prey_spawns[0].get("local_position", Vector3.ZERO)
	for attempt in range(16):
		var local_x := clampf(prey_home.x + rng.randf_range(-16.0, 16.0), 8.0, chunk_size - 8.0)
		var local_z := clampf(prey_home.z + rng.randf_range(-16.0, 16.0), 8.0, chunk_size - 8.0)
		var world_x := origin_x + local_x
		var world_z := origin_z + local_z
		var local_offset := Vector2(local_x - prey_home.x, local_z - prey_home.z).length()
		if local_offset < 9.0 or local_offset > 22.0:
			continue
		if Vector2(world_x, world_z).length() < 38.0:
			continue
		if Vector2(world_x - 42.0, world_z + 52.0).length() < 22.0:
			continue

		var height := get_height(world_x, world_z)
		if height < -1.0 or height > 46.0:
			continue
		var temperature := get_temperature_celsius(world_x, height, world_z)
		if temperature < -2.0 or temperature > 34.0:
			continue
		var slope_x := absf(get_height(world_x + 2.0, world_z) - get_height(world_x - 2.0, world_z))
		var slope_z := absf(get_height(world_x, world_z + 2.0) - get_height(world_x, world_z - 2.0))
		if maxf(slope_x, slope_z) > 9.0:
			continue

		spawns.append({
			"id": "%d:%d:shadeprowler:0" % [coordinate.x, coordinate.y],
			"species": "shadeprowler",
			"seed": rng.randi(),
			"local_position": Vector3(local_x, height, local_z)
		})
		return spawns

	return spawns


func discover_creature(species_id: String, display_name: String) -> bool:
	if species_id.is_empty() or display_name.is_empty():
		return false
	if _discovered_creatures.has(species_id):
		return false
	_discovered_creatures[species_id] = display_name
	return true


func get_discovered_creature_count() -> int:
	return _discovered_creatures.size()


func get_discovered_creature_names() -> Array[String]:
	var names: Array[String] = []
	for species_id in _discovered_creatures:
		names.append(str(_discovered_creatures[species_id]))
	names.sort()
	return names

func register_tamed_creature(
	creature_id: String,
	species_id: String,
	display_name: String,
	initial_position: Vector3 = Vector3.ZERO
) -> bool:
	if creature_id.is_empty() or species_id.is_empty() or display_name.is_empty():
		return false
	if _tamed_creature_records.has(creature_id):
		return false
	_tamed_creature_records[creature_id] = {
		"species_id": species_id,
		"display_name": display_name,
		"training_level": 0,
		"current_position": initial_position,
		"stays": false
	}
	return true


func is_creature_tamed(creature_id: String) -> bool:
	return _tamed_creature_records.has(creature_id)


func get_tamed_creature_count() -> int:
	return _tamed_creature_records.size()


func get_tamed_creature_records() -> Dictionary:
	return _tamed_creature_records.duplicate(true)


func get_tamed_creature_record(creature_id: String) -> Dictionary:
	var record: Dictionary = _tamed_creature_records.get(creature_id, {})
	return record.duplicate(true)


func update_tamed_creature_position(creature_id: String, world_position: Vector3) -> bool:
	if not _tamed_creature_records.has(creature_id):
		return false
	var record: Dictionary = _tamed_creature_records[creature_id]
	record["current_position"] = world_position
	_tamed_creature_records[creature_id] = record
	return true


func set_tamed_creature_command(creature_id: String, stays: bool) -> bool:
	if not _tamed_creature_records.has(creature_id):
		return false
	var record: Dictionary = _tamed_creature_records[creature_id]
	record["stays"] = stays
	_tamed_creature_records[creature_id] = record
	return true


func get_chunk_tamed_creature_spawns(coordinate: Vector2i, chunk_size: float) -> Array[Dictionary]:
	var spawns: Array[Dictionary] = []
	var safe_chunk_size := maxf(chunk_size, 1.0)
	for creature_id in _tamed_creature_records:
		var record: Dictionary = _tamed_creature_records[creature_id]
		var world_position: Vector3 = record.get("current_position", Vector3.ZERO)
		var current_chunk := Vector2i(
			floori(world_position.x / safe_chunk_size),
			floori(world_position.z / safe_chunk_size)
		)
		if current_chunk != coordinate:
			continue
		spawns.append({
			"id": str(creature_id),
			"species": str(record.get("species_id", "mossback")),
			"seed": int(hash(str(creature_id))) & 0x7fffffff,
			"local_position": Vector3(
				world_position.x - float(coordinate.x) * safe_chunk_size,
				world_position.y,
				world_position.z - float(coordinate.y) * safe_chunk_size
			),
			"stays": bool(record.get("stays", false))
		})
	spawns.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return str(a.get("id", "")) < str(b.get("id", ""))
	)
	return spawns


func get_creature_training_level(creature_id: String) -> int:
	if not _tamed_creature_records.has(creature_id):
		return 0
	var record: Dictionary = _tamed_creature_records[creature_id]
	return clampi(int(record.get("training_level", 0)), 0, 2)


func set_creature_training_level(creature_id: String, training_level: int) -> bool:
	if not _tamed_creature_records.has(creature_id):
		return false
	var current_level := get_creature_training_level(creature_id)
	if training_level != current_level + 1 or training_level > 2:
		return false
	var record: Dictionary = _tamed_creature_records[creature_id]
	record["training_level"] = training_level
	_tamed_creature_records[creature_id] = record
	return true


func register_captured_creature(creature_id: String, species_id: String, display_name: String, origin_position: Vector3) -> bool:
	if creature_id.is_empty() or species_id.is_empty() or display_name.is_empty():
		return false
	if _tamed_creature_records.has(creature_id):
		return false
	var existing: Dictionary = _transported_creature_records.get(creature_id, {})
	if not existing.is_empty() and str(existing.get("status", "")) != "released":
		return false
	var record := existing.duplicate(true)
	record["id"] = creature_id
	record["species_id"] = species_id
	record["display_name"] = display_name
	record["origin_position"] = origin_position
	record["status"] = "carried"
	record.erase("release_position")
	_transported_creature_records[creature_id] = record
	return true


func is_creature_origin_suppressed(creature_id: String) -> bool:
	return _transported_creature_records.has(creature_id)


func get_transported_creature_record(creature_id: String) -> Dictionary:
	var record: Dictionary = _transported_creature_records.get(creature_id, {})
	return record.duplicate(true)


func get_transported_creature_count() -> int:
	return _transported_creature_records.size()


func get_safe_creature_release_position(species_id: String, desired_position: Vector3) -> Vector3:
	var ridgehorn := species_id == "ridgehorn"
	var offsets: Array[Vector2] = [Vector2.ZERO]
	for radius in [4.0, 8.0, 12.0]:
		for step in range(8):
			var angle := TAU * float(step) / 8.0
			offsets.append(Vector2(cos(angle), sin(angle)) * radius)
	for offset in offsets:
		var world_x := desired_position.x + offset.x
		var world_z := desired_position.z + offset.y
		if Vector2(world_x, world_z).length() < 34.0:
			continue
		if Vector2(world_x - 42.0, world_z + 52.0).length() < 20.0:
			continue
		var height := get_height(world_x, world_z)
		var temperature := get_temperature_celsius(world_x, height, world_z)
		var moisture := get_moisture(world_x, world_z)
		var slope_x := absf(get_height(world_x + 2.0, world_z) - get_height(world_x - 2.0, world_z))
		var slope_z := absf(get_height(world_x, world_z + 2.0) - get_height(world_x, world_z - 2.0))
		if ridgehorn:
			if height < 12.0 or height > 48.0 or temperature < 2.0 or temperature > 24.0 or maxf(slope_x, slope_z) > 7.2:
				continue
		else:
			if height < -0.1 or height > 32.0 or temperature < 7.0 or temperature > 31.0 or moisture < 0.22 or maxf(slope_x, slope_z) > 4.2:
				continue
		return Vector3(world_x, height, world_z)
	return Vector3.ZERO


func release_captured_creature(creature_id: String, desired_position: Vector3) -> bool:
	if creature_id.is_empty() or not _transported_creature_records.has(creature_id):
		return false
	var record: Dictionary = _transported_creature_records[creature_id]
	if str(record.get("status", "")) != "carried":
		return false
	var safe_position := get_safe_creature_release_position(str(record.get("species_id", "mossback")), desired_position)
	if safe_position == Vector3.ZERO:
		return false
	record["release_position"] = safe_position
	record["status"] = "released"
	_transported_creature_records[creature_id] = record
	if is_instance_valid(_world_streamer) and _world_streamer.has_method("spawn_transported_creature"):
		_world_streamer.call("spawn_transported_creature", record.duplicate(true))
	return true


func get_chunk_transported_creature_spawns(coordinate: Vector2i, chunk_size: float) -> Array[Dictionary]:
	var spawns: Array[Dictionary] = []
	var safe_chunk_size := maxf(chunk_size, 1.0)
	for creature_id in _transported_creature_records:
		var record: Dictionary = _transported_creature_records[creature_id]
		if str(record.get("status", "")) != "released":
			continue
		var release_position: Vector3 = record.get("release_position", Vector3.ZERO)
		var release_chunk := Vector2i(floori(release_position.x / safe_chunk_size), floori(release_position.z / safe_chunk_size))
		if release_chunk != coordinate:
			continue
		var seed_value := int(hash(str(creature_id))) & 0x7fffffff
		spawns.append({
			"id": str(creature_id),
			"species": str(record.get("species_id", "mossback")),
			"seed": seed_value,
			"local_position": Vector3(release_position.x - float(coordinate.x) * safe_chunk_size, release_position.y, release_position.z - float(coordinate.y) * safe_chunk_size)
		})
	spawns.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a.get("id", "")) < str(b.get("id", "")))
	return spawns


func transfer_tamed_companion(companion: Node3D) -> bool:
	if not is_instance_valid(_world_streamer) or not _world_streamer.has_method("transfer_tamed_companion"):
		return false
	return bool(_world_streamer.call("transfer_tamed_companion", companion))


func set_rift_anchor_activated(activated: bool) -> void:
	_rift_anchor_activated = activated


func is_rift_anchor_activated() -> bool:
	return _rift_anchor_activated


func get_persistent_state() -> Dictionary:
	_sync_live_tamed_companions()
	var collected_ids: Array[String] = []
	for resource_id in _collected_resource_ids.keys():
		collected_ids.append(str(resource_id))
	collected_ids.sort()

	var mining_records: Array[Dictionary] = []
	for resource_id in _resource_mining_hits:
		var hits_applied := int(_resource_mining_hits[resource_id])
		if hits_applied > 0 and not _collected_resource_ids.has(resource_id):
			mining_records.append({"id": str(resource_id), "hits": clampi(hits_applied, 1, 3)})
	mining_records.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return str(a.get("id", "")) < str(b.get("id", ""))
	)

	var renewable_records: Array[Dictionary] = []
	var now_unix := int(Time.get_unix_time_from_system())
	for resource_id in _renewable_resource_ready_at.keys():
		var ready_at := int(_renewable_resource_ready_at[resource_id])
		if ready_at > now_unix:
			renewable_records.append({
				"id": str(resource_id),
				"ready_at_unix": ready_at
			})
		else:
			_renewable_resource_ready_at.erase(resource_id)
	renewable_records.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return str(a.get("id", "")) < str(b.get("id", ""))
	)

	var discovered_records: Array[Dictionary] = []
	for species_id in _discovered_creatures:
		discovered_records.append({
			"species_id": str(species_id),
			"display_name": str(_discovered_creatures[species_id])
		})
	discovered_records.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return str(a.get("species_id", "")) < str(b.get("species_id", ""))
	)

	var tamed_records: Array[Dictionary] = []
	for creature_id in _tamed_creature_records:
		var record: Dictionary = _tamed_creature_records[creature_id]
		var world_position: Vector3 = record.get("current_position", Vector3.ZERO)
		tamed_records.append({
			"id": str(creature_id),
			"species_id": str(record.get("species_id", "mossback")),
			"display_name": str(record.get("display_name", "Mossback")),
			"training_level": clampi(int(record.get("training_level", 0)), 0, 2),
			"position": _position_to_save_array(world_position),
			"stays": bool(record.get("stays", false))
		})
	tamed_records.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return str(a.get("id", "")) < str(b.get("id", ""))
	)

	var transported_records: Array[Dictionary] = []
	for creature_id in _transported_creature_records:
		var record: Dictionary = _transported_creature_records[creature_id]
		var saved_record := {
			"id": str(creature_id),
			"species_id": str(record.get("species_id", "mossback")),
			"display_name": str(record.get("display_name", "Creature")),
			"origin_position": _position_to_save_array(record.get("origin_position", Vector3.ZERO)),
			"status": str(record.get("status", "carried"))
		}
		if record.has("release_position"):
			saved_record["release_position"] = _position_to_save_array(record.get("release_position", Vector3.ZERO))
		transported_records.append(saved_record)
	transported_records.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return str(a.get("id", "")) < str(b.get("id", ""))
	)

	return {
		"world_seed": world_seed,
		"rift_anchor_activated": _rift_anchor_activated,
		"collected_resource_ids": collected_ids,
		"resource_mining_progress": mining_records,
		"renewable_resource_cooldowns": renewable_records,
		"farm_crop_records": _farm_crop_records.duplicate(true),
		"farm_soil_fertility": _farm_soil_fertility.duplicate(true),
		"rainwater_units": _rainwater_units,
		"rainwater_capacity_tier": _rainwater_capacity_tier,
		"rainwater_collection_progress": _rainwater_collection_progress,
		"base_storage_inventory": _base_storage_inventory.duplicate(true),
		"base_power_battery_energy": _power_battery_energy,
		"solar_generator_tier": _solar_generator_tier,
		"power_battery_tier": _power_battery_tier,
		"base_power_network_enabled": _power_network_enabled,
		"base_power_priority_mode": _power_priority_mode,
		"production_stations": get_production_persistent_state(),
		"production_automation_enabled": _production_automation_enabled,
		"factory_conveyor_cargo": _factory_conveyor_cargo.duplicate(true),
		"factory_conveyor_next_id": _next_factory_conveyor_cargo_id,
		"factory_sort_mode": _factory_sort_mode,
		"factory_sort_next_station": _factory_sort_next_station,
		"factory_route_enabled": _factory_route_enabled.duplicate(true),
		"auto_irrigation_enabled": _irrigation_enabled,
		"season_index": _season_index,
		"season_elapsed_seconds": _season_elapsed_seconds,
		"season_saved_at_unix": now_unix,
		"discovered_creatures": discovered_records,
		"tamed_creatures": tamed_records,
		"transported_creatures": transported_records,
		"placed_buildings": _placed_building_records.duplicate(true)
	}


func load_persistent_state(state: Dictionary) -> bool:
	if state.is_empty():
		return false
	var saved_seed = state.get("world_seed", world_seed)
	if saved_seed is int or saved_seed is float:
		world_seed = int(saved_seed)
	_rift_anchor_activated = bool(state.get("rift_anchor_activated", false))
	_base_storage_inventory.clear()
	var base_storage_value = state.get("base_storage_inventory", {})
	if base_storage_value is Dictionary:
		var remaining_storage := BASE_STORAGE_CAPACITY_UNITS
		for resource_kind in BASE_STORAGE_RESOURCE_ORDER:
			var stored_amount := clampi(int(base_storage_value.get(resource_kind, 0)), 0, 1000000)
			var item_weight := int(BASE_STORAGE_RESOURCE_WEIGHTS[resource_kind])
			var accepted_amount := mini(stored_amount, floori(float(remaining_storage) / float(item_weight)))
			if accepted_amount > 0:
				_base_storage_inventory[resource_kind] = accepted_amount
				remaining_storage -= accepted_amount * item_weight
	_rainwater_capacity_tier = clampi(int(state.get("rainwater_capacity_tier", 1)), 1, 2)
	_solar_generator_tier = clampi(int(state.get("solar_generator_tier", 1)), 1, SOLAR_GENERATOR_MAX_TIER)
	_power_battery_tier = clampi(int(state.get("power_battery_tier", 1)), 1, POWER_BATTERY_MAX_TIER)
	_power_battery_energy = clampf(float(state.get("base_power_battery_energy", BASE_POWER_STARTING_CHARGE)), 0.0, float(get_power_battery_capacity()))
	_power_network_enabled = bool(state.get("base_power_network_enabled", true))
	var saved_priority_mode := str(state.get("base_power_priority_mode", "balanced"))
	_power_priority_mode = saved_priority_mode if POWER_PRIORITY_MODES.has(saved_priority_mode) else "balanced"
	_restore_production_persistent_state(state.get("production_stations", {}))
	_factory_sort_mode = str(state.get("factory_sort_mode", "balanced"))
	if not FACTORY_SORT_MODES.has(_factory_sort_mode):
		_factory_sort_mode = "balanced"
	_factory_sort_next_station = str(state.get("factory_sort_next_station", "grain_mill"))
	if _factory_sort_next_station not in PRODUCTION_STATION_IDS:
		_factory_sort_next_station = "grain_mill"
	_factory_route_enabled = {
		"grain_mill_input": true,
		"grain_mill_output": true,
		"field_fabricator_input": true,
		"field_fabricator_output": true
	}
	var saved_route_states = state.get("factory_route_enabled", {})
	if saved_route_states is Dictionary:
		for route_key in _factory_route_enabled.keys():
			_factory_route_enabled[route_key] = bool(saved_route_states.get(route_key, true))
	_restore_factory_conveyor_cargo(state.get("factory_conveyor_cargo", []), state.get("factory_conveyor_next_id", 1))
	_sync_factory_route_visuals()
	_production_automation_enabled = bool(state.get("production_automation_enabled", false))
	_production_automation_elapsed = 0.0
	if _production_automation_enabled:
		_set_automated_station_running(true)
	_power_status_elapsed = 0.0
	_placed_building_records.clear()
	var building_value = state.get("placed_buildings", [])
	if building_value is Array:
		for entry in building_value:
			if _placed_building_records.size() >= MAX_PLAYER_BUILDINGS:
				break
			if not entry is Dictionary:
				continue
			var piece_type := str(entry.get("type", ""))
			if piece_type not in BUILDING_COSTS:
				continue
			var cell_x := clampi(int(entry.get("cell_x", 0)), -120, 120)
			var cell_z := clampi(int(entry.get("cell_z", 0)), -120, 120)
			var rotation_step := posmod(int(entry.get("rotation_step", 0)), 4)
			var duplicate_found := false
			for existing in _placed_building_records:
				if str(existing.get("type", "")) == piece_type and int(existing.get("cell_x", 99999)) == cell_x and int(existing.get("cell_z", 99999)) == cell_z:
					duplicate_found = true
					break
			if not duplicate_found:
				_placed_building_records.append({
					"type": piece_type,
					"cell_x": cell_x,
					"cell_z": cell_z,
					"rotation_step": rotation_step
				})

	_collected_resource_ids.clear()
	var collected_value = state.get("collected_resource_ids", [])
	if collected_value is Array:
		for resource_id_value in collected_value:
			var resource_id := str(resource_id_value)
			if not resource_id.is_empty():
				_collected_resource_ids[resource_id] = true

	_resource_mining_hits.clear()
	var mining_value = state.get("resource_mining_progress", [])
	if mining_value is Array:
		for entry in mining_value:
			if not entry is Dictionary:
				continue
			var resource_id := str(entry.get("id", ""))
			var hits_applied := clampi(int(entry.get("hits", 0)), 0, 3)
			if not resource_id.is_empty() and hits_applied > 0 and not _collected_resource_ids.has(resource_id):
				_resource_mining_hits[resource_id] = hits_applied

	_renewable_resource_ready_at.clear()
	var renewable_value = state.get("renewable_resource_cooldowns", [])
	var now_unix := int(Time.get_unix_time_from_system())
	if renewable_value is Array:
		for entry in renewable_value:
			if not entry is Dictionary:
				continue
			var resource_id := str(entry.get("id", ""))
			var ready_at := int(entry.get("ready_at_unix", 0))
			if not resource_id.is_empty() and ready_at > now_unix and ready_at <= now_unix + 604800:
				_renewable_resource_ready_at[resource_id] = ready_at

	_farm_crop_records.clear()
	var farm_value = state.get("farm_crop_records", {})
	if farm_value is Dictionary:
		for plot_id_value in farm_value:
			var plot_id := str(plot_id_value)
			var crop_value = farm_value[plot_id_value]
			if plot_id in ["starter_plot_1", "starter_plot_2", "starter_plot_3"] and crop_value is Dictionary:
				var planted_at := int(crop_value.get("planted_at_unix", 0))
				var watered_at := int(crop_value.get("watered_at_unix", 0))
				var crop_type := str(crop_value.get("crop_type", "carrot"))
				if not CROP_DEFINITIONS.has(crop_type):
					crop_type = "carrot"
				var growth_seconds := clampi(int(crop_value.get("growth_seconds", 240)), 120, 900)
				if planted_at > 0 and planted_at <= now_unix and watered_at >= 0 and watered_at <= now_unix:
					var restored_record := {
						"crop_type": crop_type,
						"planted_at_unix": planted_at,
						"watered_at_unix": watered_at,
						"growth_seconds": growth_seconds
					}
					if watered_at > 0:
						var saved_ready_at := int(crop_value.get("ready_at_unix", watered_at + growth_seconds))
						restored_record["ready_at_unix"] = clampi(saved_ready_at, watered_at + 120, watered_at + 900)
					_farm_crop_records[plot_id] = restored_record

	_farm_soil_fertility.clear()
	var soil_value = state.get("farm_soil_fertility", {})
	if soil_value is Dictionary:
		for plot_id_value in soil_value:
			var plot_id := str(plot_id_value)
			if plot_id in ["starter_plot_1", "starter_plot_2", "starter_plot_3"]:
				var fertility := clampi(int(soil_value[plot_id_value]), 0, 2)
				if fertility > 0:
					_farm_soil_fertility[plot_id] = fertility

	_rainwater_units = clampi(int(state.get("rainwater_units", 0)), 0, get_rainwater_capacity())
	_rainwater_collection_progress = clampf(float(state.get("rainwater_collection_progress", 0.0)), 0.0, RAINWATER_SECONDS_PER_UNIT)
	if _rainwater_units >= get_rainwater_capacity():
		_rainwater_collection_progress = 0.0
	_irrigation_enabled = bool(state.get("auto_irrigation_enabled", true))
	_auto_irrigation_elapsed = 0.0
	_season_index = clampi(int(state.get("season_index", 0)), 0, SEASON_NAMES.size() - 1)
	_season_elapsed_seconds = clampf(float(state.get("season_elapsed_seconds", 0.0)), 0.0, SEASON_LENGTH_SECONDS)
	var season_saved_at := int(state.get("season_saved_at_unix", now_unix))
	var offline_seconds := clampi(now_unix - season_saved_at, 0, 2592000)
	_season_elapsed_seconds += float(offline_seconds)
	_normalize_season_clock()

	_discovered_creatures.clear()
	var discovered_value = state.get("discovered_creatures", [])
	if discovered_value is Array:
		for entry in discovered_value:
			if not entry is Dictionary:
				continue
			var species_id := str(entry.get("species_id", ""))
			var display_name := str(entry.get("display_name", ""))
			if not species_id.is_empty() and not display_name.is_empty():
				_discovered_creatures[species_id] = display_name

	_tamed_creature_records.clear()
	var tamed_value = state.get("tamed_creatures", [])
	if tamed_value is Array:
		for entry in tamed_value:
			if not entry is Dictionary:
				continue
			var creature_id := str(entry.get("id", ""))
			var species_id := str(entry.get("species_id", ""))
			var display_name := str(entry.get("display_name", ""))
			var position_value = entry.get("position", [])
			if creature_id.is_empty() or species_id not in ["mossback", "ridgehorn"] or display_name.is_empty():
				continue
			if not _is_saved_position_array(position_value):
				continue
			_tamed_creature_records[creature_id] = {
				"species_id": species_id,
				"display_name": display_name,
				"training_level": clampi(int(entry.get("training_level", 0)), 0, 2),
				"current_position": _position_from_save_array(position_value),
				"stays": bool(entry.get("stays", false))
			}

	_transported_creature_records.clear()
	var transported_value = state.get("transported_creatures", [])
	if transported_value is Array:
		for entry in transported_value:
			if not entry is Dictionary:
				continue
			var creature_id := str(entry.get("id", ""))
			var species_id := str(entry.get("species_id", ""))
			var display_name := str(entry.get("display_name", ""))
			var status := str(entry.get("status", ""))
			var origin_value = entry.get("origin_position", [])
			if creature_id.is_empty() or species_id not in ["mossback", "ridgehorn"] or display_name.is_empty():
				continue
			if status not in ["carried", "released"] or not _is_saved_position_array(origin_value):
				continue
			var record := {
				"id": creature_id,
				"species_id": species_id,
				"display_name": display_name,
				"origin_position": _position_from_save_array(origin_value),
				"status": status
			}
			if status == "released":
				var release_value = entry.get("release_position", [])
				if not _is_saved_position_array(release_value):
					continue
				record["release_position"] = _position_from_save_array(release_value)
			_transported_creature_records[creature_id] = record
	return true




func get_base_storage_capacity_units() -> int:
	return BASE_STORAGE_CAPACITY_UNITS


func get_base_storage_count(resource_kind: String) -> int:
	if not BASE_STORAGE_RESOURCE_WEIGHTS.has(resource_kind):
		return 0
	return int(_base_storage_inventory.get(resource_kind, 0))


func get_base_storage_used_units() -> int:
	var used := 0
	for resource_kind in _base_storage_inventory:
		used += int(_base_storage_inventory[resource_kind]) * int(BASE_STORAGE_RESOURCE_WEIGHTS.get(resource_kind, 0))
	return used


func get_factory_conveyor_reserved_units() -> int:
	var reserved := 0
	for cargo in _factory_conveyor_cargo:
		if str(cargo.get("direction", "output")) != "output":
			continue
		var resource_id := str(cargo.get("resource_id", ""))
		var quantity := maxi(int(cargo.get("quantity", 0)), 0)
		reserved += quantity * int(BASE_STORAGE_RESOURCE_WEIGHTS.get(resource_id, 0))
	return reserved


func get_factory_conveyor_cargo_count() -> int:
	return _factory_conveyor_cargo.size()


func get_factory_conveyor_status() -> String:
	return "CONVEYOR CARGO %d/%d  |  STORAGE RESERVED %dU" % [
		_factory_conveyor_cargo.size(), FACTORY_CONVEYOR_MAX_CARGO, get_factory_conveyor_reserved_units()
	]


func get_base_storage_available_units() -> int:
	return maxi(BASE_STORAGE_CAPACITY_UNITS - get_base_storage_used_units() - get_factory_conveyor_reserved_units(), 0)


func get_base_storage_status() -> String:
	return "BASE STORAGE  %d/%d UNITS  |  %dU IN TRANSIT" % [
		get_base_storage_used_units(), BASE_STORAGE_CAPACITY_UNITS, get_factory_conveyor_reserved_units()
	]


func get_solar_generator_tier() -> int:
	return _solar_generator_tier


func get_power_battery_tier() -> int:
	return _power_battery_tier


func get_power_battery_capacity() -> int:
	return int(POWER_BATTERY_CAPACITY_BY_TIER.get(_power_battery_tier, POWER_BATTERY_CAPACITY_BY_TIER[1]))


func get_power_battery_energy() -> float:
	return _power_battery_energy


func is_power_network_enabled() -> bool:
	return _power_network_enabled


func get_solar_generation_rate() -> float:
	return float(SOLAR_GENERATION_RATE_BY_TIER.get(_solar_generator_tier, SOLAR_GENERATION_RATE_BY_TIER[1]))


func get_solar_generation_factor() -> float:
	if not is_instance_valid(_environment_source) or not _environment_source.has_method("get_solar_generation_factor"):
		return 0.0
	return clampf(float(_environment_source.call("get_solar_generation_factor")), 0.0, 1.0)


func get_power_system_status() -> String:
	var grid_state := "ON" if _power_network_enabled else "OFF"
	return "GRID %s  |  BATTERY T%d %d/%d  |  SOLAR T%d %.2f/s  |  SUN %d%%  |  PRIORITY %s" % [
		grid_state, _power_battery_tier, roundi(_power_battery_energy), get_power_battery_capacity(),
		_solar_generator_tier, get_solar_generation_rate(), roundi(get_solar_generation_factor() * 100.0),
		get_power_priority_label()
	]


func _update_base_power(delta: float) -> void:
	var safe_delta := maxf(delta, 0.0)
	if safe_delta > 0.0:
		var solar_factor := get_solar_generation_factor()
		if solar_factor > 0.0 and _power_battery_energy < float(get_power_battery_capacity()):
			_power_battery_energy = minf(
				float(get_power_battery_capacity()),
				_power_battery_energy + get_solar_generation_rate() * solar_factor * safe_delta
			)
		_update_production_queues(safe_delta)
		_power_status_elapsed += safe_delta
		if _power_status_elapsed >= 1.0:
			_power_status_elapsed = fposmod(_power_status_elapsed, 1.0)
			power_status_changed.emit(get_power_system_status())



func _format_power_upgrade_cost(costs: Dictionary) -> String:
	var parts: Array[String] = []
	for resource_kind in costs:
		parts.append("%d %s" % [int(costs[resource_kind]), str(resource_kind).replace("_", " ").to_upper()])
	return " + ".join(parts)


func get_solar_upgrade_label() -> String:
	if _solar_generator_tier >= SOLAR_GENERATOR_MAX_TIER:
		return "SOLAR GENERATOR T%d  /  MAX LEVEL  /  %s" % [_solar_generator_tier, get_power_system_status()]
	var next_tier := _solar_generator_tier + 1
	var costs: Dictionary = SOLAR_GENERATOR_UPGRADE_COSTS[next_tier]
	return "UPGRADE SOLAR T%d  /  COST %s  /  OUTPUT %.2f/s" % [
		next_tier, _format_power_upgrade_cost(costs), float(SOLAR_GENERATION_RATE_BY_TIER[next_tier])
	]


func get_power_battery_upgrade_label() -> String:
	if _power_battery_tier >= POWER_BATTERY_MAX_TIER:
		return "BATTERY T%d  /  MAX LEVEL  /  CAPACITY %d" % [_power_battery_tier, get_power_battery_capacity()]
	var next_tier := _power_battery_tier + 1
	var costs: Dictionary = POWER_BATTERY_UPGRADE_COSTS[next_tier]
	return "UPGRADE BATTERY T%d  /  COST %s  /  CAPACITY %d" % [
		next_tier, _format_power_upgrade_cost(costs), int(POWER_BATTERY_CAPACITY_BY_TIER[next_tier])
	]


func _consume_power_upgrade_cost(actor: Node, costs: Dictionary, system_label: String) -> bool:
	if not is_instance_valid(actor) or not actor.has_method("get_carried_resource_count") or not actor.has_method("remove_carried_resource"):
		_notify_power_actor(actor, system_label + "  /  VALID RESOURCE PACK REQUIRED")
		return false
	for resource_kind in costs:
		var resource_id := str(resource_kind)
		if not BASE_STORAGE_RESOURCE_WEIGHTS.has(resource_id):
			_notify_power_actor(actor, "UNKNOWN UPGRADE MATERIAL  /  " + resource_id.to_upper())
			return false
		var required := int(costs[resource_kind])
		var carried := int(actor.call("get_carried_resource_count", resource_id))
		var stored := get_base_storage_count(resource_id)
		if carried + stored < required:
			_notify_power_actor(actor, "%s NEEDS %d %s  /  PACK %d + BASE %d" % [
				system_label, required, resource_id.replace("_", " ").to_upper(), carried, stored
			])
			return false

	# Validate every resource before consuming the first one.
	for resource_kind in costs:
		var resource_id := str(resource_kind)
		var remaining := int(costs[resource_kind])
		var carried := int(actor.call("get_carried_resource_count", resource_id))
		var from_pack := mini(carried, remaining)
		if from_pack > 0:
			if not bool(actor.call("remove_carried_resource", resource_id, from_pack)):
				_notify_power_actor(actor, "PACK CHANGED  /  UPGRADE CANCELLED")
				return false
			remaining -= from_pack
		if remaining > 0:
			var stored := get_base_storage_count(resource_id)
			if stored < remaining:
				_notify_power_actor(actor, "BASE STORAGE CHANGED  /  UPGRADE CANCELLED")
				return false
			var remaining_stored := stored - remaining
			if remaining_stored > 0:
				_base_storage_inventory[resource_id] = remaining_stored
			else:
				_base_storage_inventory.erase(resource_id)
	return true


func upgrade_solar_generator(actor: Node) -> bool:
	if _solar_generator_tier >= SOLAR_GENERATOR_MAX_TIER:
		_notify_power_actor(actor, "SOLAR GENERATOR ALREADY AT MAX TIER")
		return false
	var next_tier := _solar_generator_tier + 1
	var costs: Dictionary = SOLAR_GENERATOR_UPGRADE_COSTS[next_tier]
	if not _consume_power_upgrade_cost(actor, costs, "SOLAR GENERATOR UPGRADE"):
		_notify_power_actor(actor, get_solar_upgrade_label())
		return false
	_solar_generator_tier = next_tier
	_notify_power_actor(actor, "SOLAR ARRAY UPGRADED TO T%d  /  OUTPUT %.2f POWER/SEC" % [
		_solar_generator_tier, get_solar_generation_rate()
	])
	power_status_changed.emit(get_power_system_status())
	return true


func upgrade_power_battery(actor: Node) -> bool:
	if _power_battery_tier >= POWER_BATTERY_MAX_TIER:
		_notify_power_actor(actor, "POWER BATTERY ALREADY AT MAX TIER")
		return false
	var next_tier := _power_battery_tier + 1
	var costs: Dictionary = POWER_BATTERY_UPGRADE_COSTS[next_tier]
	if not _consume_power_upgrade_cost(actor, costs, "POWER BATTERY UPGRADE"):
		_notify_power_actor(actor, get_power_battery_upgrade_label())
		return false
	_power_battery_tier = next_tier
	# Preserve existing charge; a capacity upgrade does not add free energy.
	_power_battery_energy = clampf(_power_battery_energy, 0.0, float(get_power_battery_capacity()))
	_notify_power_actor(actor, "BATTERY UPGRADED TO T%d  /  CAPACITY %d  /  STORED %d" % [
		_power_battery_tier, get_power_battery_capacity(), roundi(_power_battery_energy)
	])
	power_status_changed.emit(get_power_system_status())
	return true


func consume_base_power(amount: float, actor: Node = null, consumer_id: String = "") -> bool:
	var safe_amount := maxf(amount, 0.0)
	if safe_amount <= 0.0:
		return false
	if consumer_id not in ["grain_mill", "field_fabricator"]:
		_notify_power_actor(actor, "UNKNOWN POWER LOAD  /  REQUEST REJECTED")
		return false
	if not _power_network_enabled:
		_notify_power_actor(actor, "POWER GRID OFF  /  ENABLE IT AT THE DISTRIBUTION BOARD")
		return false
	if _power_priority_mode != "balanced" and consumer_id != _power_priority_mode and _power_battery_energy - safe_amount < POWER_PRIORITY_RESERVE:
		_notify_power_actor(actor, "POWER RESERVED  /  %s HAS PRIORITY" % get_power_priority_label())
		return false
	if _power_battery_energy + 0.0001 < safe_amount:
		_notify_power_actor(actor, "POWER LOW  /  WAIT FOR SOLAR CHARGING")
		return false
	_power_battery_energy = maxf(_power_battery_energy - safe_amount, 0.0)
	power_status_changed.emit(get_power_system_status())
	return true


func get_power_priority_mode() -> String:
	return _power_priority_mode


func get_power_priority_label() -> String:
	match _power_priority_mode:
		"grain_mill":
			return "MILL"
		"field_fabricator":
			return "FABRICATOR"
		_:
			return "BALANCED"



func get_production_queue_count(station_id: String) -> int:
	var state: Dictionary = _production_station_state.get(station_id, {})
	var jobs = state.get("jobs", [])
	return jobs.size() if jobs is Array else 0


func get_production_input_used_units(station_id: String) -> int:
	var recipe: Dictionary = PRODUCTION_RECIPES.get(station_id, {})
	var state: Dictionary = _production_station_state.get(station_id, {})
	var jobs = state.get("jobs", [])
	if recipe.is_empty() or not jobs is Array:
		return 0
	var input_costs: Dictionary = recipe.get("inputs", {})
	var used_units := 0
	for job_id in jobs:
		if str(job_id) != str(recipe.get("recipe_id", "")):
			continue
		for resource_kind in input_costs:
			used_units += int(input_costs[resource_kind]) * int(BASE_STORAGE_RESOURCE_WEIGHTS.get(str(resource_kind), 1))
	var input_buffer: Dictionary = state.get("input_buffer", {})
	for resource_kind in input_costs:
		var resource_id := str(resource_kind)
		used_units += maxi(int(input_buffer.get(resource_id, 0)), 0) * int(BASE_STORAGE_RESOURCE_WEIGHTS.get(resource_id, 1))
	for cargo in _factory_conveyor_cargo:
		if str(cargo.get("direction", "output")) != "input" or str(cargo.get("station_id", "")) != station_id:
			continue
		var cargo_resource := str(cargo.get("resource_id", ""))
		used_units += maxi(int(cargo.get("quantity", 0)), 0) * int(BASE_STORAGE_RESOURCE_WEIGHTS.get(cargo_resource, 0))
	return used_units


func get_production_output_used_units(station_id: String) -> int:
	var recipe: Dictionary = PRODUCTION_RECIPES.get(station_id, {})
	var state: Dictionary = _production_station_state.get(station_id, {})
	if recipe.is_empty():
		return 0
	var output_resource := str(recipe.get("output", ""))
	var output_buffer: Dictionary = state.get("output_buffer", {})
	return int(output_buffer.get(output_resource, 0)) * int(BASE_STORAGE_RESOURCE_WEIGHTS.get(output_resource, 1))


func get_production_output_count(station_id: String) -> int:
	var recipe: Dictionary = PRODUCTION_RECIPES.get(station_id, {})
	var state: Dictionary = _production_station_state.get(station_id, {})
	if recipe.is_empty():
		return 0
	var output_resource := str(recipe.get("output", ""))
	var output_buffer: Dictionary = state.get("output_buffer", {})
	return int(output_buffer.get(output_resource, 0))


func is_production_station_running(station_id: String) -> bool:
	var state: Dictionary = _production_station_state.get(station_id, {})
	return bool(state.get("running", false))


func get_production_station_status(station_id: String) -> String:
	var recipe: Dictionary = PRODUCTION_RECIPES.get(station_id, {})
	var state: Dictionary = _production_station_state.get(station_id, {})
	if recipe.is_empty() or state.is_empty():
		return "UNKNOWN PRODUCTION STATION"
	var run_label := "RUNNING" if bool(state.get("running", false)) else "STOPPED"
	var jobs := get_production_queue_count(station_id)
	var input_units := get_production_input_used_units(station_id)
	var output_units := get_production_output_used_units(station_id)
	var note := "IDLE"
	if jobs > 0:
		if output_units + int(BASE_STORAGE_RESOURCE_WEIGHTS.get(str(recipe.get("output", "")), 1)) > PRODUCTION_OUTPUT_CAPACITY_UNITS:
			note = "OUTPUT FULL"
		elif not _power_network_enabled:
			note = "WAITING FOR GRID"
		elif not bool(state.get("power_paid", false)) and _power_battery_energy < float(recipe.get("power_cost", 0.0)):
			note = "WAITING FOR POWER"
		elif bool(state.get("running", false)):
			note = "PROCESSING"
		else:
			note = "PAUSED"
	elif int(state.get("pending_input_jobs", 0)) > 0:
		note = "INPUT BELT DELIVERING"
	elif get_production_output_count(station_id) > 0:
		note = "OUTPUT READY"
	return "%s  |  JOBS %d/%d  |  INPUT %d/%dU  |  OUTPUT %d/%dU  |  %s" % [
		run_label, jobs, PRODUCTION_JOB_LIMIT, input_units, PRODUCTION_INPUT_CAPACITY_UNITS,
		output_units, PRODUCTION_OUTPUT_CAPACITY_UNITS, note
	]


func get_production_station_interaction_label(station_id: String) -> String:
	var recipe: Dictionary = PRODUCTION_RECIPES.get(station_id, {})
	if recipe.is_empty():
		return "UNKNOWN PRODUCTION STATION"
	var output_resource := str(recipe.get("output", ""))
	var output_count := get_production_output_count(station_id)
	if output_count > 0:
		return "Collect %d %s  /  OUTPUT %d/%dU" % [
			output_count, output_resource.replace("_", " ").to_upper(),
			get_production_output_used_units(station_id), PRODUCTION_OUTPUT_CAPACITY_UNITS
		]
	return "Queue 1 %s batch  /  JOBS %d/%d  /  INPUT %d/%dU" % [
		output_resource.replace("_", " ").to_upper(), get_production_queue_count(station_id),
		PRODUCTION_JOB_LIMIT, get_production_input_used_units(station_id), PRODUCTION_INPUT_CAPACITY_UNITS
	]


func interact_with_production_station(actor: Node, station_id: String) -> bool:
	if not is_instance_valid(actor) or not PRODUCTION_RECIPES.has(station_id):
		return false
	if get_production_output_count(station_id) > 0:
		return collect_production_output(actor, station_id)
	return queue_production_job(actor, station_id)


func queue_production_job(actor: Node, station_id: String) -> bool:
	var recipe: Dictionary = PRODUCTION_RECIPES.get(station_id, {})
	var state: Dictionary = _production_station_state.get(station_id, {})
	if not is_instance_valid(actor) or recipe.is_empty() or state.is_empty():
		return false
	if not actor.has_method("get_carried_resource_count") or not actor.has_method("remove_carried_resource"):
		_notify_power_actor(actor, "PRODUCTION QUEUE NEEDS A VALID RESOURCE PACK")
		return false
	var jobs: Array = state.get("jobs", [])
	if jobs.size() + int(state.get("pending_input_jobs", 0)) >= PRODUCTION_JOB_LIMIT:
		_notify_power_actor(actor, "PRODUCTION QUEUE FULL  /  WAIT OR COLLECT OUTPUT")
		return false
	var input_costs: Dictionary = recipe.get("inputs", {})
	var input_units := 0
	for resource_kind in input_costs:
		var required := int(input_costs[resource_kind])
		input_units += required * int(BASE_STORAGE_RESOURCE_WEIGHTS.get(str(resource_kind), 1))
		var carried := int(actor.call("get_carried_resource_count", str(resource_kind)))
		var stored := get_base_storage_count(str(resource_kind))
		if carried + stored < required:
			_notify_power_actor(actor, "QUEUE NEEDS %d %s  /  PACK %d + BASE %d" % [
				required, str(resource_kind).replace("_", " ").to_upper(), carried, stored
			])
			return false
	if get_production_input_used_units(station_id) + input_units > PRODUCTION_INPUT_CAPACITY_UNITS:
		_notify_power_actor(actor, "PRODUCTION INPUT BUFFER FULL  /  %d UNIT LIMIT" % PRODUCTION_INPUT_CAPACITY_UNITS)
		return false

	# Validate the entire recipe before removing any input.
	for resource_kind in input_costs:
		var remaining := int(input_costs[resource_kind])
		var carried_amount := int(actor.call("get_carried_resource_count", str(resource_kind)))
		var from_pack := mini(carried_amount, remaining)
		if from_pack > 0:
			if not bool(actor.call("remove_carried_resource", str(resource_kind), from_pack)):
				_notify_power_actor(actor, "PACK CHANGED  /  BATCH NOT QUEUED")
				return false
			remaining -= from_pack
		if remaining > 0:
			var stored_amount := get_base_storage_count(str(resource_kind))
			if stored_amount < remaining:
				_notify_power_actor(actor, "BASE STORAGE CHANGED  /  BATCH NOT QUEUED")
				return false
			var remaining_stored := stored_amount - remaining
			if remaining_stored > 0:
				_base_storage_inventory[str(resource_kind)] = remaining_stored
			else:
				_base_storage_inventory.erase(str(resource_kind))
	jobs.append(str(recipe.get("recipe_id", "")))
	state["jobs"] = jobs
	_production_station_state[station_id] = state
	_notify_power_actor(actor, "QUEUED 1 %s  /  %s" % [
		str(recipe.get("output", "")).replace("_", " ").to_upper(),
		get_production_station_status(station_id)
	])
	return true


func collect_production_output(actor: Node, station_id: String) -> bool:
	var recipe: Dictionary = PRODUCTION_RECIPES.get(station_id, {})
	var state: Dictionary = _production_station_state.get(station_id, {})
	if not is_instance_valid(actor) or recipe.is_empty() or state.is_empty():
		return false
	if not actor.has_method("add_carried_resource"):
		return false
	var output_resource := str(recipe.get("output", ""))
	var output_buffer: Dictionary = state.get("output_buffer", {})
	var available := int(output_buffer.get(output_resource, 0))
	if available <= 0:
		_notify_power_actor(actor, "NO FINISHED OUTPUT  /  RUN A QUEUED JOB FIRST")
		return false
	if not bool(actor.call("add_carried_resource", output_resource, 1)):
		_notify_power_actor(actor, "PACK COULD NOT ACCEPT OUTPUT  /  BUFFER UNCHANGED")
		return false
	if available > 1:
		output_buffer[output_resource] = available - 1
	else:
		output_buffer.erase(output_resource)
	state["output_buffer"] = output_buffer
	_production_station_state[station_id] = state
	_notify_power_actor(actor, "COLLECTED 1 %s  /  %s" % [
		output_resource.replace("_", " ").to_upper(), get_production_station_status(station_id)
	])
	return true


func toggle_production_station(station_id: String, actor: Node = null) -> bool:
	if not PRODUCTION_RECIPES.has(station_id):
		return false
	var state: Dictionary = _production_station_state.get(station_id, {})
	if state.is_empty():
		return false
	state["running"] = not bool(state.get("running", false))
	_production_station_state[station_id] = state
	var station_label := "GRAIN MILL" if station_id == "grain_mill" else "FIELD FABRICATOR"
	_notify_power_actor(actor, "%s  /  %s  /  %s" % [
		station_label, "STARTED" if bool(state["running"]) else "STOPPED",
		get_production_station_status(station_id)
	])
	return true


func _update_production_queues(delta: float) -> void:
	if delta <= 0.0:
		return
	for station_id in PRODUCTION_STATION_IDS:
		var recipe: Dictionary = PRODUCTION_RECIPES[station_id]
		var state: Dictionary = _production_station_state.get(station_id, {})
		if state.is_empty() or not bool(state.get("running", false)):
			continue
		var jobs: Array = state.get("jobs", [])
		if jobs.is_empty():
			continue
		var output_resource := str(recipe.get("output", ""))
		var output_weight := int(BASE_STORAGE_RESOURCE_WEIGHTS.get(output_resource, 1))
		if get_production_output_used_units(station_id) + output_weight > PRODUCTION_OUTPUT_CAPACITY_UNITS:
			continue
		if not bool(state.get("power_paid", false)):
			if not consume_base_power(float(recipe.get("power_cost", 0.0)), null, str(recipe.get("consumer_id", ""))):
				continue
			state["power_paid"] = true
		var duration := maxf(float(recipe.get("duration_seconds", 1.0)), 0.1)
		var progress := float(state.get("progress_seconds", 0.0)) + delta
		if progress >= duration:
			var output_buffer: Dictionary = state.get("output_buffer", {})
			output_buffer[output_resource] = int(output_buffer.get(output_resource, 0)) + 1
			jobs.pop_front()
			state["jobs"] = jobs
			state["output_buffer"] = output_buffer
			state["progress_seconds"] = 0.0
			state["power_paid"] = false
		else:
			state["progress_seconds"] = progress
		_production_station_state[station_id] = state


func _restore_production_persistent_state(value: Variant) -> void:
	_production_station_state = {
		"grain_mill": {"running": false, "jobs": [], "progress_seconds": 0.0, "power_paid": false, "input_buffer": {}, "pending_input_jobs": 0, "output_buffer": {}},
		"field_fabricator": {"running": false, "jobs": [], "progress_seconds": 0.0, "power_paid": false, "input_buffer": {}, "pending_input_jobs": 0, "output_buffer": {}}
	}
	if not value is Dictionary:
		return
	for station_id in PRODUCTION_STATION_IDS:
		var recipe: Dictionary = PRODUCTION_RECIPES[station_id]
		var saved_state = value.get(station_id, {})
		if not saved_state is Dictionary:
			continue
		var input_costs: Dictionary = recipe.get("inputs", {})
		var restored_jobs: Array = []
		var saved_jobs = saved_state.get("jobs", [])
		var job_input_units := 0
		for resource_kind in input_costs:
			job_input_units += int(input_costs[resource_kind]) * int(BASE_STORAGE_RESOURCE_WEIGHTS.get(str(resource_kind), 1))
		if saved_jobs is Array:
			for job_id in saved_jobs:
				if restored_jobs.size() >= PRODUCTION_JOB_LIMIT:
					break
				if str(job_id) != str(recipe.get("recipe_id", "")):
					continue
				if (restored_jobs.size() + 1) * job_input_units > PRODUCTION_INPUT_CAPACITY_UNITS:
					break
				restored_jobs.append(str(recipe.get("recipe_id", "")))
		var input_buffer: Dictionary = {}
		var saved_input_buffer = saved_state.get("input_buffer", {})
		var input_units_remaining := maxi(PRODUCTION_INPUT_CAPACITY_UNITS - restored_jobs.size() * job_input_units, 0)
		if saved_input_buffer is Dictionary:
			for resource_kind in input_costs:
				var resource_id := str(resource_kind)
				var resource_weight := int(BASE_STORAGE_RESOURCE_WEIGHTS.get(resource_id, 1))
				var wanted := clampi(int(saved_input_buffer.get(resource_id, 0)), 0, 1000000)
				var accepted := mini(wanted, floori(float(input_units_remaining) / float(resource_weight)))
				if accepted > 0:
					input_buffer[resource_id] = accepted
					input_units_remaining -= accepted * resource_weight
		var output_resource := str(recipe.get("output", ""))
		var output_weight := int(BASE_STORAGE_RESOURCE_WEIGHTS.get(output_resource, 1))
		var saved_output = saved_state.get("output_buffer", {})
		var saved_output_count := int(saved_output.get(output_resource, 0)) if saved_output is Dictionary else 0
		var accepted_output := mini(clampi(saved_output_count, 0, 1000000), floori(float(PRODUCTION_OUTPUT_CAPACITY_UNITS) / float(output_weight)))
		var duration := maxf(float(recipe.get("duration_seconds", 1.0)), 0.1)
		_production_station_state[station_id] = {
			"running": bool(saved_state.get("running", false)),
			"jobs": restored_jobs,
			"progress_seconds": clampf(float(saved_state.get("progress_seconds", 0.0)), 0.0, duration),
			"power_paid": bool(saved_state.get("power_paid", false)) if not restored_jobs.is_empty() else false,
			"input_buffer": input_buffer,
			"pending_input_jobs": clampi(int(saved_state.get("pending_input_jobs", 0)), 0, PRODUCTION_JOB_LIMIT - restored_jobs.size()),
			"output_buffer": {output_resource: accepted_output} if accepted_output > 0 else {}
		}
		if restored_jobs.is_empty():
			_production_station_state[station_id]["progress_seconds"] = 0.0


func get_production_persistent_state() -> Dictionary:
	return _production_station_state.duplicate(true)



func _can_store_base_resources(resources: Dictionary) -> bool:
	var required_units := 0
	for resource_kind in resources:
		var resource_id := str(resource_kind)
		if not BASE_STORAGE_RESOURCE_WEIGHTS.has(resource_id):
			return false
		var quantity := int(resources[resource_kind])
		if quantity < 0:
			return false
		required_units += quantity * int(BASE_STORAGE_RESOURCE_WEIGHTS[resource_id])
	return get_base_storage_available_units() >= required_units


func _store_base_resources(resources: Dictionary) -> bool:
	if not _can_store_base_resources(resources):
		return false
	for resource_kind in resources:
		var resource_id := str(resource_kind)
		var quantity := int(resources[resource_kind])
		if quantity <= 0:
			continue
		_base_storage_inventory[resource_id] = get_base_storage_count(resource_id) + quantity
	return true


func _auto_harvest_one_ready_crop() -> bool:
	for plot_id in STARTER_FARM_PLOT_IDS:
		var record: Dictionary = _farm_crop_records.get(plot_id, {})
		if record.is_empty() or get_farm_crop_remaining_seconds(plot_id) > 0:
			continue
		if int(record.get("watered_at_unix", 0)) <= 0:
			continue
		var crop_type := str(record.get("crop_type", "carrot"))
		var definition: Dictionary = CROP_DEFINITIONS.get(crop_type, CROP_DEFINITIONS["carrot"])
		var base_yield := int(definition.get("base_yield", 2))
		var harvest_quantity := 2 + get_farm_soil_fertility(plot_id) + maxi(base_yield - 2, 0)
		var food_resource := str(definition.get("food_resource", "farm_food"))
		var seed_resource := str(definition.get("seed_resource", "crop_seed"))
		var reward: Dictionary = {}
		reward[food_resource] = harvest_quantity
		reward[seed_resource] = 1
		reward["plant_scraps"] = 1
		if not _store_base_resources_preview_fits(reward):
			continue
		var harvested := harvest_farm_crop(plot_id)
		if harvested <= 0:
			continue
		reward[food_resource] = harvested
		if not _store_base_resources(reward):
			# This branch is defensive: the capacity was checked before the harvest.
			push_error("Automatic farm harvest lost its prevalidated storage capacity.")
			return false
		_try_auto_replant_crop(plot_id, crop_type, seed_resource)
		return true
	return false


func _store_base_resources_preview_fits(resources: Dictionary) -> bool:
	var required_units := 0
	for resource_kind in resources:
		var resource_id := str(resource_kind)
		if not BASE_STORAGE_RESOURCE_WEIGHTS.has(resource_id):
			return false
		var quantity := int(resources[resource_kind])
		if quantity < 0:
			return false
		required_units += quantity * int(BASE_STORAGE_RESOURCE_WEIGHTS[resource_id])
	return get_base_storage_available_units() >= required_units


func _try_auto_replant_crop(plot_id: String, crop_type: String, seed_resource: String) -> bool:
	if not _production_automation_enabled or not _irrigation_enabled or _rainwater_units <= 0:
		return false
	if not can_plant_farm_crop(plot_id, crop_type):
		return false
	if get_base_storage_count(seed_resource) <= 0:
		return false
	var seed_remaining := get_base_storage_count(seed_resource) - 1
	if seed_remaining > 0:
		_base_storage_inventory[seed_resource] = seed_remaining
	else:
		_base_storage_inventory.erase(seed_resource)
	if not plant_farm_crop(plot_id, crop_type):
		_base_storage_inventory[seed_resource] = get_base_storage_count(seed_resource) + 1
		return false
	if not water_farm_crop_from_irrigation(plot_id):
		_farm_crop_records.erase(plot_id)
		_base_storage_inventory[seed_resource] = get_base_storage_count(seed_resource) + 1
		return false
	return true


func _queue_production_job_from_base_storage(station_id: String) -> bool:
	var recipe: Dictionary = PRODUCTION_RECIPES.get(station_id, {})
	var state: Dictionary = _production_station_state.get(station_id, {})
	if recipe.is_empty() or state.is_empty() or not bool(state.get("running", false)):
		return false
	if not is_factory_route_enabled(station_id, "input"):
		return false
	var jobs: Array = state.get("jobs", [])
	var pending_jobs := int(state.get("pending_input_jobs", 0))
	if jobs.size() + pending_jobs >= PRODUCTION_JOB_LIMIT:
		return false
	var input_costs: Dictionary = recipe.get("inputs", {})
	var input_units := 0
	var cargo_needed := input_costs.size()
	for resource_kind in input_costs:
		var resource_id := str(resource_kind)
		var required := int(input_costs[resource_kind])
		input_units += required * int(BASE_STORAGE_RESOURCE_WEIGHTS.get(resource_id, 1))
		if get_base_storage_count(resource_id) < required:
			return false
	if input_costs.is_empty() or _factory_conveyor_cargo.size() + cargo_needed > FACTORY_CONVEYOR_MAX_CARGO:
		return false
	if get_production_input_used_units(station_id) + input_units > PRODUCTION_INPUT_CAPACITY_UNITS:
		return false

	# Reserve one complete recipe batch and validate all materials before removing any.
	var batch_sequence := _next_factory_conveyor_cargo_id
	var batch_id := "factory_batch_%d" % batch_sequence
	var new_cargo: Array[Dictionary] = []
	for resource_kind in input_costs:
		var resource_id := str(resource_kind)
		var quantity := int(input_costs[resource_kind])
		new_cargo.append({
			"id": "factory_cargo_%d" % _next_factory_conveyor_cargo_id,
			"sequence": _next_factory_conveyor_cargo_id,
			"batch_id": batch_id,
			"station_id": station_id,
			"direction": "input",
			"resource_id": resource_id,
			"quantity": quantity,
			"duration_seconds": FACTORY_INPUT_CONVEYOR_TRAVEL_SECONDS,
			"remaining_seconds": FACTORY_INPUT_CONVEYOR_TRAVEL_SECONDS
		})
		_next_factory_conveyor_cargo_id += 1
	for resource_kind in input_costs:
		var resource_id := str(resource_kind)
		var remaining := get_base_storage_count(resource_id) - int(input_costs[resource_kind])
		if remaining > 0:
			_base_storage_inventory[resource_id] = remaining
		else:
			_base_storage_inventory.erase(resource_id)
			# The ingredient now belongs to the in-transit cargo record.
	for cargo in new_cargo:
		_factory_conveyor_cargo.append(cargo)
	state["pending_input_jobs"] = pending_jobs + 1
	_production_station_state[station_id] = state
	_sync_factory_conveyor_visuals()
	return true


func _dispatch_one_production_output(station_id: String) -> bool:
	var recipe: Dictionary = PRODUCTION_RECIPES.get(station_id, {})
	var state: Dictionary = _production_station_state.get(station_id, {})
	if recipe.is_empty() or state.is_empty() or _factory_conveyor_cargo.size() >= FACTORY_CONVEYOR_MAX_CARGO:
		return false
	if not is_factory_route_enabled(station_id, "output"):
		return false
	var output_resource := str(recipe.get("output", ""))
	var output_buffer: Dictionary = state.get("output_buffer", {})
	var available := int(output_buffer.get(output_resource, 0))
	if available <= 0:
		return false
	var output_weight := int(BASE_STORAGE_RESOURCE_WEIGHTS.get(output_resource, 0))
	if output_weight <= 0 or get_base_storage_available_units() < output_weight:
		return false

	# Reserve the destination capacity before removing the machine output.
	var cargo_sequence := _next_factory_conveyor_cargo_id
	_next_factory_conveyor_cargo_id += 1
	_factory_conveyor_cargo.append({
		"id": "factory_cargo_%d" % cargo_sequence,
		"sequence": cargo_sequence,
		"station_id": station_id,
		"direction": "output",
		"resource_id": output_resource,
		"quantity": 1,
		"duration_seconds": FACTORY_CONVEYOR_TRAVEL_SECONDS,
		"remaining_seconds": FACTORY_CONVEYOR_TRAVEL_SECONDS
	})
	if available > 1:
		output_buffer[output_resource] = available - 1
	else:
		output_buffer.erase(output_resource)
	state["output_buffer"] = output_buffer
	_production_station_state[station_id] = state
	_sync_factory_conveyor_visuals()
	return true


func _update_factory_conveyors(delta: float) -> void:
	if delta <= 0.0:
		_sync_factory_conveyor_visuals()
		return
	for index in range(_factory_conveyor_cargo.size()):
		var cargo: Dictionary = _factory_conveyor_cargo[index]
		cargo["remaining_seconds"] = maxf(float(cargo.get("remaining_seconds", FACTORY_CONVEYOR_TRAVEL_SECONDS)) - delta, 0.0)
		_factory_conveyor_cargo[index] = cargo

	for index in range(_factory_conveyor_cargo.size() - 1, -1, -1):
		var cargo: Dictionary = _factory_conveyor_cargo[index]
		if float(cargo.get("remaining_seconds", 0.0)) > 0.0:
			continue
		var direction := str(cargo.get("direction", "output"))
		if direction == "input":
			_factory_conveyor_cargo.remove_at(index)
			if not _receive_factory_input_cargo(cargo):
				_factory_conveyor_cargo.append(cargo)
			continue
		if direction != "output":
			continue
		var resource_id := str(cargo.get("resource_id", ""))
		var quantity := clampi(int(cargo.get("quantity", 0)), 1, 1)
		var resource_weight := int(BASE_STORAGE_RESOURCE_WEIGHTS.get(resource_id, 0)) * quantity
		# Output cargo reserved this storage space at dispatch; retain it if delivery is rejected.
		if resource_weight <= 0 or get_base_storage_used_units() + get_factory_conveyor_reserved_units() > BASE_STORAGE_CAPACITY_UNITS:
			continue
		_factory_conveyor_cargo.remove_at(index)
		if not _store_base_resources({resource_id: quantity}):
			_factory_conveyor_cargo.append(cargo)
	_sync_factory_conveyor_visuals()


func _receive_factory_input_cargo(cargo: Dictionary) -> bool:
	var station_id := str(cargo.get("station_id", ""))
	var recipe: Dictionary = PRODUCTION_RECIPES.get(station_id, {})
	var state: Dictionary = _production_station_state.get(station_id, {})
	var resource_id := str(cargo.get("resource_id", ""))
	var input_costs: Dictionary = recipe.get("inputs", {})
	var quantity := clampi(int(cargo.get("quantity", 0)), 1, 8)
	if recipe.is_empty() or state.is_empty() or not input_costs.has(resource_id) or quantity <= 0:
		return false
	var resource_weight := int(BASE_STORAGE_RESOURCE_WEIGHTS.get(resource_id, 0)) * quantity
	if resource_weight <= 0 or get_production_input_used_units(station_id) + resource_weight > PRODUCTION_INPUT_CAPACITY_UNITS:
		return false
	var input_buffer: Dictionary = state.get("input_buffer", {})
	input_buffer[resource_id] = int(input_buffer.get(resource_id, 0)) + quantity
	state["input_buffer"] = input_buffer
	_production_station_state[station_id] = state
	_assemble_ready_factory_input_jobs(station_id)
	return true


func _assemble_ready_factory_input_jobs(station_id: String) -> int:
	var recipe: Dictionary = PRODUCTION_RECIPES.get(station_id, {})
	var state: Dictionary = _production_station_state.get(station_id, {})
	if recipe.is_empty() or state.is_empty():
		return 0
	var jobs: Array = state.get("jobs", [])
	var pending_jobs := int(state.get("pending_input_jobs", 0))
	var input_costs: Dictionary = recipe.get("inputs", {})
	var input_buffer: Dictionary = state.get("input_buffer", {})
	var assembled := 0
	while pending_jobs > 0 and jobs.size() < PRODUCTION_JOB_LIMIT:
		var ready := true
		for resource_kind in input_costs:
			var resource_id := str(resource_kind)
			if int(input_buffer.get(resource_id, 0)) < int(input_costs[resource_kind]):
				ready = false
				break
		if not ready:
			break
		for resource_kind in input_costs:
			var resource_id := str(resource_kind)
			var remaining := int(input_buffer.get(resource_id, 0)) - int(input_costs[resource_kind])
			if remaining > 0:
				input_buffer[resource_id] = remaining
			else:
				input_buffer.erase(resource_id)
		jobs.append(str(recipe.get("recipe_id", "")))
		pending_jobs -= 1
		assembled += 1
	state["jobs"] = jobs
	state["input_buffer"] = input_buffer
	state["pending_input_jobs"] = pending_jobs
	_production_station_state[station_id] = state
	return assembled

func _sync_factory_conveyor_visuals() -> void:
	if not is_instance_valid(_factory_conveyor_network) or not _factory_conveyor_network.has_method("set_cargo_records"):
		return
	var visual_records: Array = []
	for cargo in _factory_conveyor_cargo:
		var duration := maxf(float(cargo.get("duration_seconds", FACTORY_CONVEYOR_TRAVEL_SECONDS)), 0.1)
		var remaining := clampf(float(cargo.get("remaining_seconds", duration)), 0.0, duration)
		var visual_record: Dictionary = cargo.duplicate(true)
		visual_record["progress"] = clampf(1.0 - remaining / duration, 0.0, 1.0)
		visual_records.append(visual_record)
	_factory_conveyor_network.call("set_cargo_records", visual_records)


func _restore_factory_conveyor_cargo(value: Variant, next_id_value: Variant) -> void:
	_factory_conveyor_cargo.clear()
	_next_factory_conveyor_cargo_id = clampi(int(next_id_value), 1, 2147483000)
	if not value is Array:
		return
	var seen_ids: Dictionary = {}
	var input_batches: Dictionary = {}
	for entry in value:
		if _factory_conveyor_cargo.size() >= FACTORY_CONVEYOR_MAX_CARGO:
			break
		if not entry is Dictionary:
			continue
		var station_id := str(entry.get("station_id", ""))
		var recipe: Dictionary = PRODUCTION_RECIPES.get(station_id, {})
		var resource_id := str(entry.get("resource_id", ""))
		var direction := str(entry.get("direction", "output"))
		if recipe.is_empty():
			continue
		if direction == "output" and resource_id != str(recipe.get("output", "")):
			continue
		if direction == "input" and not recipe.get("inputs", {}).has(resource_id):
			continue
		if direction not in ["input", "output"]:
			continue
		var quantity := clampi(int(entry.get("quantity", 0)), 1, 8 if direction == "input" else 1)
		var weight := int(BASE_STORAGE_RESOURCE_WEIGHTS.get(resource_id, 0)) * quantity
		if weight <= 0:
			continue
		if direction == "output" and get_base_storage_available_units() < weight:
			continue
		if direction == "input" and get_production_input_used_units(station_id) + weight > PRODUCTION_INPUT_CAPACITY_UNITS:
			continue
		var sequence := clampi(int(entry.get("sequence", _next_factory_conveyor_cargo_id)), 1, 2147483000)
		var cargo_id := "factory_cargo_%d" % sequence
		if seen_ids.has(cargo_id):
			continue
		seen_ids[cargo_id] = true
		_next_factory_conveyor_cargo_id = maxi(_next_factory_conveyor_cargo_id, sequence + 1)
		var duration := clampf(float(entry.get("duration_seconds", FACTORY_CONVEYOR_TRAVEL_SECONDS)), 0.5, 30.0)
		var cargo_record := {
			"id": cargo_id,
			"sequence": sequence,
			"station_id": station_id,
			"direction": direction,
			"resource_id": resource_id,
			"quantity": quantity,
			"duration_seconds": duration,
			"remaining_seconds": clampf(float(entry.get("remaining_seconds", duration)), 0.0, duration)
		}
		if direction == "input":
			var batch_id := str(entry.get("batch_id", ""))
			if batch_id.is_empty():
				continue
			cargo_record["batch_id"] = batch_id
			var station_batches: Dictionary = input_batches.get(station_id, {})
			station_batches[batch_id] = true
			input_batches[station_id] = station_batches
		_factory_conveyor_cargo.append(cargo_record)
	for station_id in PRODUCTION_STATION_IDS:
		var state: Dictionary = _production_station_state.get(station_id, {})
		if state.is_empty():
			continue
		var station_batches: Dictionary = input_batches.get(station_id, {})
		var jobs: Array = state.get("jobs", [])
		state["pending_input_jobs"] = mini(station_batches.size(), maxi(PRODUCTION_JOB_LIMIT - jobs.size(), 0))
		_production_station_state[station_id] = state
	_sync_factory_conveyor_visuals()

func _set_automated_station_running(running: bool) -> void:
	for station_id in PRODUCTION_STATION_IDS:
		var state: Dictionary = _production_station_state.get(station_id, {})
		if state.is_empty():
			continue
		state["running"] = running
		_production_station_state[station_id] = state


func get_factory_sort_mode_label() -> String:
	match _factory_sort_mode:
		"grain_mill_priority":
			return "GRAIN MILL PRIORITY"
		"field_fabricator_priority":
			return "FABRICATOR PRIORITY"
		_:
			return "BALANCED"


func cycle_factory_sort_mode(actor: Node = null) -> String:
	var current_index := FACTORY_SORT_MODES.find(_factory_sort_mode)
	_factory_sort_mode = str(FACTORY_SORT_MODES[posmod(current_index + 1, FACTORY_SORT_MODES.size())])
	_notify_power_actor(actor, "FACTORY SORTER  /  " + get_factory_sort_mode_label())
	return _factory_sort_mode


func is_factory_route_enabled(station_id: String, direction: String) -> bool:
	if not PRODUCTION_RECIPES.has(station_id) or direction not in ["input", "output"]:
		return false
	return bool(_factory_route_enabled.get(station_id + "_" + direction, true))


func get_factory_route_filter_label(station_id: String, direction: String) -> String:
	if not PRODUCTION_RECIPES.has(station_id) or direction not in ["input", "output"]:
		return "UNKNOWN ROUTE"
	if direction == "output":
		return "FLOUR" if station_id == "grain_mill" else "PRECISION COMPONENT"
	return "WHEAT" if station_id == "grain_mill" else "IRON ORE + QUARTZ"


func get_factory_route_status(station_id: String, direction: String) -> String:
	var state_label := "OPEN" if is_factory_route_enabled(station_id, direction) else "PAUSED"
	return "%s  /  %s  /  FILTER: %s" % [
		station_id.replace("_", " ").to_upper(), state_label,
		get_factory_route_filter_label(station_id, direction)
	]


func toggle_factory_route(station_id: String, direction: String, actor: Node = null) -> bool:
	if not PRODUCTION_RECIPES.has(station_id) or direction not in ["input", "output"]:
		return false
	var route_key := station_id + "_" + direction
	var enabled := not bool(_factory_route_enabled.get(route_key, true))
	_factory_route_enabled[route_key] = enabled
	_sync_factory_route_visuals()
	_notify_power_actor(actor, "FACTORY ROUTE  /  " + get_factory_route_status(station_id, direction))
	return enabled


func _sync_factory_route_visuals() -> void:
	if not is_instance_valid(_factory_conveyor_network) or not _factory_conveyor_network.has_method("set_route_enabled"):
		return
	for station_id in PRODUCTION_STATION_IDS:
		for direction in ["input", "output"]:
			_factory_conveyor_network.call("set_route_enabled", station_id, direction, is_factory_route_enabled(station_id, direction))
			var switch_name := "FactoryRouteSwitch_%s_%s" % [station_id, direction]
			var route_switch := get_node_or_null(switch_name)
			if is_instance_valid(route_switch) and route_switch.has_method("refresh_state"):
				route_switch.call("refresh_state")


func _dispatch_automation_inputs() -> void:
	var station_order: Array[String] = []
	if _factory_sort_mode == "grain_mill_priority":
		station_order.append("grain_mill")
		station_order.append("field_fabricator")
	elif _factory_sort_mode == "field_fabricator_priority":
		station_order.append("field_fabricator")
		station_order.append("grain_mill")
	else:
		station_order.append(_factory_sort_next_station)
		var other_station := "field_fabricator" if _factory_sort_next_station == "grain_mill" else "grain_mill"
		station_order.append(other_station)
	for station_id in station_order:
		if _queue_production_job_from_base_storage(station_id):
			if _factory_sort_mode == "balanced":
				_factory_sort_next_station = "field_fabricator" if station_id == "grain_mill" else "grain_mill"
			return


func get_production_automation_status() -> String:
	var state_label := "ON" if _production_automation_enabled else "OFF"
	var ready_crops := 0
	for plot_id in STARTER_FARM_PLOT_IDS:
		var record: Dictionary = _farm_crop_records.get(plot_id, {})
		if not record.is_empty() and int(record.get("watered_at_unix", 0)) > 0 and get_farm_crop_remaining_seconds(plot_id) <= 0:
			ready_crops += 1
	return "FARM + FACTORY AUTO %s  |  READY CROPS %d  |  MILL JOBS %d  |  FAB JOBS %d  |  STORAGE %d/%dU  |  BELT %d  |  SORT %s" % [
		state_label, ready_crops, get_production_queue_count("grain_mill"),
		get_production_queue_count("field_fabricator"), get_base_storage_used_units(), BASE_STORAGE_CAPACITY_UNITS,
		get_factory_conveyor_cargo_count(), get_factory_sort_mode_label()
	]


func toggle_production_automation(actor: Node = null) -> bool:
	_production_automation_enabled = not _production_automation_enabled
	_production_automation_elapsed = 0.0
	_set_automated_station_running(_production_automation_enabled)
	_notify_power_actor(actor, "FARM + FACTORY AUTOMATION  /  " + ("ENABLED" if _production_automation_enabled else "PAUSED") + "\n" + get_production_automation_status())
	return _production_automation_enabled


func _update_production_automation(delta: float) -> void:
	if not _production_automation_enabled or delta <= 0.0:
		return
	_production_automation_elapsed += delta
	if _production_automation_elapsed < PRODUCTION_AUTOMATION_INTERVAL:
		return
	_production_automation_elapsed = fposmod(_production_automation_elapsed, PRODUCTION_AUTOMATION_INTERVAL)
	# Move finished output to the chest first, freeing machine output capacity.
	for station_id in PRODUCTION_STATION_IDS:
		_dispatch_one_production_output(station_id)
	# Harvest only when every crop reward fits; then optionally replant using stored seed and live rainwater irrigation.
	_auto_harvest_one_ready_crop()
	# The sorter selects the next station and feeds it through the input belts.
	_dispatch_automation_inputs()


func set_power_priority_mode(mode: String, actor: Node = null) -> bool:
	if not POWER_PRIORITY_MODES.has(mode):
		return false
	_power_priority_mode = mode
	_notify_power_actor(actor, "POWER PRIORITY  /  " + get_power_priority_label())
	power_status_changed.emit(get_power_system_status())
	return true


func cycle_power_priority_mode(actor: Node = null) -> String:
	var current_index := POWER_PRIORITY_MODES.find(_power_priority_mode)
	var next_index := posmod(current_index + 1, POWER_PRIORITY_MODES.size())
	set_power_priority_mode(str(POWER_PRIORITY_MODES[next_index]), actor)
	return _power_priority_mode


func toggle_power_network(actor: Node = null) -> bool:
	_power_network_enabled = not _power_network_enabled
	var message := "BASE POWER DISTRIBUTION ON" if _power_network_enabled else "BASE POWER DISTRIBUTION OFF"
	_notify_power_actor(actor, message)
	power_status_changed.emit(get_power_system_status())
	return _power_network_enabled


func _notify_power_actor(actor: Node, message: String) -> void:
	if is_instance_valid(actor) and actor.has_method("notify_power_message"):
		actor.call("notify_power_message", message)


func transfer_base_storage_resource(actor: Node, resource_kind: String, transfer_mode: String) -> bool:
	if not is_instance_valid(actor) or not BASE_STORAGE_RESOURCE_WEIGHTS.has(resource_kind):
		return false
	if transfer_mode not in ["store", "take"]:
		return false
	if transfer_mode == "store":
		if not actor.has_method("get_carried_resource_count") or not actor.has_method("remove_carried_resource"):
			return false
		var carried_amount := int(actor.call("get_carried_resource_count", resource_kind))
		if carried_amount <= 0:
			_notify_base_storage_actor(actor, "NOTHING IN PACK  /  %s" % resource_kind.replace("_", " ").to_upper())
			return false
		var item_weight := int(BASE_STORAGE_RESOURCE_WEIGHTS[resource_kind])
		if get_base_storage_available_units() < item_weight:
			_notify_base_storage_actor(actor, "STORAGE FULL  /  %d UNITS FREE, %d REQUIRED" % [get_base_storage_available_units(), item_weight])
			return false
		if not bool(actor.call("remove_carried_resource", resource_kind, 1)):
			return false
		_base_storage_inventory[resource_kind] = get_base_storage_count(resource_kind) + 1
		_notify_base_storage_actor(actor, "STORED 1 %s  /  %s" % [resource_kind.replace("_", " ").to_upper(), get_base_storage_status()])
		return true

	var stored_amount := get_base_storage_count(resource_kind)
	if stored_amount <= 0:
		_notify_base_storage_actor(actor, "NOT STORED  /  %s" % resource_kind.replace("_", " ").to_upper())
		return false
	if not actor.has_method("add_carried_resource") or not bool(actor.call("add_carried_resource", resource_kind, 1)):
		_notify_base_storage_actor(actor, "PACK COULD NOT ACCEPT THE RESOURCE")
		return false
	if stored_amount > 1:
		_base_storage_inventory[resource_kind] = stored_amount - 1
	else:
		_base_storage_inventory.erase(resource_kind)
	_notify_base_storage_actor(actor, "WITHDREW 1 %s  /  %s" % [resource_kind.replace("_", " ").to_upper(), get_base_storage_status()])
	return true


func _notify_base_storage_actor(actor: Node, message: String) -> void:
	if is_instance_valid(actor) and actor.has_method("notify_base_storage_message"):
		actor.call("notify_base_storage_message", message)


func get_rainwater_capacity() -> int:
	return int(RAINWATER_CAPACITY_BY_TIER.get(_rainwater_capacity_tier, 8))


func get_rainwater_capacity_tier() -> int:
	return _rainwater_capacity_tier


func upgrade_rainwater_capacity(actor: Node) -> bool:
	if _rainwater_capacity_tier >= 2:
		if is_instance_valid(actor) and actor.has_method("notify_farm_message"):
			actor.call("notify_farm_message", "RAINWATER UTILITY  /  MAXIMUM CAPACITY REACHED")
		return false
	if not is_instance_valid(actor) or not actor.has_method("get_resource_count") or not actor.has_method("consume_resource"):
		return false
	var missing: Array[String] = []
	for resource_kind in RAINWATER_UPGRADE_COSTS:
		var required := int(RAINWATER_UPGRADE_COSTS[resource_kind])
		var available := int(actor.call("get_resource_count", resource_kind))
		if available < required:
			missing.append("%s %d/%d" % [resource_kind.replace("_", " ").to_upper(), available, required])
	if not missing.is_empty():
		if actor.has_method("notify_farm_message"):
			actor.call("notify_farm_message", "CAPACITY UPGRADE NEEDS  /  " + "  |  ".join(missing))
		return false
	for resource_kind in RAINWATER_UPGRADE_COSTS:
		if not bool(actor.call("consume_resource", resource_kind, int(RAINWATER_UPGRADE_COSTS[resource_kind]))):
			return false
	_rainwater_capacity_tier = 2
	if is_instance_valid(actor) and actor.has_method("notify_farm_message"):
		actor.call("notify_farm_message", "RAINWATER UTILITY UPGRADED  /  CAPACITY %d -> %d UNITS" % [8, get_rainwater_capacity()])
	return true


func get_placed_building_count() -> int:
	return _placed_building_records.size()


func get_placed_building_records() -> Array[Dictionary]:
	return _placed_building_records.duplicate(true)


func place_building_piece(piece_type: String, actor: Node) -> bool:
	if not BUILDING_COSTS.has(piece_type):
		if is_instance_valid(actor) and actor.has_method("notify_build_message"):
			actor.call("notify_build_message", "UNKNOWN BLUEPRINT")
		return false
	if not is_instance_valid(actor) or not actor is Node3D:
		return false
	if not actor.has_method("get_resource_count") or not actor.has_method("consume_resource"):
		_notify_build_actor(actor, "ACTOR CANNOT CRAFT STRUCTURES")
		return false
	if _placed_building_records.size() >= MAX_PLAYER_BUILDINGS:
		_notify_build_actor(actor, "BASE LIMIT REACHED  /  MAX %d PIECES" % MAX_PLAYER_BUILDINGS)
		return false

	var actor_3d := actor as Node3D
	var forward := -actor_3d.global_basis.z
	if actor.has_method("get_build_forward"):
		var forward_value = actor.call("get_build_forward")
		if forward_value is Vector3:
			forward = forward_value
	forward.y = 0.0
	if forward.length_squared() < 0.001:
		forward = Vector3.FORWARD
	forward = forward.normalized()
	var target := actor_3d.global_position + forward * 4.0
	var cell_x := roundi(target.x / BUILD_GRID_SIZE)
	var cell_z := roundi(target.z / BUILD_GRID_SIZE)
	var world_x := float(cell_x) * BUILD_GRID_SIZE
	var world_z := float(cell_z) * BUILD_GRID_SIZE
	var world_limit := maxf(world_size * 0.5 - BUILD_GRID_SIZE, BUILD_GRID_SIZE)
	if absf(world_x) > world_limit or absf(world_z) > world_limit:
		_notify_build_actor(actor, "OUTSIDE THE BUILDABLE FRONTIER")
		return false
	if Vector2(target.x - actor_3d.global_position.x, target.z - actor_3d.global_position.z).length() > 5.0:
		_notify_build_actor(actor, "MOVE CLOSER TO THE BUILD SITE")
		return false

	for existing in _placed_building_records:
		if str(existing.get("type", "")) == piece_type and int(existing.get("cell_x", 99999)) == cell_x and int(existing.get("cell_z", 99999)) == cell_z:
			_notify_build_actor(actor, "THIS %s IS ALREADY BUILT HERE" % piece_type.to_upper())
			return false

	var height_samples := [
		get_height(world_x - 0.85, world_z - 0.85),
		get_height(world_x + 0.85, world_z - 0.85),
		get_height(world_x - 0.85, world_z + 0.85),
		get_height(world_x + 0.85, world_z + 0.85)
	]
	var lowest_height := float(height_samples[0])
	var highest_height := float(height_samples[0])
	for sample in height_samples:
		lowest_height = minf(lowest_height, float(sample))
		highest_height = maxf(highest_height, float(sample))
	if highest_height - lowest_height > 1.15:
		_notify_build_actor(actor, "GROUND IS TOO STEEP  /  CHOOSE A FLATTER CELL")
		return false

	var costs: Dictionary = BUILDING_COSTS[piece_type]
	var missing: Array[String] = []
	for resource_kind in costs:
		var required := int(costs[resource_kind])
		var available := int(actor.call("get_resource_count", str(resource_kind))) if actor.has_method("get_resource_count") else 0
		if available < required:
			missing.append("%s %d/%d" % [str(resource_kind).replace("_", " ").to_upper(), available, required])
	if not missing.is_empty():
		_notify_build_actor(actor, "NEEDS  /  " + "  |  ".join(missing))
		return false

	var rotation_step := posmod(roundi(actor_3d.rotation.y / (PI * 0.5)), 4)
	if actor.has_method("get_build_rotation_step"):
		rotation_step = int(actor.call("get_build_rotation_step"))
	for resource_kind in costs:
		if not bool(actor.call("consume_resource", str(resource_kind), int(costs[resource_kind]))):
			_notify_build_actor(actor, "MATERIAL CHECK FAILED  /  NO PIECE WAS PLACED")
			return false

	var record := {
		"type": piece_type,
		"cell_x": cell_x,
		"cell_z": cell_z,
		"rotation_step": rotation_step
	}
	_placed_building_records.append(record)
	_spawn_building_piece(record)
	_notify_build_actor(
		actor,
		"%s PLACED  /  GRID %d, %d  /  %d OF %d PIECES" % [
			piece_type.to_upper(),
			cell_x,
			cell_z,
			_placed_building_records.size(),
			MAX_PLAYER_BUILDINGS
		]
	)
	return true


func _notify_build_actor(actor: Node, message: String) -> void:
	if is_instance_valid(actor) and actor.has_method("notify_build_message"):
		actor.call("notify_build_message", message)


func _restore_placed_buildings() -> void:
	for record in _placed_building_records:
		_spawn_building_piece(record)


func _spawn_building_piece(record: Dictionary) -> void:
	var piece_type := str(record.get("type", ""))
	if not BUILDING_COSTS.has(piece_type):
		return
	var cell_x := int(record.get("cell_x", 0))
	var cell_z := int(record.get("cell_z", 0))
	var rotation_step := posmod(int(record.get("rotation_step", 0)), 4)
	var world_x := float(cell_x) * BUILD_GRID_SIZE
	var world_z := float(cell_z) * BUILD_GRID_SIZE
	var ground_height := get_height(world_x, world_z)
	var piece := BuildingPieceScript.new()
	piece.name = "PlayerBuilt_%s_%d_%d" % [piece_type, cell_x, cell_z]
	piece.call("configure", piece_type, Vector3(world_x, ground_height, world_z), rotation_step)
	add_child(piece)


func _sync_live_tamed_companions() -> void:
	if not is_inside_tree():
		return
	for candidate in get_tree().get_nodes_in_group("interactable"):
		if not candidate is Node3D or not candidate.has_method("is_tamed") or not bool(candidate.call("is_tamed")):
			continue
		if not candidate.has_method("get_wildlife_id"):
			continue
		var creature_id := str(candidate.call("get_wildlife_id"))
		if not _tamed_creature_records.has(creature_id):
			continue
		update_tamed_creature_position(creature_id, (candidate as Node3D).global_position)
		if candidate.has_method("is_companion_staying"):
			set_tamed_creature_command(creature_id, bool(candidate.call("is_companion_staying")))
		if candidate.has_method("get_training_level"):
			var record: Dictionary = _tamed_creature_records[creature_id]
			record["training_level"] = clampi(int(candidate.call("get_training_level")), 0, 2)
			_tamed_creature_records[creature_id] = record


func _position_to_save_array(value: Variant) -> Array[float]:
	var position_value := Vector3.ZERO
	if value is Vector3:
		position_value = value
	return [position_value.x, position_value.y, position_value.z]


func _is_saved_position_array(value: Variant) -> bool:
	return value is Array and value.size() == 3


func _position_from_save_array(value: Array) -> Vector3:
	return Vector3(float(value[0]), float(value[1]), float(value[2]))


func claim_renewable_resource(resource_id: String, cooldown_seconds: int) -> bool:
	if resource_id.is_empty() or get_renewable_resource_remaining_seconds(resource_id) > 0:
		return false
	var safe_cooldown := clampi(cooldown_seconds, 60, 86400)
	_renewable_resource_ready_at[resource_id] = int(Time.get_unix_time_from_system()) + safe_cooldown
	return true


func get_renewable_resource_remaining_seconds(resource_id: String) -> int:
	if resource_id.is_empty():
		return 0
	var ready_at := int(_renewable_resource_ready_at.get(resource_id, 0))
	return maxi(ready_at - int(Time.get_unix_time_from_system()), 0)


func get_resource_required_hits(resource_kind: String) -> int:
	match resource_kind:
		"quartz":
			return 3
		"lumen_crystal":
			return 4
		_:
			return 2


func get_resource_mining_status(resource_id: String, resource_kind: String) -> Dictionary:
	if resource_id.is_empty() or _collected_resource_ids.has(resource_id):
		return {}
	var required_hits := get_resource_required_hits(resource_kind)
	var applied_hits := clampi(int(_resource_mining_hits.get(resource_id, 0)), 0, required_hits)
	return {
		"required_hits": required_hits,
		"hits_applied": applied_hits,
		"hits_remaining": maxi(required_hits - applied_hits, 0),
		"complete": false
	}


func apply_resource_mining_hit(resource_id: String, resource_kind: String, mining_power: int) -> Dictionary:
	if resource_id.is_empty() or _collected_resource_ids.has(resource_id):
		return {}
	var required_hits := get_resource_required_hits(resource_kind)
	var applied_hits := int(_resource_mining_hits.get(resource_id, 0))
	applied_hits = mini(applied_hits + clampi(mining_power, 1, 3), required_hits)
	if applied_hits >= required_hits:
		_resource_mining_hits.erase(resource_id)
		_collected_resource_ids[resource_id] = true
		return {
			"required_hits": required_hits,
			"hits_applied": required_hits,
			"hits_remaining": 0,
			"complete": true
		}
	_resource_mining_hits[resource_id] = applied_hits
	return {
		"required_hits": required_hits,
		"hits_applied": applied_hits,
		"hits_remaining": required_hits - applied_hits,
		"complete": false
	}


func mark_resource_collected(resource_id: String) -> void:
	if not resource_id.is_empty():
		_resource_mining_hits.erase(resource_id)
		_collected_resource_ids[resource_id] = true


func is_resource_collected(resource_id: String) -> bool:
	return _collected_resource_ids.has(resource_id)

func _configure_noise() -> void:
	_height_noise = FastNoiseLite.new()
	_height_noise.seed = world_seed
	_height_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_height_noise.frequency = 0.007
	_height_noise.fractal_octaves = 5
	_height_noise.fractal_gain = 0.48

	_detail_noise = FastNoiseLite.new()
	_detail_noise.seed = world_seed + 17031
	_detail_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_detail_noise.frequency = 0.031
	_detail_noise.fractal_octaves = 3
	_detail_noise.fractal_gain = 0.42

	_ridge_noise = FastNoiseLite.new()
	_ridge_noise.seed = world_seed + 92177
	_ridge_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_ridge_noise.frequency = 0.0085
	_ridge_noise.fractal_octaves = 3

	_climate_noise = FastNoiseLite.new()
	_climate_noise.seed = world_seed + 335921
	_climate_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_climate_noise.frequency = 0.0017
	_climate_noise.fractal_octaves = 3
	_climate_noise.fractal_gain = 0.52


func get_moisture(world_x: float, world_z: float) -> float:
	return (_detail_noise.get_noise_2d(world_x * 0.52 + 381.0, world_z * 0.52 - 147.0) + 1.0) * 0.5


func get_temperature_celsius(world_x: float, world_y: float, world_z: float) -> float:
	var regional_heat := _climate_noise.get_noise_2d(world_x, world_z) * 8.0
	var local_variation := _detail_noise.get_noise_2d(world_x * 0.34 + 612.0, world_z * 0.34 - 241.0) * 2.0
	var altitude_cooling := maxf(world_y, 0.0) * 0.055
	return 21.5 + regional_heat + local_variation - altitude_cooling

func get_temperature_zone(world_x: float, world_y: float, world_z: float) -> String:
	var temperature := get_temperature_celsius(world_x, world_y, world_z)
	if temperature < 5.0:
		return "FROST"
	if temperature < 12.0:
		return "COLD"
	if temperature < 22.0:
		return "TEMPERATE"
	if temperature < 29.0:
		return "WARM"
	return "HOT"

func set_environment_wind(strength: float, direction: Vector2) -> void:
	if is_instance_valid(_foliage_material):
		_foliage_material.set_shader_parameter("wind_strength", clampf(strength, 0.0, 1.0))
		_foliage_material.set_shader_parameter("wind_direction", direction.normalized())

func get_height(x: float, z: float) -> float:
	var broad := _height_noise.get_noise_2d(x, z) * 12.0
	var detail := _detail_noise.get_noise_2d(x, z) * 1.65
	var ridge_value := 1.0 - absf(_ridge_noise.get_noise_2d(x, z))
	var ridges := pow(maxf(ridge_value - 0.70, 0.0), 2.0) * 48.0
	var distance_from_start := Vector2(x, z).length()
	var clearing := clampf(1.0 - distance_from_start / 27.0, 0.0, 1.0)
	return lerpf(broad + detail + ridges, 1.15 + detail * 0.18, clearing * 0.88)

func _create_terrain() -> void:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()

	var half_size := world_size * 0.5
	var step := world_size / float(grid_resolution - 1)

	for z_index in range(grid_resolution):
		for x_index in range(grid_resolution):
			var x := -half_size + float(x_index) * step
			var z := -half_size + float(z_index) * step
			var height := get_height(x, z)
			vertices.append(Vector3(x, height, z))

			var left_height := get_height(x - 1.0, z)
			var right_height := get_height(x + 1.0, z)
			var back_height := get_height(x, z - 1.0)
			var front_height := get_height(x, z + 1.0)
			var normal := Vector3(left_height - right_height, 2.4, back_height - front_height).normalized()
			normals.append(normal)
			colors.append(_terrain_color(height, normal, x, z))
			uvs.append(Vector2(float(x_index) / float(grid_resolution - 1), float(z_index) / float(grid_resolution - 1)))

	for z_index in range(grid_resolution - 1):
		for x_index in range(grid_resolution - 1):
			var a := z_index * grid_resolution + x_index
			var b := a + 1
			var c := a + grid_resolution
			var d := c + 1
			indices.append(a)
			indices.append(c)
			indices.append(b)
			indices.append(b)
			indices.append(c)
			indices.append(d)

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices

	var terrain_mesh := ArrayMesh.new()
	terrain_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)

	var terrain_material := StandardMaterial3D.new()
	terrain_material.vertex_color_use_as_albedo = true
	terrain_material.roughness = 0.96
	terrain_material.metallic = 0.0
	terrain_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	terrain_mesh.surface_set_material(0, terrain_material)

	var terrain_instance := MeshInstance3D.new()
	terrain_instance.name = "CodeGeneratedTerrain"
	terrain_instance.mesh = terrain_mesh
	terrain_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(terrain_instance)

	var triangle_faces := PackedVector3Array()
	for index in indices:
		triangle_faces.append(vertices[index])

	var collision := ConcavePolygonShape3D.new()
	collision.set_faces(triangle_faces)
	collision.backface_collision = true
	var static_body := StaticBody3D.new()
	static_body.name = "TerrainCollision"
	var collision_node := CollisionShape3D.new()
	collision_node.shape = collision
	static_body.add_child(collision_node)
	add_child(static_body)

func _terrain_color(height: float, normal: Vector3, world_x: float = 0.0, world_z: float = 0.0) -> Color:
	var grass := Color(0.19, 0.32, 0.19)
	var dry_grass := Color(0.39, 0.38, 0.24)
	var sand := Color(0.48, 0.41, 0.30)
	var rock := Color(0.36, 0.39, 0.39)
	var high_stone := Color(0.63, 0.66, 0.64)
	var wetland := Color(0.16, 0.29, 0.25)
	var alpine_grass := Color(0.34, 0.39, 0.34)

	var moisture := (_detail_noise.get_noise_2d(world_x * 0.72 + 190.0, world_z * 0.72 - 80.0) + 1.0) * 0.5
	var temperature := (_ridge_noise.get_noise_2d(world_x * 0.42 - 310.0, world_z * 0.42 + 120.0) + 1.0) * 0.5
	var color := grass.lerp(dry_grass, clampf((1.0 - moisture) * 0.72, 0.0, 0.72))
	color = color.lerp(wetland, clampf((moisture - 0.66) * 1.8, 0.0, 0.62))
	color = color.lerp(alpine_grass, clampf((0.42 - temperature) * 0.9, 0.0, 0.48))
	var shoreline_weight := 1.0 - clampf(absf(height + 3.8) / 2.3, 0.0, 1.0)
	color = color.lerp(sand, shoreline_weight * 0.88)
	if height > 13.0:
		color = color.lerp(high_stone, clampf((height - 13.0) / 16.0, 0.0, 0.72))
	if normal.y < 0.86:
		color = color.lerp(rock, clampf((0.86 - normal.y) * 3.2, 0.0, 0.88))
	return color


func get_survival_shelter_center() -> Vector3:
	return _survival_shelter_center


func is_position_sheltered(world_position: Vector3) -> bool:
	if not _has_survival_shelter:
		return false
	var local_position := world_position - _survival_shelter_center
	return (
		absf(local_position.x) <= 2.25
		and absf(local_position.z) <= 2.45
		and local_position.y >= -0.4
		and local_position.y <= 3.15
	)


func _create_survival_shelter() -> void:
	_survival_shelter_center = Vector3(-7.0, get_height(-7.0, -2.0), -2.0)
	_has_survival_shelter = true
	var shelter := Node3D.new()
	shelter.name = "GeneratedWayfarerShelter"
	shelter.position = _survival_shelter_center
	add_child(shelter)

	var timber := StandardMaterial3D.new()
	timber.albedo_color = Color(0.25, 0.16, 0.10)
	timber.roughness = 0.96
	var roof_material := StandardMaterial3D.new()
	roof_material.albedo_color = Color(0.25, 0.31, 0.29)
	roof_material.roughness = 0.88
	var wall_material := StandardMaterial3D.new()
	wall_material.albedo_color = Color(0.34, 0.25, 0.17)
	wall_material.roughness = 0.95

	var collision_body := StaticBody3D.new()
	collision_body.name = "ShelterCollision"
	shelter.add_child(collision_body)
	for x_sign in [-1.0, 1.0]:
		for z_sign in [-1.0, 1.0]:
			_add_shelter_box(
				shelter,
				collision_body,
				"ShelterPost",
				Vector3(0.22, 2.72, 0.22),
				Vector3(x_sign * 2.35, 1.36, z_sign * 2.52),
				timber
			)
	_add_shelter_box(
		shelter,
		collision_body,
		"ShelterRoof",
		Vector3(5.35, 0.28, 5.8),
		Vector3(0.0, 2.78, 0.0),
		roof_material,
		Vector3(0.0, 0.0, -0.035)
	)
	_add_shelter_box(
		shelter,
		collision_body,
		"ShelterBackWall",
		Vector3(4.95, 2.05, 0.18),
		Vector3(0.0, 1.02, 2.75),
		wall_material
	)
	_add_shelter_box(
		shelter,
		collision_body,
		"ShelterSideWall",
		Vector3(0.18, 1.92, 5.25),
		Vector3(-2.62, 0.96, 0.0),
		wall_material
	)


func _add_shelter_box(
	shelter: Node3D,
	collision_body: StaticBody3D,
	part_name: String,
	part_size: Vector3,
	part_position: Vector3,
	material: Material,
	part_rotation: Vector3 = Vector3.ZERO
) -> void:
	var mesh := BoxMesh.new()
	mesh.size = part_size
	var visual := MeshInstance3D.new()
	visual.name = part_name
	visual.mesh = mesh
	visual.material_override = material
	visual.position = part_position
	visual.rotation = part_rotation
	shelter.add_child(visual)

	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = part_size
	collision.shape = shape
	collision.position = part_position
	collision.rotation = part_rotation
	collision_body.add_child(collision)



func _create_factory_conveyor_network() -> void:
	var network := FactoryConveyorNetworkScript.new()
	network.name = "FactoryConveyorNetwork"
	var routes := {
		"grain_mill": [
			_get_factory_conveyor_waypoint(0.0, -12.5),
			_get_factory_conveyor_waypoint(3.5, -12.5),
			_get_factory_conveyor_waypoint(7.2, -10.7),
			_get_factory_conveyor_waypoint(10.0, -8.7),
			_get_factory_conveyor_waypoint(12.2, -7.2)
		],
		"field_fabricator": [
			_get_factory_conveyor_waypoint(-5.8, -18.0),
			_get_factory_conveyor_waypoint(-1.5, -18.0),
			_get_factory_conveyor_waypoint(3.0, -15.8),
			_get_factory_conveyor_waypoint(7.0, -12.8),
			_get_factory_conveyor_waypoint(10.0, -9.7),
			_get_factory_conveyor_waypoint(12.2, -7.2)
		]
	}
	network.call("configure", routes)
	add_child(network)
	_factory_conveyor_network = network
	_sync_factory_conveyor_visuals()
	_create_factory_conveyor_sorter()
	_sync_factory_route_visuals()
	_create_factory_route_switches()


func _create_factory_route_switches() -> void:
	var route_specs := [
		{"station_id": "grain_mill", "direction": "input", "x": 1.2, "z": -13.9},
		{"station_id": "grain_mill", "direction": "output", "x": 2.6, "z": -13.9},
		{"station_id": "field_fabricator", "direction": "input", "x": -4.2, "z": -19.5},
		{"station_id": "field_fabricator", "direction": "output", "x": -2.8, "z": -19.5}
	]
	for route_spec in route_specs:
		var route_switch := FactoryRouteSwitchScript.new()
		var station_id := str(route_spec["station_id"])
		var direction := str(route_spec["direction"])
		var switch_name := "FactoryRouteSwitch_%s_%s" % [station_id, direction]
		if get_node_or_null(switch_name) != null:
			continue
		route_switch.name = switch_name
		var switch_x := float(route_spec["x"])
		var switch_z := float(route_spec["z"])
		route_switch.position = Vector3(switch_x, get_height(switch_x, switch_z), switch_z)
		route_switch.call("configure", self, station_id, direction)
		add_child(route_switch)


func _get_factory_conveyor_waypoint(x: float, z: float) -> Vector3:
	return Vector3(x, get_height(x, z) + 0.46, z)


func _create_factory_conveyor_sorter() -> void:
	if get_node_or_null("FactoryConveyorSorter") != null:
		return
	var sorter := FactoryConveyorSorterScript.new()
	sorter.name = "FactoryConveyorSorter"
	sorter.position = Vector3(7.0, get_height(7.0, -9.5), -9.5)
	sorter.call("configure", self)
	add_child(sorter)


func _create_production_automation_hub() -> void:
	var hub := ProductionAutomationHubScript.new()
	hub.name = "FrontierProductionAutomationHub"
	hub.position = Vector3(-2.8, get_height(-2.8, -8.9), -8.9)
	hub.call("configure", self)
	add_child(hub)


func _create_power_infrastructure() -> void:
	var solar_generator := SolarGeneratorScript.new()
	solar_generator.name = "FrontierSolarGenerator"
	solar_generator.position = Vector3(-27.0, get_height(-27.0, -18.0), -18.0)
	solar_generator.call("configure", self)
	add_child(solar_generator)
	var battery := PowerBatteryScript.new()
	battery.name = "FrontierPowerBattery"
	battery.position = Vector3(-21.0, get_height(-21.0, -18.0), -18.0)
	battery.call("configure", self)
	add_child(battery)
	var distribution_board := PowerDistributionBoardScript.new()
	distribution_board.name = "FrontierPowerDistributionBoard"
	distribution_board.position = Vector3(-15.5, get_height(-15.5, -18.0), -18.0)
	distribution_board.call("configure", self)
	add_child(distribution_board)

	var priority_selector := PowerPrioritySelectorScript.new()
	priority_selector.name = "FrontierPowerPrioritySelector"
	priority_selector.position = Vector3(-11.2, get_height(-11.2, -22.5), -22.5)
	priority_selector.call("configure", self)
	add_child(priority_selector)

	var fabricator := PowerFabricatorScript.new()
	fabricator.name = "FrontierPowerFabricator"
	fabricator.position = Vector3(-5.8, get_height(-5.8, -18.0), -18.0)
	fabricator.call("configure", self)
	add_child(fabricator)

	var fabricator_switch := ProductionControlSwitchScript.new()
	fabricator_switch.name = "FieldFabricatorProductionSwitch"
	fabricator_switch.position = Vector3(-5.8, get_height(-5.8, -14.0), -14.0)
	fabricator_switch.call("configure", self, "field_fabricator")
	add_child(fabricator_switch)


func _create_base_storage_stations() -> void:
	var chest := BaseStorageChestScript.new()
	chest.name = "FrontierBaseStorageChest"
	chest.position = Vector3(13.2, get_height(13.2, -7.2), -7.2)
	chest.call("configure", self)
	add_child(chest)

	var manifest := BaseStorageManifestScript.new()
	manifest.name = "FrontierBaseStorageManifest"
	manifest.position = Vector3(13.2, get_height(13.2, -10.0), -10.0)
	add_child(manifest)

	var mode_switch := BaseStorageModeSwitchScript.new()
	mode_switch.name = "FrontierBaseStorageModeSwitch"
	mode_switch.position = Vector3(16.2, get_height(16.2, -7.2), -7.2)
	add_child(mode_switch)


func _create_water_utility_station() -> void:
	var station := WaterUtilityStationScript.new()
	station.name = "FrontierWaterUtilityStation"
	station.position = Vector3(-18.4, get_height(-18.4, -7.1), -7.1)
	station.call("configure", self)
	add_child(station)


func _create_tool_workbench() -> void:
	var bench := ToolWorkbenchScript.new()
	bench.name = "FrontierToolWorkbench"
	bench.position = Vector3(4.2, get_height(4.2, -5.0), -5.0)
	add_child(bench)


func _create_armor_workbench() -> void:
	var bench := ArmorWorkbenchScript.new()
	bench.name = "FrontierArmorWorkbench"
	bench.position = Vector3(9.0, get_height(9.0, -5.0), -5.0)
	add_child(bench)


func _create_cooking_campfire() -> void:
	var campfire := CookingCampfireScript.new()
	campfire.name = "FrontierCookingCampfire"
	campfire.position = Vector3(-2.4, get_height(-2.4, -6.2), -6.2)
	add_child(campfire)
	_create_kitchen_recipe_board()
	_create_grain_mill()
	_create_food_preservation_station()


func _create_kitchen_recipe_board() -> void:
	var recipe_board := KitchenRecipeBoardScript.new()
	recipe_board.name = "FrontierKitchenRecipeBoard"
	recipe_board.position = Vector3(-6.8, get_height(-6.8, -5.9), -5.9)
	add_child(recipe_board)


func _create_grain_mill() -> void:
	var grain_mill := GrainMillScript.new()
	grain_mill.name = "FrontierGrainMill"
	grain_mill.position = Vector3(0.0, get_height(0.0, -12.5), -12.5)
	grain_mill.call("configure", self)
	add_child(grain_mill)

	var mill_switch := ProductionControlSwitchScript.new()
	mill_switch.name = "GrainMillProductionSwitch"
	mill_switch.position = Vector3(3.0, get_height(3.0, -12.5), -12.5)
	mill_switch.call("configure", self, "grain_mill")
	add_child(mill_switch)


func _create_food_preservation_station() -> void:
	var drying_rack := FoodDryingRackScript.new()
	drying_rack.name = "FrontierFoodDryingRack"
	drying_rack.position = Vector3(4.5, get_height(4.5, -13.5), -13.5)
	add_child(drying_rack)
	var preservation_board := FoodPreservationBoardScript.new()
	preservation_board.name = "FrontierFoodPreservationBoard"
	preservation_board.position = Vector3(8.3, get_height(8.3, -12.8), -12.8)
	add_child(preservation_board)
	_create_portable_pantry_station()


func _create_portable_pantry_station() -> void:
	var pantry_dock := PortablePantryDockScript.new()
	pantry_dock.name = "FrontierPortablePantryDock"
	pantry_dock.position = Vector3(12.2, get_height(12.2, -13.5), -13.5)
	add_child(pantry_dock)
	var manifest_board := PantryManifestBoardScript.new()
	manifest_board.name = "FrontierPantryManifestBoard"
	manifest_board.position = Vector3(16.0, get_height(16.0, -13.5), -13.5)
	add_child(manifest_board)
	var mode_switch := PantryModeSwitchScript.new()
	mode_switch.name = "FrontierPantryModeSwitch"
	mode_switch.position = Vector3(12.2, get_height(12.2, -17.0), -17.0)
	add_child(mode_switch)


func _create_starter_farm() -> void:
	# Three small, code-generated plots beside the frontier camp.
	for plot_index in range(3):
		var plot := FarmPlotScript.new()
		plot.name = "StarterFarmPlot_%d" % (plot_index + 1)
		var x := -11.0 + float(plot_index) * 2.35
		var z := -8.9
		plot.position = Vector3(x, get_height(x, z) + 0.04, z)
		plot.call("configure", "starter_plot_%d" % (plot_index + 1), self)
		add_child(plot)
	_create_crop_seed_rack()
	_create_rainwater_cistern()
	_create_irrigation_channels()


func _create_crop_seed_rack() -> void:
	var seed_rack := CropSeedRackScript.new()
	seed_rack.name = "FrontierCropSeedRack"
	seed_rack.position = Vector3(-4.0, get_height(-4.0, -11.0), -11.0)
	add_child(seed_rack)


func _create_rainwater_cistern() -> void:
	var cistern := RainwaterCisternScript.new()
	cistern.name = "FrontierRainwaterCistern"
	cistern.position = Vector3(-14.2, get_height(-14.2, -7.1), -7.1)
	cistern.call("configure", self, _environment_source)
	add_child(cistern)


func _create_irrigation_channels() -> void:
	var channel_material := StandardMaterial3D.new()
	channel_material.albedo_color = Color(0.24, 0.19, 0.13)
	channel_material.roughness = 0.94
	var water_material := StandardMaterial3D.new()
	water_material.albedo_color = Color(0.08, 0.34, 0.48)
	water_material.metallic = 0.12
	water_material.roughness = 0.28
	_add_irrigation_channel(Vector3(-14.2, 0.0, -7.1), Vector3(-14.2, 0.0, -8.0), channel_material, water_material)
	_add_irrigation_channel(Vector3(-14.2, 0.0, -8.0), Vector3(-6.3, 0.0, -8.0), channel_material, water_material)
	for x in [-11.0, -8.65, -6.3]:
		_add_irrigation_channel(Vector3(x, 0.0, -8.0), Vector3(x, 0.0, -8.9), channel_material, water_material)


func _add_irrigation_channel(start_point: Vector3, end_point: Vector3, channel_material: Material, water_material: Material) -> void:
	var midpoint := (start_point + end_point) * 0.5
	var delta := end_point - start_point
	var length := maxf(absf(delta.x), absf(delta.z))
	var along_x := absf(delta.x) >= absf(delta.z)
	var channel_size := Vector3(length, 0.11, 0.16) if along_x else Vector3(0.16, 0.11, length)
	var base_mesh := BoxMesh.new()
	base_mesh.size = channel_size
	var base := MeshInstance3D.new()
	base.mesh = base_mesh
	base.material_override = channel_material
	base.position = Vector3(midpoint.x, get_height(midpoint.x, midpoint.z) + 0.055, midpoint.z)
	base.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(base)
	var water_mesh := BoxMesh.new()
	water_mesh.size = Vector3(maxf(length - 0.08, 0.08), 0.018, 0.045) if along_x else Vector3(0.045, 0.018, maxf(length - 0.08, 0.08))
	var water := MeshInstance3D.new()
	water.mesh = water_mesh
	water.material_override = water_material
	water.position = base.position + Vector3(0.0, 0.065, 0.0)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)


func _create_compost_bin() -> void:
	var compost_bin := CompostBinScript.new()
	compost_bin.name = "FrontierCompostBin"
	compost_bin.position = Vector3(-14.0, get_height(-14.0, -10.5), -10.5)
	add_child(compost_bin)


func get_farm_soil_fertility(plot_id: String) -> int:
	return clampi(int(_farm_soil_fertility.get(plot_id, 0)), 0, 2)


func get_rainwater_units() -> int:
	return _rainwater_units


func get_rainwater_fill_ratio() -> float:
	return clampf((float(_rainwater_units) + _rainwater_collection_progress / RAINWATER_SECONDS_PER_UNIT) / float(get_rainwater_capacity()), 0.0, 1.0)


func is_auto_irrigation_enabled() -> bool:
	return _irrigation_enabled


func get_irrigation_status() -> String:
	return "AUTO IRRIGATION %s  /  RAINWATER %d/%d" % ["ON" if _irrigation_enabled else "OFF", _rainwater_units, get_rainwater_capacity()]


func toggle_auto_irrigation() -> bool:
	_irrigation_enabled = not _irrigation_enabled
	_auto_irrigation_elapsed = 0.0
	return _irrigation_enabled


func update_irrigation_system(delta: float, rain_strength: float) -> void:
	var safe_delta := clampf(delta, 0.0, 1.0)
	var safe_rain := clampf(rain_strength, 0.0, 1.0)
	if safe_rain > 0.12 and _rainwater_units < get_rainwater_capacity():
		_rainwater_collection_progress += safe_delta * safe_rain
		while _rainwater_collection_progress >= RAINWATER_SECONDS_PER_UNIT and _rainwater_units < get_rainwater_capacity():
			_rainwater_collection_progress -= RAINWATER_SECONDS_PER_UNIT
			_rainwater_units += 1
		if _rainwater_units >= get_rainwater_capacity():
			_rainwater_collection_progress = 0.0
	elif _rainwater_units >= get_rainwater_capacity():
		_rainwater_collection_progress = 0.0

	if not _irrigation_enabled or _rainwater_units <= 0:
		_auto_irrigation_elapsed = 0.0
		return
	_auto_irrigation_elapsed += safe_delta
	if _auto_irrigation_elapsed >= AUTO_IRRIGATION_INTERVAL:
		_auto_irrigation_elapsed = 0.0
		_water_next_crop_from_storage()


func water_farm_crop_from_irrigation(plot_id: String) -> bool:
	if not _irrigation_enabled or _rainwater_units <= 0 or not _farm_crop_records.has(plot_id):
		return false
	var record: Dictionary = _farm_crop_records[plot_id]
	if int(record.get("watered_at_unix", 0)) > 0:
		return false
	_rainwater_units -= 1
	var now_unix := int(Time.get_unix_time_from_system())
	record["watered_at_unix"] = now_unix
	record["ready_at_unix"] = now_unix + int(record.get("growth_seconds", 240))
	_farm_crop_records[plot_id] = record
	return true


func _water_next_crop_from_storage() -> bool:
	for plot_id in ["starter_plot_1", "starter_plot_2", "starter_plot_3"]:
		if water_farm_crop_from_irrigation(plot_id):
			return true
	return false


func can_apply_farm_compost(plot_id: String) -> bool:
	if plot_id not in ["starter_plot_1", "starter_plot_2", "starter_plot_3"]:
		return false
	if not _farm_crop_records.has(plot_id) or get_farm_soil_fertility(plot_id) >= 2:
		return false
	var record: Dictionary = _farm_crop_records[plot_id]
	var watered_at := int(record.get("watered_at_unix", 0))
	var now_unix := int(Time.get_unix_time_from_system())
	var ready_at := int(record.get("ready_at_unix", watered_at + int(record.get("growth_seconds", 240))))
	return watered_at > 0 and now_unix < ready_at


func apply_farm_compost(plot_id: String) -> bool:
	if not can_apply_farm_compost(plot_id):
		return false
	_farm_soil_fertility[plot_id] = get_farm_soil_fertility(plot_id) + 1
	return true


func get_farm_crop_record(plot_id: String) -> Dictionary:
	return (_farm_crop_records.get(plot_id, {}) as Dictionary).duplicate(true)


func plant_farm_crop(plot_id: String, crop_type: String = "carrot") -> bool:
	if not can_plant_farm_crop(plot_id, crop_type):
		return false
	var now_unix := int(Time.get_unix_time_from_system())
	var growth_seconds := get_crop_growth_duration(plot_id, crop_type)
	_farm_crop_records[plot_id] = {
		"crop_type": crop_type,
		"planted_at_unix": now_unix,
		"watered_at_unix": 0,
		"growth_seconds": growth_seconds
	}
	return true


func water_farm_crop(plot_id: String) -> bool:
	if not _farm_crop_records.has(plot_id):
		return false
	var record: Dictionary = _farm_crop_records[plot_id]
	if int(record.get("watered_at_unix", 0)) > 0:
		return false
	var now_unix := int(Time.get_unix_time_from_system())
	record["watered_at_unix"] = now_unix
	record["ready_at_unix"] = now_unix + int(record.get("growth_seconds", 240))
	_farm_crop_records[plot_id] = record
	return true


func harvest_farm_crop(plot_id: String) -> int:
	if not _farm_crop_records.has(plot_id):
		return 0
	var record: Dictionary = _farm_crop_records[plot_id]
	var watered_at := int(record.get("watered_at_unix", 0))
	var ready_at := int(record.get("ready_at_unix", watered_at + int(record.get("growth_seconds", 240))))
	if watered_at <= 0 or int(Time.get_unix_time_from_system()) < ready_at:
		return 0
	var crop_type := str(record.get("crop_type", "carrot"))
	var definition: Dictionary = CROP_DEFINITIONS.get(crop_type, CROP_DEFINITIONS["carrot"])
	var base_yield := int(definition.get("base_yield", 2))
	var harvest_quantity := 2 + get_farm_soil_fertility(plot_id) + maxi(base_yield - 2, 0)
	_farm_soil_fertility[plot_id] = maxi(get_farm_soil_fertility(plot_id) - 1, 0)
	_farm_crop_records.erase(plot_id)
	return harvest_quantity


func _create_water() -> void:
	var water_mesh := PlaneMesh.new()
	water_mesh.size = Vector2(1024.0, 1024.0)
	var water_material := StandardMaterial3D.new()
	water_material.albedo_color = Color(0.07, 0.24, 0.31, 0.76)
	water_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water_material.metallic = 0.22
	water_material.roughness = 0.18
	water_mesh.material = water_material

	var water := MeshInstance3D.new()
	water.name = "GeneratedWaterPlane"
	water.mesh = water_mesh
	water.position.y = -3.8
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)

func _create_nature_assets() -> void:
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.13
	trunk_mesh.bottom_radius = 0.23
	trunk_mesh.height = 2.0
	trunk_mesh.radial_segments = 7
	var trunk_material := StandardMaterial3D.new()
	trunk_material.albedo_color = Color(0.24, 0.15, 0.09)
	trunk_material.roughness = 0.98
	trunk_mesh.material = trunk_material

	var pine_crown_mesh := CylinderMesh.new()
	pine_crown_mesh.bottom_radius = 1.25
	pine_crown_mesh.top_radius = 0.025
	pine_crown_mesh.height = 3.45
	pine_crown_mesh.radial_segments = 7

	var broadleaf_crown_mesh := SphereMesh.new()
	broadleaf_crown_mesh.radius = 0.93
	broadleaf_crown_mesh.height = 1.82
	broadleaf_crown_mesh.radial_segments = 10
	broadleaf_crown_mesh.rings = 6

	var foliage_shader := Shader.new()
	foliage_shader.code = """
shader_type spatial;
render_mode cull_back;

uniform float wind_strength : hint_range(0.0, 1.0) = 0.18;
uniform vec2 wind_direction = vec2(-0.88, 0.47);

void vertex() {
	float height_weight = clamp(UV.y, 0.0, 1.0);
	float phase = TIME * 1.25 + float(INSTANCE_ID) * 0.71 + VERTEX.y * 0.8;
	float broad_sway = sin(phase) * 0.10 + cos(phase * 0.43) * 0.025;
	float gust = 0.78 + 0.22 * sin(TIME * 0.38 + float(INSTANCE_ID) * 1.9);
	VERTEX.x += broad_sway * wind_direction.x * wind_strength * gust * height_weight;
	VERTEX.z += cos(phase * 0.72) * 0.035 * wind_direction.y * wind_strength * gust * height_weight;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.92;
}
"""
	_foliage_material = ShaderMaterial.new()
	_foliage_material.shader = foliage_shader
	_foliage_material.set_shader_parameter("wind_strength", 0.18)
	_foliage_material.set_shader_parameter("wind_direction", Vector2(-0.88, 0.47))
	pine_crown_mesh.material = _foliage_material
	broadleaf_crown_mesh.material = _foliage_material

	var rock_mesh := SphereMesh.new()
	rock_mesh.radius = 0.75
	rock_mesh.height = 1.15
	rock_mesh.radial_segments = 8
	rock_mesh.rings = 5
	var rock_material := StandardMaterial3D.new()
	rock_material.albedo_color = Color(0.35, 0.38, 0.37)
	rock_material.roughness = 0.94
	rock_mesh.material = rock_material

	_nature_assets = {
		"trunk": trunk_mesh,
		"pine_crown": pine_crown_mesh,
		"broadleaf_crown": broadleaf_crown_mesh,
		"rock": rock_mesh
	}


func get_nature_assets() -> Dictionary:
	return _nature_assets


func get_chunk_nature_spawns(coordinate: Vector2i, chunk_size: float) -> Dictionary:
	var tree_spawns: Array[Dictionary] = []
	var rock_spawns: Array[Dictionary] = []
	var rng := RandomNumberGenerator.new()
	var chunk_seed := world_seed + coordinate.x * 73856093 + coordinate.y * 19349663 + 480165
	rng.seed = int(abs(chunk_seed))

	var chunks_per_side := maxf(world_size / maxf(chunk_size, 1.0), 1.0)
	var expected_tree_count := clampi(roundi(float(tree_count) / (chunks_per_side * chunks_per_side)), 3, 16)
	var expected_rock_count := clampi(roundi(float(rock_count) / (chunks_per_side * chunks_per_side)), 1, 7)
	var target_trees := rng.randi_range(maxi(expected_tree_count - 2, 1), expected_tree_count + 2)
	var target_rocks := rng.randi_range(maxi(expected_rock_count - 1, 1), expected_rock_count + 2)
	var origin_x := float(coordinate.x) * chunk_size
	var origin_z := float(coordinate.y) * chunk_size
	var attempts := 0

	while tree_spawns.size() < target_trees and attempts < target_trees * 18:
		attempts += 1
		var local_x := rng.randf_range(4.0, chunk_size - 4.0)
		var local_z := rng.randf_range(4.0, chunk_size - 4.0)
		var world_x := origin_x + local_x
		var world_z := origin_z + local_z
		if Vector2(world_x, world_z).length() < 20.0:
			continue
		if Vector2(world_x - 42.0, world_z + 52.0).length() < 13.0:
			continue

		var height := get_height(world_x, world_z)
		if height < -0.8 or height > 34.0:
			continue
		var slope_x := absf(get_height(world_x + 2.0, world_z) - get_height(world_x - 2.0, world_z))
		var slope_z := absf(get_height(world_x, world_z + 2.0) - get_height(world_x, world_z - 2.0))
		if maxf(slope_x, slope_z) > 5.2:
			continue

		var temperature := get_temperature_celsius(world_x, height, world_z)
		var moisture := (_detail_noise.get_noise_2d(world_x * 0.52 + 190.0, world_z * 0.52 - 80.0) + 1.0) * 0.5
		var species := "broadleaf"
		if temperature < 12.0 or height > 19.0:
			species = "pine"

		var base_tint := Color(0.22, 0.38, 0.20)
		if species == "pine":
			base_tint = Color(0.20, 0.34, 0.27)
		if moisture < 0.30:
			base_tint = base_tint.lerp(Color(0.48, 0.40, 0.22), 0.38)
		elif moisture > 0.72:
			base_tint = base_tint.lerp(Color(0.12, 0.34, 0.20), 0.28)
		var tint := Color(
			clampf(base_tint.r * rng.randf_range(0.88, 1.12), 0.0, 1.0),
			clampf(base_tint.g * rng.randf_range(0.90, 1.10), 0.0, 1.0),
			clampf(base_tint.b * rng.randf_range(0.88, 1.12), 0.0, 1.0)
		)
		var tree_scale := rng.randf_range(0.72, 1.32)
		if moisture < 0.24:
			tree_scale *= 0.82

		tree_spawns.append({
			"position": Vector3(local_x, height, local_z),
			"scale": tree_scale,
			"species": species,
			"tint": tint
		})

	attempts = 0
	while rock_spawns.size() < target_rocks and attempts < target_rocks * 14:
		attempts += 1
		var local_x := rng.randf_range(3.0, chunk_size - 3.0)
		var local_z := rng.randf_range(3.0, chunk_size - 3.0)
		var world_x := origin_x + local_x
		var world_z := origin_z + local_z
		if Vector2(world_x, world_z).length() < 15.0:
			continue

		var height := get_height(world_x, world_z)
		if height < -1.1 or height > 47.0:
			continue
		var scale_vector := Vector3(
			rng.randf_range(0.48, 1.25),
			rng.randf_range(0.38, 0.88),
			rng.randf_range(0.48, 1.18)
		)
		rock_spawns.append({
			"position": Vector3(local_x, height + 0.16, local_z),
			"scale": scale_vector
		})

	return {
		"trees": tree_spawns,
		"rocks": rock_spawns
	}


func spawn_rift_anchor(world_position: Vector3) -> Node3D:
	var anchor = RiftAnchorScript.new()
	anchor.name = "RiftAnchor"
	add_child(anchor)
	anchor.global_position = world_position
	return anchor
