extends CharacterBody3D

const SurvivalVitalsScript = preload("res://scripts/survival_vitals.gd")

const PICKAXE_DURABILITY_BY_TIER := {1: 80, 2: 120, 3: 160}
const PICKAXE_REPAIR_COSTS := {
	1: {"plant_scraps": 4},
	2: {"iron_ore": 2, "plant_scraps": 2},
	3: {"iron_ore": 3, "quartz": 2, "lumen_crystal": 1}
}
const ARMOR_SLOT_ORDER := ["chest", "helmet", "boots"]
const ARMOR_TIER_NAMES := {1: "TRAILWEAVE", 2: "IRONBOUND", 3: "CRYSTALGUARD"}
const ARMOR_TIER_COSTS := {
	1: {"plant_scraps": 4},
	2: {"iron_ore": 3, "quartz": 1},
	3: {"iron_ore": 4, "quartz": 3, "lumen_crystal": 1}
}
const ARMOR_SLOT_PROTECTION := {
	"helmet": [0.04, 0.07, 0.10],
	"chest": [0.10, 0.16, 0.22],
	"boots": [0.04, 0.06, 0.08]
}
const BUILD_PIECE_ORDER := ["foundation", "wall", "roof", "pillar"]
const MILLING_POWER_COST := 6.0
const FABRICATOR_POWER_COST := 10.0
const BUILD_PIECE_LABELS := {
	"foundation": "FOUNDATION",
	"wall": "WALL",
	"roof": "ROOF",
	"pillar": "PILLAR"
}
const BASE_STORAGE_RESOURCE_ORDER := [
	"iron_ore", "quartz", "lumen_crystal", "precision_component", "food_ration", "wild_food",
	"raw_fish", "cooked_fish", "clean_water", "crop_seed", "wheat_seed",
	"carrot_seed", "tomato_seed", "farm_food", "wheat_food", "carrot_food",
	"tomato_food", "orchard_fruit", "plant_scraps", "compost", "wheat_flour",
	"flatbread", "garden_stew", "fruit_bowl", "roasted_vegetables",
	"dried_berries", "dried_fruit", "dried_vegetables"
]
const PANTRY_CAPACITY_UNITS := 24
const PANTRY_RESOURCE_WEIGHTS := {
	"food_ration": 2,
	"clean_water": 2,
	"wild_food": 1,
	"raw_fish": 2,
	"cooked_fish": 2,
	"farm_food": 1,
	"wheat_food": 1,
	"carrot_food": 1,
	"tomato_food": 1,
	"orchard_fruit": 1,
	"wheat_flour": 1,
	"flatbread": 2,
	"garden_stew": 2,
	"fruit_bowl": 2,
	"roasted_vegetables": 2,
	"dried_berries": 1,
	"dried_fruit": 1,
	"dried_vegetables": 1
}
const PANTRY_RESOURCE_ORDER := [
	"food_ration", "clean_water", "wild_food", "raw_fish", "cooked_fish",
	"farm_food", "wheat_food", "carrot_food", "tomato_food", "orchard_fruit",
	"wheat_flour", "flatbread", "garden_stew", "fruit_bowl", "roasted_vegetables",
	"dried_berries", "dried_fruit", "dried_vegetables"
]

@export_group("Movement")
@export var walk_speed: float = 5.8
@export var sprint_speed: float = 8.6
@export var ground_acceleration: float = 19.0
@export var air_acceleration: float = 6.5
@export var braking_acceleration: float = 25.0
@export var jump_velocity: float = 6.4
@export var coyote_time: float = 0.12

@export_group("Camera")
@export_range(0.001, 0.008, 0.0001) var mouse_sensitivity: float = 0.0025
@export var invert_vertical_look: bool = false
@export var camera_collision_mask: int = 1
@export var camera_smoothing: float = 18.0

const THIRD_PERSON_CAMERA_OFFSET := Vector3(0.0, 0.86, 6.1)
const FIRST_PERSON_CAMERA_OFFSET := Vector3(0.0, 0.38, -0.04)
const MIN_CAMERA_DISTANCE := 0.28

var _camera_pivot: Node3D
var _camera: Camera3D
var _is_first_person := false
var _visual_root: Node3D
var _torso_pivot: Node3D
var _head_pivot: Node3D
var _arm_pivots: Array[Node3D] = []
var _leg_pivots: Array[Node3D] = []
var _hud: Node
var _world_source: Node
var _carried_creature_record: Dictionary = {}
var _mobile_move_vector := Vector2.ZERO
var _mobile_sprinting := false
var _jump_buffer := 0.0
var _coyote_timer := 0.0
var _animation_clock := 0.0
var _interactable_scan_timer := 0.0
var _nearest_interactable: Node3D
var _resource_inventory: Dictionary = {"food_ration": 3, "clean_water": 3, "wheat_seed": 1, "carrot_seed": 1, "tomato_seed": 1}
var _selected_crop_seed := "wheat"
var _selected_plant_recipe := "flatbread"
var _selected_preservation_recipe := "dried_berries"
var _selected_build_piece := "foundation"
var _selected_base_storage_resource := "food_ration"
var _base_storage_transfer_mode := "store"
var _pantry_inventory: Dictionary = {}
var _selected_pantry_resource := "food_ration"
var _pantry_transfer_mode := "store"
var _thermal_gear_level := 1
var _thermal_cloak_visual: MeshInstance3D
var _pickaxe_tier := 1
var _pickaxe_durability := 80
var _pickaxe_visual: Node3D
var _pickaxe_head_visual: MeshInstance3D
var _armor_slots: Dictionary = {"helmet": 0, "chest": 0, "boots": 0}
var _armor_next_slot_index := 0
var _helmet_armor_visual: MeshInstance3D
var _chest_armor_visual: MeshInstance3D
var _boot_armor_visuals: Array[MeshInstance3D] = []
var _survival_vitals
var _environment_source: Node
var _vitals_hud_timer := 0.0

func _ready() -> void:
	floor_snap_length = 0.42
	floor_max_angle = deg_to_rad(48.0)
	floor_constant_speed = true
	floor_stop_on_slope = true
	floor_block_on_wall = true
	max_slides = 6
	_build_collision()
	_build_character_visual()
	_build_camera()
	_survival_vitals = SurvivalVitalsScript.new()

func set_hud(hud: Node) -> void:
	_hud = hud
	if is_instance_valid(_hud) and _hud.has_method("set_inventory_status"):
		_hud.call("set_inventory_status", _format_resource_inventory())
	_update_capsule_action_label()
	_update_survival_hud(true)


func set_world_source(world_source: Node) -> void:
	_world_source = world_source


func set_environment_source(environment_source: Node) -> void:
	_environment_source = environment_source


func get_persistent_state() -> Dictionary:
	var carried_record := _carried_creature_record.duplicate(true)
	if carried_record.has("origin_position") and carried_record["origin_position"] is Vector3:
		carried_record["origin_position"] = _position_to_save_array(carried_record["origin_position"])
	return {
		"position": _position_to_save_array(global_position),
		"yaw": rotation.y,
		"camera_yaw": _camera_pivot.rotation.y if is_instance_valid(_camera_pivot) else 0.0,
		"camera_pitch": _camera_pivot.rotation.x if is_instance_valid(_camera_pivot) else deg_to_rad(-14.0),
		"first_person": _is_first_person,
		"mouse_sensitivity": mouse_sensitivity,
		"thermal_gear_level": _thermal_gear_level,
		"pickaxe_tier": _pickaxe_tier,
		"pickaxe_durability": _pickaxe_durability,
		"armor_slots": _armor_slots.duplicate(true),
		"armor_next_slot_index": _armor_next_slot_index,
		"resource_inventory": _resource_inventory.duplicate(true),
		"selected_crop_seed": _selected_crop_seed,
		"selected_plant_recipe": _selected_plant_recipe,
		"selected_preservation_recipe": _selected_preservation_recipe,
		"selected_build_piece": _selected_build_piece,
		"selected_base_storage_resource": _selected_base_storage_resource,
		"base_storage_transfer_mode": _base_storage_transfer_mode,
		"pantry_inventory": _pantry_inventory.duplicate(true),
		"selected_pantry_resource": _selected_pantry_resource,
		"pantry_transfer_mode": _pantry_transfer_mode,
		"carried_creature": carried_record,
		"survival_vitals": _survival_vitals.get_persistent_state() if is_instance_valid(_survival_vitals) else {}
	}


func load_persistent_state(state: Dictionary) -> bool:
	if state.is_empty():
		return false
	var position_value = state.get("position", [])
	if position_value is Array and position_value.size() == 3:
		global_position = _position_from_save_array(position_value)
	rotation.y = float(state.get("yaw", rotation.y))
	if is_instance_valid(_camera_pivot):
		_camera_pivot.rotation.y = float(state.get("camera_yaw", _camera_pivot.rotation.y))
		_camera_pivot.rotation.x = clampf(
			float(state.get("camera_pitch", _camera_pivot.rotation.x)),
			deg_to_rad(-62.0),
			deg_to_rad(24.0)
		)
	mouse_sensitivity = clampf(float(state.get("mouse_sensitivity", mouse_sensitivity)), 0.001, 0.008)
	_thermal_gear_level = clampi(int(state.get("thermal_gear_level", 1)), 0, 2)
	if is_instance_valid(_thermal_cloak_visual):
		_thermal_cloak_visual.visible = _thermal_gear_level > 0
	_pickaxe_tier = clampi(int(state.get("pickaxe_tier", 1)), 1, 3)
	var max_durability := _get_pickaxe_max_durability()
	_pickaxe_durability = clampi(int(state.get("pickaxe_durability", max_durability)), 0, max_durability)
	_refresh_pickaxe_visual()
	_armor_slots.clear()
	var armor_value = state.get("armor_slots", {})
	for armor_slot in ["helmet", "chest", "boots"]:
		var saved_tier := int(armor_value.get(armor_slot, 0)) if armor_value is Dictionary else 0
		_armor_slots[armor_slot] = clampi(saved_tier, 0, 3)
	_armor_next_slot_index = clampi(int(state.get("armor_next_slot_index", 0)), 0, ARMOR_SLOT_ORDER.size() - 1)
	_refresh_armor_visuals()
	_is_first_person = bool(state.get("first_person", false))
	if is_instance_valid(_visual_root):
		_visual_root.visible = not _is_first_person
	if is_instance_valid(_camera):
		_camera.fov = 82.0 if _is_first_person else 72.0

	_resource_inventory.clear()
	var inventory_value = state.get("resource_inventory", {})
	if inventory_value is Dictionary:
		for resource_kind in ["iron_ore", "quartz", "lumen_crystal", "precision_component", "food_ration", "wild_food", "raw_fish", "cooked_fish", "clean_water", "crop_seed", "wheat_seed", "carrot_seed", "tomato_seed", "farm_food", "wheat_food", "carrot_food", "tomato_food", "orchard_fruit", "plant_scraps", "compost", "wheat_flour", "flatbread", "garden_stew", "fruit_bowl", "roasted_vegetables", "dried_berries", "dried_fruit", "dried_vegetables"]:
			var fallback_amount := 3 if resource_kind in ["food_ration", "clean_water"] and not inventory_value.has(resource_kind) else 0
			var amount := clampi(int(inventory_value.get(resource_kind, fallback_amount)), 0, 1000000)
			if amount > 0:
				_resource_inventory[resource_kind] = amount
		var has_typed_seed: bool = inventory_value.has("wheat_seed") or inventory_value.has("carrot_seed") or inventory_value.has("tomato_seed")
		if not state.has("selected_crop_seed") and not has_typed_seed and not inventory_value.has("crop_seed"):
			_resource_inventory["wheat_seed"] = 1
			_resource_inventory["carrot_seed"] = 1
			_resource_inventory["tomato_seed"] = 1
	else:
		_resource_inventory["food_ration"] = 3
		_resource_inventory["clean_water"] = 3
		_resource_inventory["wheat_seed"] = 1
		_resource_inventory["carrot_seed"] = 1
		_resource_inventory["tomato_seed"] = 1
	_selected_crop_seed = str(state.get("selected_crop_seed", "wheat"))
	if _selected_crop_seed not in ["wheat", "carrot", "tomato"]:
		_selected_crop_seed = "wheat"
	_selected_plant_recipe = str(state.get("selected_plant_recipe", "flatbread"))
	if _selected_plant_recipe not in ["flatbread", "garden_stew", "fruit_bowl", "roasted_vegetables", "optional_fish"]:
		_selected_plant_recipe = "flatbread"
	_selected_preservation_recipe = str(state.get("selected_preservation_recipe", "dried_berries"))
	if _selected_preservation_recipe not in ["dried_berries", "dried_fruit", "dried_vegetables"]:
		_selected_preservation_recipe = "dried_berries"
	_selected_build_piece = str(state.get("selected_build_piece", "foundation"))
	if _selected_build_piece not in BUILD_PIECE_ORDER:
		_selected_build_piece = "foundation"
	_selected_base_storage_resource = str(state.get("selected_base_storage_resource", "food_ration"))
	if _selected_base_storage_resource not in BASE_STORAGE_RESOURCE_ORDER:
		_selected_base_storage_resource = "food_ration"
	_base_storage_transfer_mode = str(state.get("base_storage_transfer_mode", "store"))
	if _base_storage_transfer_mode not in ["store", "take"]:
		_base_storage_transfer_mode = "store"
	_pantry_inventory.clear()
	var pantry_value = state.get("pantry_inventory", {})
	if pantry_value is Dictionary:
		for pantry_resource in PANTRY_RESOURCE_ORDER:
			var pantry_amount := clampi(int(pantry_value.get(pantry_resource, 0)), 0, 1000000)
			var pantry_weight := int(PANTRY_RESOURCE_WEIGHTS[pantry_resource])
			var remaining_capacity := PANTRY_CAPACITY_UNITS - get_pantry_used_units()
			var accepted_amount := mini(pantry_amount, maxi(floori(float(remaining_capacity) / float(pantry_weight)), 0))
			if accepted_amount > 0:
				_pantry_inventory[pantry_resource] = accepted_amount
	_selected_pantry_resource = str(state.get("selected_pantry_resource", "food_ration"))
	if not PANTRY_RESOURCE_WEIGHTS.has(_selected_pantry_resource):
		_selected_pantry_resource = "food_ration"
	_pantry_transfer_mode = str(state.get("pantry_transfer_mode", "store"))
	if _pantry_transfer_mode not in ["store", "take"]:
		_pantry_transfer_mode = "store"

	var survival_value = state.get("survival_vitals", {})
	if survival_value is Dictionary and is_instance_valid(_survival_vitals):
		_survival_vitals.load_persistent_state(survival_value)

	_carried_creature_record.clear()
	var carried_value = state.get("carried_creature", {})
	if carried_value is Dictionary and not carried_value.is_empty():
		var restored_carried: Dictionary = carried_value.duplicate(true)
		var origin_value = restored_carried.get("origin_position", [])
		if restored_carried.has("id") and restored_carried.has("species_id") and origin_value is Array and origin_value.size() == 3:
			restored_carried["origin_position"] = _position_from_save_array(origin_value)
			_carried_creature_record = restored_carried

	_refresh_inventory_status()
	if has_carried_creature() and is_instance_valid(_hud):
		_hud.call("set_creature_status", "FIELD CAPSULE  /  CARRYING %s" % str(_carried_creature_record.get("display_name", "CREATURE")).to_upper())
	_update_capsule_action_label()
	_update_survival_hud(true)
	return true


func _position_to_save_array(value: Vector3) -> Array[float]:
	return [value.x, value.y, value.z]


func _position_from_save_array(value: Array) -> Vector3:
	return Vector3(float(value[0]), float(value[1]), float(value[2]))




func notify_resource_collected(resource_kind: String, display_name: String, quantity: int) -> void:
	var safe_quantity := maxi(quantity, 1)
	_resource_inventory[resource_kind] = int(_resource_inventory.get(resource_kind, 0)) + safe_quantity
	if is_instance_valid(_hud):
		_hud.call("set_inventory_status", _format_resource_inventory())
		_hud.call(
			"show_message",
			"COLLECTED  %s  +%d   /   TOTAL %d" % [
				display_name.to_upper(),
				safe_quantity,
				get_resource_count(resource_kind)
			]
		)


func notify_mining_progress(display_name: String, hits_remaining: int) -> void:
	if is_instance_valid(_hud):
		_hud.call("show_message", "MINING  /  %s  /  %d MORE HIT(S)" % [display_name.to_upper(), maxi(hits_remaining, 1)])


func notify_resource_unavailable(display_name: String, remaining_seconds: int) -> void:
	if not is_instance_valid(_hud):
		return
	var wait_text := "%d SEC" % maxi(remaining_seconds, 1)
	if remaining_seconds >= 60:
		wait_text = "%d MIN" % ceili(float(remaining_seconds) / 60.0)
	_hud.call("show_message", "%s IS REGROWING  /  TRY AGAIN IN %s" % [display_name.to_upper(), wait_text])


func notify_creature_observed(creature_name: String, newly_discovered: bool, total_records: int) -> void:
	if is_instance_valid(_hud):
		_hud.call(
			"set_creature_status",
			"FIELD NOTES  /  %d SPECIES  |  %s" % [total_records, creature_name.to_upper()]
		)
		if newly_discovered:
			_hud.call("show_message", "NEW FIELD RECORD  —  %s" % creature_name.to_upper())
		else:
			_hud.call("show_message", "%s  —  ALREADY IN FIELD NOTES" % creature_name.to_upper())


func consume_resource(resource_kind: String, quantity: int = 1) -> bool:
	var safe_quantity := maxi(quantity, 1)
	if get_resource_count(resource_kind) < safe_quantity:
		return false
	# Consume the carried stack first; use the portable pantry only for the remainder.
	var carried_amount := int(_resource_inventory.get(resource_kind, 0))
	var from_carried := mini(carried_amount, safe_quantity)
	var remaining_carried := carried_amount - from_carried
	if remaining_carried > 0:
		_resource_inventory[resource_kind] = remaining_carried
	else:
		_resource_inventory.erase(resource_kind)
	var from_pantry := safe_quantity - from_carried
	if from_pantry > 0:
		var pantry_amount := int(_pantry_inventory.get(resource_kind, 0)) - from_pantry
		if pantry_amount > 0:
			_pantry_inventory[resource_kind] = pantry_amount
		else:
			_pantry_inventory.erase(resource_kind)
	_refresh_inventory_status()
	return true


func get_pickaxe_tier() -> int:
	return _pickaxe_tier


func _get_pickaxe_max_durability() -> int:
	return int(PICKAXE_DURABILITY_BY_TIER.get(_pickaxe_tier, 80))


func get_pickaxe_durability() -> int:
	return _pickaxe_durability


func get_pickaxe_max_durability() -> int:
	return _get_pickaxe_max_durability()


func get_pickaxe_status() -> String:
	var tier_name := "STONE"
	match _pickaxe_tier:
		2:
			tier_name = "IRON"
		3:
			tier_name = "CRYSTAL"
	return "%s PICKAXE  /  DURABILITY %d/%d" % [
		tier_name,
		_pickaxe_durability,
		_get_pickaxe_max_durability()
	]


func can_use_pickaxe() -> bool:
	return _pickaxe_durability > 0


func notify_pickaxe_unusable() -> void:
	if is_instance_valid(_hud):
		_hud.call("show_message", "PICKAXE BROKEN  /  VISIT THE FRONTIER REPAIR BENCH")


func apply_pickaxe_wear(amount: int = 1) -> bool:
	if not can_use_pickaxe():
		notify_pickaxe_unusable()
		return false
	_pickaxe_durability = maxi(_pickaxe_durability - maxi(amount, 1), 0)
	if _pickaxe_durability == 0:
		notify_pickaxe_unusable()
	return true


func repair_pickaxe() -> bool:
	var maximum := _get_pickaxe_max_durability()
	if _pickaxe_durability >= maximum:
		if is_instance_valid(_hud):
			_hud.call("show_message", "PICKAXE CONDITION  /  ALREADY AT 100%")
		return false
	var costs: Dictionary = PICKAXE_REPAIR_COSTS.get(_pickaxe_tier, {})
	var labels := {
		"plant_scraps": "PLANT SCRAPS",
		"iron_ore": "IRON",
		"quartz": "QUARTZ",
		"lumen_crystal": "LUMEN"
	}
	var missing: Array[String] = []
	for resource_kind in costs:
		var required := int(costs[resource_kind])
		var available := get_resource_count(str(resource_kind))
		if available < required:
			missing.append("%s %d/%d" % [str(labels.get(resource_kind, resource_kind)), available, required])
	if not missing.is_empty():
		if is_instance_valid(_hud):
			_hud.call("show_message", "REPAIR NEEDS  /  " + "  |  ".join(missing))
		return false
	for resource_kind in costs:
		if not consume_resource(str(resource_kind), int(costs[resource_kind])):
			return false
	_pickaxe_durability = maximum
	if is_instance_valid(_hud):
		_hud.call("show_message", "PICKAXE REPAIRED  /  %s" % get_pickaxe_status())
	return true


func maintain_pickaxe() -> void:
	if _pickaxe_durability < _get_pickaxe_max_durability():
		repair_pickaxe()
		return
	upgrade_pickaxe()


func get_mining_power() -> int:
	return _pickaxe_tier if can_use_pickaxe() else 0


func upgrade_pickaxe() -> void:
	if _pickaxe_tier >= 3:
		if is_instance_valid(_hud):
			_hud.call("show_message", "CRYSTAL PICKAXE  /  MAXIMUM TIER REACHED")
		return

	var next_tier := _pickaxe_tier + 1
	var costs: Dictionary
	if next_tier == 2:
		costs = {"iron_ore": 6, "quartz": 3}
	else:
		costs = {"iron_ore": 10, "quartz": 6, "lumen_crystal": 2}

	var labels := {"iron_ore": "IRON", "quartz": "QUARTZ", "lumen_crystal": "LUMEN"}
	var missing: Array[String] = []
	for resource_kind in costs:
		var required_amount := int(costs[resource_kind])
		var available_amount := get_resource_count(str(resource_kind))
		if available_amount < required_amount:
			missing.append("%s %d/%d" % [str(labels.get(resource_kind, str(resource_kind).to_upper())), available_amount, required_amount])
	if not missing.is_empty():
		if is_instance_valid(_hud):
			_hud.call("show_message", "WORKBENCH NEEDS  /  " + "  |  ".join(missing))
		return

	for resource_kind in costs:
		consume_resource(str(resource_kind), int(costs[resource_kind]))
	_pickaxe_tier = next_tier
	_pickaxe_durability = _get_pickaxe_max_durability()
	_refresh_pickaxe_visual()
	if is_instance_valid(_hud):
		var tier_name := "IRON PICKAXE" if _pickaxe_tier == 2 else "CRYSTAL PICKAXE"
		_hud.call("show_message", "TOOL UPGRADED  /  %s  /  MINING POWER %d" % [tier_name, _pickaxe_tier])



func get_armor_slot_level(slot: String) -> int:
	if not _armor_slots.has(slot):
		return 0
	return clampi(int(_armor_slots.get(slot, 0)), 0, 3)


func get_armor_damage_reduction() -> float:
	var reduction := 0.0
	for armor_slot in ["helmet", "chest", "boots"]:
		var tier := get_armor_slot_level(armor_slot)
		var protection: Array = ARMOR_SLOT_PROTECTION.get(armor_slot, [])
		if tier > 0 and tier <= protection.size():
			reduction += float(protection[tier - 1])
	return clampf(reduction, 0.0, 0.40)


func get_armor_status() -> String:
	return "ARMOR H%d C%d B%d  /  BLOCK %d%%" % [
		get_armor_slot_level("helmet"),
		get_armor_slot_level("chest"),
		get_armor_slot_level("boots"),
		roundi(get_armor_damage_reduction() * 100.0)
	]


func get_next_armor_slot() -> String:
	for offset in range(ARMOR_SLOT_ORDER.size()):
		var index := (_armor_next_slot_index + offset) % ARMOR_SLOT_ORDER.size()
		var slot := str(ARMOR_SLOT_ORDER[index])
		if get_armor_slot_level(slot) < 3:
			return slot
	return ""


func get_next_armor_upgrade_label() -> String:
	var slot := get_next_armor_slot()
	if slot.is_empty():
		return "ALL ARMOR SLOTS MAXED"
	var next_tier := get_armor_slot_level(slot) + 1
	return "%s  /  %s" % [slot.to_upper(), str(ARMOR_TIER_NAMES.get(next_tier, "ARMOR"))]


func maintain_armor() -> void:
	var slot := get_next_armor_slot()
	if slot.is_empty():
		if is_instance_valid(_hud):
			_hud.call("show_message", "ARMOR FORGE  /  ALL THREE SLOTS ARE AT MAXIMUM TIER")
		return
	upgrade_armor_slot(slot)


func upgrade_armor_slot(slot: String) -> bool:
	if slot not in ["helmet", "chest", "boots"]:
		if is_instance_valid(_hud):
			_hud.call("show_message", "ARMOR FORGE  /  UNKNOWN EQUIPMENT SLOT")
		return false
	var current_tier := get_armor_slot_level(slot)
	if current_tier >= 3:
		if is_instance_valid(_hud):
			_hud.call("show_message", "%s ARMOR  /  MAXIMUM TIER REACHED" % slot.to_upper())
		return false

	var next_tier := current_tier + 1
	var costs: Dictionary = ARMOR_TIER_COSTS.get(next_tier, {})
	var labels := {
		"plant_scraps": "PLANT SCRAPS",
		"iron_ore": "IRON",
		"quartz": "QUARTZ",
		"lumen_crystal": "LUMEN"
	}
	var missing: Array[String] = []
	for resource_kind in costs:
		var required := int(costs[resource_kind])
		var available := get_resource_count(str(resource_kind))
		if available < required:
			missing.append("%s %d/%d" % [str(labels.get(resource_kind, resource_kind)), available, required])
	if not missing.is_empty():
		if is_instance_valid(_hud):
			_hud.call("show_message", "ARMOR NEEDS  /  " + "  |  ".join(missing))
		return false

	for resource_kind in costs:
		if not consume_resource(str(resource_kind), int(costs[resource_kind])):
			return false
	_armor_slots[slot] = next_tier
	var slot_index := ARMOR_SLOT_ORDER.find(slot)
	_armor_next_slot_index = (slot_index + 1) % ARMOR_SLOT_ORDER.size()
	_refresh_armor_visuals()
	_refresh_inventory_status()
	if is_instance_valid(_hud):
		_hud.call(
			"show_message",
			"ARMOR FORGED  /  %s %s  /  TOTAL BLOCK %d%%" % [
				slot.to_upper(),
				str(ARMOR_TIER_NAMES.get(next_tier, "ARMOR")),
				roundi(get_armor_damage_reduction() * 100.0)
			]
		)
	return true


func receive_damage(amount: float) -> float:
	var safe_damage := maxf(amount, 0.0)
	if safe_damage <= 0.0 or not is_instance_valid(_survival_vitals):
		return 0.0
	var applied_damage := safe_damage * (1.0 - get_armor_damage_reduction())
	_survival_vitals.take_damage(applied_damage)
	_update_survival_hud(true)
	if is_instance_valid(_hud):
		_hud.call(
			"show_message",
			"IMPACT  /  ARMOR BLOCKED %d%%  /  -%.1f HP" % [
				roundi(get_armor_damage_reduction() * 100.0),
				applied_damage
			]
		)
	return applied_damage


func _get_armor_material(tier: int) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	match tier:
		1:
			material.albedo_color = Color(0.39, 0.29, 0.19)
			material.roughness = 0.88
		2:
			material.albedo_color = Color(0.34, 0.43, 0.49)
			material.metallic = 0.78
			material.roughness = 0.34
		3:
			material.albedo_color = Color(0.14, 0.55, 0.67)
			material.metallic = 0.58
			material.roughness = 0.22
			material.emission_enabled = true
			material.emission = Color(0.03, 0.24, 0.34)
			material.emission_energy_multiplier = 0.8
	return material


func _refresh_armor_visuals() -> void:
	var helmet_tier := get_armor_slot_level("helmet")
	if is_instance_valid(_helmet_armor_visual):
		_helmet_armor_visual.visible = helmet_tier > 0
		if helmet_tier > 0:
			_helmet_armor_visual.material_override = _get_armor_material(helmet_tier)

	var chest_tier := get_armor_slot_level("chest")
	if is_instance_valid(_chest_armor_visual):
		_chest_armor_visual.visible = chest_tier > 0
		if chest_tier > 0:
			_chest_armor_visual.material_override = _get_armor_material(chest_tier)

	var boot_tier := get_armor_slot_level("boots")
	for boot_visual in _boot_armor_visuals:
		if is_instance_valid(boot_visual):
			boot_visual.visible = boot_tier > 0
			if boot_tier > 0:
				boot_visual.material_override = _get_armor_material(boot_tier)


func _refresh_pickaxe_visual() -> void:
	if not is_instance_valid(_pickaxe_head_visual):
		return
	var material := StandardMaterial3D.new()
	match _pickaxe_tier:
		1:
			material.albedo_color = Color(0.42, 0.45, 0.43)
			material.roughness = 0.88
		2:
			material.albedo_color = Color(0.40, 0.47, 0.52)
			material.metallic = 0.76
			material.roughness = 0.34
		3:
			material.albedo_color = Color(0.17, 0.62, 0.72)
			material.metallic = 0.58
			material.roughness = 0.24
			material.emission_enabled = true
			material.emission = Color(0.04, 0.28, 0.40)
			material.emission_energy_multiplier = 0.7
	_pickaxe_head_visual.material_override = material


func _create_pickaxe_visual(parent: Node3D) -> void:
	_pickaxe_visual = Node3D.new()
	_pickaxe_visual.name = "EquippedPickaxe"
	parent.add_child(_pickaxe_visual)
	var handle_material := StandardMaterial3D.new()
	handle_material.albedo_color = Color(0.27, 0.17, 0.09)
	handle_material.roughness = 0.94
	var handle_mesh := CylinderMesh.new()
	handle_mesh.top_radius = 0.035
	handle_mesh.bottom_radius = 0.05
	handle_mesh.height = 0.88
	var handle := MeshInstance3D.new()
	handle.name = "PickaxeHandle"
	handle.mesh = handle_mesh
	handle.material_override = handle_material
	handle.position = Vector3(0.0, -0.68, -0.08)
	handle.rotation.z = deg_to_rad(-11.0)
	_pickaxe_visual.add_child(handle)
	var head_mesh := BoxMesh.new()
	head_mesh.size = Vector3(0.70, 0.13, 0.16)
	_pickaxe_head_visual = MeshInstance3D.new()
	_pickaxe_head_visual.name = "PickaxeHead"
	_pickaxe_head_visual.mesh = head_mesh
	_pickaxe_head_visual.position = Vector3(0.0, -0.28, -0.08)
	_pickaxe_visual.add_child(_pickaxe_head_visual)
	_refresh_pickaxe_visual()


func notify_creature_bond_progress(creature_name: String, progress: int, required: int) -> void:
	if is_instance_valid(_hud):
		_hud.call("show_message", "%s TRUST  /  %d OF %d LUMEN OFFERINGS" % [
			creature_name.to_upper(),
			progress,
			required
		])


func notify_creature_bond_need(creature_name: String) -> void:
	if is_instance_valid(_hud):
		_hud.call("show_message", "%s NEEDS 1 LUMEN CRYSTAL TO BUILD TRUST" % creature_name.to_upper())


func notify_creature_bonded(creature_name: String, total_bonded: int) -> void:
	if is_instance_valid(_hud):
		_hud.call(
			"set_creature_status",
			"FIELD NOTES  /  BONDED COMPANIONS %d  |  %s" % [total_bonded, creature_name.to_upper()]
		)
		_hud.call("show_message", "%s TRUSTED YOU  /  COMPANION BONDED" % creature_name.to_upper())


func notify_companion_command(creature_name: String, following: bool) -> void:
	if is_instance_valid(_hud):
		var command_status := "FOLLOWING YOU" if following else "STAYING HERE"
		_hud.call("show_message", "COMPANION %s  /  %s" % [creature_name.to_upper(), command_status])


func notify_companion_trained(creature_name: String, level: int, quartz_cost: int, follow_speed: float, follow_distance: float) -> void:
	if is_instance_valid(_hud):
		_hud.call("set_creature_status", "COMPANION  /  %s  /  TRAIL TRAINING %d OF 2" % [creature_name.to_upper(), level])
		_hud.call("show_message", "%s TRAINING RANK %d  /  FOLLOW %.2f  /  TRAIL GAP %.2fM" % [creature_name.to_upper(), level, follow_speed, follow_distance])


func notify_companion_training_need(creature_name: String, quartz_cost: int) -> void:
	if is_instance_valid(_hud):
		_hud.call("show_message", "%s NEEDS %d QUARTZ FOR TRAIL TRAINING" % [creature_name.to_upper(), quartz_cost])


func notify_companion_training_max(creature_name: String) -> void:
	if is_instance_valid(_hud):
		_hud.call("show_message", "%s HAS REACHED MAX TRAIL TRAINING" % creature_name.to_upper())


func train_nearest_companion() -> void:
	var nearest_companion: Node3D
	var nearest_distance := 4.8
	for candidate in get_tree().get_nodes_in_group("interactable"):
		if not candidate is Node3D or not candidate.has_method("is_tamed") or not candidate.has_method("train_companion"):
			continue
		if not bool(candidate.call("is_tamed")):
			continue
		var distance := global_position.distance_to(candidate.global_position)
		if distance <= nearest_distance:
			nearest_distance = distance
			nearest_companion = candidate
	if not is_instance_valid(nearest_companion):
		if is_instance_valid(_hud):
			_hud.call("show_message", "MOVE WITHIN 4.8M OF A BONDED COMPANION TO TRAIN")
		return
	nearest_companion.call("train_companion", self)


func can_carry_creature() -> bool:
	return _carried_creature_record.is_empty()


func has_carried_creature() -> bool:
	return not _carried_creature_record.is_empty()


func get_carried_creature_record() -> Dictionary:
	return _carried_creature_record.duplicate(true)


func notify_creature_captured(record: Dictionary) -> void:
	if not can_carry_creature() or record.is_empty():
		return
	_carried_creature_record = record.duplicate(true)
	_update_capsule_action_label()
	if is_instance_valid(_hud):
		_hud.call("set_creature_status", "FIELD CAPSULE  /  CARRYING %s" % str(record.get("display_name", "CREATURE")).to_upper())
		_hud.call("show_message", "%s SECURED  /  NON-LETHAL CAPSULE ACTIVE" % str(record.get("display_name", "CREATURE")).to_upper())


func notify_capture_blocked(reason: String) -> void:
	if is_instance_valid(_hud):
		_hud.call("show_message", "FIELD CAPSULE  /  " + reason.to_upper())


func _update_capsule_action_label() -> void:
	_update_prompt()


func try_capture_or_release() -> void:
	if has_carried_creature():
		if not is_instance_valid(_world_source) or not _world_source.has_method("release_captured_creature"):
			notify_capture_blocked("The transport system is unavailable.")
			return
		var release_position := _get_capsule_release_position()
		if release_position == Vector3.ZERO:
			notify_capture_blocked("No safe habitat nearby. Move to suitable ground before release.")
			return
		var creature_id := str(_carried_creature_record.get("id", ""))
		if bool(_world_source.call("release_captured_creature", creature_id, release_position)):
			var released_name := str(_carried_creature_record.get("display_name", "CREATURE"))
			_carried_creature_record.clear()
			_update_capsule_action_label()
			if is_instance_valid(_hud):
				_hud.call("set_creature_status", "FIELD CAPSULE  /  EMPTY")
				_hud.call("show_message", "%s RELEASED  /  RELOCATION RECORDED" % released_name.to_upper())
		else:
			notify_capture_blocked("Release failed. The capsule remains sealed.")
		return
	if not is_instance_valid(_nearest_interactable):
		_scan_for_interactable()
	if not is_instance_valid(_nearest_interactable):
		notify_capture_blocked("Move close to a calm wild creature first.")
		return
	if global_position.distance_to(_nearest_interactable.global_position) > _get_interactable_range(_nearest_interactable):
		notify_capture_blocked("Move closer to the creature.")
		return
	if _nearest_interactable.has_method("capture_for_transport"):
		_nearest_interactable.call("capture_for_transport", self)
	else:
		notify_capture_blocked("The Field Capsule only secures wild herbivores.")


func _get_capsule_release_position() -> Vector3:
	var forward := Vector3.FORWARD
	if is_instance_valid(_camera_pivot):
		forward = -_camera_pivot.global_basis.z
	forward.y = 0.0
	if forward.length_squared() < 0.001:
		forward = Vector3.FORWARD
	forward = forward.normalized()
	var desired := global_position + forward * 3.2
	if is_instance_valid(_world_source) and _world_source.has_method("get_safe_creature_release_position"):
		return _world_source.call("get_safe_creature_release_position", str(_carried_creature_record.get("species_id", "mossback")), desired)
	return Vector3.ZERO


func eat_ration() -> void:
	if not is_instance_valid(_survival_vitals):
		return
	# Cooked plant meals come first; hunting/fishing is never required.
	if _eat_crop_food("garden_stew", "GARDEN STEW", 72.0):
		return
	if _eat_crop_food("roasted_vegetables", "ROASTED VEGETABLES", 64.0):
		return
	if _eat_crop_food("flatbread", "FLATBREAD", 48.0):
		return
	if _eat_crop_food("fruit_bowl", "FRUIT BOWL", 44.0):
		return
	# Preserved provisions are shelf-stable and prioritised before fresh ingredients.
	if _eat_crop_food("dried_vegetables", "DRIED VEGETABLES", 46.0):
		return
	if _eat_crop_food("dried_fruit", "DRIED FRUIT", 48.0):
		return
	if _eat_crop_food("dried_berries", "DRIED BERRIES", 42.0):
		return
	if get_resource_count("farm_food") > 0:
		if not _survival_vitals.consume_farm_food():
			if is_instance_valid(_hud):
				_hud.call("show_message", "HUNGER IS ALREADY FULL")
			return
		consume_resource("farm_food", 1)
		if is_instance_valid(_hud):
			_hud.call("show_message", "FRESH VEGETABLES EATEN  /  HUNGER +40")
		_update_survival_hud(true)
		return
	if _eat_crop_food("wheat_food", "WHEAT", 36.0):
		return
	if _eat_crop_food("carrot_food", "CARROTS", 40.0):
		return
	if _eat_crop_food("tomato_food", "TOMATOES", 38.0):
		return
	if get_resource_count("orchard_fruit") > 0:
		if not _survival_vitals.consume_orchard_fruit():
			if is_instance_valid(_hud):
				_hud.call("show_message", "HUNGER IS ALREADY FULL")
			return
		consume_resource("orchard_fruit", 1)
		if is_instance_valid(_hud):
			_hud.call("show_message", "FRESH FRUIT EATEN  /  HUNGER +34")
		_update_survival_hud(true)
		return
	if get_resource_count("wild_food") > 0:
		if not _survival_vitals.consume_foraged_food():
			if is_instance_valid(_hud):
				_hud.call("show_message", "HUNGER IS ALREADY FULL")
			return
		consume_resource("wild_food", 1)
		if is_instance_valid(_hud):
			_hud.call("show_message", "WILD BERRIES EATEN  /  HUNGER +28")
		_update_survival_hud(true)
		return
	if get_resource_count("food_ration") > 0:
		if not _survival_vitals.consume_ration():
			if is_instance_valid(_hud):
				_hud.call("show_message", "HUNGER IS ALREADY FULL")
			return
		consume_resource("food_ration", 1)
		if is_instance_valid(_hud):
			_hud.call("show_message", "FOOD RATION USED  /  HUNGER +42")
		_update_survival_hud(true)
		return
	if get_resource_count("cooked_fish") > 0:
		if not _survival_vitals.consume_cooked_fish():
			if is_instance_valid(_hud):
				_hud.call("show_message", "HUNGER IS ALREADY FULL")
			return
		consume_resource("cooked_fish", 1)
		if is_instance_valid(_hud):
			_hud.call("show_message", "COOKED FISH EATEN  /  HUNGER +52")
		_update_survival_hud(true)
		return
	if is_instance_valid(_hud):
		_hud.call("show_message", "NO FOOD  /  GROW CROPS OR GATHER BERRIES")


func get_selected_crop_seed() -> String:
	return _selected_crop_seed


func cycle_crop_seed() -> void:
	var crop_types := ["wheat", "carrot", "tomato"]
	var current_index := maxi(crop_types.find(_selected_crop_seed), 0)
	for offset in range(1, crop_types.size() + 1):
		var crop_type := str(crop_types[(current_index + offset) % crop_types.size()])
		var seed_resource := str(crop_type) + "_seed"
		if get_resource_count(seed_resource) > 0 or get_resource_count("crop_seed") > 0:
			_selected_crop_seed = crop_type
			var seed_count := get_resource_count(seed_resource)
			if seed_count <= 0:
				seed_count = get_resource_count("crop_seed")
			notify_farm_message("SELECTED %s SEEDS  /  %d AVAILABLE" % [crop_type.to_upper(), seed_count])
			return
	notify_farm_message("NO CROP SEEDS  /  HARVEST A MATURE CROP")


func plant_crop_seed(seed_resource: String = "crop_seed") -> bool:
	if consume_resource(seed_resource, 1):
		return true
	if seed_resource != "crop_seed" and consume_resource("crop_seed", 1):
		return true
	if is_instance_valid(_hud):
		_hud.call("show_message", "NO MATCHING CROP SEEDS  /  USE THE SEED RACK")
	return false


func water_crop() -> bool:
	if not consume_resource("clean_water", 1):
		if is_instance_valid(_hud):
			_hud.call("show_message", "NO WATER  /  GATHER FROM A CLEAR SPRING")
		return false
	return true


func harvest_crop(crop_type: String = "carrot", food_quantity: int = 2) -> void:
	var crop_resources := {
		"wheat": ["wheat_food", "Wheat", "wheat_seed", "Wheat Seeds"],
		"carrot": ["carrot_food", "Carrots", "carrot_seed", "Carrot Seeds"],
		"tomato": ["tomato_food", "Tomatoes", "tomato_seed", "Tomato Seeds"]
	}
	var rewards: Array = crop_resources.get(crop_type, ["farm_food", "Fresh Vegetables", "crop_seed", "Crop Seeds"])
	var safe_quantity := clampi(food_quantity, 2, 5)
	notify_resource_collected(str(rewards[0]), str(rewards[1]), safe_quantity)
	notify_resource_collected(str(rewards[2]), str(rewards[3]), 1)
	notify_resource_collected("plant_scraps", "Plant Scraps", 1)


func _eat_crop_food(resource_kind: String, display_name: String, nutrition: float) -> bool:
	if get_resource_count(resource_kind) <= 0:
		return false
	if not is_instance_valid(_survival_vitals) or not _survival_vitals.consume_crop_food(nutrition):
		if is_instance_valid(_hud):
			_hud.call("show_message", "HUNGER IS ALREADY FULL")
		return true
	consume_resource(resource_kind, 1)
	if is_instance_valid(_hud):
		_hud.call("show_message", "%s EATEN  /  HUNGER +%d" % [display_name, roundi(nutrition)])
	_update_survival_hud(true)
	return true


func get_selected_plant_recipe() -> String:
	return _selected_plant_recipe


func get_selected_plant_recipe_label() -> String:
	var recipe := _get_plant_recipe_data(_selected_plant_recipe)
	return str(recipe.get("label", "Plant-based recipe"))


func cycle_plant_recipe() -> void:
	var recipe_ids := ["flatbread", "garden_stew", "fruit_bowl", "roasted_vegetables", "optional_fish"]
	var current_index := maxi(recipe_ids.find(_selected_plant_recipe), 0)
	_selected_plant_recipe = str(recipe_ids[(current_index + 1) % recipe_ids.size()])
	var recipe := _get_plant_recipe_data(_selected_plant_recipe)
	var recipe_kind := "OPTIONAL FISH" if _selected_plant_recipe == "optional_fish" else "PLANT-BASED"
	notify_farm_message("SELECTED RECIPE: %s  /  %s" % [str(recipe.get("label", _selected_plant_recipe)).to_upper(), recipe_kind])


func _get_plant_recipe_data(recipe_id: String) -> Dictionary:
	match recipe_id:
		"flatbread":
			return {
				"label": "Wheat Flatbread",
				"ingredients": {"wheat_flour": 1, "clean_water": 1},
				"output": "flatbread",
				"output_label": "Wheat Flatbread",
				"quantity": 2,
				"nutrition": 48.0
			}
		"garden_stew":
			return {
				"label": "Garden Stew",
				"ingredients": {"farm_food": 1, "carrot_food": 1, "tomato_food": 1},
				"output": "garden_stew",
				"output_label": "Garden Stew",
				"quantity": 1,
				"nutrition": 72.0
			}
		"fruit_bowl":
			return {
				"label": "Orchard Fruit Bowl",
				"ingredients": {"orchard_fruit": 2, "wild_food": 1},
				"output": "fruit_bowl",
				"output_label": "Fruit Bowl",
				"quantity": 2,
				"nutrition": 44.0
			}
		"optional_fish":
			return {
				"label": "Optional Cooked Fish",
				"ingredients": {"raw_fish": 1},
				"output": "cooked_fish",
				"output_label": "Cooked Fish",
				"quantity": 1,
				"nutrition": 52.0
			}
		"roasted_vegetables":
			return {
				"label": "Roasted Vegetables",
				"ingredients": {"farm_food": 2, "tomato_food": 1},
				"output": "roasted_vegetables",
				"output_label": "Roasted Vegetables",
				"quantity": 1,
				"nutrition": 64.0
			}
	return {}


func mill_wheat_flour() -> bool:
	if get_resource_count("wheat_food") < 2:
		notify_farm_message("STONE MILL NEEDS 2 WHEAT")
		return false
	if not is_instance_valid(_world_source) or not _world_source.has_method("consume_base_power"):
		notify_power_message("GRAIN MILL NEEDS A CONNECTED BASE POWER GRID")
		return false
	if not bool(_world_source.call("consume_base_power", MILLING_POWER_COST, self, "grain_mill")):
		return false
	if not consume_resource("wheat_food", 2):
		return false
	notify_resource_collected("wheat_flour", "Wheat Flour", 1)
	notify_farm_message("POWERED MILL  /  WHEAT GROUND INTO FLOUR")
	return true


func cook_selected_plant_recipe() -> bool:
	var recipe := _get_plant_recipe_data(_selected_plant_recipe)
	if recipe.is_empty():
		return false
	var ingredients: Dictionary = recipe.get("ingredients", {})
	var missing: Array[String] = []
	for ingredient_id in ingredients.keys():
		var needed := int(ingredients[ingredient_id])
		var available := get_resource_count(str(ingredient_id))
		if available < needed:
			missing.append("%s %d/%d" % [str(ingredient_id).replace("_", " ").to_upper(), available, needed])
	if not missing.is_empty():
		notify_farm_message("NEEDS " + "  /  ".join(missing))
		return false
	for ingredient_id in ingredients.keys():
		if not consume_resource(str(ingredient_id), int(ingredients[ingredient_id])):
			return false
	var output_id := str(recipe.get("output", ""))
	var output_label := str(recipe.get("output_label", output_id))
	var output_quantity := maxi(int(recipe.get("quantity", 1)), 1)
	notify_resource_collected(output_id, output_label, output_quantity)
	var recipe_kind := "OPTIONAL FISH" if _selected_plant_recipe == "optional_fish" else "PLANT-BASED MEAL"
	notify_farm_message("%s PREPARED  /  %s" % [recipe_kind, str(recipe.get("label", output_label)).to_upper()])
	return true


func cook_at_campfire() -> bool:
	return cook_selected_plant_recipe()




func get_selected_preservation_recipe() -> String:
	return _selected_preservation_recipe


func get_selected_preservation_recipe_label() -> String:
	var recipe := _get_preservation_recipe_data(_selected_preservation_recipe)
	return str(recipe.get("label", "Preserved food"))


func cycle_preservation_recipe() -> void:
	var recipe_ids := ["dried_berries", "dried_fruit", "dried_vegetables"]
	var current_index := maxi(recipe_ids.find(_selected_preservation_recipe), 0)
	_selected_preservation_recipe = str(recipe_ids[(current_index + 1) % recipe_ids.size()])
	var recipe := _get_preservation_recipe_data(_selected_preservation_recipe)
	notify_farm_message("PRESERVATION SELECTED: %s  /  SHELF-STABLE PROVISIONS" % str(recipe.get("label", _selected_preservation_recipe)).to_upper())


func _get_preservation_recipe_data(recipe_id: String) -> Dictionary:
	match recipe_id:
		"dried_berries":
			return {
				"label": "Sun-dried Berries",
				"ingredients": {"wild_food": 3},
				"output": "dried_berries",
				"output_label": "Dried Berries",
				"quantity": 2,
				"nutrition": 42.0
			}
		"dried_fruit":
			return {
				"label": "Dried Orchard Fruit",
				"ingredients": {"orchard_fruit": 2},
				"output": "dried_fruit",
				"output_label": "Dried Fruit",
				"quantity": 2,
				"nutrition": 48.0
			}
		"dried_vegetables":
			return {
				"label": "Dried Garden Vegetables",
				"ingredients": {"farm_food": 1, "carrot_food": 1, "tomato_food": 1},
				"output": "dried_vegetables",
				"output_label": "Dried Vegetables",
				"quantity": 2,
				"nutrition": 46.0
			}
	return {}


func preserve_selected_food() -> bool:
	var recipe := _get_preservation_recipe_data(_selected_preservation_recipe)
	if recipe.is_empty():
		return false
	var ingredients: Dictionary = recipe.get("ingredients", {})
	var missing: Array[String] = []
	for ingredient_id in ingredients.keys():
		var needed := int(ingredients[ingredient_id])
		var available := get_resource_count(str(ingredient_id))
		if available < needed:
			missing.append("%s %d/%d" % [str(ingredient_id).replace("_", " ").to_upper(), available, needed])
	if not missing.is_empty():
		notify_farm_message("DRYING RACK NEEDS " + "  /  ".join(missing))
		return false
	# Validate every ingredient before consuming any, so failed batches cost nothing.
	for ingredient_id in ingredients.keys():
		if not consume_resource(str(ingredient_id), int(ingredients[ingredient_id])):
			return false
	var output_id := str(recipe.get("output", ""))
	var output_label := str(recipe.get("output_label", output_id))
	var output_quantity := maxi(int(recipe.get("quantity", 1)), 1)
	notify_resource_collected(output_id, output_label, output_quantity)
	notify_farm_message("PRESERVED  /  %s  /  SHELF-STABLE FOR EXPEDITIONS" % str(recipe.get("label", output_label)).to_upper())
	return true


func make_compost() -> bool:
	if get_resource_count("plant_scraps") < 3:
		if is_instance_valid(_hud):
			_hud.call("show_message", "COMPOST BIN NEEDS 3 PLANT SCRAPS")
		return false
	if not consume_resource("plant_scraps", 3):
		return false
	notify_resource_collected("compost", "Compost", 1)
	notify_farm_message("COMPOST READY  /  USE IT ON A GROWING CROP")
	return true


func apply_compost_to_crop(plot_id: String, world_source: Node) -> bool:
	if get_resource_count("compost") < 1:
		return false
	if not is_instance_valid(world_source) or not world_source.has_method("apply_farm_compost"):
		return false
	if not bool(world_source.call("apply_farm_compost", plot_id)):
		return false
	if not consume_resource("compost", 1):
		return false
	var fertility := int(world_source.call("get_farm_soil_fertility", plot_id)) if world_source.has_method("get_farm_soil_fertility") else 1
	notify_farm_message("COMPOST APPLIED  /  SOIL FERTILITY %d OF 2" % fertility)
	return true



func get_build_forward() -> Vector3:
	var forward := -global_basis.z
	if is_instance_valid(_camera_pivot):
		forward = -_camera_pivot.global_basis.z
	forward.y = 0.0
	if forward.length_squared() < 0.001:
		forward = Vector3.FORWARD
	return forward.normalized()


func get_build_rotation_step() -> int:
	var yaw := rotation.y
	if is_instance_valid(_camera_pivot):
		yaw = _camera_pivot.global_rotation.y
	return posmod(roundi(yaw / (PI * 0.5)), 4)


func get_selected_build_piece() -> String:
	return _selected_build_piece


func get_selected_build_piece_label() -> String:
	return str(BUILD_PIECE_LABELS.get(_selected_build_piece, "FOUNDATION"))


func cycle_build_piece() -> void:
	var current_index := BUILD_PIECE_ORDER.find(_selected_build_piece)
	_selected_build_piece = str(BUILD_PIECE_ORDER[(current_index + 1) % BUILD_PIECE_ORDER.size()])
	if is_instance_valid(_hud):
		_hud.call("show_message", "BUILD PLAN  /  %s  /  PRESS BUILD TO PLACE" % get_selected_build_piece_label())


func place_selected_building() -> bool:
	if not is_instance_valid(_world_source) or not _world_source.has_method("place_building_piece"):
		notify_build_message("BUILD SYSTEM IS NOT AVAILABLE")
		return false
	var placed := bool(_world_source.call("place_building_piece", _selected_build_piece, self))
	if placed:
		_refresh_inventory_status()
	return placed


func place_next_building() -> bool:
	var placed := place_selected_building()
	if placed:
		cycle_build_piece()
	return placed


func notify_build_message(message: String) -> void:
	if is_instance_valid(_hud):
		_hud.call("show_message", "BUILD  /  " + message)


func notify_farm_message(message: String) -> void:
	if is_instance_valid(_hud):
		_hud.call("show_message", "FARM  /  " + message)


func cook_fish() -> bool:
	if get_resource_count("raw_fish") < 1:
		if is_instance_valid(_hud):
			_hud.call("show_message", "NO RAW FISH  /  FISH AT A SHORE")
		return false
	if not consume_resource("raw_fish", 1):
		return false
	notify_resource_collected("cooked_fish", "Cooked Fish", 1)
	if is_instance_valid(_hud):
		_hud.call("show_message", "FRESH FISH COOKED  /  READY TO EAT")
	return true


func drink_water() -> void:
	if get_resource_count("clean_water") < 1:
		if is_instance_valid(_hud):
			_hud.call("show_message", "NO CLEAN WATER  /  FIND A SAFE WATER SOURCE")
		return
	if not is_instance_valid(_survival_vitals) or not _survival_vitals.drink_clean_water():
		if is_instance_valid(_hud):
			_hud.call("show_message", "HYDRATION IS ALREADY FULL")
		return
	consume_resource("clean_water", 1)
	if is_instance_valid(_hud):
		_hud.call("show_message", "CLEAN WATER USED  /  HYDRATION RESTORED")
	_update_survival_hud(true)


func _update_survival_vitals(delta: float, sprinting: bool, moving: bool) -> void:
	if not is_instance_valid(_survival_vitals):
		return
	var ambient_temperature := 20.0
	var rain_strength := 0.0
	var wind_strength := 0.0
	if is_instance_valid(_environment_source):
		if _environment_source.has_method("get_current_temperature"):
			ambient_temperature = float(_environment_source.call("get_current_temperature"))
		if _environment_source.has_method("get_rain_strength"):
			rain_strength = float(_environment_source.call("get_rain_strength"))
		if _environment_source.has_method("get_wind_strength"):
			wind_strength = float(_environment_source.call("get_wind_strength"))
	var sheltered := false
	if is_instance_valid(_world_source) and _world_source.has_method("is_position_sheltered"):
		sheltered = bool(_world_source.call("is_position_sheltered", global_position))
	_survival_vitals.update(
		delta,
		sprinting,
		moving,
		ambient_temperature,
		rain_strength,
		wind_strength,
		get_thermal_clothing_insulation(),
		sheltered
	)
	_vitals_hud_timer -= delta
	if _vitals_hud_timer <= 0.0:
		_vitals_hud_timer = 0.5
		_update_survival_hud()


func _update_survival_hud(_force: bool = false) -> void:
	if is_instance_valid(_hud) and is_instance_valid(_survival_vitals) and _hud.has_method("set_survival_status"):
		var status: String = str(_survival_vitals.call("get_status_text"))
		status += "  /  ARMOR %d%%" % roundi(get_armor_damage_reduction() * 100.0)
		_hud.call("set_survival_status", status)


func get_thermal_gear_level() -> int:
	return _thermal_gear_level


func get_thermal_clothing_insulation() -> float:
	match _thermal_gear_level:
		1:
			return 0.35
		2:
			return 0.52
		_:
			return 0.0



func get_carried_resource_count(resource_kind: String) -> int:
	if not BASE_STORAGE_RESOURCE_ORDER.has(resource_kind):
		return 0
	return int(_resource_inventory.get(resource_kind, 0))


func remove_carried_resource(resource_kind: String, quantity: int = 1) -> bool:
	if quantity <= 0:
		return false
	var carried_amount := get_carried_resource_count(resource_kind)
	if carried_amount < quantity:
		return false
	var remaining := carried_amount - quantity
	if remaining > 0:
		_resource_inventory[resource_kind] = remaining
	else:
		_resource_inventory.erase(resource_kind)
	_refresh_inventory_status()
	return true


func add_carried_resource(resource_kind: String, quantity: int = 1) -> bool:
	if quantity <= 0 or not BASE_STORAGE_RESOURCE_ORDER.has(resource_kind):
		return false
	var total := int(_resource_inventory.get(resource_kind, 0)) + quantity
	if total > 1000000:
		return false
	_resource_inventory[resource_kind] = total
	_refresh_inventory_status()
	return true


func get_selected_base_storage_resource() -> String:
	return _selected_base_storage_resource


func get_base_storage_selection_label() -> String:
	return _selected_base_storage_resource.replace("_", " ").to_upper()


func get_base_storage_transfer_mode() -> String:
	return _base_storage_transfer_mode


func cycle_base_storage_resource() -> void:
	var current_index := maxi(BASE_STORAGE_RESOURCE_ORDER.find(_selected_base_storage_resource), 0)
	for offset in range(1, BASE_STORAGE_RESOURCE_ORDER.size() + 1):
		var candidate := str(BASE_STORAGE_RESOURCE_ORDER[(current_index + offset) % BASE_STORAGE_RESOURCE_ORDER.size()])
		var carried := get_carried_resource_count(candidate)
		var stored := int(_world_source.call("get_base_storage_count", candidate)) if is_instance_valid(_world_source) and _world_source.has_method("get_base_storage_count") else 0
		if carried > 0 or stored > 0:
			_selected_base_storage_resource = candidate
			_notify_base_storage_message("SELECTED %s  /  PACK %d  /  BASE %d" % [candidate.replace("_", " ").to_upper(), carried, stored])
			return
	_notify_base_storage_message("NO RESOURCES AVAILABLE IN PACK OR BASE STORAGE")


func toggle_base_storage_transfer_mode() -> void:
	_base_storage_transfer_mode = "take" if _base_storage_transfer_mode == "store" else "store"
	_notify_base_storage_message("MODE %s  /  %s" % [_base_storage_transfer_mode.to_upper(), get_base_storage_selection_label()])


func transfer_selected_base_storage_resource() -> bool:
	if not is_instance_valid(_world_source) or not _world_source.has_method("transfer_base_storage_resource"):
		_notify_base_storage_message("BASE STORAGE IS NOT AVAILABLE")
		return false
	return bool(_world_source.call(
		"transfer_base_storage_resource",
		self,
		_selected_base_storage_resource,
		_base_storage_transfer_mode
	))


func notify_base_storage_message(message: String) -> void:
	_notify_base_storage_message(message)


func toggle_power_network() -> void:
	if is_instance_valid(_world_source) and _world_source.has_method("toggle_power_network"):
		_world_source.call("toggle_power_network", self)


func notify_power_message(message: String) -> void:
	if is_instance_valid(_hud) and _hud.has_method("show_message"):
		_hud.call("show_message", message)


func cycle_power_priority_mode() -> void:
	if is_instance_valid(_world_source) and _world_source.has_method("cycle_power_priority_mode"):
		_world_source.call("cycle_power_priority_mode", self)


func fabricate_precision_component() -> bool:
	var iron_amount := get_carried_resource_count("iron_ore")
	var quartz_amount := get_carried_resource_count("quartz")
	if iron_amount < 2 or quartz_amount < 2:
		notify_power_message("FABRICATOR NEEDS  /  IRON %d/2  |  QUARTZ %d/2" % [iron_amount, quartz_amount])
		return false
	if not is_instance_valid(_world_source) or not _world_source.has_method("consume_base_power"):
		notify_power_message("FABRICATOR NEEDS A CONNECTED POWER GRID")
		return false
	if not bool(_world_source.call("consume_base_power", FABRICATOR_POWER_COST, self, "field_fabricator")):
		return false
	if not consume_resource("iron_ore", 2) or not consume_resource("quartz", 2):
		return false
	notify_resource_collected("precision_component", "Precision Component", 1)
	notify_power_message("FABRICATION COMPLETE  /  PRECISION COMPONENT READY")
	return true


func _notify_base_storage_message(message: String) -> void:
	if is_instance_valid(_hud):
		_hud.call("show_message", "BASE STORAGE  /  " + message)


func get_resource_count(resource_kind: String) -> int:
	var carried_amount := int(_resource_inventory.get(resource_kind, 0))
	if PANTRY_RESOURCE_WEIGHTS.has(resource_kind):
		return carried_amount + int(_pantry_inventory.get(resource_kind, 0))
	return carried_amount


func get_pantry_resource_count(resource_kind: String) -> int:
	return int(_pantry_inventory.get(resource_kind, 0))


func get_pantry_capacity_units() -> int:
	return PANTRY_CAPACITY_UNITS


func get_pantry_used_units() -> int:
	var used := 0
	for resource_kind in _pantry_inventory:
		used += int(_pantry_inventory[resource_kind]) * int(PANTRY_RESOURCE_WEIGHTS.get(resource_kind, 0))
	return used


func get_pantry_available_units() -> int:
	return maxi(PANTRY_CAPACITY_UNITS - get_pantry_used_units(), 0)


func get_selected_pantry_resource() -> String:
	return _selected_pantry_resource


func get_pantry_transfer_mode() -> String:
	return _pantry_transfer_mode


func get_pantry_status() -> String:
	return "FIELD PANTRY  %d/%d UNITS" % [get_pantry_used_units(), PANTRY_CAPACITY_UNITS]


func cycle_pantry_resource() -> void:
	var current_index := maxi(PANTRY_RESOURCE_ORDER.find(_selected_pantry_resource), 0)
	for offset in range(1, PANTRY_RESOURCE_ORDER.size() + 1):
		var candidate := str(PANTRY_RESOURCE_ORDER[(current_index + offset) % PANTRY_RESOURCE_ORDER.size()])
		if get_resource_count(candidate) > 0:
			_selected_pantry_resource = candidate
			_notify_pantry_message("SELECTED %s  /  CARRIED %d  /  STORED %d" % [candidate.replace("_", " ").to_upper(), int(_resource_inventory.get(candidate, 0)), get_pantry_resource_count(candidate)])
			return
	_notify_pantry_message("NO FOOD OR WATER AVAILABLE TO SELECT")


func toggle_pantry_transfer_mode() -> void:
	_pantry_transfer_mode = "take" if _pantry_transfer_mode == "store" else "store"
	_notify_pantry_message("MODE  /  %s  /  %s" % [_pantry_transfer_mode.to_upper(), _selected_pantry_resource.replace("_", " ").to_upper()])


func transfer_selected_pantry_food() -> bool:
	if _pantry_transfer_mode == "take":
		return take_selected_food_from_pantry()
	return store_selected_food_in_pantry()


func store_selected_food_in_pantry() -> bool:
	if not PANTRY_RESOURCE_WEIGHTS.has(_selected_pantry_resource):
		return false
	var carried_amount := int(_resource_inventory.get(_selected_pantry_resource, 0))
	if carried_amount <= 0:
		_notify_pantry_message("NOTHING TO STORE  /  %s" % _selected_pantry_resource.replace("_", " ").to_upper())
		return false
	var item_weight := int(PANTRY_RESOURCE_WEIGHTS[_selected_pantry_resource])
	if get_pantry_available_units() < item_weight:
		_notify_pantry_message("PANTRY FULL  /  %d UNITS FREE, %d REQUIRED" % [get_pantry_available_units(), item_weight])
		return false
	if carried_amount > 1:
		_resource_inventory[_selected_pantry_resource] = carried_amount - 1
	else:
		_resource_inventory.erase(_selected_pantry_resource)
	_pantry_inventory[_selected_pantry_resource] = get_pantry_resource_count(_selected_pantry_resource) + 1
	_refresh_inventory_status()
	_notify_pantry_message("STORED 1 %s  /  %s" % [_selected_pantry_resource.replace("_", " ").to_upper(), get_pantry_status()])
	return true


func take_selected_food_from_pantry() -> bool:
	var stored_amount := get_pantry_resource_count(_selected_pantry_resource)
	if stored_amount <= 0:
		_notify_pantry_message("NOT STORED  /  %s" % _selected_pantry_resource.replace("_", " ").to_upper())
		return false
	if stored_amount > 1:
		_pantry_inventory[_selected_pantry_resource] = stored_amount - 1
	else:
		_pantry_inventory.erase(_selected_pantry_resource)
	_resource_inventory[_selected_pantry_resource] = int(_resource_inventory.get(_selected_pantry_resource, 0)) + 1
	_refresh_inventory_status()
	_notify_pantry_message("WITHDREW 1 %s  /  %s" % [_selected_pantry_resource.replace("_", " ").to_upper(), get_pantry_status()])
	return true


func _notify_pantry_message(message: String) -> void:
	if is_instance_valid(_hud):
		_hud.call("show_message", "PANTRY  /  " + message)


func _refresh_inventory_status() -> void:
	if is_instance_valid(_hud) and _hud.has_method("set_inventory_status"):
		_hud.call("set_inventory_status", _format_resource_inventory())


func _format_resource_inventory() -> String:
	var entries: Array[String] = []
	var labels := {
		"iron_ore": "IRON",
		"quartz": "QUARTZ",
		"lumen_crystal": "LUMEN",
		"precision_component": "PRECISION PARTS",
		"food_ration": "RATIONS",
		"wild_food": "BERRIES",
		"raw_fish": "RAW FISH",
		"cooked_fish": "COOKED FISH",
		"clean_water": "WATER",
		"crop_seed": "OLD SEEDS",
		"wheat_seed": "WHEAT SEEDS",
		"carrot_seed": "CARROT SEEDS",
		"tomato_seed": "TOMATO SEEDS",
		"farm_food": "VEGETABLES",
		"wheat_food": "WHEAT",
		"carrot_food": "CARROTS",
		"tomato_food": "TOMATOES",
		"orchard_fruit": "FRUIT",
		"plant_scraps": "PLANT SCRAPS",
		"compost": "COMPOST",
		"wheat_flour": "WHEAT FLOUR",
		"flatbread": "FLATBREAD",
		"garden_stew": "GARDEN STEW",
		"fruit_bowl": "FRUIT BOWL",
		"roasted_vegetables": "ROASTED VEG",
		"dried_berries": "DRIED BERRIES",
		"dried_fruit": "DRIED FRUIT",
		"dried_vegetables": "DRIED VEG"
	}
	for resource_kind in ["iron_ore", "quartz", "lumen_crystal", "precision_component", "food_ration", "wild_food", "raw_fish", "cooked_fish", "clean_water", "crop_seed", "wheat_seed", "carrot_seed", "tomato_seed", "farm_food", "wheat_food", "carrot_food", "tomato_food", "orchard_fruit", "plant_scraps", "compost", "wheat_flour", "flatbread", "garden_stew", "fruit_bowl", "roasted_vegetables", "dried_berries", "dried_fruit", "dried_vegetables"]:
		var count := get_resource_count(resource_kind)
		if count > 0:
			entries.append("%s %d" % [str(labels[resource_kind]), count])
	var pack_summary := "PACK  /  EMPTY" if entries.is_empty() else "PACK  /  " + "   |   ".join(entries)
	return pack_summary + "   |   " + get_pantry_status() + "   |   " + get_pickaxe_status() + "   |   " + get_armor_status()

func set_mobile_movement(value: Vector2) -> void:
	_mobile_move_vector = Vector2.ZERO if value.length() < 0.08 else value.limit_length(1.0)

func set_mobile_sprinting(value: bool) -> void:
	_mobile_sprinting = value

func adjust_look_sensitivity(step: float) -> void:
	mouse_sensitivity = clampf(mouse_sensitivity + step, 0.001, 0.008)
	if is_instance_valid(_hud):
		_hud.call("show_message", "LOOK SENSITIVITY  " + str(snappedf(mouse_sensitivity * 1000.0, 0.1)))

func toggle_camera_mode() -> void:
	_is_first_person = not _is_first_person
	_visual_root.visible = not _is_first_person
	if _is_first_person:
		_camera.fov = 82.0
		if is_instance_valid(_hud):
			_hud.call("show_message", "FIRST-PERSON VIEW")
	else:
		_camera.fov = 72.0
		if is_instance_valid(_hud):
			_hud.call("show_message", "THIRD-PERSON VIEW")

func request_jump() -> void:
	_jump_buffer = 0.18

func try_interact() -> void:
	if not is_instance_valid(_nearest_interactable):
		_scan_for_interactable()
	if is_instance_valid(_nearest_interactable):
		if global_position.distance_to(_nearest_interactable.global_position) <= _get_interactable_range(_nearest_interactable):
			if _nearest_interactable.has_method("interact"):
				_nearest_interactable.call("interact", self)
				_update_prompt()

func _build_collision() -> void:
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 1.9
	collision.shape = capsule
	collision.position.y = 0.95
	add_child(collision)

func _build_character_visual() -> void:
	_visual_root = Node3D.new()
	_visual_root.name = "CodeGeneratedExplorer"
	add_child(_visual_root)

	var suit_material := StandardMaterial3D.new()
	suit_material.albedo_color = Color(0.075, 0.16, 0.20)
	suit_material.metallic = 0.24
	suit_material.roughness = 0.58

	var trim_material := StandardMaterial3D.new()
	trim_material.albedo_color = Color(0.78, 0.37, 0.14)
	trim_material.metallic = 0.42
	trim_material.roughness = 0.42

	var skin_material := StandardMaterial3D.new()
	skin_material.albedo_color = Color(0.62, 0.42, 0.30)
	skin_material.roughness = 0.78

	_torso_pivot = Node3D.new()
	_torso_pivot.name = "TorsoPivot"
	_torso_pivot.position.y = 1.12
	_visual_root.add_child(_torso_pivot)

	var body_mesh := CapsuleMesh.new()
	body_mesh.radius = 0.35
	body_mesh.height = 1.22
	var body := MeshInstance3D.new()
	body.name = "SuitBody"
	body.mesh = body_mesh
	body.material_override = suit_material
	_torso_pivot.add_child(body)

	var cloak_material := StandardMaterial3D.new()
	cloak_material.albedo_color = Color(0.34, 0.20, 0.12)
	cloak_material.roughness = 0.94
	var cloak_mesh := CylinderMesh.new()
	cloak_mesh.top_radius = 0.37
	cloak_mesh.bottom_radius = 0.43
	cloak_mesh.height = 0.94
	cloak_mesh.radial_segments = 10
	_thermal_cloak_visual = MeshInstance3D.new()
	_thermal_cloak_visual.name = "GeneratedTrailCloak"
	_thermal_cloak_visual.mesh = cloak_mesh
	_thermal_cloak_visual.material_override = cloak_material
	_thermal_cloak_visual.position.y = -0.04
	_torso_pivot.add_child(_thermal_cloak_visual)

	var backpack_mesh := BoxMesh.new()
	backpack_mesh.size = Vector3(0.48, 0.62, 0.25)
	var backpack := MeshInstance3D.new()
	backpack.name = "ExplorerPack"
	backpack.mesh = backpack_mesh
	backpack.material_override = trim_material
	backpack.position = Vector3(0.0, 0.02, 0.34)
	_torso_pivot.add_child(backpack)

	var chest_panel_mesh := BoxMesh.new()
	chest_panel_mesh.size = Vector3(0.34, 0.36, 0.055)
	var chest_panel := MeshInstance3D.new()
	chest_panel.mesh = chest_panel_mesh
	chest_panel.material_override = trim_material
	chest_panel.position = Vector3(0.0, 0.08, -0.335)
	_torso_pivot.add_child(chest_panel)

	var armor_chest_mesh := BoxMesh.new()
	armor_chest_mesh.size = Vector3(0.74, 0.78, 0.13)
	_chest_armor_visual = MeshInstance3D.new()
	_chest_armor_visual.name = "GeneratedChestArmor"
	_chest_armor_visual.mesh = armor_chest_mesh
	_chest_armor_visual.position = Vector3(0.0, 0.02, -0.355)
	_chest_armor_visual.visible = false
	_torso_pivot.add_child(_chest_armor_visual)

	_head_pivot = Node3D.new()
	_head_pivot.name = "HeadPivot"
	_head_pivot.position = Vector3(0.0, 1.76, 0.0)
	_visual_root.add_child(_head_pivot)

	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.23
	head_mesh.height = 0.46
	var head := MeshInstance3D.new()
	head.name = "Head"
	head.mesh = head_mesh
	head.material_override = skin_material
	head.position.y = 0.13
	_head_pivot.add_child(head)

	var visor_mesh := SphereMesh.new()
	visor_mesh.radius = 0.17
	visor_mesh.height = 0.20
	var visor := MeshInstance3D.new()
	visor.name = "ExplorerVisor"
	visor.mesh = visor_mesh
	var visor_material := StandardMaterial3D.new()
	visor_material.albedo_color = Color(0.035, 0.12, 0.16)
	visor_material.metallic = 0.72
	visor_material.roughness = 0.2
	visor.material_override = visor_material
	visor.scale = Vector3(1.0, 0.48, 0.48)
	visor.position = Vector3(0.0, 0.16, -0.16)
	_head_pivot.add_child(visor)

	var helmet_mesh := CylinderMesh.new()
	helmet_mesh.top_radius = 0.16
	helmet_mesh.bottom_radius = 0.28
	helmet_mesh.height = 0.22
	helmet_mesh.radial_segments = 12
	_helmet_armor_visual = MeshInstance3D.new()
	_helmet_armor_visual.name = "GeneratedHelmetArmor"
	_helmet_armor_visual.mesh = helmet_mesh
	_helmet_armor_visual.position = Vector3(0.0, 0.31, 0.0)
	_helmet_armor_visual.visible = false
	_head_pivot.add_child(_helmet_armor_visual)

	var arm_mesh := CapsuleMesh.new()
	arm_mesh.radius = 0.115
	arm_mesh.height = 0.82
	for side in [-1.0, 1.0]:
		var arm_pivot := Node3D.new()
		arm_pivot.name = "ArmPivot"
		arm_pivot.position = Vector3(side * 0.40, 1.57, 0.0)
		_visual_root.add_child(arm_pivot)
		var arm := MeshInstance3D.new()
		arm.mesh = arm_mesh
		arm.material_override = suit_material
		arm.position.y = -0.34
		arm_pivot.add_child(arm)
		_arm_pivots.append(arm_pivot)
		if side > 0.0:
			_create_pickaxe_visual(arm_pivot)

	var leg_mesh := CapsuleMesh.new()
	leg_mesh.radius = 0.145
	leg_mesh.height = 0.82
	for side in [-1.0, 1.0]:
		var leg_pivot := Node3D.new()
		leg_pivot.name = "LegPivot"
		leg_pivot.position = Vector3(side * 0.18, 0.80, 0.0)
		_visual_root.add_child(leg_pivot)

		var leg := MeshInstance3D.new()
		leg.mesh = leg_mesh
		leg.material_override = suit_material
		leg.position.y = -0.34
		leg_pivot.add_child(leg)

		var boot_mesh := BoxMesh.new()
		boot_mesh.size = Vector3(0.30, 0.17, 0.43)
		var boot := MeshInstance3D.new()
		boot.mesh = boot_mesh
		boot.material_override = trim_material
		boot.position = Vector3(0.0, -0.70, -0.055)
		leg_pivot.add_child(boot)
		var boot_armor_mesh := BoxMesh.new()
		boot_armor_mesh.size = Vector3(0.34, 0.20, 0.46)
		var boot_armor := MeshInstance3D.new()
		boot_armor.name = "GeneratedBootArmor"
		boot_armor.mesh = boot_armor_mesh
		boot_armor.position = Vector3(0.0, -0.70, -0.055)
		boot_armor.visible = false
		leg_pivot.add_child(boot_armor)
		_boot_armor_visuals.append(boot_armor)
		_leg_pivots.append(leg_pivot)
	_refresh_armor_visuals()

func _build_camera() -> void:
	_camera_pivot = Node3D.new()
	_camera_pivot.name = "CameraPivot"
	_camera_pivot.position = Vector3(0.0, 1.52, 0.0)
	_camera_pivot.rotation.x = deg_to_rad(-14.0)
	add_child(_camera_pivot)

	_camera = Camera3D.new()
	_camera.name = "PlayerCamera"
	_camera.position = THIRD_PERSON_CAMERA_OFFSET
	_camera.fov = 72.0
	_camera.near = 0.08
	_camera.far = 260.0
	_camera_pivot.add_child(_camera)
	_camera.current = true

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventKey and event.pressed and event.keycode == KEY_C:
		try_capture_or_release()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_T:
		train_nearest_companion()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_F:
		eat_ration()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_G:
		drink_water()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_B:
		place_selected_building()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_N:
		cycle_build_piece()
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_rotate_camera(event.relative * mouse_sensitivity)
	elif event is InputEventScreenDrag:
		var screen_width: float = get_viewport().get_visible_rect().size.x
		if event.position.x > screen_width * 0.42:
			_rotate_camera(event.relative * mouse_sensitivity * 1.7)

func _rotate_camera(motion: Vector2) -> void:
	_camera_pivot.rotation.y -= motion.x
	var vertical_sign := 1.0 if invert_vertical_look else -1.0
	_camera_pivot.rotation.x = clampf(
		_camera_pivot.rotation.x + motion.y * vertical_sign,
		deg_to_rad(-62.0),
		deg_to_rad(24.0)
	)

func _physics_process(delta: float) -> void:
	if Input.is_action_just_pressed("toggle_camera"):
		toggle_camera_mode()
	if Input.is_action_just_pressed("look_sensitivity_up"):
		adjust_look_sensitivity(0.00025)
	if Input.is_action_just_pressed("look_sensitivity_down"):
		adjust_look_sensitivity(-0.00025)

	_interactable_scan_timer -= delta
	if _interactable_scan_timer <= 0.0:
		_interactable_scan_timer = 0.16
		_scan_for_interactable()

	var input_vector := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if _mobile_move_vector.length() > 0.08:
		input_vector = _mobile_move_vector

	if Input.is_action_just_pressed("jump"):
		request_jump()
	_jump_buffer = maxf(_jump_buffer - delta, 0.0)

	if is_on_floor():
		_coyote_timer = coyote_time
	else:
		_coyote_timer = maxf(_coyote_timer - delta, 0.0)

	var camera_right := _camera_pivot.global_basis.x
	var camera_forward := -_camera_pivot.global_basis.z
	camera_right.y = 0.0
	camera_forward.y = 0.0
	camera_right = camera_right.normalized()
	camera_forward = camera_forward.normalized()
	# Godot's forward input is negative Y, and the camera looks along -Z.
	var direction := (camera_right * input_vector.x + camera_forward * -input_vector.y).normalized()

	var sprint_requested := Input.is_action_pressed("sprint") or _mobile_sprinting
	var is_moving := direction.length_squared() > 0.001
	_update_survival_vitals(delta, sprint_requested and is_moving, is_moving)
	var sprinting: bool = sprint_requested and is_instance_valid(_survival_vitals) and bool(_survival_vitals.call("can_sprint"))
	var movement_multiplier: float = float(_survival_vitals.call("get_movement_multiplier")) if is_instance_valid(_survival_vitals) else 1.0
	var target_speed: float = (sprint_speed if sprinting else walk_speed) * movement_multiplier
	var horizontal_velocity := Vector3(velocity.x, 0.0, velocity.z)
	var acceleration := ground_acceleration if is_on_floor() else air_acceleration
	if direction.length_squared() < 0.001:
		acceleration = braking_acceleration
		horizontal_velocity = horizontal_velocity.move_toward(Vector3.ZERO, acceleration * delta)
	else:
		horizontal_velocity = horizontal_velocity.move_toward(direction * target_speed, acceleration * delta)
	velocity.x = horizontal_velocity.x
	velocity.z = horizontal_velocity.z

	if not is_on_floor():
		velocity.y -= float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)) * delta
	elif velocity.y < 0.0:
		velocity.y = 0.0

	if _jump_buffer > 0.0 and _coyote_timer > 0.0:
		velocity.y = jump_velocity
		_jump_buffer = 0.0
		_coyote_timer = 0.0

	move_and_slide()
	_update_visual_animation(delta, sprinting)
	_update_camera_collision(delta)

	if direction.length() > 0.08:
		# The explorer's chest/visor faces local -Z; the backpack is +Z.
		# Rotate the chest into the direction of travel, not the backpack.
		var target_rotation := atan2(-direction.x, -direction.z)
		_visual_root.rotation.y = lerp_angle(_visual_root.rotation.y, target_rotation, 1.0 - exp(-12.0 * delta))

func _update_visual_animation(delta: float, sprinting: bool) -> void:
	var horizontal_speed := Vector2(velocity.x, velocity.z).length()
	var movement_weight := clampf(horizontal_speed / sprint_speed, 0.0, 1.0)
	var sprint_weight := 1.0 if sprinting and movement_weight > 0.1 else 0.0
	_animation_clock += delta * lerpf(2.0, 10.5, movement_weight)
	var stride := sin(_animation_clock)
	var stride_amount := movement_weight if is_on_floor() else 0.0

	if _arm_pivots.size() == 2 and _leg_pivots.size() == 2:
		_leg_pivots[0].rotation.x = stride * 0.62 * stride_amount
		_leg_pivots[1].rotation.x = -stride * 0.62 * stride_amount
		_arm_pivots[0].rotation.x = -stride * 0.43 * stride_amount
		_arm_pivots[1].rotation.x = stride * 0.43 * stride_amount

	var idle_breath := sin(_animation_clock * 0.48) * 0.008
	var run_bob := absf(stride) * 0.035 * stride_amount
	_torso_pivot.position.y = 1.12 + idle_breath + run_bob
	_torso_pivot.rotation.x = lerpf(0.0, deg_to_rad(-5.0), sprint_weight)
	_head_pivot.rotation.x = -_torso_pivot.rotation.x * 0.35

	if not is_on_floor():
		for limb in _arm_pivots:
			limb.rotation.x = lerpf(limb.rotation.x, -0.18, delta * 5.0)
		for limb in _leg_pivots:
			limb.rotation.x = lerpf(limb.rotation.x, 0.24, delta * 4.0)

func _update_camera_collision(delta: float) -> void:
	var target_local := FIRST_PERSON_CAMERA_OFFSET if _is_first_person else THIRD_PERSON_CAMERA_OFFSET
	if not _is_first_person:
		var ray_origin := _camera_pivot.global_position
		var desired_world := _camera_pivot.global_transform * target_local
		var query := PhysicsRayQueryParameters3D.create(ray_origin, desired_world)
		query.collision_mask = camera_collision_mask
		query.exclude = [get_rid()]
		query.collide_with_areas = false
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			var hit_position: Vector3 = hit["position"]
			var ray_direction := (desired_world - ray_origin).normalized()
			var safe_distance := maxf(ray_origin.distance_to(hit_position) - 0.18, MIN_CAMERA_DISTANCE)
			desired_world = ray_origin + ray_direction * safe_distance
		target_local = _camera_pivot.to_local(desired_world)

	var smoothing := 1.0 - exp(-camera_smoothing * delta)
	_camera.position = _camera.position.lerp(target_local, smoothing)
	var speed_ratio := clampf(Vector2(velocity.x, velocity.z).length() / sprint_speed, 0.0, 1.0)
	var base_fov := 82.0 if _is_first_person else 72.0
	var sprint_fov := 3.0 if (_mobile_sprinting or Input.is_action_pressed("sprint")) else 0.0
	_camera.fov = lerpf(_camera.fov, base_fov + sprint_fov * speed_ratio, smoothing)

func _get_interactable_range(interactable: Node3D) -> float:
	var interaction_range := 4.6
	if is_instance_valid(interactable) and interactable.has_method("get_interaction_range"):
		interaction_range = float(interactable.call("get_interaction_range"))
	return clampf(interaction_range, 0.5, 25.0)


func _scan_for_interactable() -> void:
	_nearest_interactable = null
	var nearest_distance := INF
	for candidate in get_tree().get_nodes_in_group("interactable"):
		if not candidate is Node3D:
			continue
		var interaction_range := _get_interactable_range(candidate)
		var distance := global_position.distance_to(candidate.global_position)
		if distance <= interaction_range and distance < nearest_distance:
			nearest_distance = distance
			_nearest_interactable = candidate
	_update_prompt()

func _update_prompt() -> void:
	if not is_instance_valid(_hud):
		return
	var prompt := ""
	var action_label := ""
	var action_key := ""
	if has_carried_creature():
		action_label = "RELEASE"
		action_key = "capsule"
		prompt = "FIELD CAPSULE  /  READY TO RELEASE"
	elif is_instance_valid(_nearest_interactable):
		if _nearest_interactable.has_method("is_tamed") and bool(_nearest_interactable.call("is_tamed")) and _nearest_interactable.has_method("train_companion"):
			action_label = "TRAIN"
			action_key = "training"
		elif can_carry_creature() and _nearest_interactable.has_method("capture_for_transport"):
			action_label = "CAPTURE"
			action_key = "capsule"
		else:
			action_label = "USE"
			action_key = "interact"
		if _nearest_interactable.has_method("get_interaction_label"):
			prompt = "NEARBY  /  " + str(_nearest_interactable.call("get_interaction_label")).to_upper()
		else:
			prompt = "NEARBY  /  INTERACT"
		if action_key == "training" and _nearest_interactable.has_method("get_training_label"):
			prompt += "  /  " + str(_nearest_interactable.call("get_training_label")).to_upper()
	_hud.call("set_interaction_prompt", prompt)
	if _hud.has_method("set_context_action"):
		_hud.call("set_context_action", action_label, action_key)
