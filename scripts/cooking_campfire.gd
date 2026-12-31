extends Node3D

var _flame: MeshInstance3D
var _fire_light: OmniLight3D
var _clock := 0.0


func _ready() -> void:
	add_to_group("interactable")
	_build_visual()


func get_interaction_range() -> float:
	return 3.8


func get_interaction_label() -> String:
	return "Cook the selected cookbook recipe  /  Fish is an optional recipe"


func interact(actor: Node) -> void:
	if is_instance_valid(actor) and actor.has_method("cook_at_campfire"):
		actor.call("cook_at_campfire")


func _build_visual() -> void:
	var stone_material := StandardMaterial3D.new()
	stone_material.albedo_color = Color(0.30, 0.33, 0.32)
	stone_material.roughness = 0.94
	for stone_index in range(8):
		var mesh := SphereMesh.new()
		mesh.radius = 0.23
		mesh.height = 0.25
		mesh.radial_segments = 6
		mesh.rings = 3
		var stone := MeshInstance3D.new()
		stone.name = "FireRingStone"
		stone.mesh = mesh
		stone.material_override = stone_material
		var angle := TAU * float(stone_index) / 8.0
		stone.position = Vector3(cos(angle) * 0.76, 0.12, sin(angle) * 0.76)
		stone.scale = Vector3(1.0, 0.72, 0.86)
		add_child(stone)

	var log_material := StandardMaterial3D.new()
	log_material.albedo_color = Color(0.25, 0.15, 0.08)
	log_material.roughness = 0.96
	for log_index in range(2):
		var log_mesh := CylinderMesh.new()
		log_mesh.top_radius = 0.09
		log_mesh.bottom_radius = 0.11
		log_mesh.height = 1.0
		log_mesh.radial_segments = 6
		var log := MeshInstance3D.new()
		log.mesh = log_mesh
		log.material_override = log_material
		log.position.y = 0.22
		log.rotation.z = deg_to_rad(90.0)
		log.rotation.y = deg_to_rad(float(log_index) * 90.0)
		add_child(log)

	var fire_material := StandardMaterial3D.new()
	fire_material.albedo_color = Color(1.0, 0.25, 0.045)
	fire_material.emission_enabled = true
	fire_material.emission = Color(1.0, 0.12, 0.018)
	fire_material.emission_energy_multiplier = 2.0
	fire_material.roughness = 0.42
	var flame_mesh := CylinderMesh.new()
	flame_mesh.top_radius = 0.0
	flame_mesh.bottom_radius = 0.34
	flame_mesh.height = 0.92
	flame_mesh.radial_segments = 7
	_flame = MeshInstance3D.new()
	_flame.name = "GeneratedCampfireFlame"
	_flame.mesh = flame_mesh
	_flame.material_override = fire_material
	_flame.position.y = 0.58
	add_child(_flame)

	_fire_light = OmniLight3D.new()
	_fire_light.name = "CampfireGlow"
	_fire_light.light_color = Color(1.0, 0.34, 0.12)
	_fire_light.light_energy = 1.0
	_fire_light.omni_range = 5.2
	_fire_light.shadow_enabled = false
	_fire_light.position.y = 1.05
	add_child(_fire_light)


func _process(delta: float) -> void:
	_clock += delta
	if is_instance_valid(_flame):
		_flame.scale = Vector3(
			1.0 + sin(_clock * 8.1) * 0.07,
			1.0 + sin(_clock * 10.7) * 0.12,
			1.0 + sin(_clock * 7.3) * 0.06
		)
	if is_instance_valid(_fire_light):
		_fire_light.light_energy = 0.88 + sin(_clock * 9.2) * 0.12
