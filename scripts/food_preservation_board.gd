extends Node3D


func _ready() -> void:
	add_to_group("interactable")
	_build_visual()


func get_interaction_range() -> float:
	return 3.2


func get_interaction_label() -> String:
	return "Preservation recipes  /  USE to cycle dried foods"


func interact(actor: Node) -> void:
	if is_instance_valid(actor) and actor.has_method("cycle_preservation_recipe"):
		actor.call("cycle_preservation_recipe")


func _build_visual() -> void:
	var timber := StandardMaterial3D.new()
	timber.albedo_color = Color(0.30, 0.19, 0.10)
	timber.roughness = 0.96
	var panel_material := StandardMaterial3D.new()
	panel_material.albedo_color = Color(0.48, 0.37, 0.23)
	panel_material.roughness = 0.98

	for x in [-0.58, 0.58]:
		var post_mesh := BoxMesh.new()
		post_mesh.size = Vector3(0.12, 1.28, 0.12)
		var post := MeshInstance3D.new()
		post.mesh = post_mesh
		post.material_override = timber
		post.position = Vector3(x, 0.64, 0.0)
		add_child(post)

	var panel_mesh := BoxMesh.new()
	panel_mesh.size = Vector3(1.36, 0.88, 0.12)
	var panel := MeshInstance3D.new()
	panel.mesh = panel_mesh
	panel.material_override = panel_material
	panel.position.y = 0.98
	add_child(panel)

	var heading := Label3D.new()
	heading.text = "FOOD PRESERVATION"
	heading.font_size = 27
	heading.pixel_size = 0.006
	heading.modulate = Color(0.95, 0.87, 0.68)
	heading.position = Vector3(0.0, 1.18, -0.08)
	heading.no_depth_test = true
	add_child(heading)

	var instruction := Label3D.new()
	instruction.text = "USE  /  NEXT RECIPE"
	instruction.font_size = 21
	instruction.pixel_size = 0.006
	instruction.modulate = Color(0.92, 0.84, 0.65)
	instruction.position = Vector3(0.0, 0.81, -0.08)
	instruction.no_depth_test = true
	add_child(instruction)
