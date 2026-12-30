extends Node3D

var _world_source: Node
var _station_id := "grain_mill"

func configure(world_source: Node, station_id: String) -> void:
	_world_source = world_source
	_station_id = station_id


func _ready() -> void:
	add_to_group("interactable")
	_build_visual()


func get_interaction_range() -> float:
	return 3.4


func get_interaction_label() -> String:
	var station_label := "GRAIN MILL" if _station_id == "grain_mill" else "FIELD FABRICATOR"
	if not is_instance_valid(_world_source):
		return "Toggle %s Production" % station_label
	var action := "STOP" if bool(_world_source.call("is_production_station_running", _station_id)) else "START"
	return "%s %s  /  %s" % [
		action, station_label, str(_world_source.call("get_production_station_status", _station_id))
	]


func interact(actor: Node) -> void:
	if is_instance_valid(_world_source) and _world_source.has_method("toggle_production_station"):
		_world_source.call("toggle_production_station", _station_id, actor)


func _build_visual() -> void:
	var housing := StandardMaterial3D.new()
	housing.albedo_color = Color(0.16, 0.22, 0.25)
	housing.metallic = 0.56
	housing.roughness = 0.42
	var switch_material := StandardMaterial3D.new()
	switch_material.albedo_color = Color(0.18, 0.72, 0.55)
	switch_material.emission_enabled = true
	switch_material.emission = Color(0.02, 0.22, 0.12)
	switch_material.emission_energy_multiplier = 0.7
	_add_box("ProductionSwitchBase", Vector3(0.82, 0.18, 0.58), Vector3(0.0, 0.09, 0.0), housing)
	_add_box("ProductionSwitchPanel", Vector3(0.62, 0.48, 0.14), Vector3(0.0, 0.40, 0.18), housing)
	_add_box("ProductionSwitchToggle", Vector3(0.16, 0.18, 0.12), Vector3(0.0, 0.48, 0.29), switch_material)


func _add_box(part_name: String, part_size: Vector3, part_position: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = part_size
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.name = part_name
	instance.mesh = mesh
	instance.position = part_position
	add_child(instance)
