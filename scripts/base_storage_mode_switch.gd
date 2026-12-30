extends Node3D


func _ready() -> void:
	add_to_group("interactable")
	_build_visual()


func get_interaction_range() -> float:
	return 3.0


func get_interaction_label() -> String:
	return "Base Storage Mode  /  USE to switch Store or Take"


func interact(actor: Node) -> void:
	if is_instance_valid(actor) and actor.has_method("toggle_base_storage_transfer_mode"):
		actor.call("toggle_base_storage_transfer_mode")


func _build_visual() -> void:
	var timber := StandardMaterial3D.new()
	timber.albedo_color = Color(0.27, 0.18, 0.11)
	timber.roughness = 0.94
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.46, 0.54, 0.56)
	metal.metallic = 0.78
	metal.roughness = 0.32
	_add_box("ModeSwitchBase", Vector3(0.70, 0.94, 0.44), Vector3(0.0, 0.47, 0.0), timber)
	var lever_mesh := CylinderMesh.new()
	lever_mesh.top_radius = 0.045
	lever_mesh.bottom_radius = 0.045
	lever_mesh.height = 0.72
	var lever := MeshInstance3D.new()
	lever.mesh = lever_mesh
	lever.material_override = metal
	lever.position = Vector3(0.0, 1.06, -0.08)
	lever.rotation.z = deg_to_rad(32.0)
	add_child(lever)
	var label := Label3D.new()
	label.text = "STORE  /  TAKE"
	label.font_size = 22
	label.pixel_size = 0.006
	label.modulate = Color(0.92, 0.84, 0.64)
	label.position = Vector3(0.0, 1.48, -0.28)
	label.no_depth_test = true
	add_child(label)


func _add_box(part_name: String, part_size: Vector3, part_position: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = part_size
	var visual := MeshInstance3D.new()
	visual.name = part_name
	visual.mesh = mesh
	visual.material_override = material
	visual.position = part_position
	add_child(visual)
