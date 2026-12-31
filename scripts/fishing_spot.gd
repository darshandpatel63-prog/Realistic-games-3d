extends Node3D

var resource_id := ""
var amount := 2
var regrowth_seconds := 300
var world_source: Node
var _ripple: MeshInstance3D
var _fish_visual: Node3D
var _clock := 0.0


func configure(id: String, quantity: int, cooldown_seconds: int, source: Node) -> void:
	resource_id = id
	amount = clampi(quantity, 1, 5)
	regrowth_seconds = clampi(cooldown_seconds, 60, 86400)
	world_source = source


func _ready() -> void:
	add_to_group("interactable")
	_build_visual()


func get_interaction_range() -> float:
	return 4.2


func get_interaction_label() -> String:
	var remaining := _get_remaining_seconds()
	if remaining > 0:
		return "Fishing Spot  /  REGROWS IN %s" % _format_wait(remaining)
	return "Fish at Shore  /  +%d Raw Fish" % amount


func interact(actor: Node) -> void:
	if not is_instance_valid(actor) or not is_instance_valid(world_source):
		return
	if not world_source.has_method("claim_renewable_resource"):
		return
	if not bool(world_source.call("claim_renewable_resource", resource_id, regrowth_seconds)):
		if actor.has_method("notify_resource_unavailable"):
			actor.call("notify_resource_unavailable", "Fishing Spot", _get_remaining_seconds())
		return
	if actor.has_method("notify_resource_collected"):
		actor.call("notify_resource_collected", "raw_fish", "Raw Fish", amount)


func _get_remaining_seconds() -> int:
	if not is_instance_valid(world_source) or not world_source.has_method("get_renewable_resource_remaining_seconds"):
		return 0
	return int(world_source.call("get_renewable_resource_remaining_seconds", resource_id))


func _format_wait(seconds: int) -> String:
	if seconds >= 60:
		return "%d MIN" % ceili(float(seconds) / 60.0)
	return "%d SEC" % maxi(seconds, 1)


func _build_visual() -> void:
	var water_material := StandardMaterial3D.new()
	water_material.albedo_color = Color(0.08, 0.38, 0.46, 0.76)
	water_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water_material.roughness = 0.18
	water_material.metallic = 0.12
	var ripple_mesh := CylinderMesh.new()
	ripple_mesh.top_radius = 0.90
	ripple_mesh.bottom_radius = 0.90
	ripple_mesh.height = 0.035
	ripple_mesh.radial_segments = 20
	_ripple = MeshInstance3D.new()
	_ripple.name = "FishingWaterRipple"
	_ripple.mesh = ripple_mesh
	_ripple.material_override = water_material
	_ripple.position.y = 0.025
	add_child(_ripple)

	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.27, 0.18, 0.10)
	wood.roughness = 0.92
	var post_mesh := CylinderMesh.new()
	post_mesh.top_radius = 0.035
	post_mesh.bottom_radius = 0.055
	post_mesh.height = 0.72
	post_mesh.radial_segments = 6
	var post := MeshInstance3D.new()
	post.name = "FishingMarkerPost"
	post.mesh = post_mesh
	post.material_override = wood
	post.position = Vector3(0.72, 0.36, 0.18)
	post.rotation.z = deg_to_rad(-12.0)
	add_child(post)

	_fish_visual = Node3D.new()
	_fish_visual.name = "GeneratedFishSilhouette"
	add_child(_fish_visual)
	var fish_material := StandardMaterial3D.new()
	fish_material.albedo_color = Color(0.62, 0.76, 0.72)
	fish_material.metallic = 0.22
	fish_material.roughness = 0.3
	var body_mesh := SphereMesh.new()
	body_mesh.radius = 0.22
	body_mesh.height = 0.34
	body_mesh.radial_segments = 7
	body_mesh.rings = 4
	var fish_body := MeshInstance3D.new()
	fish_body.mesh = body_mesh
	fish_body.material_override = fish_material
	fish_body.scale = Vector3(1.0, 0.55, 1.8)
	fish_body.position = Vector3(-0.28, 0.12, -0.20)
	_fish_visual.add_child(fish_body)
	var tail_mesh := CylinderMesh.new()
	tail_mesh.top_radius = 0.0
	tail_mesh.bottom_radius = 0.16
	tail_mesh.height = 0.25
	tail_mesh.radial_segments = 5
	var tail := MeshInstance3D.new()
	tail.mesh = tail_mesh
	tail.material_override = fish_material
	tail.position = Vector3(-0.28, 0.12, 0.22)
	tail.rotation.x = deg_to_rad(90.0)
	_fish_visual.add_child(tail)


func _process(delta: float) -> void:
	_clock += delta
	if is_instance_valid(_ripple):
		_ripple.scale = Vector3.ONE * (1.0 + sin(_clock * 1.6) * 0.035)
	if is_instance_valid(_fish_visual):
		_fish_visual.position.y = sin(_clock * 2.2) * 0.055
		_fish_visual.rotation.y = sin(_clock * 0.7) * 0.18
