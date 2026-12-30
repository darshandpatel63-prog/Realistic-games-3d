extends Node3D

signal activated

var _ring: MeshInstance3D
var _ring_material: StandardMaterial3D
var _core_material: StandardMaterial3D
var _activated := false
var _animation_time := 0.0

func _ready() -> void:
	add_to_group("interactable")
	_build_structure()

func _build_structure() -> void:
	var stone_material := StandardMaterial3D.new()
	stone_material.albedo_color = Color(0.23, 0.29, 0.31)
	stone_material.roughness = 0.72
	stone_material.metallic = 0.16

	var base_mesh := BoxMesh.new()
	base_mesh.size = Vector3(4.6, 0.48, 2.1)
	var base := MeshInstance3D.new()
	base.mesh = base_mesh
	base.material_override = stone_material
	base.position.y = 0.24
	add_child(base)

	for side in [-1.0, 1.0]:
		var pillar_mesh := CylinderMesh.new()
		pillar_mesh.top_radius = 0.20
		pillar_mesh.bottom_radius = 0.32
		pillar_mesh.height = 2.8
		pillar_mesh.radial_segments = 8
		var pillar := MeshInstance3D.new()
		pillar.mesh = pillar_mesh
		pillar.material_override = stone_material
		pillar.position = Vector3(side * 1.78, 1.55, 0.0)
		add_child(pillar)

		var crystal_mesh := CylinderMesh.new()
		crystal_mesh.bottom_radius = 0.34
		crystal_mesh.top_radius = 0.0
		crystal_mesh.height = 0.85
		crystal_mesh.radial_segments = 6
		var crystal := MeshInstance3D.new()
		crystal.mesh = crystal_mesh
		crystal.material_override = _make_glow_material(Color(0.08, 0.48, 0.58))
		crystal.position = Vector3(side * 1.78, 3.35, 0.0)
		add_child(crystal)

	_ring_material = _make_glow_material(Color(0.12, 0.57, 0.68))
	_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 1.16
	torus.outer_radius = 1.38
	torus.ring_segments = 48
	torus.rings = 10
	_ring.mesh = torus
	_ring.material_override = _ring_material
	_ring.rotation.x = deg_to_rad(90.0)
	_ring.position = Vector3(0.0, 2.72, 0.0)
	add_child(_ring)

	_core_material = _make_glow_material(Color(0.05, 0.35, 0.47))
	var core_mesh := SphereMesh.new()
	core_mesh.radius = 0.42
	core_mesh.height = 0.84
	var core := MeshInstance3D.new()
	core.mesh = core_mesh
	core.material_override = _core_material
	core.scale = Vector3(0.65, 1.35, 0.45)
	core.position = Vector3(0.0, 2.7, 0.0)
	add_child(core)

func _make_glow_material(glow_color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = glow_color
	material.emission_enabled = true
	material.emission = glow_color
	material.emission_energy_multiplier = 1.7
	material.metallic = 0.28
	material.roughness = 0.26
	return material

func get_interaction_label() -> String:
	return "Activate the Rift Anchor"

func set_activated(value: bool) -> void:
	_activated = value
	if not is_instance_valid(_ring_material) or not is_instance_valid(_core_material):
		return
	if _activated:
		_ring_material.emission = Color(0.44, 0.92, 1.0)
		_ring_material.emission_energy_multiplier = 3.6
		_core_material.emission = Color(0.22, 0.76, 1.0)
		_core_material.emission_energy_multiplier = 3.2
	else:
		_ring_material.emission = Color(0.12, 0.57, 0.68)
		_ring_material.emission_energy_multiplier = 1.7
		_core_material.emission = Color(0.05, 0.35, 0.47)
		_core_material.emission_energy_multiplier = 1.7


func interact(_actor: Node) -> void:
	if _activated:
		return
	set_activated(true)
	activated.emit()

func _process(delta: float) -> void:
	_animation_time += delta
	if is_instance_valid(_ring):
		_ring.rotate_object_local(Vector3.BACK, delta * (0.34 if _activated else 0.16))
		_ring.position.y = 2.72 + sin(_animation_time * 1.3) * 0.07