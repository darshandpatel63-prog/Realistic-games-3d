extends Node3D

enum Behavior { GRAZE, ROAM, FLEE, SEEK_FOOD, EAT, FOLLOW, STAY }

const CHUNK_EDGE := 64.0

@export_range(5.0, 30.0, 1.0) var alert_radius: float = 14.0
@export_range(2.0, 8.0, 0.2) var flee_speed: float = 4.8
@export_range(0.5, 3.0, 0.1) var roam_speed: float = 1.15

var wildlife_id := ""
var _world: Node
var _player_target: Node3D
var _herd_controller: Node
var _species_id := "mossback"
var _species_name := "Mossback"
var _observation_range := 16.0
var _habitat_min_height := -0.1
var _habitat_max_height := 32.0
var _habitat_min_temperature := 7.0
var _habitat_max_temperature := 31.0
var _habitat_min_moisture := 0.22
var _habitat_max_slope := 4.2
var _rng := RandomNumberGenerator.new()
var _home_position := Vector3.ZERO
var _roam_target := Vector3.ZERO
var _state := Behavior.GRAZE
var _state_timer := 2.0
var _food_target: Node3D
var _hunger := 0.42
var _food_search_timer := 4.0
var _health := 3.0
var _bond_progress := 0
var _bond_required := 2
var _calm_timer := 0.0
var _is_tamed := false
var _companion_stays := false
var _training_level := 0
var _transfer_retry_timer := 0.0
var _is_dead := false
var _bond_marker: MeshInstance3D
var _clock := 0.0
var _gait_phase := 0.0
var _body_root: Node3D
var _head_pivot: Node3D
var _tail_pivot: Node3D
var _leg_pivots: Array[Node3D] = []


func configure(
	id: String,
	home_position: Vector3,
	seed: int,
	world_source: Node,
	player_target: Node3D,
	species_id: String = "mossback",
	herd_controller: Node = null
) -> void:
	wildlife_id = id
	_home_position = home_position
	_rng.seed = seed
	_world = world_source
	_player_target = player_target
	_herd_controller = herd_controller
	_apply_species_profile(species_id)
	_gait_phase = _rng.randf_range(0.0, TAU)
	_state_timer = _rng.randf_range(1.5, 4.0)
	_hunger = _rng.randf_range(0.35, 0.52)
	_food_search_timer = _rng.randf_range(3.0, 6.0)


func _apply_species_profile(species_id: String) -> void:
	_species_id = species_id if species_id == "ridgehorn" else "mossback"
	if _species_id == "ridgehorn":
		_species_name = "Ridgehorn"
		_bond_required = 3
		_observation_range = 20.0
		alert_radius = 18.0
		flee_speed = 6.1
		roam_speed = 1.35
		_habitat_min_height = 12.0
		_habitat_max_height = 48.0
		_habitat_min_temperature = 2.0
		_habitat_max_temperature = 24.0
		_habitat_min_moisture = 0.0
		_habitat_max_slope = 7.2
	else:
		_species_name = "Mossback"
		_bond_required = 2
		_observation_range = 16.0
		alert_radius = 14.0
		flee_speed = 4.8
		roam_speed = 1.15
		_habitat_min_height = -0.1
		_habitat_max_height = 32.0
		_habitat_min_temperature = 7.0
		_habitat_max_temperature = 31.0
		_habitat_min_moisture = 0.22
		_habitat_max_slope = 4.2


func set_player_target(player_target: Node3D) -> void:
	_player_target = player_target


func get_wildlife_id() -> String:
	return wildlife_id


func set_chunk_context(herd_controller: Node) -> void:
	_herd_controller = herd_controller
	var chunk := get_parent() as Node3D
	if is_instance_valid(chunk):
		_home_position = position
		_roam_target = position
	_food_target = null
	if is_instance_valid(_herd_controller) and _herd_controller.has_method("register_creature"):
		_herd_controller.call("register_creature", self)


func _ready() -> void:
	add_to_group("interactable")
	_build_visuals()
	position = _home_position
	_roam_target = _home_position
	_state = Behavior.GRAZE
	if is_instance_valid(_world) and _world.has_method("is_creature_tamed"):
		_is_tamed = bool(_world.call("is_creature_tamed", wildlife_id))
	if _is_tamed:
		_bond_progress = _bond_required
		if _world.has_method("get_creature_training_level"):
			_training_level = clampi(int(_world.call("get_creature_training_level", wildlife_id)), 0, 2)
		if _world.has_method("get_tamed_creature_record"):
			var companion_record: Dictionary = _world.call("get_tamed_creature_record", wildlife_id)
			_companion_stays = bool(companion_record.get("stays", false))
			_state = Behavior.STAY if _companion_stays else Behavior.FOLLOW
		_apply_bonded_marker()
	if is_instance_valid(_herd_controller) and _herd_controller.has_method("register_creature"):
		_herd_controller.call("register_creature", self)


func _exit_tree() -> void:
	if _is_tamed and is_instance_valid(_world) and _world.has_method("update_tamed_creature_position"):
		_world.call("update_tamed_creature_position", wildlife_id, global_position)
		if _world.has_method("set_tamed_creature_command"):
			_world.call("set_tamed_creature_command", wildlife_id, _companion_stays)
	if is_instance_valid(_herd_controller) and _herd_controller.has_method("unregister_creature"):
		_herd_controller.call("unregister_creature", self)


func get_interaction_label() -> String:
	if _is_tamed:
		return "Ask %s to follow" % _species_name if _companion_stays else "Ask %s to stay" % _species_name
	if _bond_progress > 0 and _calm_timer > 0.0:
		return "Calm %s  /  CAPSULE to carry" % _species_name
	return "Offer Lumen Crystal to %s (%d/%d)" % [_species_name, _bond_progress, _bond_required]


func get_interaction_range() -> float:
	return _observation_range


func get_bond_progress() -> int:
	return _bond_progress


func get_required_bond_feeds() -> int:
	return _bond_required


func is_tamed() -> bool:
	return _is_tamed


func is_companion_staying() -> bool:
	return _companion_stays


func get_training_level() -> int:
	return _training_level


func get_companion_follow_speed() -> float:
	return 2.5 + float(_training_level) * 0.55


func get_companion_follow_distance() -> float:
	return 2.35 - float(_training_level) * 0.35


func get_training_label() -> String:
	if not _is_tamed:
		return ""
	if _training_level >= 2:
		return "%s TRAIL TRAINING MAX" % _species_name.to_upper()
	var next_cost := 2 if _training_level == 0 else 3
	return "Train %s  /  RANK %d  /  %d QUARTZ" % [_species_name, _training_level + 1, next_cost]


func train_companion(actor: Node) -> bool:
	if not _is_tamed or _is_dead or not is_instance_valid(_world):
		return false
	if not actor is Node3D or (actor as Node3D).global_position.distance_to(global_position) > 4.8:
		if is_instance_valid(actor) and actor.has_method("notify_capture_blocked"):
			actor.call("notify_capture_blocked", "Move within 4.8 metres to train your companion.")
		return false
	if _training_level >= 2:
		if actor.has_method("notify_companion_training_max"):
			actor.call("notify_companion_training_max", _species_name)
		return false
	var next_level := _training_level + 1
	var quartz_cost := 2 if next_level == 1 else 3
	if not actor.has_method("get_resource_count") or int(actor.call("get_resource_count", "quartz")) < quartz_cost:
		if actor.has_method("notify_companion_training_need"):
			actor.call("notify_companion_training_need", _species_name, quartz_cost)
		return false
	if not actor.has_method("consume_resource") or not bool(actor.call("consume_resource", "quartz", quartz_cost)):
		return false
	if not _world.has_method("set_creature_training_level") or not bool(_world.call("set_creature_training_level", wildlife_id, next_level)):
		if actor.has_method("notify_resource_collected"):
			actor.call("notify_resource_collected", "quartz", "Quartz", quartz_cost)
		return false
	_training_level = next_level
	if actor.has_method("notify_companion_trained"):
		actor.call("notify_companion_trained", _species_name, _training_level, quartz_cost, get_companion_follow_speed(), get_companion_follow_distance())
	return true


func is_available_prey() -> bool:
	return not _is_dead and not _is_tamed and _health > 0.0 and is_inside_tree()


func receive_predator_attack(predator_world_position: Vector3, damage: float = 1.0) -> void:
	if _is_dead or _is_tamed or damage <= 0.0:
		return
	_health = maxf(_health - damage, 0.0)
	if _health <= 0.0:
		_is_dead = true
		remove_from_group("interactable")
		if is_instance_valid(_body_root):
			_body_root.visible = false
		queue_free()
		return
	_food_target = null
	_set_flee_target(predator_world_position, _rng.randf_range(12.0, 16.0))


func interact(actor: Node) -> void:
	if not is_instance_valid(actor) or not is_instance_valid(_world):
		return
	if not _world.has_method("discover_creature"):
		return

	var newly_discovered := bool(_world.call("discover_creature", _species_id, _species_name))
	var total_records := int(_world.call("get_discovered_creature_count"))
	if actor.has_method("notify_creature_observed"):
		actor.call("notify_creature_observed", _species_name, newly_discovered, total_records)

	if _is_tamed:
		_companion_stays = not _companion_stays
		if _companion_stays:
			_state = Behavior.STAY
			_roam_target = position
		else:
			_state = Behavior.FOLLOW
		if is_instance_valid(_world) and _world.has_method("set_tamed_creature_command"):
			_world.call("set_tamed_creature_command", wildlife_id, _companion_stays)
		if is_instance_valid(_world) and _world.has_method("update_tamed_creature_position"):
			_world.call("update_tamed_creature_position", wildlife_id, global_position)
		if actor.has_method("notify_companion_command"):
			actor.call("notify_companion_command", _species_name, not _companion_stays)
		return

	if not actor.has_method("consume_resource") or not bool(actor.call("consume_resource", "lumen_crystal", 1)):
		if actor.has_method("notify_creature_bond_need"):
			actor.call("notify_creature_bond_need", _species_name)
		return

	_bond_progress = mini(_bond_progress + 1, _bond_required)
	_calm_timer = 12.0
	_state = Behavior.GRAZE
	_roam_target = position
	_state_timer = 2.0

	if _bond_progress >= _bond_required:
		var registered := bool(_world.call(
			"register_tamed_creature",
			wildlife_id,
			_species_id,
			_species_name,
			global_position
		))
		_is_tamed = registered or bool(_world.call("is_creature_tamed", wildlife_id))
		if _is_tamed:
			_apply_bonded_marker()
			if actor.has_method("notify_creature_bonded"):
				actor.call("notify_creature_bonded", _species_name, int(_world.call("get_tamed_creature_count")))
			return

	if actor.has_method("notify_creature_bond_progress"):
		actor.call("notify_creature_bond_progress", _species_name, _bond_progress, _bond_required)


func capture_for_transport(actor: Node) -> bool:
	if not is_instance_valid(actor) or not is_instance_valid(_world):
		return false
	if _is_dead or _is_tamed:
		if actor.has_method("notify_capture_blocked"):
			actor.call("notify_capture_blocked", "Bonded or unavailable creatures cannot be captured.")
		return false
	if not actor is Node3D or (actor as Node3D).global_position.distance_to(global_position) > 4.8:
		if actor.has_method("notify_capture_blocked"):
			actor.call("notify_capture_blocked", "Move within 4.8 metres before securing the creature.")
		return false
	if _bond_progress <= 0 or _calm_timer <= 0.0:
		if actor.has_method("notify_capture_blocked"):
			actor.call("notify_capture_blocked", "Offer a Lumen Crystal first and capture the creature while it is calm.")
		return false
	if not actor.has_method("can_carry_creature") or not bool(actor.call("can_carry_creature")):
		if actor.has_method("notify_capture_blocked"):
			actor.call("notify_capture_blocked", "Your Field Capsule is already carrying a creature.")
		return false
	if not actor.has_method("get_resource_count") or int(actor.call("get_resource_count", "quartz")) < 1:
		if actor.has_method("notify_capture_blocked"):
			actor.call("notify_capture_blocked", "The Field Capsule needs 1 Quartz to stabilize.")
		return false
	if not actor.has_method("consume_resource") or not actor.has_method("notify_creature_captured"):
		return false
	if not _world.has_method("register_captured_creature"):
		return false
	if not bool(actor.call("consume_resource", "quartz", 1)):
		return false
	var captured_position := global_position
	var registered := bool(_world.call("register_captured_creature", wildlife_id, _species_id, _species_name, captured_position))
	if not registered:
		if actor.has_method("notify_resource_collected"):
			actor.call("notify_resource_collected", "quartz", "Quartz", 1)
		if actor.has_method("notify_capture_blocked"):
			actor.call("notify_capture_blocked", "This creature is already in the Field Capsule registry.")
		return false
	actor.call("notify_creature_captured", {
		"id": wildlife_id,
		"species_id": _species_id,
		"display_name": _species_name,
		"origin_position": captured_position
	})
	remove_from_group("interactable")
	var owning_chunk := get_parent()
	if is_instance_valid(owning_chunk):
		owning_chunk.remove_child(self)
	queue_free()
	return true


func _apply_bonded_marker() -> void:
	if is_instance_valid(_bond_marker) or not is_instance_valid(_head_pivot):
		return
	var sigil_mesh := SphereMesh.new()
	sigil_mesh.radius = 0.075
	sigil_mesh.height = 0.10
	sigil_mesh.radial_segments = 8
	sigil_mesh.rings = 5
	_bond_marker = MeshInstance3D.new()
	_bond_marker.name = "BondedLumenSigil"
	_bond_marker.mesh = sigil_mesh
	var sigil_material := StandardMaterial3D.new()
	sigil_material.albedo_color = Color(0.18, 0.86, 0.96)
	sigil_material.emission_enabled = true
	sigil_material.emission = Color(0.08, 0.58, 0.82)
	sigil_material.emission_energy_multiplier = 1.25
	sigil_material.roughness = 0.28
	_bond_marker.material_override = sigil_material
	_bond_marker.position = Vector3(0.0, 0.30, -0.32)
	_head_pivot.add_child(_bond_marker)




func _process(delta: float) -> void:
	if _is_dead:
		return
	_clock += delta
	_transfer_retry_timer = maxf(_transfer_retry_timer - delta, 0.0)
	_update_behavior(delta)
	_update_animation(delta)


func _update_behavior(delta: float) -> void:
	if not is_instance_valid(_world) or not is_instance_valid(_player_target):
		return
	var chunk := get_parent() as Node3D
	if not is_instance_valid(chunk):
		return

	var player_local := chunk.to_local(_player_target.global_position)
	var distance_to_player := Vector2(
		player_local.x - position.x,
		player_local.z - position.z
	).length()

	if _is_tamed:
		_update_companion_follow(delta, chunk, player_local)
		return

	_calm_timer = maxf(_calm_timer - delta, 0.0)
	var player_is_calm := _bond_progress > 0 and _calm_timer > 0.0
	if player_is_calm and distance_to_player <= alert_radius and _state == Behavior.FLEE:
		_state = Behavior.GRAZE
		_state_timer = 1.2
		_roam_target = position

	if distance_to_player <= alert_radius and not player_is_calm:
		if _state != Behavior.FLEE:
			_food_target = null
			_set_flee_target(_player_target.global_position, _rng.randf_range(10.0, 14.0))
			if is_instance_valid(_herd_controller) and _herd_controller.has_method("broadcast_alarm"):
				_herd_controller.call("broadcast_alarm", self, _player_target.global_position)
		else:
			_state_timer = maxf(_state_timer, 0.75)
	elif _state == Behavior.FLEE:
		_state_timer -= delta
		if _state_timer <= 0.0:
			_state = Behavior.ROAM
			_choose_roam_target()
	elif _state == Behavior.EAT:
		_state_timer -= delta
		if _state_timer <= 0.0:
			_state = Behavior.GRAZE
			_state_timer = _rng.randf_range(2.0, 4.0)
	elif _state == Behavior.SEEK_FOOD:
		if not is_instance_valid(_food_target) or not bool(_food_target.call("is_available")):
			_food_target = null
			_state = Behavior.ROAM
			_food_search_timer = 5.0
			_choose_roam_target()
		else:
			_roam_target = chunk.to_local(_food_target.global_position)
			if global_position.distance_to(_food_target.global_position) <= 1.45:
				var ate_food := bool(_food_target.call("consume_for", _species_id))
				_food_target = null
				if ate_food:
					_hunger = maxf(_hunger - 0.52, 0.0)
					_state = Behavior.EAT
					_state_timer = 2.6
				else:
					_state = Behavior.ROAM
					_choose_roam_target()
			else:
				_state_timer -= delta
				if _state_timer <= 0.0:
					_food_target = null
					_state = Behavior.ROAM
					_food_search_timer = 5.0
					_choose_roam_target()
	else:
		_hunger = minf(_hunger + delta * 0.0018, 1.0)
		_food_search_timer -= delta
		if _hunger >= 0.62 and _food_search_timer <= 0.0:
			_try_find_food(chunk)
		if _state != Behavior.SEEK_FOOD:
			_state_timer -= delta
			if _state_timer <= 0.0:
				if _state == Behavior.GRAZE:
					_state = Behavior.ROAM
					_choose_roam_target()
				elif _rng.randf() < 0.58:
					_state = Behavior.GRAZE
					_state_timer = _rng.randf_range(2.0, 5.0)
				else:
					_state = Behavior.ROAM
					_choose_roam_target()

	if _state == Behavior.GRAZE or _state == Behavior.EAT:
		_update_ground_height(delta, chunk)
		return

	var direction := Vector3(_roam_target.x - position.x, 0.0, _roam_target.z - position.z)
	var distance_to_target := direction.length()
	if distance_to_target < 0.55:
		if _state == Behavior.FLEE:
			_state_timer -= delta
		elif _state == Behavior.SEEK_FOOD:
			_state_timer = minf(_state_timer, 0.25)
		else:
			_state = Behavior.GRAZE
			_state_timer = _rng.randf_range(2.0, 5.0)
		_update_ground_height(delta, chunk)
		return

	direction /= maxf(distance_to_target, 0.001)
	var speed := flee_speed if _state == Behavior.FLEE else roam_speed
	position.x = move_toward(position.x, _roam_target.x, speed * delta)
	position.z = move_toward(position.z, _roam_target.z, speed * delta)
	_update_ground_height(delta, chunk)
	var facing := atan2(-direction.x, -direction.z)
	_body_root.rotation.y = lerp_angle(_body_root.rotation.y, facing, 1.0 - exp(-6.0 * delta))


func _update_companion_follow(delta: float, chunk: Node3D, player_local: Vector3) -> void:
	var to_player := Vector3(player_local.x - position.x, 0.0, player_local.z - position.z)
	var distance := to_player.length()
	if _companion_stays:
		_state = Behavior.STAY
		_roam_target = position
		if distance > 0.1:
			var look_direction := to_player.normalized()
			var facing := atan2(-look_direction.x, -look_direction.z)
			_body_root.rotation.y = lerp_angle(_body_root.rotation.y, facing, 1.0 - exp(-6.0 * delta))
		_update_ground_height(delta, chunk)
		return
	if distance <= 3.1:
		_state = Behavior.FOLLOW
		_roam_target = position
		_update_ground_height(delta, chunk)
		_request_companion_chunk_transfer(chunk)
		return

	var desired := player_local
	if distance > 0.01:
		desired -= to_player.normalized() * get_companion_follow_distance()
	_roam_target = desired
	_state = Behavior.FOLLOW
	var direction := Vector3(_roam_target.x - position.x, 0.0, _roam_target.z - position.z)
	var remaining := direction.length()
	if remaining > 0.35:
		direction /= maxf(remaining, 0.001)
		var follow_speed := get_companion_follow_speed()
		position.x = move_toward(position.x, _roam_target.x, follow_speed * delta)
		position.z = move_toward(position.z, _roam_target.z, follow_speed * delta)
		var facing := atan2(-direction.x, -direction.z)
		_body_root.rotation.y = lerp_angle(_body_root.rotation.y, facing, 1.0 - exp(-6.0 * delta))
	_update_ground_height(delta, chunk)
	_request_companion_chunk_transfer(chunk)


func _request_companion_chunk_transfer(chunk: Node3D) -> void:
	if _transfer_retry_timer > 0.0 or not is_instance_valid(_world):
		return
	var source_coordinate := Vector2i(
		floori(chunk.global_position.x / CHUNK_EDGE),
		floori(chunk.global_position.z / CHUNK_EDGE)
	)
	var destination_coordinate := Vector2i(
		floori(global_position.x / CHUNK_EDGE),
		floori(global_position.z / CHUNK_EDGE)
	)
	if source_coordinate == destination_coordinate:
		return
	_transfer_retry_timer = 0.35
	if _world.has_method("transfer_tamed_companion"):
		_world.call("transfer_tamed_companion", self)


func _try_find_food(chunk: Node3D) -> bool:
	if is_instance_valid(_herd_controller) and _herd_controller.has_method("find_nearest_food"):
		var food_source = _herd_controller.call(
			"find_nearest_food",
			_species_id,
			global_position,
			24.0
		)
		if is_instance_valid(food_source):
			_food_target = food_source as Node3D
			_roam_target = chunk.to_local(_food_target.global_position)
			_state = Behavior.SEEK_FOOD
			_state_timer = 18.0
			return true
	_food_search_timer = _rng.randf_range(5.0, 8.0)
	return false


func _set_flee_target(threat_world_position: Vector3, flee_distance: float) -> void:
	var chunk := get_parent() as Node3D
	if not is_instance_valid(chunk):
		return
	var threat_local := chunk.to_local(threat_world_position)
	var away := Vector3(position.x - threat_local.x, 0.0, position.z - threat_local.z)
	if away.length_squared() < 0.01:
		away = Vector3(_rng.randf_range(-1.0, 1.0), 0.0, _rng.randf_range(-1.0, 1.0))
	away = away.normalized()
	_roam_target = _clamp_local_position(position + away * flee_distance)
	_food_target = null
	_state = Behavior.FLEE
	_state_timer = _rng.randf_range(2.0, 3.0)


func receive_herd_alarm(threat_world_position: Vector3) -> void:
	if _is_tamed or _state == Behavior.FLEE:
		return
	_set_flee_target(threat_world_position, _rng.randf_range(8.0, 12.0))

func _choose_roam_target() -> void:
	var chunk := get_parent() as Node3D
	if not is_instance_valid(chunk) or not is_instance_valid(_world):
		_roam_target = _home_position
		_state_timer = 2.0
		return

	var origin := chunk.global_position
	for attempt in range(8):
		var angle := _rng.randf_range(0.0, TAU)
		var radius := _rng.randf_range(4.0, 10.0)
		var candidate_x := clampf(_home_position.x + cos(angle) * radius, 7.0, CHUNK_EDGE - 7.0)
		var candidate_z := clampf(_home_position.z + sin(angle) * radius, 7.0, CHUNK_EDGE - 7.0)
		var world_x := origin.x + candidate_x
		var world_z := origin.z + candidate_z
		var ground := float(_world.call("get_height", world_x, world_z))
		if ground < _habitat_min_height or ground > _habitat_max_height:
			continue
		var temperature := float(_world.call("get_temperature_celsius", world_x, ground, world_z))
		if temperature < _habitat_min_temperature or temperature > _habitat_max_temperature:
			continue
		var moisture := 0.0
		if _world.has_method("get_moisture"):
			moisture = float(_world.call("get_moisture", world_x, world_z))
		if moisture < _habitat_min_moisture:
			continue
		var slope_x := absf(float(_world.call("get_height", world_x + 2.0, world_z)) - float(_world.call("get_height", world_x - 2.0, world_z)))
		var slope_z := absf(float(_world.call("get_height", world_x, world_z + 2.0)) - float(_world.call("get_height", world_x, world_z - 2.0)))
		if maxf(slope_x, slope_z) > _habitat_max_slope:
			continue
		_roam_target = Vector3(candidate_x, ground, candidate_z)
		_state_timer = _rng.randf_range(4.0, 8.0)
		return

	_roam_target = _home_position
	_state_timer = _rng.randf_range(2.0, 4.0)

func _clamp_local_position(value: Vector3) -> Vector3:
	return Vector3(
		clampf(value.x, 5.0, CHUNK_EDGE - 5.0),
		value.y,
		clampf(value.z, 5.0, CHUNK_EDGE - 5.0)
	)


func _update_ground_height(delta: float, chunk: Node3D) -> void:
	var origin := chunk.global_position
	var ground := float(_world.call("get_height", origin.x + position.x, origin.z + position.z))
	position.y = lerpf(position.y, ground, clampf(delta * 8.0, 0.0, 1.0))


func _build_visuals() -> void:
	_body_root = Node3D.new()
	_body_root.name = "ProceduralMossbackRig"
	add_child(_body_root)

	var ridgehorn := _species_id == "ridgehorn"
	var hide_material := StandardMaterial3D.new()
	hide_material.albedo_color = Color(0.48, 0.43, 0.34) if ridgehorn else Color(0.34, 0.30, 0.20)
	hide_material.roughness = 0.94
	var back_material := StandardMaterial3D.new()
	back_material.albedo_color = Color(0.42, 0.39, 0.32) if ridgehorn else Color(0.21, 0.30, 0.19)
	back_material.roughness = 0.98
	var muzzle_material := StandardMaterial3D.new()
	muzzle_material.albedo_color = Color(0.64, 0.58, 0.47) if ridgehorn else Color(0.49, 0.40, 0.29)
	muzzle_material.roughness = 0.9
	var eye_material := StandardMaterial3D.new()
	eye_material.albedo_color = Color(0.025, 0.02, 0.016)
	eye_material.roughness = 0.35
	var horn_material := StandardMaterial3D.new()
	horn_material.albedo_color = Color(0.78, 0.73, 0.62) if ridgehorn else Color(0.69, 0.61, 0.43)
	horn_material.roughness = 0.74

	var body_mesh := SphereMesh.new()
	body_mesh.radius = 0.48 if ridgehorn else 0.56
	body_mesh.height = 0.96 if ridgehorn else 1.05
	body_mesh.radial_segments = 10
	body_mesh.rings = 6
	var body := MeshInstance3D.new()
	body.name = "RoundedHerbivoreBody"
	body.mesh = body_mesh
	body.material_override = back_material
	body.position = Vector3(0.0, 1.05, 0.10) if ridgehorn else Vector3(0.0, 0.91, 0.10)
	body.scale = Vector3(0.96, 0.92, 1.48) if ridgehorn else Vector3(1.10, 0.78, 1.58)
	_body_root.add_child(body)

	var belly_mesh := SphereMesh.new()
	belly_mesh.radius = 0.36 if ridgehorn else 0.43
	belly_mesh.height = 0.46 if ridgehorn else 0.55
	belly_mesh.radial_segments = 9
	belly_mesh.rings = 5
	var belly := MeshInstance3D.new()
	belly.mesh = belly_mesh
	belly.material_override = hide_material
	belly.position = Vector3(0.0, 0.80, -0.02) if ridgehorn else Vector3(0.0, 0.69, -0.02)
	belly.scale = Vector3(0.90, 0.62, 1.22) if ridgehorn else Vector3(0.92, 0.56, 1.25)
	_body_root.add_child(belly)

	_head_pivot = Node3D.new()
	_head_pivot.name = "AnimatedHead"
	_head_pivot.position = Vector3(0.0, 1.34, -0.60) if ridgehorn else Vector3(0.0, 1.10, -0.60)
	_body_root.add_child(_head_pivot)

	var neck_mesh := CapsuleMesh.new()
	neck_mesh.radius = 0.16 if ridgehorn else 0.19
	neck_mesh.height = 0.78 if ridgehorn else 0.62
	neck_mesh.radial_segments = 8
	var neck := MeshInstance3D.new()
	neck.mesh = neck_mesh
	neck.material_override = hide_material
	neck.position = Vector3(0.0, 0.03, -0.12) if ridgehorn else Vector3(0.0, -0.02, -0.12)
	neck.rotation.x = deg_to_rad(-27.0) if ridgehorn else deg_to_rad(-48.0)
	_head_pivot.add_child(neck)

	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.24 if ridgehorn else 0.29
	head_mesh.height = 0.41 if ridgehorn else 0.47
	head_mesh.radial_segments = 9
	head_mesh.rings = 5
	var head := MeshInstance3D.new()
	head.mesh = head_mesh
	head.material_override = hide_material
	head.position = Vector3(0.0, 0.17, -0.27) if ridgehorn else Vector3(0.0, 0.13, -0.27)
	head.scale = Vector3(0.92, 0.94, 1.18) if ridgehorn else Vector3(0.92, 0.91, 1.12)
	_head_pivot.add_child(head)

	var muzzle_mesh := SphereMesh.new()
	muzzle_mesh.radius = 0.13 if ridgehorn else 0.16
	muzzle_mesh.height = 0.17 if ridgehorn else 0.20
	muzzle_mesh.radial_segments = 8
	muzzle_mesh.rings = 4
	var muzzle := MeshInstance3D.new()
	muzzle.mesh = muzzle_mesh
	muzzle.material_override = muzzle_material
	muzzle.position = Vector3(0.0, 0.04, -0.50)
	muzzle.scale = Vector3(1.0, 0.74, 1.2)
	_head_pivot.add_child(muzzle)

	for side in [-1.0, 1.0]:
		var ear_mesh := SphereMesh.new()
		ear_mesh.radius = 0.105
		ear_mesh.height = 0.11
		ear_mesh.radial_segments = 7
		ear_mesh.rings = 4
		var ear := MeshInstance3D.new()
		ear.mesh = ear_mesh
		ear.material_override = back_material
		ear.position = Vector3(side * 0.27, 0.31, -0.20)
		ear.scale = Vector3(1.3, 0.34, 2.1) if ridgehorn else Vector3(1.0, 0.48, 1.55)
		_head_pivot.add_child(ear)

		var eye_mesh := SphereMesh.new()
		eye_mesh.radius = 0.045
		eye_mesh.height = 0.055
		eye_mesh.radial_segments = 6
		eye_mesh.rings = 3
		var eye := MeshInstance3D.new()
		eye.mesh = eye_mesh
		eye.material_override = eye_material
		eye.position = Vector3(side * 0.255, 0.19, -0.405)
		_head_pivot.add_child(eye)

		var horn_mesh := CylinderMesh.new()
		horn_mesh.top_radius = 0.008
		horn_mesh.bottom_radius = 0.055
		horn_mesh.height = 0.48 if ridgehorn else 0.25
		horn_mesh.radial_segments = 6
		var horn := MeshInstance3D.new()
		horn.mesh = horn_mesh
		horn.material_override = horn_material
		horn.position = Vector3(side * 0.13, 0.36, -0.10) if ridgehorn else Vector3(side * 0.13, 0.36, -0.10)
		horn.rotation = Vector3(deg_to_rad(18.0), 0.0, deg_to_rad(-side * 29.0)) if ridgehorn else Vector3(0.0, 0.0, deg_to_rad(-side * 16.0))
		_head_pivot.add_child(horn)

	for side in [-1.0, 1.0]:
		for front_back in [-1.0, 1.0]:
			var leg_pivot := Node3D.new()
			leg_pivot.name = "AnimatedLeg"
			leg_pivot.position = Vector3(side * 0.29, 0.82, front_back * 0.43) if ridgehorn else Vector3(side * 0.34, 0.70, front_back * 0.48)
			_body_root.add_child(leg_pivot)
			var leg_mesh := CapsuleMesh.new()
			leg_mesh.radius = 0.095 if ridgehorn else 0.115
			leg_mesh.height = 0.78 if ridgehorn else 0.59
			leg_mesh.radial_segments = 7
			var leg := MeshInstance3D.new()
			leg.mesh = leg_mesh
			leg.material_override = hide_material
			leg.position.y = -0.34 if ridgehorn else -0.25
			leg_pivot.add_child(leg)
			var foot_mesh := SphereMesh.new()
			foot_mesh.radius = 0.12
			foot_mesh.height = 0.14
			foot_mesh.radial_segments = 7
			foot_mesh.rings = 4
			var foot := MeshInstance3D.new()
			foot.mesh = foot_mesh
			foot.material_override = muzzle_material
			foot.position = Vector3(0.0, -0.68, -0.025) if ridgehorn else Vector3(0.0, -0.51, -0.025)
			foot.scale = Vector3(1.0, 0.56, 1.25)
			leg_pivot.add_child(foot)
			_leg_pivots.append(leg_pivot)

	_tail_pivot = Node3D.new()
	_tail_pivot.name = "AnimatedTail"
	_tail_pivot.position = Vector3(0.0, 1.02, 0.85)
	_body_root.add_child(_tail_pivot)
	var tail_mesh := CapsuleMesh.new()
	tail_mesh.radius = 0.065
	tail_mesh.height = 0.40
	tail_mesh.radial_segments = 6
	var tail := MeshInstance3D.new()
	tail.mesh = tail_mesh
	tail.material_override = hide_material
	tail.position = Vector3(0.0, -0.02, 0.16)
	tail.rotation.x = deg_to_rad(-42.0)
	_tail_pivot.add_child(tail)

	for visual in _body_root.find_children("*", "MeshInstance3D", true, false):
		if visual is GeometryInstance3D:
			visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _update_animation(delta: float) -> void:
	if not is_instance_valid(_body_root):
		return
	var ridgehorn := _species_id == "ridgehorn"
	var moving := _state == Behavior.ROAM or _state == Behavior.FLEE or _state == Behavior.SEEK_FOOD or _state == Behavior.FOLLOW
	var gait_speed := (9.0 if ridgehorn else 8.0) if _state == Behavior.FLEE else (5.0 if _state == Behavior.FOLLOW else (3.2 if ridgehorn else 3.8))
	var gait_strength := 0.78 if _state == Behavior.FLEE else (0.42 if _state == Behavior.FOLLOW else 0.26)
	var gait := sin(_clock * gait_speed + _gait_phase) * gait_strength if moving else 0.0
	for index in range(_leg_pivots.size()):
		var phase_offset := 0.0 if index == 0 or index == 3 else PI
		_leg_pivots[index].rotation.x = gait * (1.0 if index < 2 else -1.0) + sin(_clock * gait_speed + _gait_phase + phase_offset) * 0.04
	var head_dip := 0.46 if _state == Behavior.EAT else (0.30 if _state == Behavior.GRAZE or _state == Behavior.SEEK_FOOD else 0.0)
	_head_pivot.rotation.x = lerpf(_head_pivot.rotation.x, head_dip, clampf(delta * 4.0, 0.0, 1.0))
	_tail_pivot.rotation.x = sin(_clock * 2.8 + _gait_phase) * 0.13
