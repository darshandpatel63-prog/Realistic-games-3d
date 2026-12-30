extends Node

const ALARM_RADIUS := 26.0

var _members: Array[Node3D] = []
var _food_sources: Array[Node3D] = []


func register_creature(creature: Node3D) -> void:
	if is_instance_valid(creature) and not _members.has(creature):
		_members.append(creature)


func unregister_creature(creature: Node3D) -> void:
	_members.erase(creature)


func register_food_source(food_source: Node3D) -> void:
	if is_instance_valid(food_source) and not _food_sources.has(food_source):
		_food_sources.append(food_source)


func unregister_food_source(food_source: Node3D) -> void:
	_food_sources.erase(food_source)


func find_nearest_food(species_id: String, origin: Vector3, max_distance: float) -> Node3D:
	var nearest: Node3D
	var nearest_distance := max_distance
	var valid_sources: Array[Node3D] = []
	for source in _food_sources:
		if not is_instance_valid(source):
			continue
		valid_sources.append(source)
		if not source.has_method("can_feed") or not source.has_method("is_available"):
			continue
		if not bool(source.call("can_feed", species_id)) or not bool(source.call("is_available")):
			continue
		var distance := source.global_position.distance_to(origin)
		if distance <= nearest_distance:
			nearest = source
			nearest_distance = distance
	_food_sources = valid_sources
	return nearest


func find_nearest_prey(origin: Vector3, max_distance: float) -> Node3D:
	var nearest: Node3D
	var nearest_distance := max_distance
	var valid_members: Array[Node3D] = []
	for member in _members:
		if not is_instance_valid(member):
			continue
		valid_members.append(member)
		if not member.has_method("is_available_prey") or not member.has_method("receive_predator_attack"):
			continue
		if not bool(member.call("is_available_prey")):
			continue
		var distance := member.global_position.distance_to(origin)
		if distance <= nearest_distance:
			nearest = member
			nearest_distance = distance
	_members = valid_members
	return nearest


func broadcast_alarm(source: Node3D, threat_position: Vector3) -> void:
	if not is_instance_valid(source):
		return

	for member in _members:
		if not is_instance_valid(member) or member == source:
			continue
		if member.global_position.distance_to(source.global_position) > ALARM_RADIUS:
			continue
		if member.has_method("receive_herd_alarm"):
			member.call("receive_herd_alarm", threat_position)


func get_member_count() -> int:
	var valid_members: Array[Node3D] = []
	for member in _members:
		if is_instance_valid(member):
			valid_members.append(member)
	_members = valid_members
	return _members.size()


func get_food_source_count() -> int:
	var valid_sources: Array[Node3D] = []
	for source in _food_sources:
		if is_instance_valid(source):
			valid_sources.append(source)
	_food_sources = valid_sources
	return _food_sources.size()
