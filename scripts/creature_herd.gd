extends Node

const ALARM_RADIUS := 26.0

var _members: Array[Node3D] = []


func register_creature(creature: Node3D) -> void:
	if is_instance_valid(creature) and not _members.has(creature):
		_members.append(creature)


func unregister_creature(creature: Node3D) -> void:
	_members.erase(creature)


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
