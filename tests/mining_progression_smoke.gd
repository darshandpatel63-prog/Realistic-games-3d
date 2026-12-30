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

	var iron_node = ResourceNodeScript.new()
	iron_node.call("configure", "smoke:iron", "iron_ore", "Iron Ore", 2, world)
	root.add_child(iron_node)
	iron_node.call("interact", player)
	_check(int(player.call("get_resource_count", "iron_ore")) == 0, "First Stone Pickaxe hit does not prematurely collect iron")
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
	_check(int(upgrade_player.call("get_mining_power")) == 2, "Iron Pickaxe doubles mining power")
	_check(int(upgrade_player.call("get_resource_count", "iron_ore")) == 0, "Iron Pickaxe upgrade consumes six iron ore")
	_check(int(upgrade_player.call("get_resource_count", "quartz")) == 0, "Iron Pickaxe upgrade consumes three quartz")

	var saved_player: Dictionary = upgrade_player.call("get_persistent_state")
	var restored_player = PlayerControllerScript.new()
	root.add_child(restored_player)
	restored_player.call("load_persistent_state", saved_player)
	_check(int(restored_player.call("get_pickaxe_tier")) == 2, "Pickaxe tier survives player save/load")

	restored_player.call("notify_resource_collected", "iron_ore", "Iron Ore", 10)
	restored_player.call("notify_resource_collected", "quartz", "Quartz", 6)
	restored_player.call("notify_resource_collected", "lumen_crystal", "Lumen Crystal", 2)
	if is_instance_valid(workbench):
		workbench.call("interact", restored_player)
	_check(int(restored_player.call("get_pickaxe_tier")) == 3, "Workbench upgrades Iron Pickaxe to Crystal Pickaxe")
	_check(int(restored_player.call("get_mining_power")) == 3, "Crystal Pickaxe reaches tier-three mining power")

	var lumen_node = ResourceNodeScript.new()
	lumen_node.call("configure", "smoke:lumen", "lumen_crystal", "Lumen Crystal", 1, world)
	root.add_child(lumen_node)
	lumen_node.call("interact", restored_player)
	_check(not bool(world.call("is_resource_collected", "smoke:lumen")), "Lumen remains in the node after the first Crystal Pickaxe strike")
	_check(int(restored_player.call("get_resource_count", "lumen_crystal")) == 2, "Lumen inventory is unchanged until node completion")
	lumen_node.call("interact", restored_player)
	_check(int(restored_player.call("get_resource_count", "lumen_crystal")) == 3, "Crystal Pickaxe mines a Lumen node in two strikes")
	_check(bool(world.call("is_resource_collected", "smoke:lumen")), "Completed Lumen node is marked collected")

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
