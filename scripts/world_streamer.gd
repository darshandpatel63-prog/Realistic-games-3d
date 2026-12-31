extends Node3D

const ResourceNodeScript = preload("res://scripts/resource_node.gd")
const RenewableGatherableScript = preload("res://scripts/renewable_gatherable.gd")
const FishingSpotScript = preload("res://scripts/fishing_spot.gd")
const FruitTreeScript = preload("res://scripts/fruit_tree.gd")
const WildlifeBirdScript = preload("res://scripts/wildlife_bird.gd")
const CreatureAgentScript = preload("res://scripts/creature_agent.gd")
const CreatureHerdScript = preload("res://scripts/creature_herd.gd")
const CreatureFoodPatchScript = preload("res://scripts/creature_food_patch.gd")
const CreaturePredatorScript = preload("res://scripts/creature_predator.gd")

@export var chunk_size: float = 64.0
@export_range(1, 4, 1) var active_radius: int = 2
@export_range(1, 5, 1) var unload_padding: int = 1
@export_range(9, 65, 8) var near_resolution: int = 33
@export_range(9, 33, 8) var far_resolution: int = 17
@export var chunks_per_frame: int = 1

var _world_source: Node3D
var _target: Node3D
var _chunks: Dictionary = {}
var _pending: Array[Vector2i] = []
var _pending_companion_transfers: Dictionary = {}
var _last_center := Vector2i(999999, 999999)
var _refresh_timer := 0.0

func setup(world_source: Node3D) -> void:
	_world_source = world_source
	# The starting camp crosses the (0, 0) chunk corner. Build every
	# surrounding terrain tile before the player is released into the world.
	# This prevents the starter settlement from appearing over the water plane
	# while neighbouring chunks are still being streamed in.
	for x in range(-1, 1):
		for z in range(-1, 1):
			_build_chunk(Vector2i(x, z), near_resolution)
	_last_center = Vector2i.ZERO

func set_target(target: Node3D) -> void:
	_target = target
	for chunk_value in _chunks.values():
		var chunk := chunk_value as Node3D
		if not is_instance_valid(chunk):
			continue
		for child in chunk.get_children():
			if child.has_method("set_player_target"):
				child.call("set_player_target", _target)
	_refresh_streaming(true)

func _process(delta: float) -> void:
	if not is_instance_valid(_target):
		return
	_refresh_timer -= delta
	if _refresh_timer <= 0.0:
		_refresh_timer = 0.22
		var center := _world_to_chunk(_target.global_position)
		if center != _last_center:
			_refresh_streaming(false)
	for i in range(chunks_per_frame):
		if _pending.is_empty():
			break
		var coordinate: Vector2i = _pending.pop_front()
		if not _chunks.has(coordinate):
			var distance := maxi(abs(coordinate.x - _last_center.x), abs(coordinate.y - _last_center.y))
			var resolution := near_resolution if distance <= 1 else far_resolution
			_build_chunk(coordinate, resolution)
	_service_pending_companion_transfers()

func _world_to_chunk(position: Vector3) -> Vector2i:
	return Vector2i(floori(position.x / chunk_size), floori(position.z / chunk_size))

func _refresh_streaming(force: bool) -> void:
	if not is_instance_valid(_target):
		return
	var center := _world_to_chunk(_target.global_position)
	if not force and center == _last_center:
		return
	_last_center = center
	_pending.clear()
	for x in range(center.x - active_radius, center.x + active_radius + 1):
		for z in range(center.y - active_radius, center.y + active_radius + 1):
			var coordinate := Vector2i(x, z)
			if not _chunks.has(coordinate):
				_pending.append(coordinate)
	_pending.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var da := maxi(abs(a.x - center.x), abs(a.y - center.y))
		var db := maxi(abs(b.x - center.x), abs(b.y - center.y))
		return da < db
	)
	var remove_list: Array[Vector2i] = []
	for key in _chunks.keys():
		var coordinate: Vector2i = key
		if abs(coordinate.x - center.x) > active_radius + unload_padding or abs(coordinate.y - center.y) > active_radius + unload_padding:
			remove_list.append(coordinate)
	for coordinate in remove_list:
		var chunk: Node3D = _chunks[coordinate]
		if _chunk_has_waiting_companion_transfer(chunk):
			continue
		chunk.queue_free()
		_chunks.erase(coordinate)

func _build_chunk(coordinate: Vector2i, resolution: int) -> void:
	var origin_x := float(coordinate.x) * chunk_size
	var origin_z := float(coordinate.y) * chunk_size
	var base_world_size := float(_world_source.get("world_size")) if _world_source.get("world_size") != null else 0.0
	var base_half_size := base_world_size * 0.5
	var covered_by_base_terrain := (
		base_world_size > 0.0
		and origin_x >= -base_half_size - 0.001
		and origin_z >= -base_half_size - 0.001
		and origin_x + chunk_size <= base_half_size + 0.001
		and origin_z + chunk_size <= base_half_size + 0.001
	)

	var chunk := Node3D.new()
	chunk.name = "TerrainChunk_%d_%d" % [coordinate.x, coordinate.y]
	chunk.position = Vector3(origin_x, 0.0, origin_z)

	# The initial world already has a complete terrain mesh and collider.
	# Do not stack duplicate chunk surfaces over it (which caused missing-looking
	# ground and unreliable movement around the four-way spawn seam). Beyond the
	# base terrain boundary, streamed chunks build their own mesh and collider.
	if not covered_by_base_terrain:
		var vertices := PackedVector3Array()
		var normals := PackedVector3Array()
		var colors := PackedColorArray()
		var uvs := PackedVector2Array()
		var indices := PackedInt32Array()
		var step := chunk_size / float(resolution - 1)
		for z_index in range(resolution):
			for x_index in range(resolution):
				var local_x := float(x_index) * step
				var local_z := float(z_index) * step
				var world_x := origin_x + local_x
				var world_z := origin_z + local_z
				var height := float(_world_source.call("get_height", world_x, world_z))
				vertices.append(Vector3(local_x, height, local_z))
				var left := float(_world_source.call("get_height", world_x - 0.8, world_z))
				var right := float(_world_source.call("get_height", world_x + 0.8, world_z))
				var back := float(_world_source.call("get_height", world_x, world_z - 0.8))
				var front := float(_world_source.call("get_height", world_x, world_z + 0.8))
				var normal := Vector3(left - right, 1.9, back - front).normalized()
				normals.append(normal)
				colors.append(_world_source.call("_terrain_color", height, normal, world_x, world_z))
				uvs.append(Vector2(float(x_index) / float(resolution - 1), float(z_index) / float(resolution - 1)))

		for z_index in range(resolution - 1):
			for x_index in range(resolution - 1):
				var a := z_index * resolution + x_index
				var b := a + 1
				var c := a + resolution
				var d := c + 1
				indices.append_array(PackedInt32Array([a, c, b, b, c, d]))

		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_INDEX] = indices
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var material := StandardMaterial3D.new()
		material.vertex_color_use_as_albedo = true
		material.roughness = 0.96
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		mesh.surface_set_material(0, material)
		var visual := MeshInstance3D.new()
		visual.mesh = mesh
		visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		chunk.add_child(visual)

		var faces := PackedVector3Array()
		for index in indices:
			faces.append(vertices[index])
		var shape := ConcavePolygonShape3D.new()
		shape.set_faces(faces)
		shape.backface_collision = true
		var body := StaticBody3D.new()
		body.name = "ChunkCollision"
		var collision := CollisionShape3D.new()
		collision.shape = shape
		body.add_child(collision)
		chunk.add_child(body)

	_create_chunk_nature(chunk, coordinate)
	_create_chunk_wildlife(chunk, coordinate)
	_create_chunk_resources(chunk, coordinate)
	_create_chunk_gatherables(chunk, coordinate)
	_create_chunk_fishing_spots(chunk, coordinate)
	_create_chunk_fruit_trees(chunk, coordinate)
	_create_chunk_creatures(chunk, coordinate)
	add_child(chunk)
	_chunks[coordinate] = chunk


func _create_chunk_nature(chunk: Node3D, coordinate: Vector2i) -> void:
	if not is_instance_valid(_world_source):
		return
	if not _world_source.has_method("get_chunk_nature_spawns"):
		return

	var assets: Dictionary = _world_source.call("get_nature_assets")
	var nature_data: Dictionary = _world_source.call("get_chunk_nature_spawns", coordinate, chunk_size)
	var tree_spawns: Array[Dictionary] = nature_data.get("trees", [])
	var rock_spawns: Array = nature_data.get("rocks", [])

	var pine_trees: Array[Dictionary] = []
	var broadleaf_trees: Array[Dictionary] = []
	var trunk_mesh: Mesh = assets.get("trunk")
	for tree in tree_spawns:
		if not tree is Dictionary:
			continue
		var species := str(tree.get("species", "broadleaf"))
		if species == "pine":
			pine_trees.append(tree)
		else:
			broadleaf_trees.append(tree)

	_add_tree_instances(chunk, "ChunkTreeTrunks", trunk_mesh, tree_spawns, "trunk")
	_add_tree_instances(
		chunk,
		"ChunkPineCrowns",
		assets.get("pine_crown"),
		pine_trees,
		"crown"
	)
	_add_tree_instances(
		chunk,
		"ChunkBroadleafCrowns",
		assets.get("broadleaf_crown"),
		broadleaf_trees,
		"crown"
	)
	_add_rock_instances(chunk, assets.get("rock"), rock_spawns)


func _add_tree_instances(
	chunk: Node3D,
	node_name: String,
	mesh: Mesh,
	spawns: Array[Dictionary],
	instance_type: String
) -> void:
	if spawns.is_empty() or not is_instance_valid(mesh):
		return

	var multi_mesh := MultiMesh.new()
	multi_mesh.transform_format = MultiMesh.TRANSFORM_3D
	multi_mesh.mesh = mesh
	var uses_colors := instance_type == "crown"
	multi_mesh.use_colors = uses_colors
	multi_mesh.instance_count = spawns.size()

	for i in range(spawns.size()):
		var tree: Dictionary = spawns[i]
		var position: Vector3 = tree.get("position", Vector3.ZERO)
		var tree_scale := float(tree.get("scale", 1.0))
		var tint: Color = tree.get("tint", Color(0.22, 0.38, 0.20))
		var scale_vector := Vector3.ONE * tree_scale
		var instance_position := position
		if instance_type == "trunk":
			instance_position.y += tree_scale * 0.95
		elif node_name == "ChunkPineCrowns":
			instance_position.y += tree_scale * 2.20
		else:
			instance_position.y += tree_scale * 2.08

		multi_mesh.set_instance_transform(
			i,
			Transform3D(Basis().scaled(scale_vector), instance_position)
		)
		if uses_colors:
			multi_mesh.set_instance_color(i, tint)

	var instance := MultiMeshInstance3D.new()
	instance.name = node_name
	instance.multimesh = multi_mesh
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chunk.add_child(instance)


func _add_rock_instances(chunk: Node3D, mesh: Mesh, spawns: Array) -> void:
	if spawns.is_empty() or not is_instance_valid(mesh):
		return

	var multi_mesh := MultiMesh.new()
	multi_mesh.transform_format = MultiMesh.TRANSFORM_3D
	multi_mesh.mesh = mesh
	multi_mesh.instance_count = spawns.size()

	for i in range(spawns.size()):
		var rock: Dictionary = spawns[i]
		var position: Vector3 = rock.get("position", Vector3.ZERO)
		var scale_vector: Vector3 = rock.get("scale", Vector3.ONE)
		multi_mesh.set_instance_transform(
			i,
			Transform3D(Basis().scaled(scale_vector), position)
		)

	var instance := MultiMeshInstance3D.new()
	instance.name = "ChunkProceduralRocks"
	instance.multimesh = multi_mesh
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chunk.add_child(instance)


func _create_chunk_wildlife(chunk: Node3D, coordinate: Vector2i) -> void:
	if not is_instance_valid(_world_source):
		return
	if not _world_source.has_method("get_chunk_wildlife_spawns"):
		return

	var spawns: Array = _world_source.call("get_chunk_wildlife_spawns", coordinate, chunk_size)
	var audio_controller: Node = _world_source.call("get_wildlife_audio")
	for spawn in spawns:
		if not spawn is Dictionary:
			continue
		var bird_id := str(spawn.get("id", ""))
		if bird_id.is_empty():
			continue

		var bird = WildlifeBirdScript.new()
		bird.name = "WildlifeBird_%s" % bird_id.replace(":", "_")
		bird.call(
			"configure",
			bird_id,
			spawn.get("position", Vector3.ZERO),
			int(spawn.get("seed", 1)),
			audio_controller
		)
		chunk.add_child(bird)



func _create_chunk_creatures(chunk: Node3D, coordinate: Vector2i) -> void:
	if not is_instance_valid(_world_source) or not _world_source.has_method("get_chunk_creature_spawns"):
		return
	var source_spawns: Array = _world_source.call("get_chunk_creature_spawns", coordinate, chunk_size)
	var spawns: Array[Dictionary] = []
	for spawn in source_spawns:
		if not spawn is Dictionary:
			continue
		var creature_id := str(spawn.get("id", ""))
		if creature_id.is_empty():
			continue
		if _world_source.has_method("is_creature_origin_suppressed") and bool(_world_source.call("is_creature_origin_suppressed", creature_id)):
			continue
		if _world_source.has_method("is_creature_tamed") and bool(_world_source.call("is_creature_tamed", creature_id)):
			continue
		if _has_live_tamed_creature(creature_id):
			continue
		spawns.append(spawn)
	if _world_source.has_method("get_chunk_transported_creature_spawns"):
		var transported_spawns: Array = _world_source.call("get_chunk_transported_creature_spawns", coordinate, chunk_size)
		for transported_spawn in transported_spawns:
			if transported_spawn is Dictionary:
				var transported_id := str(transported_spawn.get("id", ""))
				if not _has_live_tamed_creature(transported_id):
					spawns.append(transported_spawn)
	if _world_source.has_method("get_chunk_tamed_creature_spawns"):
		var companion_spawns: Array = _world_source.call("get_chunk_tamed_creature_spawns", coordinate, chunk_size)
		for companion_spawn in companion_spawns:
			if companion_spawn is Dictionary:
				var companion_id := str(companion_spawn.get("id", ""))
				if not _has_live_tamed_creature(companion_id):
					spawns.append(companion_spawn)
	if spawns.is_empty():
		return
	var herd_manager := _get_or_create_herd_manager(chunk)
	var dominant_species := str(spawns[0].get("species", "mossback"))
	var herd_center: Vector3 = spawns[0].get("local_position", Vector3.ZERO)
	for spawn in spawns:
		_spawn_creature_from_record(chunk, spawn, herd_manager)
	_create_chunk_food_sources(chunk, coordinate, dominant_species, herd_center, herd_manager)
	_create_chunk_predators(chunk, coordinate, herd_manager)


func _get_or_create_herd_manager(chunk: Node3D) -> Node:
	var existing := chunk.get_node_or_null("CreatureHerdCoordinator")
	if is_instance_valid(existing):
		return existing
	var herd_manager = CreatureHerdScript.new()
	herd_manager.name = "CreatureHerdCoordinator"
	chunk.add_child(herd_manager)
	return herd_manager


func _spawn_creature_from_record(chunk: Node3D, spawn: Dictionary, herd_manager: Node) -> Node3D:
	var creature_id := str(spawn.get("id", ""))
	if creature_id.is_empty():
		return null
	var node_name := "Creature_%s" % creature_id.replace(":", "_")
	var existing := chunk.get_node_or_null(NodePath(node_name))
	if is_instance_valid(existing):
		return existing as Node3D
	var creature = CreatureAgentScript.new()
	creature.name = node_name
	creature.call("configure", creature_id, spawn.get("local_position", Vector3.ZERO), int(spawn.get("seed", 1)), _world_source, _target, str(spawn.get("species", "mossback")), herd_manager)
	chunk.add_child(creature)
	return creature


func spawn_transported_creature(record: Dictionary) -> bool:
	if record.is_empty() or not record.has("release_position"):
		return false
	var release_position: Vector3 = record.get("release_position", Vector3.ZERO)
	var coordinate := _world_to_chunk(release_position)
	if not _chunks.has(coordinate):
		return true
	var chunk := _chunks[coordinate] as Node3D
	if not is_instance_valid(chunk):
		return false
	var herd_manager := _get_or_create_herd_manager(chunk)
	var spawn := {
		"id": str(record.get("id", "")),
		"species": str(record.get("species_id", "mossback")),
		"seed": int(hash(str(record.get("id", "")))) & 0x7fffffff,
		"local_position": chunk.to_local(release_position)
	}
	return is_instance_valid(_spawn_creature_from_record(chunk, spawn, herd_manager))

func _has_live_tamed_creature(creature_id: String) -> bool:
	if creature_id.is_empty() or not is_inside_tree():
		return false
	for candidate in get_tree().get_nodes_in_group("interactable"):
		if candidate.has_method("get_wildlife_id") and candidate.has_method("is_tamed"):
			if str(candidate.call("get_wildlife_id")) == creature_id and bool(candidate.call("is_tamed")):
				return true
	return false


func _chunk_has_waiting_companion_transfer(chunk: Node3D) -> bool:
	for companion_value in _pending_companion_transfers.values():
		var companion := companion_value as Node3D
		if is_instance_valid(companion) and companion.get_parent() == chunk:
			return true
	return false


func transfer_tamed_companion(companion: Node3D) -> bool:
	if not is_instance_valid(companion) or not companion.has_method("is_tamed") or not bool(companion.call("is_tamed")):
		return false
	var creature_id := str(companion.call("get_wildlife_id"))
	if creature_id.is_empty():
		return false
	var destination_coordinate := _world_to_chunk(companion.global_position)
	var destination_value = _chunks.get(destination_coordinate)
	var destination_chunk: Node3D = null
	if destination_value is Node3D:
		destination_chunk = destination_value
	if not is_instance_valid(destination_chunk):
		if not _pending.has(destination_coordinate):
			_pending.push_front(destination_coordinate)
		_pending_companion_transfers[creature_id] = companion
		if is_instance_valid(_world_source) and _world_source.has_method("update_tamed_creature_position"):
			_world_source.call("update_tamed_creature_position", creature_id, companion.global_position)
		return false

	if companion.get_parent() == destination_chunk:
		_pending_companion_transfers.erase(creature_id)
		if is_instance_valid(_world_source) and _world_source.has_method("update_tamed_creature_position"):
			_world_source.call("update_tamed_creature_position", creature_id, companion.global_position)
		return true

	var saved_global_transform := companion.global_transform
	var source_chunk := companion.get_parent() as Node3D
	if is_instance_valid(source_chunk):
		source_chunk.remove_child(companion)
	destination_chunk.add_child(companion)
	companion.global_transform = saved_global_transform
	companion.call("set_chunk_context", _get_or_create_herd_manager(destination_chunk))
	if companion.has_method("set_player_target"):
		companion.call("set_player_target", _target)
	if is_instance_valid(_world_source) and _world_source.has_method("update_tamed_creature_position"):
		_world_source.call("update_tamed_creature_position", creature_id, companion.global_position)
	_pending_companion_transfers.erase(creature_id)
	return true


func _service_pending_companion_transfers() -> void:
	var pending_ids: Array = _pending_companion_transfers.keys()
	for creature_id_value in pending_ids:
		var creature_id := str(creature_id_value)
		var companion := _pending_companion_transfers.get(creature_id) as Node3D
		if not is_instance_valid(companion):
			_pending_companion_transfers.erase(creature_id)
			continue
		transfer_tamed_companion(companion)


func _create_chunk_predators(chunk: Node3D, coordinate: Vector2i, herd_manager: Node) -> void:
	if not is_instance_valid(_world_source):
		return
	if not _world_source.has_method("get_chunk_predator_spawns"):
		return

	var spawns: Array = _world_source.call("get_chunk_predator_spawns", coordinate, chunk_size)
	for spawn in spawns:
		if not spawn is Dictionary:
			continue
		var predator_id := str(spawn.get("id", ""))
		if predator_id.is_empty():
			continue
		var predator = CreaturePredatorScript.new()
		predator.name = "Predator_%s" % predator_id.replace(":", "_")
		predator.call(
			"configure",
			predator_id,
			spawn.get("local_position", Vector3.ZERO),
			int(spawn.get("seed", 1)),
			herd_manager,
			_world_source
		)
		chunk.add_child(predator)


func _create_chunk_food_sources(
	chunk: Node3D,
	coordinate: Vector2i,
	species_id: String,
	herd_center: Vector3,
	herd_manager: Node
) -> void:
	if not is_instance_valid(_world_source):
		return
	if not _world_source.has_method("get_chunk_food_spawns"):
		return

	var spawns: Array = _world_source.call(
		"get_chunk_food_spawns",
		coordinate,
		chunk_size,
		species_id,
		herd_center
	)
	for spawn in spawns:
		if not spawn is Dictionary:
			continue
		var food_id := str(spawn.get("id", ""))
		if food_id.is_empty():
			continue
		var food_patch = CreatureFoodPatchScript.new()
		food_patch.call(
			"configure",
			food_id,
			str(spawn.get("kind", "grass")),
			herd_manager
		)
		food_patch.position = spawn.get("local_position", Vector3.ZERO)
		chunk.add_child(food_patch)

func _create_chunk_resources(chunk: Node3D, coordinate: Vector2i) -> void:
	if not is_instance_valid(_world_source):
		return
	if not _world_source.has_method("get_chunk_resource_spawns"):
		return

	var spawns: Array = _world_source.call("get_chunk_resource_spawns", coordinate, chunk_size)
	for spawn in spawns:
		if not spawn is Dictionary:
			continue
		var resource_id := str(spawn.get("id", ""))
		if resource_id.is_empty():
			continue
		var resource_node = ResourceNodeScript.new()
		resource_node.call(
			"configure",
			resource_id,
			str(spawn.get("kind", "iron_ore")),
			str(spawn.get("label", "Iron Ore")),
			int(spawn.get("amount", 1)),
			_world_source
		)
		resource_node.position = spawn.get("local_position", Vector3.ZERO)
		chunk.add_child(resource_node)

func _create_chunk_gatherables(chunk: Node3D, coordinate: Vector2i) -> void:
	if not is_instance_valid(_world_source) or not _world_source.has_method("get_chunk_gatherable_spawns"):
		return
	var spawns: Array = _world_source.call("get_chunk_gatherable_spawns", coordinate, chunk_size)
	for spawn in spawns:
		if not spawn is Dictionary:
			continue
		var gatherable_id := str(spawn.get("id", ""))
		if gatherable_id.is_empty():
			continue
		var gatherable = RenewableGatherableScript.new()
		gatherable.call(
			"configure",
			gatherable_id,
			str(spawn.get("kind", "wild_food")),
			str(spawn.get("label", "Forage")),
			int(spawn.get("amount", 1)),
			int(spawn.get("cooldown", 240)),
			_world_source
		)
		gatherable.position = spawn.get("local_position", Vector3.ZERO)
		chunk.add_child(gatherable)



func _create_chunk_fishing_spots(chunk: Node3D, coordinate: Vector2i) -> void:
	if not is_instance_valid(_world_source) or not _world_source.has_method("get_chunk_fishing_spawns"):
		return
	var spawns: Array = _world_source.call("get_chunk_fishing_spawns", coordinate, chunk_size)
	for spawn in spawns:
		if not spawn is Dictionary:
			continue
		var fishing_id := str(spawn.get("id", ""))
		if fishing_id.is_empty():
			continue
		var fishing_spot = FishingSpotScript.new()
		fishing_spot.call(
			"configure",
			fishing_id,
			int(spawn.get("amount", 2)),
			int(spawn.get("cooldown", 300)),
			_world_source
		)
		fishing_spot.position = spawn.get("local_position", Vector3.ZERO)
		chunk.add_child(fishing_spot)


func _create_chunk_fruit_trees(chunk: Node3D, coordinate: Vector2i) -> void:
	if not is_instance_valid(_world_source) or not _world_source.has_method("get_chunk_fruit_tree_spawns"):
		return
	var spawns: Array = _world_source.call("get_chunk_fruit_tree_spawns", coordinate, chunk_size)
	for spawn in spawns:
		if not spawn is Dictionary:
			continue
		var tree_id := str(spawn.get("id", ""))
		if tree_id.is_empty():
			continue
		var fruit_tree = FruitTreeScript.new()
		fruit_tree.name = "FruitTree_%s" % tree_id.replace(":", "_")
		fruit_tree.call(
			"configure",
			tree_id,
			str(spawn.get("label", "Wild Fruit")),
			spawn.get("fruit_color", Color(0.72, 0.12, 0.10)),
			int(spawn.get("amount", 2)),
			int(spawn.get("cooldown", 420)),
			_world_source
		)
		fruit_tree.position = spawn.get("local_position", Vector3.ZERO)
		chunk.add_child(fruit_tree)


func get_loaded_chunk_count() -> int:
	return _chunks.size()

func get_pending_chunk_count() -> int:
	return _pending.size()
