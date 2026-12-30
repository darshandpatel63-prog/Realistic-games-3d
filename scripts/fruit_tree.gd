extends Node3D

var resource_id := ""
var fruit_label := "Wild Fruit"
var fruit_color := Color(0.72, 0.12, 0.10)
var amount := 2
var regrowth_seconds := 420
var world_source: Node
var _fruit_cluster: Node3D
var _fruit_visible := true
var _refresh_clock := 0.0


func configure(
	id: String,
	label: String,
	color: Color,
	quantity: int,
	cooldown_seconds: int,
	source: Node
) -> void:
	resource_id = id
	fruit_label = label
	fruit_color = color
	amount = clampi(quantity, 1, 6)
	regrowth_seconds = clampi(cooldown_seconds, 60, 86400)
	world_source = source


func _ready() -> void:
	add_to_group("interactable")
	_build_visual()
	_update_fruit_visibility()


func get_interaction_range() -> float:
	return 4.2


func get_interaction_label() -> String:
	var remaining := _get_remaining_seconds()
	if remaining > 0:
		return "%s Tree  /  REGROWING %s" % [fruit_label, _format_wait(remaining)]
	return "Harvest %s  (+%d)" % [fruit_label, amount]


func interact(actor: Node) -> void:
	if not is_instance_valid(actor) or not is_instance_valid(world_source):
		return
	if not world_source.has_method("claim_renewable_resource"):
		return
	if not bool(world_source.call("claim_renewable_resource", resource_id, regrowth_seconds)):
		if actor.has_method("notify_resource_unavailable"):
			actor.call("notify_resource_unavailable", fruit_label, _get_remaining_seconds())
		return
	if actor.has_method("notify_resource_collected"):
		actor.call("notify_resource_collected", "orchard_fruit", fruit_label, amount)
	if actor.has_method("notify_resource_collected"):
		actor.call("notify_resource_collected", "plant_scraps", "Plant Scraps", 1)
	if actor.has_method("notify_farm_message"):
		actor.call("notify_farm_message", "%s HARVESTED  /  +%d FRUIT" % [fruit_label.to_upper(), amount])
	_update_fruit_visibility()


func _get_remaining_seconds() -> int:
	if not is_instance_valid(world_source) or not world_source.has_method("get_renewable_resource_remaining_seconds"):
		return 0
	return int(world_source.call("get_renewable_resource_remaining_seconds", resource_id))


func _format_wait(seconds: int) -> String:
	if seconds >= 60:
		return "%d MIN" % ceili(float(seconds) / 60.0)
	return "%d SEC" % maxi(seconds, 1)


func _build_visual() -> void:
	var trunk_material := StandardMaterial3D.new()
	trunk_material.albedo_color = Color(0.30, 0.19, 0.10)
	trunk_material.roughness = 0.96
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.16
	trunk_mesh.bottom_radius = 0.27
	trunk_mesh.height = 2.35
	trunk_mesh.radial_segments = 8
	var trunk := MeshInstance3D.new()
	trunk.name = "GeneratedFruitTreeTrunk"
	trunk.mesh = trunk_mesh
	trunk.material_override = trunk_material
	trunk.position.y = 1.17
	add_child(trunk)

	var tree_body := StaticBody3D.new()
	tree_body.name = "FruitTreeTrunkCollision"
	var trunk_collision := CollisionShape3D.new()
	var trunk_shape := CylinderShape3D.new()
	trunk_shape.radius = 0.25
	trunk_shape.height = 2.35
	trunk_collision.shape = trunk_shape
	trunk_collision.position.y = 1.17
	tree_body.add_child(trunk_collision)
	add_child(tree_body)

	var branch_material := StandardMaterial3D.new()
	branch_material.albedo_color = Color(0.27, 0.17, 0.09)
	for branch_index in range(3):
		var branch_mesh := CylinderMesh.new()
		branch_mesh.top_radius = 0.055
		branch_mesh.bottom_radius = 0.09
		branch_mesh.height = 1.25
		branch_mesh.radial_segments = 6
		var branch := MeshInstance3D.new()
		branch.mesh = branch_mesh
		branch.material_override = branch_material
		branch.position = Vector3(0.0, 1.65 + float(branch_index % 2) * 0.18, 0.0)
		branch.rotation.z = deg_to_rad(-35.0 + float(branch_index) * 35.0)
		branch.rotation.y = TAU * float(branch_index) / 3.0
		add_child(branch)

	var canopy_material := StandardMaterial3D.new()
	canopy_material.albedo_color = Color(0.18, 0.38, 0.18)
	canopy_material.roughness = 0.9
	for canopy_index in range(5):
		var canopy_mesh := SphereMesh.new()
		canopy_mesh.radius = 0.92
		canopy_mesh.height = 1.55
		canopy_mesh.radial_segments = 9
		canopy_mesh.rings = 5
		var canopy := MeshInstance3D.new()
		canopy.mesh = canopy_mesh
		canopy.material_override = canopy_material
		var angle := TAU * float(canopy_index) / 5.0
		canopy.position = Vector3(cos(angle) * 0.55, 2.35 + sin(float(canopy_index) * 1.4) * 0.20, sin(angle) * 0.55)
		canopy.scale = Vector3(1.0, 0.88, 0.95)
		add_child(canopy)

	_fruit_cluster = Node3D.new()
	_fruit_cluster.name = "GeneratedFruitTreeFruit"
	add_child(_fruit_cluster)
	var fruit_material := _create_fruit_material()
	for fruit_index in range(8):
		var fruit_mesh := SphereMesh.new()
		fruit_mesh.radius = 0.105
		fruit_mesh.height = 0.19
		fruit_mesh.radial_segments = 7
		fruit_mesh.rings = 4
		var fruit := MeshInstance3D.new()
		fruit.mesh = fruit_mesh
		fruit.material_override = fruit_material
		var angle := TAU * float(fruit_index) / 8.0
		fruit.position = Vector3(cos(angle) * 0.82, 2.05 + float(fruit_index % 3) * 0.26, sin(angle) * 0.82)
		_fruit_cluster.add_child(fruit)


func _create_fruit_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = fruit_color
	material.roughness = 0.38
	material.metallic = 0.02
	return material


func _update_fruit_visibility() -> void:
	var available := _get_remaining_seconds() <= 0
	if available == _fruit_visible:
		return
	_fruit_visible = available
	if is_instance_valid(_fruit_cluster):
		_fruit_cluster.visible = available


func _process(delta: float) -> void:
	_refresh_clock -= delta
	if _refresh_clock <= 0.0:
		_refresh_clock = 1.0
		_update_fruit_visibility()
