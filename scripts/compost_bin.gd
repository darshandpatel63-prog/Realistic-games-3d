extends Node3D


func _ready() -> void:
	add_to_group("interactable")
	_build_visual()


func get_interaction_range() -> float:
	return 3.8


func get_interaction_label() -> String:
	return "Compost  /  Convert 3 Plant Scraps into 1 Compost"


func interact(actor: Node) -> void:
	if is_instance_valid(actor) and actor.has_method("make_compost"):
		actor.call("make_compost")


func _build_visual() -> void:
	var wood_material := StandardMaterial3D.new()
	wood_material.albedo_color = Color(0.30, 0.19, 0.10)
	wood_material.roughness = 0.96
	var wall_material := StandardMaterial3D.new()
	wall_material.albedo_color = Color(0.36, 0.26, 0.15)
	wall_material.roughness = 0.98
	var bin := Node3D.new()
	bin.name = "GeneratedCompostBin"
	add_child(bin)
	for side in range(4):
		var wall := MeshInstance3D.new()
		var wall_mesh := BoxMesh.new()
		wall_mesh.size = Vector3(1.25, 0.62, 0.12) if side < 2 else Vector3(0.12, 0.62, 1.25)
		wall.mesh = wall_mesh
		wall.material_override = wall_material
		match side:
			0:
				wall.position = Vector3(0.0, 0.36, -0.62)
			1:
				wall.position = Vector3(0.0, 0.36, 0.62)
			2:
				wall.position = Vector3(-0.62, 0.36, 0.0)
			3:
				wall.position = Vector3(0.62, 0.36, 0.0)
		bin.add_child(wall)
	for corner_x in [-0.58, 0.58]:
		for corner_z in [-0.58, 0.58]:
			var post_mesh := BoxMesh.new()
			post_mesh.size = Vector3(0.12, 0.86, 0.12)
			var post := MeshInstance3D.new()
			post.mesh = post_mesh
			post.material_override = wood_material
			post.position = Vector3(corner_x, 0.40, corner_z)
			bin.add_child(post)
	var compost_material := StandardMaterial3D.new()
	compost_material.albedo_color = Color(0.18, 0.15, 0.08)
	compost_material.roughness = 1.0
	for mound_index in range(5):
		var mound_mesh := SphereMesh.new()
		mound_mesh.radius = 0.23
		mound_mesh.height = 0.30
		var mound := MeshInstance3D.new()
		mound.mesh = mound_mesh
		mound.material_override = compost_material
		var angle := TAU * float(mound_index) / 5.0
		mound.position = Vector3(cos(angle) * 0.22, 0.35, sin(angle) * 0.22)
		mound.scale = Vector3(1.0, 0.68, 1.0)
		bin.add_child(mound)
