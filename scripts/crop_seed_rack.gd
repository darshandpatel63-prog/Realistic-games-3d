extends Node3D

var _wood_material: StandardMaterial3D
var _cloth_material: StandardMaterial3D


func _ready() -> void:
	add_to_group("interactable")
	_build_visual()


func get_interaction_range() -> float:
	return 3.5


func get_interaction_label() -> String:
	return "CROP SEED RACK  /  USE TO CHANGE SELECTED SEED"


func interact(actor: Node) -> void:
	if not is_instance_valid(actor) or not actor.has_method("cycle_crop_seed"):
		return
	actor.call("cycle_crop_seed")


func _build_visual() -> void:
	_wood_material = StandardMaterial3D.new()
	_wood_material.albedo_color = Color(0.34, 0.22, 0.12)
	_wood_material.roughness = 0.92
	_cloth_material = StandardMaterial3D.new()
	_cloth_material.albedo_color = Color(0.63, 0.55, 0.33)
	_cloth_material.roughness = 1.0

	var shelf_mesh := BoxMesh.new()
	shelf_mesh.size = Vector3(1.45, 0.16, 0.52)
	var shelf := MeshInstance3D.new()
	shelf.mesh = shelf_mesh
	shelf.material_override = _wood_material
	shelf.position.y = 0.62
	add_child(shelf)

	for x in [-0.58, 0.58]:
		var support_mesh := BoxMesh.new()
		support_mesh.size = Vector3(0.12, 0.72, 0.12)
		var support := MeshInstance3D.new()
		support.mesh = support_mesh
		support.material_override = _wood_material
		support.position = Vector3(x, 0.38, 0.0)
		add_child(support)

	for index in range(3):
		var sack := MeshInstance3D.new()
		var sack_mesh := SphereMesh.new()
		sack_mesh.radius = 0.19
		sack_mesh.height = 0.34
		sack.mesh = sack_mesh
		sack.material_override = _cloth_material
		sack.position = Vector3(-0.43 + float(index) * 0.43, 0.88, 0.0)
		sack.scale = Vector3(1.0, 0.82, 0.78)
		add_child(sack)

		var label_mesh := BoxMesh.new()
		label_mesh.size = Vector3(0.22, 0.025, 0.13)
		var label := MeshInstance3D.new()
		label.mesh = label_mesh
		label.material_override = _wood_material
		label.position = Vector3(-0.43 + float(index) * 0.43, 0.73, -0.23)
		add_child(label)
