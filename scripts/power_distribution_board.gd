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
	return "Toggle Base Power Distribution"


func interact(actor: Node) -> void:
	if is_instance_valid(actor) and actor.has_method("toggle_power_network"):
		actor.call("toggle_power_network")
	elif is_instance_valid(_world_source) and _world_source.has_method("toggle_power_network"):
		_world_source.call("toggle_power_network", actor)


func _build_visual() -> void:
	var stand_material := StandardMaterial3D.new()
	stand_material.albedo_color = Color(0.20, 0.25, 0.27)
	stand_material.metallic = 0.55
	var board_material := StandardMaterial3D.new()
	board_material.albedo_color = Color(0.08, 0.22, 0.24)
	board_material.metallic = 0.42
	board_material.roughness = 0.35
	var indicator_material := StandardMaterial3D.new()
	indicator_material.albedo_color = Color(0.20, 0.82, 0.58)
	indicator_material.emission_enabled = true
	indicator_material.emission = Color(0.03, 0.30, 0.18)
	indicator_material.emission_energy_multiplier = 0.85
	_add_box("BoardBase", Vector3(1.0, 0.18, 0.82), Vector3(0.0, 0.09, 0.0), stand_material)
	_add_box("BoardPost", Vector3(0.16, 1.15, 0.16), Vector3(0.0, 0.73, 0.0), stand_material)
	_add_box("ControlPanel", Vector3(1.1, 0.85, 0.16), Vector3(0.0, 1.32, 0.0), board_material)
	_add_box("PowerIndicator", Vector3(0.28, 0.10, 0.045), Vector3(0.0, 1.45, 0.105), indicator_material)


func _add_box(part_name: String, part_size: Vector3, part_position: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = part_size
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.name = part_name
	instance.mesh = mesh
	instance.position = part_position
	add_child(instance)
