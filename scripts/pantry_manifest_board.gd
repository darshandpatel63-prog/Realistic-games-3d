extends Node3D


func _ready() -> void:
	add_to_group("interactable")
	_build_visual()


func get_interaction_range() -> float:
	return 3.2


func get_interaction_label() -> String:
	return "Pantry manifest  /  USE to select available food or water"


func interact(actor: Node) -> void:
	if is_instance_valid(actor) and actor.has_method("cycle_pantry_resource"):
		actor.call("cycle_pantry_resource")


func _build_visual() -> void:
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.31, 0.20, 0.11)
	wood.roughness = 0.96
	var paper := StandardMaterial3D.new()
	paper.albedo_color = Color(0.78, 0.69, 0.48)
	paper.roughness = 0.98

	for x in [-0.54, 0.54]:
		var post_mesh := BoxMesh.new()
		post_mesh.size = Vector3(0.12, 1.25, 0.12)
		var post := MeshInstance3D.new()
		post.mesh = post_mesh
		post.material_override = wood
		post.position = Vector3(x, 0.62, 0.0)
		add_child(post)

	var panel_mesh := BoxMesh.new()
	panel_mesh.size = Vector3(1.30, 0.90, 0.10)
	var panel := MeshInstance3D.new()
	panel.mesh = panel_mesh
	panel.material_override = paper
	panel.position.y = 0.98
	add_child(panel)

	var heading := Label3D.new()
	heading.text = "PANTRY MANIFEST"
	heading.font_size = 25
	heading.pixel_size = 0.006
	heading.modulate = Color(0.34, 0.25, 0.14)
	heading.position = Vector3(0.0, 1.18, -0.06)
	heading.no_depth_test = true
	add_child(heading)

	var instruction := Label3D.new()
	instruction.text = "USE  /  NEXT FOOD"
	instruction.font_size = 21
	instruction.pixel_size = 0.006
	instruction.modulate = Color(0.34, 0.25, 0.14)
	instruction.position = Vector3(0.0, 0.80, -0.06)
	instruction.no_depth_test = true
	add_child(instruction)
