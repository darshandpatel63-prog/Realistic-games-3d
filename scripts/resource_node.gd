extends Node3D

var resource_id := ""
var resource_kind := "iron_ore"
var display_name := "Iron Ore"
var amount := 1
var world_source: Node3D
var _visual_root: Node3D
var _collected := false
var _animation_clock := 0.0


func configure(
	id: String,
	kind: String,
	label: String,
	quantity: int,
	source: Node3D
) -> void:
	resource_id = id
	resource_kind = kind
	display_name = label
	amount = maxi(quantity, 1)
	world_source = source


func _ready() -> void:
	add_to_group("interactable")
	_build_visual()


func get_interaction_label() -> String:
	if is_instance_valid(world_source) and world_source.has_method("get_resource_mining_status"):
		var status: Dictionary = world_source.call("get_resource_mining_status", resource_id, resource_kind)
		var hits_left := int(status.get("hits_remaining", _get_required_hits()))
		return "Mine %s  /  %d HITS LEFT" % [display_name, maxi(hits_left, 1)]
	return "Mine %s  (+%d)" % [display_name, amount]


func interact(actor: Node) -> void:
	if _collected or not is_instance_valid(actor):
		return
	if actor.has_method("can_use_pickaxe") and not bool(actor.call("can_use_pickaxe")):
		if actor.has_method("notify_pickaxe_unusable"):
			actor.call("notify_pickaxe_unusable")
		return
	var mining_power := 1
	if actor.has_method("get_mining_power"):
		mining_power = clampi(int(actor.call("get_mining_power")), 1, 3)

	if is_instance_valid(world_source) and world_source.has_method("apply_resource_mining_hit"):
		var result: Dictionary = world_source.call("apply_resource_mining_hit", resource_id, resource_kind, mining_power)
		if result.is_empty():
			return
		if actor.has_method("apply_pickaxe_wear"):
			actor.call("apply_pickaxe_wear", 1)
		if bool(result.get("complete", false)):
			_collected = true
			if actor.has_method("notify_resource_collected"):
				actor.call("notify_resource_collected", resource_kind, display_name, amount)
			queue_free()
		elif actor.has_method("notify_mining_progress"):
			actor.call("notify_mining_progress", display_name, int(result.get("hits_remaining", 1)))
		return

	if actor.has_method("apply_pickaxe_wear"):
		actor.call("apply_pickaxe_wear", 1)
	_collected = true
	if is_instance_valid(world_source) and world_source.has_method("mark_resource_collected"):
		world_source.call("mark_resource_collected", resource_id)
	if actor.has_method("notify_resource_collected"):
		actor.call("notify_resource_collected", resource_kind, display_name, amount)
	queue_free()


func _get_required_hits() -> int:
	match resource_kind:
		"quartz":
			return 3
		"lumen_crystal":
			return 4
		_:
			return 2


func _build_visual() -> void:
	_visual_root = Node3D.new()
	_visual_root.name = "GeneratedResourceVisual"
	add_child(_visual_root)

	match resource_kind:
		"quartz":
			_build_crystal_cluster(
				Color(0.61, 0.79, 0.88),
				Color(0.18, 0.49, 0.70),
				false
			)
		"lumen_crystal":
			_build_crystal_cluster(
				Color(0.20, 0.82, 0.92),
				Color(0.05, 0.36, 0.58),
				true
			)
		_:
			_build_iron_cluster()


func _build_iron_cluster() -> void:
	var ore_material := StandardMaterial3D.new()
	ore_material.albedo_color = Color(0.27, 0.31, 0.33)
	ore_material.metallic = 0.58
	ore_material.roughness = 0.42

	var fleck_material := StandardMaterial3D.new()
	fleck_material.albedo_color = Color(0.58, 0.43, 0.27)
	fleck_material.metallic = 0.72
	fleck_material.roughness = 0.36

	_add_ore_piece(Vector3(-0.20, 0.20, 0.02), Vector3(0.39, 0.34, 0.33), ore_material)
	_add_ore_piece(Vector3(0.16, 0.18, -0.10), Vector3(0.34, 0.31, 0.37), ore_material)
	_add_ore_piece(Vector3(0.00, 0.35, 0.16), Vector3(0.30, 0.29, 0.28), fleck_material)


func _add_ore_piece(piece_position: Vector3, piece_scale: Vector3, material: Material) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 0.92
	mesh.radial_segments = 8
	mesh.rings = 5
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.material_override = material
	piece.position = piece_position
	piece.scale = piece_scale
	piece.rotation = Vector3(0.18, piece_position.x * 2.0, 0.12)
	_visual_root.add_child(piece)


func _build_crystal_cluster(primary_color: Color, glow_color: Color, glowing: bool) -> void:
	var crystal_material := StandardMaterial3D.new()
	crystal_material.albedo_color = primary_color
	crystal_material.metallic = 0.24 if glowing else 0.12
	crystal_material.roughness = 0.22
	if glowing:
		crystal_material.emission_enabled = true
		crystal_material.emission = glow_color
		crystal_material.emission_energy_multiplier = 1.15

	var base_material := StandardMaterial3D.new()
	base_material.albedo_color = Color(0.20, 0.25, 0.28)
	base_material.roughness = 0.86

	var base_mesh := SphereMesh.new()
	base_mesh.radius = 0.38
	base_mesh.height = 0.40
	base_mesh.radial_segments = 8
	base_mesh.rings = 4
	var base := MeshInstance3D.new()
	base.mesh = base_mesh
	base.material_override = base_material
	base.position.y = 0.12
	base.scale = Vector3(1.25, 0.52, 1.05)
	_visual_root.add_child(base)

	_add_crystal(Vector3(-0.16, 0.56, 0.02), 0.88, 0.25, crystal_material)
	_add_crystal(Vector3(0.16, 0.45, -0.12), 0.68, 0.20, crystal_material)
	_add_crystal(Vector3(0.02, 0.48, 0.18), 0.74, 0.19, crystal_material)


func _add_crystal(crystal_position: Vector3, height: float, radius: float, material: Material) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.015
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 6
	var crystal := MeshInstance3D.new()
	crystal.mesh = mesh
	crystal.material_override = material
	crystal.position = crystal_position
	crystal.rotation = Vector3(0.12, crystal_position.x * 2.4, -crystal_position.z * 1.8)
	_visual_root.add_child(crystal)


func _process(delta: float) -> void:
	_animation_clock += delta
	if is_instance_valid(_visual_root):
		_visual_root.rotation.y = sin(_animation_clock * 0.45) * 0.08
		_visual_root.position.y = 0.035 + sin(_animation_clock * 1.7) * 0.035
