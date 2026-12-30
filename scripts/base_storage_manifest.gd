extends Node3D


func _ready() -> void:
	add_to_group("interactable")
	_build_visual()


func get_interaction_range() -> float:
	return 3.2


func get_interaction_label() -> String:
	return "Base Storage Manifest  /  USE to select next carried or stored resource"


func interact(actor: Node) -> void:
	if is_instance_valid(actor) and actor.has_method("cycle_base_storage_resource"):
		actor.call("cycle_base_storage_resource")


func _build_visual() -> void:
	var timber := StandardMaterial3D.new()
	timber.albedo_color = Color(0.29, 0.19, 0.11)
	timber.roughness = 0.94
	var board_material := StandardMaterial3D.new()
	board_material.albedo_color = Color(0.76, 0.68, 0.49)
	board_material.roughness = 0.96
	for x in [-0.58, 0.58]:
		_add_box("ManifestPost", Vector3(0.13, 1.48, 0.13), Vector3(x, 0.74, 0.0), timber)
	_add_box("ManifestPanel", Vector3(1.42, 1.02, 0.12), Vector3(0.0, 1.08, 0.0), board_material)
	var heading := Label3D.new()
	heading.text = "RESOURCE MANIFEST"
	heading.font_size = 23
	heading.pixel_size = 0.006
	heading.modulate = Color(0.30, 0.23, 0.14)
	heading.position = Vector3(0.0, 1.28, -0.08)
	heading.no_depth_test = true
	add_child(heading)
	var instruction := Label3D.new()
	instruction.text = "USE  /  NEXT RESOURCE"
	instruction.font_size = 18
	instruction.pixel_size = 0.006
	instruction.modulate = Color(0.30, 0.23, 0.14)
	instruction.position = Vector3(0.0, 0.82, -0.08)
	instruction.no_depth_test = true
	add_child(instruction)


func _add_box(part_name: String, part_size: Vector3, part_position: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = part_size
	var visual := MeshInstance3D.new()
	visual.name = part_name
	visual.mesh = mesh
	visual.material_override = material
	visual.position = part_position
	add_child(visual)
