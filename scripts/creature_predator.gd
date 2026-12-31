extends Node3D

enum Behavior { PATROL, PURSUE, ATTACK, REST }

const SEARCH_INTERVAL := 2.2
const SEARCH_RADIUS := 28.0
const BITE_RANGE := 1.8
const CHUNK_EDGE := 64.0

var predator_id := ""
var _herd_controller: Node
var _world: Node
var _home_position := Vector3.ZERO
var _target: Node3D
var _patrol_target := Vector3.ZERO
var _rng := RandomNumberGenerator.new()
var _state := Behavior.PATROL
var _search_timer := 0.0
var _patrol_timer := 2.0
var _attack_cooldown := 0.0
var _clock := 0.0
var _gait_phase := 0.0
var _body_root: Node3D
var _tail_pivot: Node3D
var _leg_pivots: Array[Node3D] = []


func configure(id: String, home_position: Vector3, seed: int, herd_controller: Node, world_source: Node) -> void:
	predator_id = id
	_home_position = home_position
	_rng.seed = seed
	_herd_controller = herd_controller
	_world = world_source
	_gait_phase = _rng.randf_range(0.0, TAU)
	_search_timer = _rng.randf_range(0.4, 1.1)
	_patrol_timer = _rng.randf_range(1.0, 3.0)


func _ready() -> void:
	_build_visuals()
	position = _home_position
	_patrol_target = _home_position


func _process(delta: float) -> void:
	_clock += delta
	_search_timer -= delta
	_attack_cooldown = maxf(_attack_cooldown - delta, 0.0)
	_patrol_timer -= delta

	if not is_instance_valid(_target) or not _target.is_inside_tree() or not bool(_target.call("is_available_prey")):
		_target = null
		if _search_timer <= 0.0:
			select_prey_target()
			_search_timer = SEARCH_INTERVAL

	if is_instance_valid(_target):
		_pursue_target(delta)
	else:
		_patrol(delta)
	_update_animation(delta)


func select_prey_target() -> Node3D:
	if not is_instance_valid(_herd_controller) or not _herd_controller.has_method("find_nearest_prey"):
		_target = null
		return null
	_target = _herd_controller.call("find_nearest_prey", global_position, SEARCH_RADIUS) as Node3D
	return _target


func _pursue_target(delta: float) -> void:
	if not is_instance_valid(_target):
		return
	var chunk := get_parent() as Node3D
	if not is_instance_valid(chunk):
		return

	var target_local := chunk.to_local(_target.global_position)
	var direction := Vector3(target_local.x - position.x, 0.0, target_local.z - position.z)
	var distance := direction.length()
	if distance > SEARCH_RADIUS + 8.0:
		_target = null
		_state = Behavior.PATROL
		_search_timer = SEARCH_INTERVAL
		return
	if distance <= BITE_RANGE:
		_state = Behavior.ATTACK
		if _attack_cooldown <= 0.0:
			if _target.has_method("receive_predator_attack"):
				_target.call("receive_predator_attack", global_position, 1.0)
			_attack_cooldown = 2.4
		_update_ground_height(delta, chunk)
		return

	_state = Behavior.PURSUE
	direction /= maxf(distance, 0.001)
	position.x = move_toward(position.x, target_local.x, 3.9 * delta)
	position.z = move_toward(position.z, target_local.z, 3.9 * delta)
	_update_ground_height(delta, chunk)
	_face_direction(direction, delta)


func _patrol(delta: float) -> void:
	var chunk := get_parent() as Node3D
	if not is_instance_valid(chunk):
		return
	if _patrol_timer <= 0.0 or Vector2(_patrol_target.x - position.x, _patrol_target.z - position.z).length() < 0.8:
		var angle := _rng.randf_range(0.0, TAU)
		var radius := _rng.randf_range(3.0, 8.0)
		_patrol_target = Vector3(
			clampf(_home_position.x + cos(angle) * radius, 7.0, CHUNK_EDGE - 7.0),
			_home_position.y,
			clampf(_home_position.z + sin(angle) * radius, 7.0, CHUNK_EDGE - 7.0)
		)
		_patrol_timer = _rng.randf_range(3.0, 6.0)
		_state = Behavior.PATROL if _rng.randf() > 0.2 else Behavior.REST

	if _state == Behavior.REST:
		_update_ground_height(delta, chunk)
		return
	var direction := Vector3(_patrol_target.x - position.x, 0.0, _patrol_target.z - position.z)
	if direction.length_squared() > 0.01:
		direction = direction.normalized()
		position.x = move_toward(position.x, _patrol_target.x, 1.25 * delta)
		position.z = move_toward(position.z, _patrol_target.z, 1.25 * delta)
		_face_direction(direction, delta)
	_update_ground_height(delta, chunk)


func _face_direction(direction: Vector3, delta: float) -> void:
	if not is_instance_valid(_body_root):
		return
	var facing := atan2(-direction.x, -direction.z)
	_body_root.rotation.y = lerp_angle(_body_root.rotation.y, facing, 1.0 - exp(-7.0 * delta))


func _update_ground_height(delta: float, chunk: Node3D) -> void:
	var target_height := _home_position.y
	if is_instance_valid(_world) and _world.has_method("get_height"):
		var origin := chunk.global_position
		target_height = float(_world.call("get_height", origin.x + position.x, origin.z + position.z))
	position.y = lerpf(position.y, target_height, clampf(delta * 8.0, 0.0, 1.0))


func _update_animation(delta: float) -> void:
	if not is_instance_valid(_body_root):
		return
	var moving := _state == Behavior.PATROL or _state == Behavior.PURSUE
	var gait_speed := 10.0 if _state == Behavior.PURSUE else 4.2
	var gait_strength := 0.70 if _state == Behavior.PURSUE else 0.22
	var gait := sin(_clock * gait_speed + _gait_phase) * gait_strength if moving else 0.0
	for index in range(_leg_pivots.size()):
		var phase_offset := 0.0 if index == 0 or index == 3 else PI
		_leg_pivots[index].rotation.x = gait * (1.0 if index < 2 else -1.0) + sin(_clock * gait_speed + _gait_phase + phase_offset) * 0.035
	if is_instance_valid(_tail_pivot):
		_tail_pivot.rotation.x = sin(_clock * 3.1 + _gait_phase) * 0.16
		_tail_pivot.rotation.z = sin(_clock * 1.8 + _gait_phase) * 0.08


func _build_visuals() -> void:
	_body_root = Node3D.new()
	_body_root.name = "GeneratedShadeprowlerRig"
	add_child(_body_root)

	var coat := StandardMaterial3D.new()
	coat.albedo_color = Color(0.105, 0.12, 0.13)
	coat.roughness = 0.94
	var ridge := StandardMaterial3D.new()
	ridge.albedo_color = Color(0.26, 0.19, 0.13)
	ridge.roughness = 0.9
	var muzzle_material := StandardMaterial3D.new()
	muzzle_material.albedo_color = Color(0.34, 0.27, 0.22)
	muzzle_material.roughness = 0.88
	var eye_material := StandardMaterial3D.new()
	eye_material.albedo_color = Color(0.92, 0.52, 0.19)
	eye_material.emission_enabled = true
	eye_material.emission = Color(0.56, 0.16, 0.035)
	eye_material.emission_energy_multiplier = 0.7

	var body_mesh := SphereMesh.new()
	body_mesh.radius = 0.48
	body_mesh.height = 0.92
	body_mesh.radial_segments = 10
	body_mesh.rings = 6
	var body := MeshInstance3D.new()
	body.mesh = body_mesh
	body.material_override = coat
	body.position = Vector3(0.0, 0.88, 0.12)
	body.scale = Vector3(1.0, 0.78, 1.55)
	_body_root.add_child(body)

	var shoulder_mesh := SphereMesh.new()
	shoulder_mesh.radius = 0.34
	shoulder_mesh.height = 0.70
	shoulder_mesh.radial_segments = 9
	shoulder_mesh.rings = 5
	var shoulders := MeshInstance3D.new()
	shoulders.mesh = shoulder_mesh
	shoulders.material_override = ridge
	shoulders.position = Vector3(0.0, 0.98, -0.37)
	shoulders.scale = Vector3(1.15, 0.85, 1.0)
	_body_root.add_child(shoulders)

	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.29
	head_mesh.height = 0.42
	head_mesh.radial_segments = 9
	head_mesh.rings = 5
	head.mesh = head_mesh
	head.material_override = coat
	head.position = Vector3(0.0, 1.10, -0.67)
	head.scale = Vector3(0.92, 0.86, 1.25)
	_body_root.add_child(head)

	var muzzle_mesh := SphereMesh.new()
	muzzle_mesh.radius = 0.16
	muzzle_mesh.height = 0.18
	muzzle_mesh.radial_segments = 8
	muzzle_mesh.rings = 4
	var muzzle := MeshInstance3D.new()
	muzzle.mesh = muzzle_mesh
	muzzle.material_override = muzzle_material
	muzzle.position = Vector3(0.0, 0.98, -0.98)
	_body_root.add_child(muzzle)

	for side in [-1.0, 1.0]:
		var ear_mesh := CylinderMesh.new()
		ear_mesh.top_radius = 0.0
		ear_mesh.bottom_radius = 0.11
		ear_mesh.height = 0.27
		ear_mesh.radial_segments = 6
		var ear := MeshInstance3D.new()
		ear.mesh = ear_mesh
		ear.material_override = coat
		ear.position = Vector3(side * 0.19, 1.38, -0.60)
		ear.rotation.z = deg_to_rad(side * -12.0)
		_body_root.add_child(ear)

		var eye_mesh := SphereMesh.new()
		eye_mesh.radius = 0.055
		eye_mesh.height = 0.07
		eye_mesh.radial_segments = 7
		eye_mesh.rings = 4
		var eye := MeshInstance3D.new()
		eye.mesh = eye_mesh
		eye.material_override = eye_material
		eye.position = Vector3(side * 0.22, 1.18, -0.86)
		_body_root.add_child(eye)

	_tail_pivot = Node3D.new()
	_tail_pivot.position = Vector3(0.0, 0.91, 0.82)
	_body_root.add_child(_tail_pivot)
	var tail_mesh := CapsuleMesh.new()
	tail_mesh.radius = 0.095
	tail_mesh.height = 0.72
	tail_mesh.radial_segments = 7
	var tail := MeshInstance3D.new()
	tail.mesh = tail_mesh
	tail.material_override = coat
	tail.position = Vector3(0.0, 0.0, 0.34)
	tail.rotation.x = deg_to_rad(68.0)
	_tail_pivot.add_child(tail)

	for index in range(4):
		var pivot := Node3D.new()
		pivot.position = Vector3(-0.30 if index % 2 == 0 else 0.30, 0.74, -0.43 if index < 2 else 0.48)
		_body_root.add_child(pivot)
		var leg_mesh := CapsuleMesh.new()
		leg_mesh.radius = 0.105
		leg_mesh.height = 0.56
		leg_mesh.radial_segments = 7
		var leg := MeshInstance3D.new()
		leg.mesh = leg_mesh
		leg.material_override = coat
		leg.position.y = -0.25
		pivot.add_child(leg)
		_leg_pivots.append(pivot)
