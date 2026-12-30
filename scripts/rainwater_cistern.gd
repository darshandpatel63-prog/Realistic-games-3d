extends Node3D

var _world_source: Node
var _environment_source: Node
var _water_visual: MeshInstance3D
var _water_mesh: CylinderMesh
var _refresh_clock := 0.0


func configure(world_source: Node, environment_source: Node) -> void:
	_world_source = world_source
	_environment_source = environment_source


func _ready() -> void:
	add_to_group("interactable")
	_build_visual()
	_refresh_visual()


func get_interaction_range() -> float:
	return 3.8


func get_interaction_label() -> String:
	if is_instance_valid(_world_source) and _world_source.has_method("get_irrigation_status"):
		return str(_world_source.call("get_irrigation_status")) + "  /  TAP TO TOGGLE"
	return "Rainwater Cistern"


func interact(actor: Node) -> void:
	if not is_instance_valid(actor) or not is_instance_valid(_world_source):
		return
	var enabled := bool(_world_source.call("toggle_auto_irrigation"))
	var status := str(_world_source.call("get_irrigation_status"))
	if actor.has_method("notify_farm_message"):
		actor.call("notify_farm_message", status + ("  /  CROPS WATER AUTOMATICALLY" if enabled else "  /  USE CLEAN WATER MANUALLY"))
	_refresh_visual()


func _process(delta: float) -> void:
	if is_instance_valid(_world_source) and _world_source.has_method("update_irrigation_system"):
		var rain_strength := 0.0
		if is_instance_valid(_environment_source) and _environment_source.has_method("get_rain_strength"):
			rain_strength = float(_environment_source.call("get_rain_strength"))
		_world_source.call("update_irrigation_system", delta, rain_strength)
	_refresh_clock -= delta
	if _refresh_clock <= 0.0:
		_refresh_clock = 1.0
		_refresh_visual()


func _build_visual() -> void:
	var wood_material := StandardMaterial3D.new()
	wood_material.albedo_color = Color(0.34, 0.22, 0.12)
	wood_material.roughness = 0.9
	var dark_material := StandardMaterial3D.new()
	dark_material.albedo_color = Color(0.15, 0.12, 0.09)
	var metal_material := StandardMaterial3D.new()
	metal_material.albedo_color = Color(0.38, 0.40, 0.39)
	metal_material.metallic = 0.48
	metal_material.roughness = 0.55

	var base_mesh := CylinderMesh.new()
	base_mesh.top_radius = 0.53
	base_mesh.bottom_radius = 0.58
	base_mesh.height = 0.18
	var base := MeshInstance3D.new()
	base.mesh = base_mesh
	base.material_override = dark_material
	base.position.y = 0.09
	add_child(base)

	var barrel_mesh := CylinderMesh.new()
	barrel_mesh.top_radius = 0.43
	barrel_mesh.bottom_radius = 0.48
	barrel_mesh.height = 1.28
	var barrel := MeshInstance3D.new()
	barrel.mesh = barrel_mesh
	barrel.material_override = wood_material
	barrel.position.y = 0.78
	add_child(barrel)

	for ring_y in [0.25, 0.63, 1.02, 1.43]:
		var ring_mesh := TorusMesh.new()
		ring_mesh.inner_radius = 0.43
		ring_mesh.outer_radius = 0.47
		var ring := MeshInstance3D.new()
		ring.mesh = ring_mesh
		ring.material_override = metal_material
		ring.position.y = ring_y
		add_child(ring)

	var funnel_mesh := CylinderMesh.new()
	funnel_mesh.top_radius = 0.69
	funnel_mesh.bottom_radius = 0.36
	funnel_mesh.height = 0.17
	var funnel := MeshInstance3D.new()
	funnel.mesh = funnel_mesh
	funnel.material_override = metal_material
	funnel.position.y = 1.49
	add_child(funnel)

	_water_mesh = CylinderMesh.new()
	_water_mesh.top_radius = 0.36
	_water_mesh.bottom_radius = 0.40
	_water_mesh.height = 0.08
	_water_visual = MeshInstance3D.new()
	_water_visual.name = "StoredRainwaterLevel"
	_water_visual.mesh = _water_mesh
	var water_material := StandardMaterial3D.new()
	water_material.albedo_color = Color(0.08, 0.38, 0.57, 0.86)
	water_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water_material.metallic = 0.16
	water_material.roughness = 0.22
	_water_visual.material_override = water_material
	add_child(_water_visual)


func _refresh_visual() -> void:
	if not is_instance_valid(_world_source) or not _world_source.has_method("get_rainwater_fill_ratio"):
		return
	var fill_ratio := clampf(float(_world_source.call("get_rainwater_fill_ratio")), 0.0, 1.0)
	_water_mesh.height = maxf(0.04, 1.02 * fill_ratio)
	_water_visual.position.y = 0.30 + _water_mesh.height * 0.5
	_water_visual.visible = fill_ratio > 0.005
