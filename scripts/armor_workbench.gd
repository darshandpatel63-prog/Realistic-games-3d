extends Node3D


func _ready() -> void:
	add_to_group("interactable")
	_build_visual()


func get_interaction_range() -> float:
	return 3.8


func get_interaction_label() -> String:
	return "Frontier Armor Forge  /  Craft Next Armor Piece"


func interact(actor: Node) -> void:
	if is_instance_valid(actor) and actor.has_method("maintain_armor"):
		actor.call("maintain_armor")


func _build_visual() -> void:
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.29, 0.18, 0.10)
	wood.roughness = 0.94
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.25, 0.37, 0.42)
	iron.metallic = 0.76
	iron.roughness = 0.34
	var crystal := StandardMaterial3D.new()
	crystal.albedo_color = Color(0.10, 0.50, 0.63)
	crystal.metallic = 0.52
	crystal.roughness = 0.24
	crystal.emission_enabled = true
	crystal.emission = Color(0.02, 0.20, 0.30)
	crystal.emission_energy_multiplier = 0.6

	_add_box("ArmorForgeTop", Vector3(1.9, 0.18, 1.05), Vector3(0.0, 0.88, 0.0), wood)
	for x_sign in [-1.0, 1.0]:
		for z_sign in [-1.0, 1.0]:
			_add_box("ArmorForgeLeg", Vector3(0.15, 0.82, 0.15), Vector3(x_sign * 0.72, 0.41, z_sign * 0.37), wood)
	_add_box("HelmetForm", Vector3(0.34, 0.38, 0.30), Vector3(-0.48, 1.16, -0.08), iron)
	_add_box("ChestPlateForm", Vector3(0.50, 0.55, 0.16), Vector3(0.18, 1.18, -0.08), crystal)
	_add_box("BootForm", Vector3(0.28, 0.22, 0.38), Vector3(0.68, 1.06, 0.24), iron)


func _add_box(part_name: String, part_size: Vector3, part_position: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = part_size
	var visual := MeshInstance3D.new()
	visual.name = part_name
	visual.mesh = mesh
	visual.material_override = material
	visual.position = part_position
	add_child(visual)
