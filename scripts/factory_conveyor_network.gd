extends Node3D

const BELT_WIDTH := 0.94
const LANE_OFFSET := 0.62

var _route_paths: Dictionary = {}
var _cargo_visuals: Dictionary = {}
var _route_indicators: Dictionary = {}


func configure(route_paths: Dictionary) -> void:
	_route_paths = route_paths.duplicate(true)


func _ready() -> void:
	_build_routes()


func get_route_count() -> int:
	return _route_paths.size()


func get_active_cargo_visual_count() -> int:
	return _cargo_visuals.size()


func set_cargo_records(records: Array) -> void:
	var seen_ids: Dictionary = {}
	for entry in records:
		if not entry is Dictionary:
			continue
		var cargo_id := str(entry.get("id", ""))
		var station_id := str(entry.get("station_id", ""))
		if cargo_id.is_empty() or not _route_paths.has(station_id):
			continue
		var direction := str(entry.get("direction", "output"))
		if direction not in ["input", "output"]:
			continue
		seen_ids[cargo_id] = true
		var visual: Node3D = _cargo_visuals.get(cargo_id)
		if not is_instance_valid(visual):
			visual = _create_cargo_visual(cargo_id, str(entry.get("resource_id", "")))
			_cargo_visuals[cargo_id] = visual
			add_child(visual)
		var lane_sign := 1.0 if direction == "input" else -1.0
		var path := _offset_path(_route_paths[station_id], lane_sign * LANE_OFFSET)
		if direction == "input":
			path.reverse()
		var progress := clampf(float(entry.get("progress", 0.0)), 0.0, 1.0)
		visual.position = _sample_path(path, progress) + Vector3.UP * 0.30
		visual.rotation.y = _sample_path_heading(path, progress)

	for cargo_id in _cargo_visuals.keys():
		if not seen_ids.has(cargo_id):
			var stale: Node3D = _cargo_visuals[cargo_id]
			if is_instance_valid(stale):
				stale.queue_free()
			_cargo_visuals.erase(cargo_id)


func _build_routes() -> void:
	for route_id in _route_paths:
		var path: Array = _route_paths[route_id]
		if path.size() < 2:
			continue
		_build_route(str(route_id), _offset_path(path, -LANE_OFFSET), "output")
		_build_route(str(route_id), _offset_path(path, LANE_OFFSET), "input")


func _offset_path(path: Array, x_offset: float) -> Array:
	var shifted: Array = []
	for point in path:
		var waypoint: Vector3 = point
		shifted.append(waypoint + Vector3(x_offset, 0.0, 0.0))
	return shifted


func _build_route(route_id: String, path: Array, direction: String) -> void:
	var root := Node3D.new()
	root.name = "Conveyor_%s_%s" % [route_id, direction]
	add_child(root)

	var deck_material := StandardMaterial3D.new()
	deck_material.albedo_color = Color(0.12, 0.15, 0.17)
	deck_material.metallic = 0.56
	deck_material.roughness = 0.48
	var rail_material := StandardMaterial3D.new()
	rail_material.albedo_color = Color(0.38, 0.43, 0.45)
	rail_material.metallic = 0.72
	rail_material.roughness = 0.38
	var roller_material := StandardMaterial3D.new()
	roller_material.albedo_color = Color(0.055, 0.065, 0.07)
	roller_material.metallic = 0.38
	roller_material.roughness = 0.62

	for segment_index in range(path.size() - 1):
		var start_point: Vector3 = path[segment_index]
		var end_point: Vector3 = path[segment_index + 1]
		var segment_length := start_point.distance_to(end_point)
		if segment_length < 0.25:
			continue
		var segment := Node3D.new()
		segment.name = "BeltSegment_%02d" % segment_index
		segment.position = (start_point + end_point) * 0.5
		root.add_child(segment)
		segment.look_at(end_point, Vector3.UP)

		_add_box(segment, "BeltDeck", Vector3(BELT_WIDTH, 0.14, segment_length), Vector3(0.0, -0.07, 0.0), deck_material)
		_add_box(segment, "LeftGuardRail", Vector3(0.09, 0.20, segment_length), Vector3(-0.46, 0.06, 0.0), rail_material)
		_add_box(segment, "RightGuardRail", Vector3(0.09, 0.20, segment_length), Vector3(0.46, 0.06, 0.0), rail_material)

		var roller_count := maxi(2, ceili(segment_length / 0.82))
		for roller_index in range(roller_count):
			var t := float(roller_index + 1) / float(roller_count + 1)
			var roller_mesh := CylinderMesh.new()
			roller_mesh.top_radius = 0.065
			roller_mesh.bottom_radius = 0.065
			roller_mesh.height = BELT_WIDTH - 0.20
			var roller := MeshInstance3D.new()
			roller.name = "Roller_%02d_%02d" % [segment_index, roller_index]
			roller.mesh = roller_mesh
			roller.material_override = roller_material
			roller.position = Vector3(0.0, 0.015, lerpf(-segment_length * 0.5 + 0.16, segment_length * 0.5 - 0.16, t))
			roller.rotation.z = PI * 0.5
			segment.add_child(roller)

	var indicator_material := StandardMaterial3D.new()
	indicator_material.albedo_color = Color(0.15, 0.75, 0.35)
	indicator_material.emission_enabled = true
	indicator_material.emission = Color(0.06, 0.30, 0.14)
	indicator_material.emission_energy_multiplier = 0.65
	var indicator_mesh := SphereMesh.new()
	indicator_mesh.radius = 0.105
	indicator_mesh.height = 0.21
	var indicator := MeshInstance3D.new()
	indicator.name = "RouteOpenIndicator"
	indicator.mesh = indicator_mesh
	indicator.material_override = indicator_material
	indicator.position = path[path.size() / 2] + Vector3.UP * 0.36
	add_child(indicator)
	_route_indicators["%s_%s" % [route_id, direction]] = indicator_material

	var title := Label3D.new()
	var station_label := "GRAIN MILL" if route_id == "grain_mill" else "FIELD FABRICATOR"
	if direction == "input":
		title.text = "BASE STORAGE  →  %s" % station_label
		title.position = path[path.size() - 1] + Vector3.UP * 1.10
	else:
		title.text = "%s  →  BASE STORAGE" % station_label
		title.position = path[0] + Vector3.UP * 1.10
	title.font_size = 17
	title.pixel_size = 0.005
	title.modulate = Color(0.94, 0.90, 0.76)
	title.no_depth_test = true
	add_child(title)


func set_route_enabled(station_id: String, direction: String, enabled: bool) -> void:
	var route_key := "%s_%s" % [station_id, direction]
	if not _route_indicators.has(route_key):
		return
	var indicator_material: StandardMaterial3D = _route_indicators[route_key]
	var tint := Color(0.15, 0.75, 0.35) if enabled else Color(0.76, 0.18, 0.12)
	indicator_material.albedo_color = tint
	indicator_material.emission = tint * 0.42


func _create_cargo_visual(cargo_id: String, resource_id: String) -> Node3D:
	var cargo_root := Node3D.new()
	cargo_root.name = "ConveyorCargo_%s" % cargo_id
	var crate_mesh := BoxMesh.new()
	crate_mesh.size = Vector3(0.38, 0.28, 0.34)
	var crate_material := StandardMaterial3D.new()
	crate_material.roughness = 0.84
	if resource_id == "precision_component":
		crate_material.albedo_color = Color(0.16, 0.54, 0.57)
		crate_material.metallic = 0.62
	elif resource_id in ["iron_ore", "quartz"]:
		crate_material.albedo_color = Color(0.43, 0.48, 0.50)
		crate_material.metallic = 0.36
	else:
		crate_material.albedo_color = Color(0.73, 0.56, 0.25)
	var crate := MeshInstance3D.new()
	crate.name = "CargoCrate"
	crate.mesh = crate_mesh
	crate.material_override = crate_material
	cargo_root.add_child(crate)

	var labels := {
		"wheat_food": "WHEAT",
		"iron_ore": "IRON",
		"quartz": "QUARTZ",
		"wheat_flour": "FLOUR",
		"precision_component": "COMP"
	}
	var label := Label3D.new()
	label.text = str(labels.get(resource_id, "CARGO"))
	label.font_size = 12
	label.pixel_size = 0.003
	label.modulate = Color(0.98, 0.96, 0.86)
	label.position = Vector3(0.0, 0.18, 0.0)
	label.no_depth_test = true
	cargo_root.add_child(label)
	return cargo_root


func _sample_path(path: Array, progress: float) -> Vector3:
	if path.is_empty():
		return Vector3.ZERO
	if path.size() == 1:
		return path[0]
	var total_length := 0.0
	for index in range(path.size() - 1):
		var segment_start: Vector3 = path[index]
		total_length += segment_start.distance_to(path[index + 1])
	if total_length <= 0.001:
		return path[0]
	var remaining := total_length * progress
	for index in range(path.size() - 1):
		var start_point: Vector3 = path[index]
		var end_point: Vector3 = path[index + 1]
		var segment_length := start_point.distance_to(end_point)
		if remaining <= segment_length or index == path.size() - 2:
			return start_point.lerp(end_point, clampf(remaining / maxf(segment_length, 0.001), 0.0, 1.0))
		remaining -= segment_length
	return path[path.size() - 1]


func _sample_path_heading(path: Array, progress: float) -> float:
	if path.size() < 2:
		return 0.0
	var look_ahead := minf(progress + 0.015, 1.0)
	var start_point := _sample_path(path, progress)
	var end_point := _sample_path(path, look_ahead)
	var direction := end_point - start_point
	if Vector2(direction.x, direction.z).length_squared() <= 0.0001:
		return 0.0
	return atan2(-direction.z, direction.x)


func _add_box(parent: Node3D, part_name: String, part_size: Vector3, part_position: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = part_size
	var instance := MeshInstance3D.new()
	instance.name = part_name
	instance.mesh = mesh
	instance.material_override = material
	instance.position = part_position
	parent.add_child(instance)
