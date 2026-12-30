extends Node3D

var _world_source: Node

func configure(world_source: Node) -> void:
	_world_source = world_source


func _ready() -> void:
	add_to_group("interactable")
	_build_visual()


func get_interaction_range() -> float:
	return 4.2


func get_interaction_label() -> String:
	if is_instance_valid(_world_source) and _world_source.has_method("get_solar_upgrade_label"):
		return str(_world_source.call("get_solar_upgrade_label"))
	return "Inspect Solar Generator"


func interact(actor: Node) -> void:
	if is_instance_valid(_world_source) and _world_source.has_method("upgrade_solar_generator"):
		_world_source.call("upgrade_solar_generator", actor)


func _build_visual() -> void:
	var frame_material := StandardMaterial3D.new()
	frame_material.albedo_color = Color(0.22, 0.27, 0.29)
	frame_material.metallic = 0.72
	frame_material.roughness = 0.42
	var panel_material := StandardMaterial3D.new()
	panel_material.albedo_color = Color(0.055, 0.16, 0.26)
	panel_material.metallic = 0.62
	panel_material.roughness = 0.24
	panel_material.emission_enabled = true
	panel_material.emission = Color(0.015, 0.07, 0.13)
	panel_material.emission_energy_multiplier = 0.35
	_add_box("SolarFoundation", Vector3(4.4, 0.24, 3.2), Vector3(0.0, 0.12, 0.0), frame_material)
	_add_box("SolarSupportLeft", Vector3(0.12, 1.35, 0.12), Vector3(-1.65, 0.78, -0.42), frame_material)
	_add_box("SolarSupportRight", Vector3(0.12, 1.35, 0.12), Vector3(1.65, 0.78, -0.42), frame_material)
	var panel_mesh := BoxMesh.new()
	panel_mesh.size = Vector3(3.55, 0.10, 2.28)
	panel_mesh.material = panel_material
	var panel := MeshInstance3D.new()
	panel.name = "PhotovoltaicPanel"
	panel.mesh = panel_mesh
	panel.position = Vector3(0.0, 1.43, -0.42)
	panel.rotation_degrees.x = -18.0
	add_child(panel)
	var divider_material := StandardMaterial3D.new()
	divider_material.albedo_color = Color(0.42, 0.67, 0.76)
	divider_material.metallic = 0.55
	for index in range(5):
		_add_box("PanelCellDivider%d" % index, Vector3(0.035, 0.018, 2.22), Vector3(-1.42 + float(index) * 0.71, 1.50, -0.42), divider_material)


func _add_box(part_name: String, part_size: Vector3, part_position: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = part_size
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.name = part_name
	instance.mesh = mesh
	instance.position = part_position
	add_child(instance)
