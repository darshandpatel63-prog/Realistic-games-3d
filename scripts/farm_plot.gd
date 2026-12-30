extends Node3D

var _plot_id := ""
var _world_source: Node
var _soil_visual: MeshInstance3D
var _soil_material: StandardMaterial3D
var _crop_visual: Node3D
var _refresh_clock := 0.0


func configure(plot_id: String, world_source: Node) -> void:
	_plot_id = plot_id
	_world_source = world_source


func _ready() -> void:
	add_to_group("interactable")
	_build_visual()
	_refresh_visual()


func get_interaction_range() -> float:
	return 3.4


func get_interaction_label() -> String:
	var record := _get_record()
	if record.is_empty():
		return "Plant a Crop Seed"
	if int(record.get("watered_at_unix", 0)) <= 0:
		var irrigation_status := str(_world_source.call("get_irrigation_status")) if is_instance_valid(_world_source) and _world_source.has_method("get_irrigation_status") else "MANUAL WATERING"
		return "Water the planted crop  /  " + irrigation_status
	var remaining := int(record.get("watered_at_unix", 0)) + 240 - int(Time.get_unix_time_from_system())
	if remaining > 0:
		return "Crop growing  /  Optional compost  /  %d sec" % remaining
	return "Harvest fresh vegetables"


func interact(actor: Node) -> void:
	if not is_instance_valid(actor) or not is_instance_valid(_world_source):
		return
	var record := _get_record()
	if record.is_empty():
		if not actor.has_method("plant_crop_seed") or not bool(actor.call("plant_crop_seed")):
			return
		if bool(_world_source.call("plant_farm_crop", _plot_id)):
			_show(actor, "SEED PLANTED  /  WATER IT TO START GROWTH")
	elif int(record.get("watered_at_unix", 0)) <= 0:
		var watered_by_irrigation := bool(_world_source.call("water_farm_crop_from_irrigation", _plot_id))
		if not watered_by_irrigation:
			if not actor.has_method("water_crop") or not bool(actor.call("water_crop")):
				return
			if not bool(_world_source.call("water_farm_crop", _plot_id)):
				return
		var source_label := "RAINWATER IRRIGATION" if watered_by_irrigation else "CLEAN WATER"
		_show(actor, "CROP WATERED BY %s  /  GROWTH READY IN 4 MINUTES" % source_label)
	else:
		var remaining := int(record.get("watered_at_unix", 0)) + 240 - int(Time.get_unix_time_from_system())
		if remaining > 0:
			if actor.has_method("apply_compost_to_crop") and bool(actor.call("apply_compost_to_crop", _plot_id, _world_source)):
				_refresh_visual()
				return
			_show(actor, "CROP GROWING  /  %d SEC REMAINING  /  OPTIONAL COMPOST" % remaining)
		else:
			var harvest_quantity := int(_world_source.call("harvest_farm_crop", _plot_id))
			if harvest_quantity > 0:
				if actor.has_method("harvest_crop"):
					actor.call("harvest_crop", harvest_quantity)
				_show(actor, "HARVEST COMPLETE  /  %d VEGETABLES + 1 SEED + PLANT SCRAPS" % harvest_quantity)


func _get_record() -> Dictionary:
	if is_instance_valid(_world_source) and _world_source.has_method("get_farm_crop_record"):
		return _world_source.call("get_farm_crop_record", _plot_id)
	return {}


func _show(actor: Node, message: String) -> void:
	if actor.has_method("notify_farm_message"):
		actor.call("notify_farm_message", message)


func _build_visual() -> void:
	var soil := BoxMesh.new()
	soil.size = Vector3(1.9, 0.16, 1.25)
	_soil_visual = MeshInstance3D.new()
	_soil_visual.name = "GeneratedFarmSoil"
	_soil_visual.mesh = soil
	_soil_material = StandardMaterial3D.new()
	_soil_material.albedo_color = Color(0.22, 0.14, 0.075)
	_soil_material.roughness = 1.0
	_soil_visual.material_override = _soil_material
	add_child(_soil_visual)
	var furrow_material := StandardMaterial3D.new()
	furrow_material.albedo_color = Color(0.34, 0.23, 0.12)
	for row in range(3):
		var furrow_mesh := BoxMesh.new()
		furrow_mesh.size = Vector3(1.68, 0.025, 0.035)
		var furrow := MeshInstance3D.new()
		furrow.mesh = furrow_mesh
		furrow.material_override = furrow_material
		furrow.position = Vector3(0.0, 0.095, -0.38 + float(row) * 0.38)
		add_child(furrow)
	_crop_visual = Node3D.new()
	_crop_visual.name = "GeneratedCrop"
	add_child(_crop_visual)


func _refresh_visual() -> void:
	for child in _crop_visual.get_children():
		child.queue_free()
	var fertility := int(_world_source.call("get_farm_soil_fertility", _plot_id)) if is_instance_valid(_world_source) and _world_source.has_method("get_farm_soil_fertility") else 0
	if is_instance_valid(_soil_material):
		_soil_material.albedo_color = Color(0.22, 0.14, 0.075).lerp(Color(0.12, 0.22, 0.09), float(fertility) / 2.0)
	var record := _get_record()
	if record.is_empty():
		return
	var watered_at := int(record.get("watered_at_unix", 0))
	if watered_at <= 0:
		return
	var elapsed := int(Time.get_unix_time_from_system()) - watered_at
	var mature := elapsed >= 240
	var stem_material := StandardMaterial3D.new()
	stem_material.albedo_color = Color(0.22, 0.43, 0.17) if not mature else Color(0.18, 0.38, 0.12)
	var leaf_material := StandardMaterial3D.new()
	leaf_material.albedo_color = Color(0.34, 0.58, 0.20) if not mature else Color(0.42, 0.68, 0.22)
	var count := 3 if not mature else 5
	for index in range(count):
		var plant := Node3D.new()
		var stem_mesh := CylinderMesh.new()
		stem_mesh.top_radius = 0.025
		stem_mesh.bottom_radius = 0.045
		stem_mesh.height = 0.35 if not mature else 0.62
		var stem := MeshInstance3D.new()
		stem.mesh = stem_mesh
		stem.material_override = stem_material
		stem.position.y = stem_mesh.height * 0.5 + 0.1
		plant.add_child(stem)
		var leaf_mesh := SphereMesh.new()
		leaf_mesh.radius = 0.13 if not mature else 0.19
		leaf_mesh.height = 0.12 if not mature else 0.16
		for side in [-1.0, 1.0]:
			var leaf := MeshInstance3D.new()
			leaf.mesh = leaf_mesh
			leaf.material_override = leaf_material
			leaf.position = Vector3(side * 0.12, stem_mesh.height * 0.58, 0.0)
			leaf.scale = Vector3(1.0, 0.65, 1.7)
			plant.add_child(leaf)
		plant.position = Vector3(-0.58 + float(index) * 0.29, 0.0, 0.0)
		_crop_visual.add_child(plant)


func _process(delta: float) -> void:
	_refresh_clock -= delta
	if _refresh_clock <= 0.0:
		_refresh_clock = 2.0
		_refresh_visual()
