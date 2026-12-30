extends Node3D


func _ready() -> void:
	add_to_group("interactable")
	_build_visual()


func get_interaction_range() -> float:
	return 3.1


func get_interaction_label() -> String:
	return "Pantry transfer mode  /  USE to switch Store or Take"


func interact(actor: Node) -> void:
	if is_instance_valid(actor) and actor.has_method("toggle_pantry_transfer_mode"):
		actor.call("toggle_pantry_transfer_mode")


func _build_visual() -> void:
	var timber := StandardMaterial3D.new()
	timber.albedo_color = Color(0.28, 0.18, 0.10)
	timber.roughness = 0.96
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.42, 0.47, 0.48)
	metal.metallic = 0.72
	metal.roughness = 0.32

	var base_mesh := BoxMesh.new()
	base_mesh.size = Vector3(0.65, 0.92, 0.42)
	var base := MeshInstance3D.new()
	base.mesh = base_mesh
	base.material_override = timber
	base.position.y = 0.48
	add_child(base)

	var lever_mesh := CylinderMesh.new()
	lever_mesh.top_radius = 0.045
	lever_mesh.bottom_radius = 0.045
	lever_mesh.height = 0.70
	var lever := MeshInstance3D.new()
	lever.mesh = lever_mesh
	lever.material_override = metal
	lever.position = Vector3(0.0, 1.02, -0.03)
	lever.rotation.z = deg_to_rad(34.0)
	add_child(lever)

	var heading := Label3D.new()
	heading.text = "STORE  /  TAKE"
	heading.font_size = 23
	heading.pixel_size = 0.006
	heading.modulate = Color(0.92, 0.84, 0.64)
	heading.position = Vector3(0.0, 1.48, -0.28)
	heading.no_depth_test = true
	add_child(heading)
