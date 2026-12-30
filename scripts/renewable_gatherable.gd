extends Node3D

var resource_id := ""
var resource_kind := "wild_food"
var display_name := "Wild Berry Bush"
var amount := 1
var regrowth_seconds := 240
var world_source: Node
var _visual_root: Node3D
var _water_surface: MeshInstance3D
var _animation_clock := 0.0


func configure(
	id: String,
	kind: String,
	label: String,
	quantity: int,
	cooldown_seconds: int,
	source: Node
) -> void:
	resource_id = id
	resource_kind = kind
	display_name = label
	amount = clampi(quantity, 1, 10)
	regrowth_seconds = clampi(cooldown_seconds, 60, 86400)
	world_source = source


func _ready() -> void:
	add_to_group("interactable")
	_build_visual()


func get_interaction_range() -> float:
	return 3.8


func get_interaction_label() -> String:
	var remaining := _get_remaining_seconds()
	if remaining > 0:
		return "%s  /  REGROWING %s" % [display_name, _format_wait(remaining)]
	if resource_kind == "clean_water":
		return "Fill Canteen at Clear Spring  (+%d)" % amount
	return "Gather Wild Berries  (+%d)" % amount


func interact(actor: Node) -> void:
	if not is_instance_valid(actor) or not is_instance_valid(world_source):
		return
	if not world_source.has_method("claim_renewable_resource"):
		return
	if not bool(world_source.call("claim_renewable_resource", resource_id, regrowth_seconds)):
		if actor.has_method("notify_resource_unavailable"):
			actor.call("notify_resource_unavailable", display_name, _get_remaining_seconds())
		return

	if actor.has_method("notify_resource_collected"):
		var item_name := "Clean Spring Water" if resource_kind == "clean_water" else "Wild Berries"
		actor.call("notify_resource_collected", resource_kind, item_name, amount)


func _get_remaining_seconds() -> int:
	if not is_instance_valid(world_source) or not world_source.has_method("get_renewable_resource_remaining_seconds"):
		return 0
	return int(world_source.call("get_renewable_resource_remaining_seconds", resource_id))


func _format_wait(seconds: int) -> String:
	if seconds >= 60:
		return "%d MIN" % ceili(float(seconds) / 60.0)
	return "%d SEC" % maxi(seconds, 1)


func _build_visual() -> void:
	_visual_root = Node3D.new()
	_visual_root.name = "GeneratedGatherableVisual"
	add_child(_visual_root)
	if resource_kind == "clean_water":
		_build_spring_visual()
	else:
		_build_berry_visual()


func _build_berry_visual() -> void:
	var branch_material := StandardMaterial3D.new()
	branch_material.albedo_color = Color(0.22, 0.20, 0.12)
	branch_material.roughness = 0.94

	var leaf_material := StandardMaterial3D.new()
	leaf_material.albedo_color = Color(0.17, 0.39, 0.22)
	leaf_material.roughness = 0.88

	var berry_material := StandardMaterial3D.new()
	berry_material.albedo_color = Color(0.47, 0.12, 0.26)
	berry_material.roughness = 0.31
	berry_material.metallic = 0.04

	for branch_index in range(3):
		var branch_mesh := CylinderMesh.new()
		branch_mesh.top_radius = 0.035
		branch_mesh.bottom_radius = 0.055
		branch_mesh.height = 0.72
		branch_mesh.radial_segments = 5
		var branch := MeshInstance3D.new()
		branch.mesh = branch_mesh
		branch.material_override = branch_material
		branch.position = Vector3(float(branch_index - 1) * 0.20, 0.36, 0.0)
		branch.rotation.z = deg_to_rad(float(branch_index - 1) * -17.0)
		_visual_root.add_child(branch)

	for leaf_index in range(7):
		var leaf_mesh := SphereMesh.new()
		leaf_mesh.radius = 0.28
		leaf_mesh.height = 0.34
		leaf_mesh.radial_segments = 7
		leaf_mesh.rings = 4
		var leaf := MeshInstance3D.new()
		leaf.mesh = leaf_mesh
		leaf.material_override = leaf_material
		var angle := TAU * float(leaf_index) / 7.0
		leaf.position = Vector3(cos(angle) * 0.31, 0.48 + sin(float(leaf_index) * 1.7) * 0.12, sin(angle) * 0.29)
		leaf.scale = Vector3(1.0, 0.74, 0.9)
		_visual_root.add_child(leaf)

	for berry_index in range(5):
		var berry_mesh := SphereMesh.new()
		berry_mesh.radius = 0.085
		berry_mesh.height = 0.16
		berry_mesh.radial_segments = 7
		berry_mesh.rings = 4
		var berry := MeshInstance3D.new()
		berry.mesh = berry_mesh
		berry.material_override = berry_material
		var angle := TAU * float(berry_index) / 5.0
		berry.position = Vector3(cos(angle) * 0.26, 0.33 + float(berry_index % 2) * 0.12, sin(angle) * 0.24)
		_visual_root.add_child(berry)


func _build_spring_visual() -> void:
	var water_material := StandardMaterial3D.new()
	water_material.albedo_color = Color(0.12, 0.48, 0.58, 0.88)
	water_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water_material.metallic = 0.16
	water_material.roughness = 0.16
	water_material.emission_enabled = true
	water_material.emission = Color(0.025, 0.16, 0.20)
	water_material.emission_energy_multiplier = 0.28

	var water_mesh := CylinderMesh.new()
	water_mesh.top_radius = 0.76
	water_mesh.bottom_radius = 0.76
	water_mesh.height = 0.07
	water_mesh.radial_segments = 18
	_water_surface = MeshInstance3D.new()
	_water_surface.name = "ClearSpringWater"
	_water_surface.mesh = water_mesh
	_water_surface.material_override = water_material
	_water_surface.position.y = 0.07
	_visual_root.add_child(_water_surface)

	var stone_material := StandardMaterial3D.new()
	stone_material.albedo_color = Color(0.31, 0.37, 0.35)
	stone_material.roughness = 0.92
	for stone_index in range(9):
		var stone_mesh := SphereMesh.new()
		stone_mesh.radius = 0.20
		stone_mesh.height = 0.22
		stone_mesh.radial_segments = 6
		stone_mesh.rings = 3
		var stone := MeshInstance3D.new()
		stone.mesh = stone_mesh
		stone.material_override = stone_material
		var angle := TAU * float(stone_index) / 9.0
		stone.position = Vector3(cos(angle) * 0.82, 0.10, sin(angle) * 0.82)
		stone.scale = Vector3(1.0, 0.72, 0.84)
		_visual_root.add_child(stone)


func _process(delta: float) -> void:
	_animation_clock += delta
	if is_instance_valid(_water_surface):
		_water_surface.position.y = 0.07 + sin(_animation_clock * 1.15) * 0.012
