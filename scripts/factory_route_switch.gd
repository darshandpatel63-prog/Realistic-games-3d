extends Node3D

var _world_source: Node
var _station_id := ""
var _direction := "input"
var _indicator_material: StandardMaterial3D


func configure(world_source: Node, station_id: String, direction: String) -> void:
	_world_source = world_source
	_station_id = station_id
	_direction = direction


func _ready() -> void:
	add_to_group("interactable")
	_build_visual()


func get_interaction_range() -> float:
	return 3.8


func get_interaction_label() -> String:
	if is_instance_valid(_world_source) and _world_source.has_method("get_factory_route_status"):
		return "TOGGLE ROUTE  /  " + str(_world_source.call("get_factory_route_status", _station_id, _direction))
	return "TOGGLE FACTORY ROUTE"


func interact(actor: Node) -> void:
	if is_instance_valid(_world_source) and _world_source.has_method("toggle_factory_route"):
		_world_source.call("toggle_factory_route", _station_id, _direction, actor)
		_update_indicator()


func _build_visual() -> void:
	var casing := StandardMaterial3D.new()
	casing.albedo_color = Color(0.18, 0.24, 0.27)
	casing.metallic = 0.55
	casing.roughness = 0.46
	_indicator_material = StandardMaterial3D.new()
	_indicator_material.emission_enabled = true
	_indicator_material.emission_energy_multiplier = 0.8
	_add_box("RouteSwitchBase", Vector3(0.78, 0.16, 0.64), Vector3(0.0, 0.08, 0.0), casing)
	_add_box("RouteSwitchHousing", Vector3(0.52, 0.54, 0.42), Vector3(0.0, 0.42, 0.0), casing)
	var light_mesh := SphereMesh.new()
	light_mesh.radius = 0.105
	light_mesh.height = 0.21
	var light := MeshInstance3D.new()
	light.name = "RouteStateIndicator"
	light.mesh = light_mesh
	light.material_override = _indicator_material
	light.position = Vector3(0.0, 0.52, 0.24)
	add_child(light)
	var label := Label3D.new()
	var station_label := "MILL" if _station_id == "grain_mill" else "FAB"
	var direction_label := "INPUT" if _direction == "input" else "OUTPUT"
	label.text = "%s %s" % [station_label, direction_label]
	label.font_size = 14
	label.pixel_size = 0.004
	label.modulate = Color(0.94, 0.94, 0.86)
	label.position = Vector3(0.0, 0.88, 0.0)
	label.no_depth_test = true
	add_child(label)
	_update_indicator()


func refresh_state() -> void:
	_update_indicator()


func _update_indicator() -> void:
	if not is_instance_valid(_indicator_material):
		return
	var enabled := true
	if is_instance_valid(_world_source) and _world_source.has_method("is_factory_route_enabled"):
		enabled = bool(_world_source.call("is_factory_route_enabled", _station_id, _direction))
	var tint := Color(0.15, 0.75, 0.35) if enabled else Color(0.76, 0.18, 0.12)
	_indicator_material.albedo_color = tint
	_indicator_material.emission = tint * 0.42


func _add_box(part_name: String, part_size: Vector3, part_position: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = part_size
	mesh.material = material
	var visual := MeshInstance3D.new()
	visual.name = part_name
	visual.mesh = mesh
	visual.position = part_position
	add_child(visual)
