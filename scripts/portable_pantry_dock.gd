extends Node3D


func _ready() -> void:
	add_to_group("interactable")
	_build_visual()


func get_interaction_range() -> float:
	return 3.35


func get_interaction_label() -> String:
	return "Transfer one selected food item to/from your portable pantry"


func interact(actor: Node) -> void:
	if is_instance_valid(actor) and actor.has_method("transfer_selected_pantry_food"):
		actor.call("transfer_selected_pantry_food")


func _build_visual() -> void:
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.29, 0.19, 0.11)
	wood.roughness = 0.96
	var leather := StandardMaterial3D.new()
	leather.albedo_color = Color(0.25, 0.16, 0.10)
	leather.roughness = 0.90
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color(0.67, 0.48, 0.19)
	brass.metallic = 0.55
	brass.roughness = 0.38

	var chest_mesh := BoxMesh.new()
	chest_mesh.size = Vector3(1.38, 0.82, 0.86)
	var chest := MeshInstance3D.new()
	chest.mesh = chest_mesh
	chest.material_override = wood
	chest.position.y = 0.54
	add_child(chest)

	var lid_mesh := BoxMesh.new()
	lid_mesh.size = Vector3(1.42, 0.14, 0.90)
	var lid := MeshInstance3D.new()
	lid.mesh = lid_mesh
	lid.material_override = leather
	lid.position = Vector3(0.0, 1.02, 0.0)
	add_child(lid)

	for x in [-0.52, 0.52]:
		var strap_mesh := BoxMesh.new()
		strap_mesh.size = Vector3(0.10, 0.98, 0.94)
		var strap := MeshInstance3D.new()
		strap.mesh = strap_mesh
		strap.material_override = brass
		strap.position = Vector3(x, 0.58, 0.0)
		add_child(strap)

	var label := Label3D.new()
	label.text = "PORTABLE PANTRY"
	label.font_size = 25
	label.pixel_size = 0.006
	label.modulate = Color(0.97, 0.88, 0.67)
	label.position = Vector3(0.0, 1.42, -0.48)
	label.no_depth_test = true
	add_child(label)
