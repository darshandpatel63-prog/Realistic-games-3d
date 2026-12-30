extends Node3D


func _ready() -> void:
	add_to_group("interactable")
	_build_visual()


func get_interaction_range() -> float:
	return 3.8


func get_interaction_label() -> String:
	return "Frontier Repair Bench  /  Repair or Upgrade Pickaxe"


func interact(actor: Node) -> void:
	if is_instance_valid(actor) and actor.has_method("maintain_pickaxe"):
		actor.call("maintain_pickaxe")
	elif is_instance_valid(actor) and actor.has_method("upgrade_pickaxe"):
		actor.call("upgrade_pickaxe")


func _build_visual() -> void:
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.29, 0.18, 0.10)
	wood.roughness = 0.94
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.24, 0.31, 0.34)
	iron.metallic = 0.72
	iron.roughness = 0.38
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.34, 0.36, 0.34)
	stone.roughness = 0.90

	_add_box("WorkbenchTop", Vector3(2.0, 0.20, 1.15), Vector3(0.0, 0.92, 0.0), wood)
	for x_sign in [-1.0, 1.0]:
		for z_sign in [-1.0, 1.0]:
			_add_box("WorkbenchLeg", Vector3(0.16, 0.86, 0.16), Vector3(x_sign * 0.78, 0.43, z_sign * 0.40), wood)
	_add_box("AnvilBase", Vector3(0.65, 0.28, 0.40), Vector3(0.0, 1.16, -0.08), iron)
	_add_box("AnvilHorn", Vector3(0.86, 0.14, 0.24), Vector3(0.0, 1.34, -0.08), iron)
	_add_box("StoneToolBlock", Vector3(0.42, 0.30, 0.35), Vector3(0.58, 1.16, 0.30), stone)


func _add_box(part_name: String, part_size: Vector3, part_position: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = part_size
	var visual := MeshInstance3D.new()
	visual.name = part_name
	visual.mesh = mesh
	visual.material_override = material
	visual.position = part_position
	add_child(visual)
