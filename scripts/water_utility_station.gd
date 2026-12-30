extends Node3D

var _world_source: Node


func configure(world_source: Node) -> void:
	_world_source = world_source


func _ready() -> void:
	add_to_group("interactable")
	_build_visual()


func get_interaction_range() -> float:
	return 3.6


func get_interaction_label() -> String:
	if is_instance_valid(_world_source) and _world_source.has_method("get_rainwater_capacity"):
		var level := int(_world_source.call("get_rainwater_capacity_tier"))
		var capacity := int(_world_source.call("get_rainwater_capacity"))
		if level >= 2:
			return "Rainwater Utility  /  CAPACITY MAXED %d" % capacity
		return "Rainwater Utility  /  UPGRADE %d -> 16  /  6 IRON + 3 QUARTZ" % capacity
	return "Rainwater Utility Station"


func interact(actor: Node) -> void:
	if not is_instance_valid(_world_source) or not _world_source.has_method("upgrade_rainwater_capacity"):
		return
	_world_source.call("upgrade_rainwater_capacity", actor)
