extends Node3D

var wildlife_id := ""
var _home_position := Vector3.ZERO
var _audio_controller: Node
var _rng := RandomNumberGenerator.new()
var _clock := 0.0
var _call_timer := 7.0
var _flight_radius := 2.8
var _flight_speed := 0.42
var _phase := 0.0
var _left_wing: Node3D
var _right_wing: Node3D
var _body_root: Node3D


func configure(id: String, home_position: Vector3, seed: int, audio_controller: Node) -> void:
	wildlife_id = id
	_home_position = home_position
	_rng.seed = seed
	_audio_controller = audio_controller
	_phase = _rng.randf_range(0.0, TAU)
	_flight_radius = _rng.randf_range(1.8, 4.8)
	_flight_speed = _rng.randf_range(0.30, 0.58)
	_call_timer = _rng.randf_range(4.0, 12.0)


func _ready() -> void:
	_build_visual()
	position = _home_position


func _build_visual() -> void:
	_body_root = Node3D.new()
	_body_root.name = "ProceduralSongbird"
	add_child(_body_root)

	var feather_material := StandardMaterial3D.new()
	feather_material.albedo_color = Color(0.20, 0.25, 0.27)
	feather_material.roughness = 0.72

	var belly_material := StandardMaterial3D.new()
	belly_material.albedo_color = Color(0.68, 0.54, 0.34)
	belly_material.roughness = 0.82

	var beak_material := StandardMaterial3D.new()
	beak_material.albedo_color = Color(0.83, 0.59, 0.20)
	beak_material.roughness = 0.62

	var body_mesh := SphereMesh.new()
	body_mesh.radius = 0.18
	body_mesh.height = 0.34
	body_mesh.radial_segments = 8
	body_mesh.rings = 5
	var body := MeshInstance3D.new()
	body.mesh = body_mesh
	body.material_override = feather_material
	body.scale = Vector3(0.80, 0.68, 1.35)
	_body_root.add_child(body)

	var belly_mesh := SphereMesh.new()
	belly_mesh.radius = 0.13
	belly_mesh.height = 0.23
	belly_mesh.radial_segments = 7
	belly_mesh.rings = 4
	var belly := MeshInstance3D.new()
	belly.mesh = belly_mesh
	belly.material_override = belly_material
	belly.position = Vector3(0.0, -0.055, -0.015)
	belly.scale = Vector3(0.8, 0.65, 1.05)
	_body_root.add_child(belly)

	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.105
	head_mesh.height = 0.20
	head_mesh.radial_segments = 7
	head_mesh.rings = 4
	var head := MeshInstance3D.new()
	head.mesh = head_mesh
	head.material_override = feather_material
	head.position = Vector3(0.0, 0.09, -0.19)
	_body_root.add_child(head)

	var beak_mesh := CylinderMesh.new()
	beak_mesh.top_radius = 0.0
	beak_mesh.bottom_radius = 0.034
	beak_mesh.height = 0.105
	beak_mesh.radial_segments = 5
	var beak := MeshInstance3D.new()
	beak.mesh = beak_mesh
	beak.material_override = beak_material
	beak.position = Vector3(0.0, 0.065, -0.30)
	beak.rotation.x = deg_to_rad(90.0)
	_body_root.add_child(beak)

	var wing_mesh := SphereMesh.new()
	wing_mesh.radius = 0.22
	wing_mesh.height = 0.12
	wing_mesh.radial_segments = 7
	wing_mesh.rings = 4

	_left_wing = Node3D.new()
	_left_wing.name = "LeftWing"
	_left_wing.position = Vector3(-0.12, 0.025, -0.015)
	_body_root.add_child(_left_wing)
	var left_mesh := MeshInstance3D.new()
	left_mesh.mesh = wing_mesh
	left_mesh.material_override = feather_material
	left_mesh.scale = Vector3(1.15, 0.20, 0.58)
	left_mesh.position.x = -0.17
	_left_wing.add_child(left_mesh)

	_right_wing = Node3D.new()
	_right_wing.name = "RightWing"
	_right_wing.position = Vector3(0.12, 0.025, -0.015)
	_body_root.add_child(_right_wing)
	var right_mesh := MeshInstance3D.new()
	right_mesh.mesh = wing_mesh
	right_mesh.material_override = feather_material
	right_mesh.scale = Vector3(1.15, 0.20, 0.58)
	right_mesh.position.x = 0.17
	_right_wing.add_child(right_mesh)

	for visual in _body_root.get_children():
		if visual is GeometryInstance3D:
			visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(delta: float) -> void:
	_clock += delta
	var angle := _phase + _clock * _flight_speed
	var orbit := Vector3(cos(angle) * _flight_radius, sin(_clock * 1.15 + _phase) * 0.72, sin(angle) * _flight_radius)
	position = _home_position + orbit

	var travel_direction := Vector3(-sin(angle), cos(_clock * 1.15 + _phase) * 0.2, cos(angle))
	if travel_direction.length_squared() > 0.001:
		_body_root.rotation.y = atan2(travel_direction.x, travel_direction.z)

	var flap := sin(_clock * 13.5 + _phase) * 0.72
	_left_wing.rotation.z = flap
	_right_wing.rotation.z = -flap
	_call_timer -= delta
	if _call_timer <= 0.0:
		if is_instance_valid(_audio_controller) and _rng.randf() < 0.72:
			_audio_controller.call("play_bird_call", global_position)
		_call_timer = _rng.randf_range(9.0, 19.0)
