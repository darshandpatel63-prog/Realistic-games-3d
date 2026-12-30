extends Node3D

const ResourceNodeScript = preload("res://scripts/resource_node.gd")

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
var _last_center := Vector2i(999999, 999999)
var _refresh_timer := 0.0

func setup(world_source: Node3D) -> void:
	_world_source = world_source
	_build_chunk(Vector2i.ZERO, near_resolution)
	_last_center = Vector2i.ZERO

func set_target(target: Node3D) -> void:
	_target = target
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
		chunk.queue_free()
		_chunks.erase(coordinate)

func _build_chunk(coordinate: Vector2i, resolution: int) -> void:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var origin_x := float(coordinate.x) * chunk_size
	var origin_z := float(coordinate.y) * chunk_size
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
	mesh.surface_set_material(0, material)
	var chunk := Node3D.new()
	chunk.name = "TerrainChunk_%d_%d" % [coordinate.x, coordinate.y]
	chunk.position = Vector3(origin_x, 0.0, origin_z)
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	chunk.add_child(visual)
	var faces := PackedVector3Array()
	for index in indices:
		faces.append(vertices[index])
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	var body := StaticBody3D.new()
	body.name = "ChunkCollision"
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	chunk.add_child(body)
	_create_chunk_resources(chunk, coordinate)
	add_child(chunk)
	_chunks[coordinate] = chunk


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

func get_loaded_chunk_count() -> int:
	return _chunks.size()

func get_pending_chunk_count() -> int:
	return _pending.size()
