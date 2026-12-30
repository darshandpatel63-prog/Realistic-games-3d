extends Node3D

var _world_source: Node

func configure(world_source: Node) -> void:
	_world_source = world_source


func _ready() -> void:
	add_to_group("interactable")
	_build_visual()


func get_interaction_range() -> float:
	return 4.0


func get_interaction_label() -> String:
	if is_instance_valid(_world_source) and _world_source.has_method("get_power_battery_upgrade_label"):
		return str(_world_source.call("get_power_battery_upgrade_label"))
	return "Inspect Base Power Battery"


func interact(actor: Node) -> void:
	if is_instance_valid(_world_source) and _world_source.has_method("upgrade_power_battery"):
		_world_source.call("upgrade_power_battery", actor)


func _build_visual() -> void:
	var casing := StandardMaterial3D.new()
	casing.albedo_color = Color(0.24, 0.29, 0.31)
	casing.metallic = 0.58
	casing.roughness = 0.48
	var trim := StandardMaterial3D.new()
	trim.albedo_color = Color(0.24, 0.66, 0.61)
	trim.emission_enabled = true
	trim.emission = Color(0.025, 0.18, 0.15)
	trim.emission_energy_multiplier = 0.5
	_add_box("BatteryFoot", Vector3(2.0, 0.18, 1.65), Vector3(0.0, 0.09, 0.0), casing)
	_add_box("BatteryBody", Vector3(1.62, 1.55, 1.28), Vector3(0.0, 0.96, 0.0), casing)
	_add_box("BatteryStatusStrip", Vector3(1.18, 0.12, 0.08), Vector3(0.0, 1.26, 0.68), trim)
	_add_box("BatteryTerminalLeft", Vector3(0.30, 0.16, 0.24), Vector3(-0.48, 1.82, 0.0), trim)
	_add_box("BatteryTerminalRight", Vector3(0.30, 0.16, 0.24), Vector3(0.48, 1.82, 0.0), trim)


func _add_box(part_name: String, part_size: Vector3, part_position: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = part_size
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.name = part_name
	instance.mesh = mesh
	instance.position = part_position
	add_child(instance)
