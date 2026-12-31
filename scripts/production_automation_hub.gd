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
	if is_instance_valid(_world_source) and _world_source.has_method("get_production_automation_status"):
		return "Toggle Farm + Factory Automation  /  " + str(_world_source.call("get_production_automation_status"))
	return "Toggle Farm + Factory Automation"


func interact(actor: Node) -> void:
	if is_instance_valid(_world_source) and _world_source.has_method("toggle_production_automation"):
		_world_source.call("toggle_production_automation", actor)


func _build_visual() -> void:
	var casing := StandardMaterial3D.new()
	casing.albedo_color = Color(0.20, 0.27, 0.28)
	casing.metallic = 0.58
	casing.roughness = 0.44
	var panel := StandardMaterial3D.new()
	panel.albedo_color = Color(0.10, 0.31, 0.27)
	panel.emission_enabled = true
	panel.emission = Color(0.025, 0.20, 0.13)
	panel.emission_energy_multiplier = 0.8
	var frame := BoxMesh.new()
	frame.size = Vector3(1.25, 1.55, 0.58)
	frame.material = casing
	var frame_instance := MeshInstance3D.new()
	frame_instance.name = "AutomationHubFrame"
	frame_instance.mesh = frame
	frame_instance.position = Vector3(0.0, 0.78, 0.0)
	add_child(frame_instance)
	var screen := BoxMesh.new()
	screen.size = Vector3(0.86, 0.72, 0.08)
	screen.material = panel
	var screen_instance := MeshInstance3D.new()
	screen_instance.name = "AutomationHubStatusScreen"
	screen_instance.mesh = screen
	screen_instance.position = Vector3(0.0, 1.02, 0.34)
	add_child(screen_instance)
	var base := BoxMesh.new()
	base.size = Vector3(1.55, 0.16, 0.84)
	base.material = casing
	var base_instance := MeshInstance3D.new()
	base_instance.name = "AutomationHubBase"
	base_instance.mesh = base
	base_instance.position.y = 0.08
	add_child(base_instance)
