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



func _build_visual() -> void:
	var casing := StandardMaterial3D.new()
	casing.albedo_color = Color(0.24, 0.29, 0.28)
	casing.metallic = 0.48
	casing.roughness = 0.58
	var tank_material := StandardMaterial3D.new()
	tank_material.albedo_color = Color(0.14, 0.36, 0.43)
	tank_material.metallic = 0.24
	tank_material.roughness = 0.34
	var water_material := StandardMaterial3D.new()
	water_material.albedo_color = Color(0.07, 0.45, 0.62, 0.88)
	water_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water_material.roughness = 0.22

	_add_box("UtilityBase", Vector3(1.85, 0.20, 1.45), Vector3(0.0, 0.10, 0.0), casing)
	var tank_mesh := CylinderMesh.new()
	tank_mesh.top_radius = 0.62
	tank_mesh.bottom_radius = 0.62
	tank_mesh.height = 1.65
	var tank := MeshInstance3D.new()
	tank.name = "RainwaterTank"
	tank.mesh = tank_mesh
	tank.material_override = tank_material
	tank.position = Vector3(0.0, 1.02, 0.0)
	add_child(tank)

	var water_mesh := CylinderMesh.new()
	water_mesh.top_radius = 0.52
	water_mesh.bottom_radius = 0.52
	water_mesh.height = 0.035
	var water_level := MeshInstance3D.new()
	water_level.name = "RainwaterLevel"
	water_level.mesh = water_mesh
	water_level.material_override = water_material
	water_level.position = Vector3(0.0, 1.48, 0.0)
	add_child(water_level)

	var panel_mesh := BoxMesh.new()
	panel_mesh.size = Vector3(0.55, 0.64, 0.12)
	panel_mesh.material = casing
	var panel := MeshInstance3D.new()
	panel.name = "UtilityControlPanel"
	panel.mesh = panel_mesh
	panel.position = Vector3(0.0, 0.86, -0.72)
	add_child(panel)
	var label := Label3D.new()
	label.text = "RAINWATER\nUTILITY"
	label.font_size = 15
	label.pixel_size = 0.004
	label.modulate = Color(0.86, 0.94, 0.91)
	label.position = Vector3(0.0, 1.02, -0.79)
	label.no_depth_test = true
	add_child(label)


func _add_box(part_name: String, part_size: Vector3, part_position: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = part_size
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.name = part_name
	instance.mesh = mesh
	instance.position = part_position
	add_child(instance)
