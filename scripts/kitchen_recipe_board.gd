extends Node3D


func _ready() -> void:
	add_to_group("interactable")
	_build_visual()


func get_interaction_range() -> float:
	return 3.3


func get_interaction_label() -> String:
	return "Cookbook  /  USE to cycle recipes (all plant-based except optional fish)"


func interact(actor: Node) -> void:
	if is_instance_valid(actor) and actor.has_method("cycle_plant_recipe"):
		actor.call("cycle_plant_recipe")


func _build_visual() -> void:
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.30, 0.19, 0.10)
	wood.roughness = 0.95
	var board_material := StandardMaterial3D.new()
	board_material.albedo_color = Color(0.51, 0.38, 0.22)
	board_material.roughness = 0.98
	var ink := StandardMaterial3D.new()
	ink.albedo_color = Color(0.91, 0.82, 0.62)
	ink.emission_enabled = true
	ink.emission = Color(0.36, 0.28, 0.16)
	ink.emission_energy_multiplier = 0.24

	for x in [-0.62, 0.62]:
		var post_mesh := BoxMesh.new()
		post_mesh.size = Vector3(0.13, 1.35, 0.13)
		var post := MeshInstance3D.new()
		post.mesh = post_mesh
		post.material_override = wood
		post.position = Vector3(x, 0.68, 0.0)
		add_child(post)

	var panel_mesh := BoxMesh.new()
	panel_mesh.size = Vector3(1.5, 0.91, 0.11)
	var panel := MeshInstance3D.new()
	panel.mesh = panel_mesh
	panel.material_override = board_material
	panel.position = Vector3(0.0, 1.03, 0.0)
	add_child(panel)

	var heading := Label3D.new()
	heading.text = "FRONTIER COOKBOOK"
	heading.font_size = 32
	heading.pixel_size = 0.006
	heading.modulate = Color(0.95, 0.88, 0.69)
	heading.position = Vector3(0.0, 1.24, -0.07)
	heading.rotation.x = deg_to_rad(-4.0)
	heading.no_depth_test = true
	add_child(heading)

	var instruction := Label3D.new()
	instruction.text = "USE  /  NEXT RECIPE"
	instruction.font_size = 23
	instruction.pixel_size = 0.006
	instruction.modulate = Color(0.92, 0.85, 0.66)
	instruction.position = Vector3(0.0, 0.84, -0.07)
	instruction.rotation.x = deg_to_rad(-4.0)
	instruction.no_depth_test = true
	add_child(instruction)
