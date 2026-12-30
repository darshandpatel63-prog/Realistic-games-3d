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
	if is_instance_valid(_world_source) and _world_source.has_method("get_production_station_interaction_label"):
		return str(_world_source.call("get_production_station_interaction_label", "grain_mill"))
	return "Queue Wheat Flour  /  Use the Grain Mill Production Switch to Start or Stop"


func interact(actor: Node) -> void:
	if is_instance_valid(_world_source) and _world_source.has_method("interact_with_production_station"):
		_world_source.call("interact_with_production_station", actor, "grain_mill")


func _build_visual() -> void:
	var timber := StandardMaterial3D.new()
	timber.albedo_color = Color(0.31, 0.20, 0.11)
	timber.roughness = 0.96
	var stone_material := StandardMaterial3D.new()
	stone_material.albedo_color = Color(0.43, 0.44, 0.40)
	stone_material.roughness = 0.98
	var grain_material := StandardMaterial3D.new()
	grain_material.albedo_color = Color(0.79, 0.65, 0.32)
	grain_material.roughness = 1.0

	for x in [-0.42, 0.42]:
		for z in [-0.32, 0.32]:
			var leg_mesh := BoxMesh.new()
			leg_mesh.size = Vector3(0.13, 0.74, 0.13)
			var leg := MeshInstance3D.new()
			leg.mesh = leg_mesh
			leg.material_override = timber
			leg.position = Vector3(x, 0.37, z)
			add_child(leg)

	var tray_mesh := BoxMesh.new()
	tray_mesh.size = Vector3(1.16, 0.13, 0.91)
	var tray := MeshInstance3D.new()
	tray.mesh = tray_mesh
	tray.material_override = timber
	tray.position.y = 0.78
	add_child(tray)

	var lower_mesh := CylinderMesh.new()
	lower_mesh.top_radius = 0.47
	lower_mesh.bottom_radius = 0.47
	lower_mesh.height = 0.19
	var lower := MeshInstance3D.new()
	lower.mesh = lower_mesh
	lower.material_override = stone_material
	lower.position.y = 0.96
	add_child(lower)

	var upper_mesh := CylinderMesh.new()
	upper_mesh.top_radius = 0.41
	upper_mesh.bottom_radius = 0.41
	upper_mesh.height = 0.17
	var upper := MeshInstance3D.new()
	upper.mesh = upper_mesh
	upper.material_override = stone_material
	upper.position.y = 1.14
	add_child(upper)

	var hopper_mesh := CylinderMesh.new()
	hopper_mesh.top_radius = 0.12
	hopper_mesh.bottom_radius = 0.38
	hopper_mesh.height = 0.46
	var hopper := MeshInstance3D.new()
	hopper.mesh = hopper_mesh
	hopper.material_override = timber
	hopper.position.y = 1.47
	add_child(hopper)

	var grain_mesh := SphereMesh.new()
	grain_mesh.radius = 0.09
	grain_mesh.height = 0.09
	var grain := MeshInstance3D.new()
	grain.mesh = grain_mesh
	grain.material_override = grain_material
	grain.position = Vector3(0.0, 1.72, 0.0)
	add_child(grain)

	var axle_mesh := CylinderMesh.new()
	axle_mesh.top_radius = 0.045
	axle_mesh.bottom_radius = 0.045
	axle_mesh.height = 0.72
	var axle := MeshInstance3D.new()
	axle.mesh = axle_mesh
	axle.material_override = timber
	axle.position = Vector3(0.48, 1.18, 0.0)
	axle.rotation.z = deg_to_rad(90.0)
	add_child(axle)
