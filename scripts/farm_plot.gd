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
		var season := str(_world_source.call("get_current_season")) if is_instance_valid(_world_source) and _world_source.has_method("get_current_season") else "SPRING"
		return "Plant a Crop Seed  /  " + season + "  /  USE seed rack to change"
	if int(record.get("watered_at_unix", 0)) <= 0:
		var irrigation_status := str(_world_source.call("get_irrigation_status")) if is_instance_valid(_world_source) and _world_source.has_method("get_irrigation_status") else "MANUAL WATERING"
		return "Water the planted crop  /  " + irrigation_status
	var remaining := _remaining_seconds(record)
	var crop_label := str(_world_source.call("get_crop_definition", str(record.get("crop_type", "carrot"))).get("label", "Crop")) if is_instance_valid(_world_source) and _world_source.has_method("get_crop_definition") else "Crop"
	if remaining > 0:
		return "%s growing  /  %d sec  /  OPTIONAL COMPOST & SOIL FERTILITY" % [crop_label, remaining]
	return "Harvest fresh vegetables  /  " + crop_label


func interact(actor: Node) -> void:
	if not is_instance_valid(actor) or not is_instance_valid(_world_source):
		return
	var record := _get_record()
	if record.is_empty():
		var crop_type := str(actor.call("get_selected_crop_seed")) if actor.has_method("get_selected_crop_seed") else "carrot"
		var reason := str(_world_source.call("get_crop_planting_block_reason", _plot_id, crop_type))
		if not reason.is_empty():
			_show(actor, reason)
			return
		var seed_resource := str(_world_source.call("get_crop_seed_resource", crop_type))
		if seed_resource.is_empty() or not actor.has_method("plant_crop_seed") or not bool(actor.call("plant_crop_seed", seed_resource)):
			return
		if bool(_world_source.call("plant_farm_crop", _plot_id, crop_type)):
			var definition: Dictionary = _world_source.call("get_crop_definition", crop_type)
			var growth_seconds := int(_world_source.call("get_crop_growth_duration", _plot_id, crop_type))
			_show(actor, "%s PLANTED  /  WATER TO START %d MIN GROWTH" % [str(definition.get("label", crop_type)).to_upper(), ceili(float(growth_seconds) / 60.0)])
	elif int(record.get("watered_at_unix", 0)) <= 0:
		var watered_by_irrigation := bool(_world_source.call("water_farm_crop_from_irrigation", _plot_id))
		if not watered_by_irrigation:
			if not actor.has_method("water_crop") or not bool(actor.call("water_crop")):
				return
			if not bool(_world_source.call("water_farm_crop", _plot_id)):
				return
		var source_label := "RAINWATER IRRIGATION" if watered_by_irrigation else "CLEAN WATER"
		_show(actor, "CROP WATERED BY %s  /  GROWTH STARTED" % source_label)
	else:
		var remaining := _remaining_seconds(record)
		if remaining > 0:
			if actor.has_method("apply_compost_to_crop") and bool(actor.call("apply_compost_to_crop", _plot_id, _world_source)):
				_refresh_visual()
				return
			_show(actor, "CROP GROWING  /  %d SEC REMAINING  /  OPTIONAL COMPOST" % remaining)
		else:
			var crop_type := str(record.get("crop_type", "carrot"))
			var harvest_quantity := int(_world_source.call("harvest_farm_crop", _plot_id))
			if harvest_quantity > 0:
				if actor.has_method("harvest_crop"):
					actor.call("harvest_crop", crop_type, harvest_quantity)
				var definition: Dictionary = _world_source.call("get_crop_definition", crop_type)
				_show(actor, "%s HARVEST COMPLETE  /  %d FOOD + 1 SEED + PLANT SCRAPS" % [str(definition.get("label", crop_type)).to_upper(), harvest_quantity])
	_refresh_visual()


func _remaining_seconds(record: Dictionary) -> int:
	if is_instance_valid(_world_source) and _world_source.has_method("get_farm_crop_remaining_seconds"):
		return int(_world_source.call("get_farm_crop_remaining_seconds", _plot_id))
	var watered_at := int(record.get("watered_at_unix", 0))
	if watered_at <= 0:
		return -1
	var ready_at := int(record.get("ready_at_unix", watered_at + int(record.get("growth_seconds", 240))))
	return maxi(ready_at - int(Time.get_unix_time_from_system()), 0)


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
	if not is_instance_valid(_crop_visual):
		return
	for child in _crop_visual.get_children():
		child.queue_free()
	var fertility := int(_world_source.call("get_farm_soil_fertility", _plot_id)) if is_instance_valid(_world_source) and _world_source.has_method("get_farm_soil_fertility") else 0
	if is_instance_valid(_soil_material):
		_soil_material.albedo_color = Color(0.22, 0.14, 0.075).lerp(Color(0.12, 0.22, 0.09), float(fertility) / 2.0)
	var record := _get_record()
	if record.is_empty():
		return
	var crop_type := str(record.get("crop_type", "carrot"))
	var growth_seconds := maxf(float(record.get("growth_seconds", 240)), 1.0)
	var watered_at := int(record.get("watered_at_unix", 0))
	var growth_ratio := 0.0
	if watered_at > 0:
		growth_ratio = clampf(float(int(Time.get_unix_time_from_system()) - watered_at) / growth_seconds, 0.0, 1.0)
	var stem_material := StandardMaterial3D.new()
	var leaf_material := StandardMaterial3D.new()
	var produce_material := StandardMaterial3D.new()
	match crop_type:
		"wheat":
			stem_material.albedo_color = Color(0.38, 0.33, 0.13)
			leaf_material.albedo_color = Color(0.49, 0.61, 0.22)
			produce_material.albedo_color = Color(0.91, 0.69, 0.24)
		"tomato":
			stem_material.albedo_color = Color(0.20, 0.38, 0.15)
			leaf_material.albedo_color = Color(0.26, 0.55, 0.20)
			produce_material.albedo_color = Color(0.79, 0.13, 0.09)
		_:
			stem_material.albedo_color = Color(0.23, 0.40, 0.16)
			leaf_material.albedo_color = Color(0.37, 0.60, 0.21)
			produce_material.albedo_color = Color(0.91, 0.37, 0.13)
	for index in range(3):
		var plant := Node3D.new()
		plant.position = Vector3(-0.58 + float(index) * 0.58, 0.0, 0.0)
		var height := lerpf(0.11, 0.58 if crop_type != "wheat" else 0.78, growth_ratio)
		if watered_at <= 0:
			height = 0.11
		var stem_mesh := CylinderMesh.new()
		stem_mesh.top_radius = 0.018
		stem_mesh.bottom_radius = 0.042
		stem_mesh.height = height
		var stem := MeshInstance3D.new()
		stem.mesh = stem_mesh
		stem.material_override = stem_material
		stem.position.y = height * 0.5 + 0.1
		plant.add_child(stem)
		var leaf_mesh := SphereMesh.new()
		leaf_mesh.radius = 0.12 + growth_ratio * 0.055
		leaf_mesh.height = 0.10 + growth_ratio * 0.05
		for side in [-1.0, 1.0]:
			var leaf := MeshInstance3D.new()
			leaf.mesh = leaf_mesh
			leaf.material_override = leaf_material
			leaf.position = Vector3(side * 0.10, height * 0.62, 0.0)
			leaf.scale = Vector3(1.0, 0.58, 1.65)
			plant.add_child(leaf)
		if growth_ratio >= 0.55 and crop_type != "carrot":
			for fruit_index in range(2 if crop_type == "tomato" else 1):
				var fruit_mesh := SphereMesh.new()
				fruit_mesh.radius = 0.10 if crop_type == "tomato" else 0.055
				fruit_mesh.height = fruit_mesh.radius * 1.8
				var fruit := MeshInstance3D.new()
				fruit.mesh = fruit_mesh
				fruit.material_override = produce_material
				fruit.position = Vector3(0.0, height * 0.78 + float(fruit_index) * 0.13, 0.0)
				plant.add_child(fruit)
		if crop_type == "carrot" and watered_at > 0:
			var root_mesh := SphereMesh.new()
			root_mesh.radius = 0.12 + growth_ratio * 0.08
			root_mesh.height = 0.24 + growth_ratio * 0.14
			var root := MeshInstance3D.new()
			root.mesh = root_mesh
			root.material_override = produce_material
			root.position.y = -0.025
			root.scale = Vector3(0.75, 1.0, 0.75)
			plant.add_child(root)
		_crop_visual.add_child(plant)


func _process(delta: float) -> void:
	_refresh_clock -= delta
	if _refresh_clock <= 0.0:
		_refresh_clock = 2.0
		_refresh_visual()
