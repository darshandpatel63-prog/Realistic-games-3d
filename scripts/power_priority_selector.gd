extends Node3D

var _world_source: Node

func configure(world_source: Node) -> void:
	_world_source = world_source


func _ready() -> void:
	add_to_group("interactable")
	_build_visual()


func get_interaction_range() -> float:
	return 3.5


func get_interaction_label() -> String:
	if is_instance_valid(_world_source) and _world_source.has_method("get_power_priority_label"):
		return "Cycle Power Priority  /  CURRENT %s" % str(_world_source.call("get_power_priority_label"))
	return "Cycle Power Priority"


func interact(actor: Node) -> void:
	if is_instance_valid(actor) and actor.has_method("cycle_power_priority_mode"):
		actor.call("cycle_power_priority_mode")
	elif is_instance_valid(_world_source) and _world_source.has_method("cycle_power_priority_mode"):
		_world_source.call("cycle_power_priority_mode", actor)


func _build_visual() -> void:
	var frame_material := StandardMaterial3D.new()
	frame_material.albedo_color = Color(0.22, 0.28, 0.30)
	frame_material.metallic = 0.58
	frame_material.roughness = 0.42
	var screen_material := StandardMaterial3D.new()
	screen_material.albedo_color = Color(0.035, 0.13, 0.16)
	screen_material.metallic = 0.3
	screen_material.emission_enabled = true
	screen_material.emission = Color(0.015, 0.10, 0.13)
	screen_material.emission_energy_multiplier = 0.55
	var accent_material := StandardMaterial3D.new()
	accent_material.albedo_color = Color(0.24, 0.78, 0.69)
	accent_material.emission_enabled = true
	accent_material.emission = Color(0.04, 0.28, 0.23)
	accent_material.emission_energy_multiplier = 0.8
	_add_box("SelectorBase", Vector3(0.96, 0.16, 0.78), Vector3(0.0, 0.08, 0.0), frame_material)
	_add_box("SelectorStem", Vector3(0.14, 0.95, 0.14), Vector3(0.0, 0.62, 0.0), frame_material)
	_add_box("PriorityScreen", Vector3(1.12, 0.68, 0.14), Vector3(0.0, 1.20, 0.0), screen_material)
	_add_box("PriorityIndicator", Vector3(0.44, 0.10, 0.045), Vector3(0.0, 1.30, 0.09), accent_material)


func _add_box(part_name: String, part_size: Vector3, part_position: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = part_size
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.name = part_name
	instance.mesh = mesh
	instance.position = part_position
	add_child(instance)
