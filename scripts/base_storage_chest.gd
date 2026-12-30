extends Node3D

var _world_source: Node


func configure(world_source: Node) -> void:
	_world_source = world_source


func _ready() -> void:
	add_to_group("interactable")
	_build_visual()


func get_interaction_range() -> float:
	return 3.4


func get_interaction_label() -> String:
	if is_instance_valid(_world_source) and _world_source.has_method("get_base_storage_status"):
		return "Base Storage Chest  /  " + str(_world_source.call("get_base_storage_status"))
	return "Base Storage Chest  /  Transfer selected resource"


func interact(actor: Node) -> void:
	if is_instance_valid(actor) and actor.has_method("transfer_selected_base_storage_resource"):
		actor.call("transfer_selected_base_storage_resource")


func _build_visual() -> void:
	var timber := StandardMaterial3D.new()
	timber.albedo_color = Color(0.30, 0.19, 0.11)
	timber.roughness = 0.94
	var trim := StandardMaterial3D.new()
	trim.albedo_color = Color(0.48, 0.34, 0.18)
	trim.metallic = 0.24
	trim.roughness = 0.62
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.12, 0.10, 0.08)
	dark.roughness = 0.95

	_add_box("StorageChestBody", Vector3(1.45, 0.86, 1.02), Vector3(0.0, 0.50, 0.0), timber)
	_add_box("StorageChestLid", Vector3(1.52, 0.20, 1.08), Vector3(0.0, 1.02, 0.0), trim)
	_add_box("StorageChestFrontBand", Vector3(1.50, 0.12, 0.06), Vector3(0.0, 0.63, -0.54), trim)
	_add_box("StorageChestLock", Vector3(0.18, 0.24, 0.08), Vector3(0.0, 0.80, -0.59), dark)
	for x in [-0.58, 0.58]:
		_add_box("StorageChestFoot", Vector3(0.18, 0.14, 0.86), Vector3(x, 0.08, 0.0), dark)

	var label := Label3D.new()
	label.text = "BASE STORAGE"
	label.font_size = 24
	label.pixel_size = 0.006
	label.modulate = Color(0.94, 0.86, 0.68)
	label.position = Vector3(0.0, 1.42, -0.48)
	label.no_depth_test = true
	add_child(label)


func _add_box(part_name: String, part_size: Vector3, part_position: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = part_size
	var visual := MeshInstance3D.new()
	visual.name = part_name
	visual.mesh = mesh
	visual.material_override = material
	visual.position = part_position
	add_child(visual)
