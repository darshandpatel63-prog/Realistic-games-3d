extends Node3D


func _ready() -> void:
	add_to_group("interactable")
	_build_visual()


func get_interaction_range() -> float:
	return 3.4


func get_interaction_label() -> String:
	return "Dry the selected produce into shelf-stable expedition food"


func interact(actor: Node) -> void:
	if is_instance_valid(actor) and actor.has_method("preserve_selected_food"):
		actor.call("preserve_selected_food")


func _build_visual() -> void:
	var timber := StandardMaterial3D.new()
	timber.albedo_color = Color(0.29, 0.18, 0.10)
	timber.roughness = 0.96
	var produce_materials: Array[Material] = []
	for shade in [Color(0.48, 0.15, 0.10), Color(0.78, 0.43, 0.13), Color(0.48, 0.57, 0.22)]:
		var material := StandardMaterial3D.new()
		material.albedo_color = shade
		material.roughness = 0.88
		produce_materials.append(material)

	for x in [-0.52, 0.52]:
		for z in [-0.42, 0.42]:
			var post_mesh := BoxMesh.new()
			post_mesh.size = Vector3(0.12, 1.72, 0.12)
			var post := MeshInstance3D.new()
			post.mesh = post_mesh
			post.material_override = timber
			post.position = Vector3(x, 0.86, z)
			add_child(post)

	for y in [0.55, 1.48]:
		var beam_mesh := BoxMesh.new()
		beam_mesh.size = Vector3(1.15, 0.10, 0.10)
		var beam := MeshInstance3D.new()
		beam.mesh = beam_mesh
		beam.material_override = timber
		beam.position.y = y
		add_child(beam)

	var shelf_mesh := BoxMesh.new()
	shelf_mesh.size = Vector3(1.15, 0.12, 0.92)
	var shelf := MeshInstance3D.new()
	shelf.mesh = shelf_mesh
	shelf.material_override = timber
	shelf.position.y = 0.18
	add_child(shelf)

	for row in range(3):
		for column in range(5):
			var produce_mesh := SphereMesh.new()
			produce_mesh.radius = 0.095
			produce_mesh.height = 0.16
			produce_mesh.radial_segments = 7
			produce_mesh.rings = 4
			var produce := MeshInstance3D.new()
			produce.mesh = produce_mesh
			produce.material_override = produce_materials[row]
			produce.position = Vector3(-0.40 + float(column) * 0.20, 0.82 + float(row % 2) * 0.07, -0.27 + float(row) * 0.25)
			produce.scale = Vector3(0.86, 1.0, 0.86)
			add_child(produce)

	var heading := Label3D.new()
	heading.text = "SUN-DRYING RACK"
	heading.font_size = 25
	heading.pixel_size = 0.006
	heading.modulate = Color(0.94, 0.84, 0.62)
	heading.position = Vector3(0.0, 1.86, -0.45)
	heading.no_depth_test = true
	add_child(heading)
