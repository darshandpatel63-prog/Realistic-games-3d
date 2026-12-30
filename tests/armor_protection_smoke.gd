extends SceneTree

const WorldBuilderScript = preload("res://scripts/world_builder.gd")
const PlayerControllerScript = preload("res://scripts/player_controller.gd")
const ArmorWorkbenchScript = preload("res://scripts/armor_workbench.gd")

var _checks_passed := 0
var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var unarmored = PlayerControllerScript.new()
	root.add_child(unarmored)
	_check(is_equal_approx(float(unarmored.call("get_armor_damage_reduction")), 0.0), "New explorer starts without armor damage reduction")
	_check(int(unarmored.call("get_armor_slot_level", "helmet")) == 0, "Helmet slot starts empty")
	_check(int(unarmored.call("get_armor_slot_level", "chest")) == 0, "Chest slot starts empty")
	_check(int(unarmored.call("get_armor_slot_level", "boots")) == 0, "Boot slots start empty")
	var unarmored_damage := float(unarmored.call("receive_damage", 10.0))
	var unarmored_state: Dictionary = unarmored.call("get_persistent_state")
	var unarmored_vitals: Dictionary = unarmored_state.get("survival_vitals", {})
	_check(is_equal_approx(unarmored_damage, 10.0), "Unarmored explorer receives the full incoming damage")
	_check(is_equal_approx(float(unarmored_vitals.get("health", 0.0)), 90.0), "Incoming damage is applied to player health")

	var blocked = PlayerControllerScript.new()
	root.add_child(blocked)
	blocked.call("load_persistent_state", {
		"resource_inventory": {"plant_scraps": 3}
	})
	_check(not bool(blocked.call("upgrade_armor_slot", "helmet")), "A missing crafting ingredient blocks armor forging")
	_check(int(blocked.call("get_resource_count", "plant_scraps")) == 3, "Failed forging leaves every ingredient untouched")
	_check(int(blocked.call("get_armor_slot_level", "helmet")) == 0, "Failed forging does not equip partial armor")

	var world = WorldBuilderScript.new()
	root.add_child(world)
	world.call("_configure_noise")
	world.call("_create_armor_workbench")
	var armor_bench: Node
	for candidate in get_nodes_in_group("interactable"):
		if candidate is ArmorWorkbenchScript:
			armor_bench = candidate
			break
	_check(is_instance_valid(armor_bench), "World builder creates an interactable procedural Armor Forge")

	var starter = PlayerControllerScript.new()
	root.add_child(starter)
	starter.call("load_persistent_state", {
		"resource_inventory": {"plant_scraps": 12}
	})
	if is_instance_valid(armor_bench):
		for _step in range(3):
			armor_bench.call("interact", starter)
	_check(int(starter.call("get_armor_slot_level", "chest")) == 1, "Armor Forge crafts the first chest tier")
	_check(int(starter.call("get_armor_slot_level", "helmet")) == 1, "Armor Forge cycles to craft the helmet")
	_check(int(starter.call("get_armor_slot_level", "boots")) == 1, "Armor Forge cycles to craft the boots")
	_check(int(starter.call("get_resource_count", "plant_scraps")) == 0, "Trailweave armor consumes four plant scraps per slot")
	_check(is_equal_approx(float(starter.call("get_armor_damage_reduction")), 0.18), "A complete Trailweave set blocks 18 percent of direct damage")

	var tier_two = PlayerControllerScript.new()
	root.add_child(tier_two)
	tier_two.call("load_persistent_state", {
		"armor_slots": {"helmet": 1, "chest": 1, "boots": 1},
		"resource_inventory": {"iron_ore": 9, "quartz": 3}
	})
	if is_instance_valid(armor_bench):
		for _step in range(3):
			armor_bench.call("interact", tier_two)
	_check(int(tier_two.call("get_armor_slot_level", "helmet")) == 2, "Ironbound helmet upgrade reaches tier two")
	_check(int(tier_two.call("get_armor_slot_level", "chest")) == 2, "Ironbound chest upgrade reaches tier two")
	_check(int(tier_two.call("get_armor_slot_level", "boots")) == 2, "Ironbound boots upgrade reaches tier two")
	_check(int(tier_two.call("get_resource_count", "iron_ore")) == 0, "Tier-two forging consumes three iron per armor slot")
	_check(int(tier_two.call("get_resource_count", "quartz")) == 0, "Tier-two forging consumes one quartz per armor slot")

	var tier_three = PlayerControllerScript.new()
	root.add_child(tier_three)
	tier_three.call("load_persistent_state", {
		"armor_slots": {"helmet": 2, "chest": 2, "boots": 2},
		"resource_inventory": {"iron_ore": 12, "quartz": 9, "lumen_crystal": 3}
	})
	if is_instance_valid(armor_bench):
		for _step in range(3):
			armor_bench.call("interact", tier_three)
	_check(int(tier_three.call("get_armor_slot_level", "helmet")) == 3, "Crystalguard helmet reaches maximum tier")
	_check(int(tier_three.call("get_armor_slot_level", "chest")) == 3, "Crystalguard chest reaches maximum tier")
	_check(int(tier_three.call("get_armor_slot_level", "boots")) == 3, "Crystalguard boots reach maximum tier")
	_check(is_equal_approx(float(tier_three.call("get_armor_damage_reduction")), 0.40), "A complete Crystalguard set is capped at 40 percent damage reduction")
	var reduced_damage := float(tier_three.call("receive_damage", 25.0))
	_check(is_equal_approx(reduced_damage, 15.0), "Maximum armor reduces a 25-point hit to 15 damage")
	var damaged_state: Dictionary = tier_three.call("get_persistent_state")
	var damaged_vitals: Dictionary = damaged_state.get("survival_vitals", {})
	_check(is_equal_approx(float(damaged_vitals.get("health", 0.0)), 85.0), "Armor reduction is applied before health is reduced")

	var saved_state: Dictionary = tier_three.call("get_persistent_state")
	_check(saved_state.get("armor_slots", {}) == {"helmet": 3, "chest": 3, "boots": 3}, "Armor tiers are included in player save data")
	var restored = PlayerControllerScript.new()
	root.add_child(restored)
	restored.call("load_persistent_state", saved_state)
	_check(int(restored.call("get_armor_slot_level", "helmet")) == 3, "Helmet tier survives player save/load")
	_check(int(restored.call("get_armor_slot_level", "chest")) == 3, "Chest tier survives player save/load")
	_check(int(restored.call("get_armor_slot_level", "boots")) == 3, "Boot tier survives player save/load")
	_check(is_equal_approx(float(restored.call("get_armor_damage_reduction")), 0.40), "Restored armor retains its protection total")
	_check("ARMOR" in str(restored.call("get_armor_status")), "Armor condition is exposed to the inventory HUD summary")

	var legacy = PlayerControllerScript.new()
	root.add_child(legacy)
	legacy.call("load_persistent_state", {"resource_inventory": {"plant_scraps": 5}})
	_check(is_equal_approx(float(legacy.call("get_armor_damage_reduction")), 0.0), "Legacy saves without armor safely restore empty slots")

	var clamped = PlayerControllerScript.new()
	root.add_child(clamped)
	clamped.call("load_persistent_state", {
		"armor_slots": {"helmet": 99, "chest": -4, "boots": 2}
	})
	_check(int(clamped.call("get_armor_slot_level", "helmet")) == 3, "Corrupt armor tiers are clamped to the maximum")
	_check(int(clamped.call("get_armor_slot_level", "chest")) == 0, "Negative saved armor tiers cannot equip invalid levels")
	_check(int(clamped.call("get_armor_slot_level", "boots")) == 2, "Valid saved armor tiers are preserved")
	var health_before_invalid_hit: float = float(clamped.call("get_persistent_state").get("survival_vitals", {}).get("health", 0.0))
	_check(is_equal_approx(float(clamped.call("receive_damage", -5.0)), 0.0), "Negative incoming damage is rejected")
	var health_after_invalid_hit: float = float(clamped.call("get_persistent_state").get("survival_vitals", {}).get("health", 0.0))
	_check(is_equal_approx(health_before_invalid_hit, health_after_invalid_hit), "Rejected damage cannot change player health")

	print("ARMOR PROTECTION SMOKE TEST SOURCE: %d checks, %d failures." % [_checks_passed, _failures.size()])
	for failure in _failures:
		push_error(failure)
	quit(0 if _failures.is_empty() else 1)


func _check(condition: bool, description: String) -> void:
	if condition:
		_checks_passed += 1
	else:
		_failures.append(description)
