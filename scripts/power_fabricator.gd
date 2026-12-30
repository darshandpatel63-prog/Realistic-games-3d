extends Node3D

var _world_source: Node

func configure(world_source: Node) -> void:
	_world_source = world_source


func _ready() -> void:
	add_to_group("interactable")
	_build_visual()


func get_interaction_range() -> float:
	return 3.8


func get_interaction_label() -> String:
	if is_instance_valid(_world_source) and _world_source.has_method("get_production_station_interaction_label"):
		return str(_world_source.call("get_production_station_interaction_label", "field_fabricator"))
	return "Queue Precision Component  /  Use the Fabricator Production Switch to Start or Stop"


func interact(actor: Node) -> void:
	if is_instance_valid(_world_source) and _world_source.has_method("interact_with_production_station"):
		_world_source.call("interact_with_production_station", actor, "field_fabricator")


func _build_visual() -> void:
	var casing := StandardMaterial3D.new()
	casing.albedo_color = Color(0.24, 0.29, 0.31)
	casing.metallic = 0.64
	casing.roughness = 0.38
	var work_surface := StandardMaterial3D.new()
	work_surface.albedo_color = Color(0.10, 0.25, 0.29)
	work_surface.metallic = 0.50
	work_surface.roughness = 0.30
	var energy_material := StandardMaterial3D.new()
	energy_material.albedo_color = Color(0.20, 0.78, 0.66)
	energy_material.emission_enabled = true
	energy_material.emission = Color(0.02, 0.25, 0.20)
	energy_material.emission_energy_multiplier = 0.8
	_add_box("FabricatorBase", Vector3(2.0, 0.22, 1.55), Vector3(0.0, 0.11, 0.0), casing)
	_add_box("FabricatorHousing", Vector3(1.55, 1.20, 1.15), Vector3(0.0, 0.82, 0.0), casing)
	_add_box("FabricatorWorkTray", Vector3(1.72, 0.12, 0.75), Vector3(0.0, 1.46, 0.0), work_surface)
	_add_box("FabricatorEnergyCore", Vector3(0.34, 0.34, 0.18), Vector3(0.0, 1.68, 0.08), energy_material)
	_add_box("FabricatorSideRailLeft", Vector3(0.12, 0.72, 0.92), Vector3(-0.88, 1.03, 0.0), work_surface)
	_add_box("FabricatorSideRailRight", Vector3(0.12, 0.72, 0.92), Vector3(0.88, 1.03, 0.0), work_surface)


func _add_box(part_name: String, part_size: Vector3, part_position: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = part_size
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.name = part_name
	instance.mesh = mesh
	instance.position = part_position
	add_child(instance)
