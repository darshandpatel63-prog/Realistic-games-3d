extends SceneTree

const WorldBuilderScript = preload("res://scripts/world_builder.gd")
const ResourceNodeScript = preload("res://scripts/resource_node.gd")
const PlayerControllerScript = preload("res://scripts/player_controller.gd")
const ToolWorkbenchScript = preload("res://scripts/tool_workbench.gd")

var _checks_passed := 0
var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var world = WorldBuilderScript.new()
	root.add_child(world)
	world.set("world_seed", 192837)
	world.call("_configure_noise")
	_check(int(world.call("get_resource_required_hits", "iron_ore")) == 2, "Iron nodes have starter-tool hardness")
	_check(int(world.call("get_resource_required_hits", "quartz")) == 3, "Quartz nodes are harder than iron")
	_check(int(world.call("get_resource_required_hits", "lumen_crystal")) == 4, "Rare Lumen nodes have the highest hardness")

	var player = PlayerControllerScript.new()
	root.add_child(player)
	_check(int(player.call("get_pickaxe_tier")) == 1, "New explorer receives a tier-one Stone Pickaxe")
	_check(int(player.call("get_mining_power")) == 1, "Stone Pickaxe starts with one mining power")
	_check(int(player.call("get_pickaxe_durability")) == 80, "Stone Pickaxe starts with 80 durability")
	_check(int(player.call("get_pickaxe_max_durability")) == 80, "Stone Pickaxe maximum durability is tier-defined")

	var iron_node = ResourceNodeScript.new()
	iron_node.call("configure", "smoke:iron", "iron_ore", "Iron Ore", 2, world)
	root.add_child(iron_node)
	iron_node.call("interact", player)
	_check(int(player.call("get_resource_count", "iron_ore")) == 0, "First Stone Pickaxe hit does not prematurely collect iron")
	_check(int(player.call("get_pickaxe_durability")) == 79, "An accepted mining strike wears the pickaxe by one point")
	var partial: Dictionary = world.call("get_resource_mining_status", "smoke:iron", "iron_ore")
	_check(int(partial.get("hits_remaining", 0)) == 1, "One hit leaves one mining strike on an iron node")

	var saved_world: Dictionary = world.call("get_persistent_state")
	var restored_world = WorldBuilderScript.new()
	root.add_child(restored_world)
	restored_world.call("_configure_noise")
	_check(bool(restored_world.call("load_persistent_state", saved_world)), "World accepts saved partial mining progress")
	var restored_progress: Dictionary = restored_world.call("get_resource_mining_status", "smoke:iron", "iron_ore")
	_check(int(restored_progress.get("hits_applied", 0)) == 1, "Partial ore damage survives save and chunk recreation")

	iron_node.call("interact", player)
	_check(int(player.call("get_resource_count", "iron_ore")) == 2, "Second Stone Pickaxe hit completes mining and awards ore")
	_check(int(player.call("get_pickaxe_durability")) == 78, "Completed mining strike also consumes one durability point")
	_check(bool(world.call("is_resource_collected", "smoke:iron")), "Completed ore ID is marked collected")

	var upgrade_player = PlayerControllerScript.new()
	root.add_child(upgrade_player)
	upgrade_player.call("load_persistent_state", {"pickaxe_tier": 1, "resource_inventory": {"iron_ore": 6, "quartz": 3}})
	world.call("_create_tool_workbench")
	var workbench: Node
	for candidate in root.get_nodes_in_group("interactable"):
		if candidate is ToolWorkbenchScript:
			workbench = candidate
			break
	_check(is_instance_valid(workbench), "A code-generated Frontier Workbench joins the interaction group")
	if is_instance_valid(workbench):
		workbench.call("interact", upgrade_player)
	_check(int(upgrade_player.call("get_pickaxe_tier")) == 2, "Workbench upgrades Stone Pickaxe to Iron Pickaxe")
	_check(int(upgrade_player.call("get_pickaxe_durability")) == 120, "New Iron Pickaxe starts at full durability")
	_check(int(upgrade_player.call("get_pickaxe_max_durability")) == 120, "Iron Pickaxe receives its tier durability maximum")
	_check(int(upgrade_player.call("get_mining_power")) == 2, "Iron Pickaxe doubles mining power")
	_check(int(upgrade_player.call("get_resource_count", "iron_ore")) == 0, "Iron Pickaxe upgrade consumes six iron ore")
	_check(int(upgrade_player.call("get_resource_count", "quartz")) == 0, "Iron Pickaxe upgrade consumes three quartz")

	var saved_player: Dictionary = upgrade_player.call("get_persistent_state")
	var restored_player = PlayerControllerScript.new()
	root.add_child(restored_player)
	restored_player.call("load_persistent_state", saved_player)
	_check(int(restored_player.call("get_pickaxe_tier")) == 2, "Pickaxe tier survives player save/load")
	_check(int(restored_player.call("get_pickaxe_durability")) == 120, "Pickaxe condition survives player save/load")

	var repair_player = PlayerControllerScript.new()
	root.add_child(repair_player)
	repair_player.call("load_persistent_state", {
		"pickaxe_tier": 1,
		"pickaxe_durability": 1,
		"resource_inventory": {"plant_scraps": 4}
	})
	repair_player.call("apply_pickaxe_wear", 1)
	_check(int(repair_player.call("get_pickaxe_durability")) == 0, "Final durability point breaks the pickaxe")
	var broken_node = ResourceNodeScript.new()
	broken_node.call("configure", "smoke:broken", "iron_ore", "Iron Ore", 1, world)
	root.add_child(broken_node)
	broken_node.call("interact", repair_player)
	var blocked_mining: Dictionary = world.call("get_resource_mining_status", "smoke:broken", "iron_ore")
	_check(int(blocked_mining.get("hits_applied", 0)) == 0, "Broken pickaxe cannot damage a resource node")
	_check(int(repair_player.call("get_mining_power")) == 0, "Broken pickaxe has no mining power")
	if is_instance_valid(workbench):
		workbench.call("interact", repair_player)
	_check(int(repair_player.call("get_pickaxe_durability")) == 80, "Repair Bench restores a Stone Pickaxe to full condition")
	_check(int(repair_player.call("get_resource_count", "plant_scraps")) == 0, "Stone repair consumes four plant scraps")
	broken_node.call("interact", repair_player)
	var repaired_mining: Dictionary = world.call("get_resource_mining_status", "smoke:broken", "iron_ore")
	_check(int(repaired_mining.get("hits_applied", 0)) == 1, "Repaired pickaxe can mine again")

	var blocked_repair = PlayerControllerScript.new()
	root.add_child(blocked_repair)
	blocked_repair.call("load_persistent_state", {
		"pickaxe_tier": 1,
		"pickaxe_durability": 0,
		"resource_inventory": {"plant_scraps": 3}
	})
	if is_instance_valid(workbench):
		workbench.call("interact", blocked_repair)
	_check(int(blocked_repair.call("get_pickaxe_durability")) == 0, "Repair fails without the full material cost")
	_check(int(blocked_repair.call("get_resource_count", "plant_scraps")) == 3, "Failed repair preserves all partial materials")

	var iron_repair_player = PlayerControllerScript.new()
	root.add_child(iron_repair_player)
	iron_repair_player.call("load_persistent_state", {
		"pickaxe_tier": 2,
		"pickaxe_durability": 60,
		"resource_inventory": {"iron_ore": 2, "plant_scraps": 2}
	})
	if is_instance_valid(workbench):
		workbench.call("interact", iron_repair_player)
	_check(int(iron_repair_player.call("get_pickaxe_durability")) == 120, "Iron repair restores full tier condition")
	_check(int(iron_repair_player.call("get_resource_count", "iron_ore")) == 0, "Iron repair consumes two iron ore")
	_check(int(iron_repair_player.call("get_resource_count", "plant_scraps")) == 0, "Iron repair consumes two plant scraps")

	restored_player.call("notify_resource_collected", "iron_ore", "Iron Ore", 10)
	restored_player.call("notify_resource_collected", "quartz", "Quartz", 6)
	restored_player.call("notify_resource_collected", "lumen_crystal", "Lumen Crystal", 2)
	if is_instance_valid(workbench):
		workbench.call("interact", restored_player)
	_check(int(restored_player.call("get_pickaxe_tier")) == 3, "Workbench upgrades Iron Pickaxe to Crystal Pickaxe")
	_check(int(restored_player.call("get_mining_power")) == 3, "Crystal Pickaxe reaches tier-three mining power")
	_check(int(restored_player.call("get_pickaxe_durability")) == 160, "Crystal upgrade resets durability to 160")

	var lumen_node = ResourceNodeScript.new()
	lumen_node.call("configure", "smoke:lumen", "lumen_crystal", "Lumen Crystal", 1, world)
	root.add_child(lumen_node)
	lumen_node.call("interact", restored_player)
	_check(not bool(world.call("is_resource_collected", "smoke:lumen")), "Lumen remains in the node after the first Crystal Pickaxe strike")
	_check(int(restored_player.call("get_resource_count", "lumen_crystal")) == 0, "Crystal upgrade materials are consumed before new mining")
	lumen_node.call("interact", restored_player)
	_check(int(restored_player.call("get_resource_count", "lumen_crystal")) == 1, "Crystal Pickaxe mines a Lumen node in two strikes")
	_check(bool(world.call("is_resource_collected", "smoke:lumen")), "Completed Lumen node is marked collected")
	_check(int(restored_player.call("get_pickaxe_durability")) == 158, "Crystal pickaxe wears once for each accepted Lumen strike")
	restored_player.call("notify_resource_collected", "iron_ore", "Iron Ore", 3)
	restored_player.call("notify_resource_collected", "quartz", "Quartz", 2)
	if is_instance_valid(workbench):
		workbench.call("interact", restored_player)
	_check(int(restored_player.call("get_pickaxe_durability")) == 160, "Crystal repair restores the full 160 durability")
	_check(int(restored_player.call("get_resource_count", "lumen_crystal")) == 0, "Crystal repair consumes the stored Lumen Crystal")
	var worn_save_player = PlayerControllerScript.new()
	root.add_child(worn_save_player)
	worn_save_player.call("load_persistent_state", {
		"pickaxe_tier": 2,
		"pickaxe_durability": 73,
		"resource_inventory": {}
	})
	var worn_state: Dictionary = worn_save_player.call("get_persistent_state")
	var worn_restore = PlayerControllerScript.new()
	root.add_child(worn_restore)
	worn_restore.call("load_persistent_state", worn_state)
	_check(int(worn_restore.call("get_pickaxe_durability")) == 73, "Partially worn pickaxe durability survives save/load")

	var legacy_tool = PlayerControllerScript.new()
	root.add_child(legacy_tool)
	legacy_tool.call("load_persistent_state", {"pickaxe_tier": 2, "resource_inventory": {}})
	_check(int(legacy_tool.call("get_pickaxe_durability")) == 120, "Legacy saves without durability restore a full-condition tool")

	print("MINING PROGRESSION SMOKE TEST SOURCE: %d checks, %d failures." % [_checks_passed, _failures.size()])
	for failure in _failures:
		push_error(failure)
	quit(0 if _failures.is_empty() else 1)


func _check(condition: bool, description: String) -> void:
	if condition:
		_checks_passed += 1
	else:
		_failures.append(description)
		push_error("FAIL: " + description)
