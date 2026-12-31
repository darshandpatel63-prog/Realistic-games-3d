extends Node3D

var _world_source: Node


func configure(world_source: Node) -> void:
	_world_source = world_source


func _ready() -> void:
	add_to_group("interactable")
	_build_visual()


func get_interaction_range() -> float:
	return 3.8


func get_interaction_label() -> String:
	if is_instance_valid(_world_source) and _world_source.has_method("get_factory_sort_mode_label"):
		return "CYCLE FACTORY ROUTING  /  " + str(_world_source.call("get_factory_sort_mode_label"))
	return "CYCLE FACTORY ROUTING  /  BALANCED"


func interact(actor: Node) -> void:
	if is_instance_valid(_world_source) and _world_source.has_method("cycle_factory_sort_mode"):
		_world_source.call("cycle_factory_sort_mode", actor)


func _build_visual() -> void:
	var casing := StandardMaterial3D.new()
	casing.albedo_color = Color(0.19, 0.24, 0.27)
	casing.metallic = 0.62
	casing.roughness = 0.42
	var indicator := StandardMaterial3D.new()
	indicator.albedo_color = Color(0.14, 0.58, 0.47)
	indicator.emission_enabled = true
	indicator.emission = Color(0.025, 0.18, 0.12)
	indicator.emission_energy_multiplier = 0.65
	_add_box("SorterBase", Vector3(1.25, 0.22, 0.94), Vector3(0.0, 0.11, 0.0), casing)
	_add_box("SorterHousing", Vector3(0.76, 0.84, 0.70), Vector3(0.0, 0.62, 0.0), casing)
	_add_box("JunctionMainFeed", Vector3(2.10, 0.10, 0.34), Vector3(0.0, 0.25, 0.0), casing)
	_add_box("JunctionMillBranch", Vector3(0.34, 0.10, 1.25), Vector3(-0.58, 0.25, -0.66), casing)
	_add_box("JunctionFabricatorBranch", Vector3(0.34, 0.10, 1.25), Vector3(0.58, 0.25, 0.66), casing)
	_add_box("JunctionSplitterGate", Vector3(0.16, 0.32, 0.62), Vector3(0.0, 0.38, 0.0), indicator)
	_add_box("SorterIndicator", Vector3(0.44, 0.20, 0.10), Vector3(0.0, 0.72, 0.40), indicator)
	var label := Label3D.new()
	label.text = "AUTO SORTER"
	label.font_size = 18
	label.pixel_size = 0.005
	label.modulate = Color(0.92, 0.94, 0.86)
	label.position = Vector3(0.0, 1.18, -0.36)
	label.no_depth_test = true
	add_child(label)


func _add_box(part_name: String, part_size: Vector3, part_position: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = part_size
	mesh.material = material
	var visual := MeshInstance3D.new()
	visual.name = part_name
	visual.mesh = mesh
	visual.position = part_position
	add_child(visual)
