extends Node3D

const RiftAnchorScript = preload("res://scripts/rift_anchor.gd")
const WorldStreamerScript = preload("res://scripts/world_streamer.gd")

@export var world_seed: int = 6042026
@export var world_size: float = 260.0
@export_range(33, 193, 8) var grid_resolution: int = 129
@export_range(0, 500, 10) var tree_count: int = 165
@export_range(0, 200, 5) var rock_count: int = 62

var _height_noise: FastNoiseLite
var _detail_noise: FastNoiseLite
var _ridge_noise: FastNoiseLite
var _climate_noise: FastNoiseLite
var _world_streamer: Node3D
var _foliage_material: ShaderMaterial
var _collected_resource_ids: Dictionary = {}

func build_world() -> void:
	_configure_noise()
	_create_water()
	_create_forest()
	_create_rocks()
	_world_streamer = WorldStreamerScript.new()
	_world_streamer.name = "StreamingTerrain"
	add_child(_world_streamer)
	_world_streamer.call("setup", self)

func set_streaming_target(target: Node3D) -> void:
	if is_instance_valid(_world_streamer):
		_world_streamer.call("set_target", target)

func get_loaded_chunk_count() -> int:
	if is_instance_valid(_world_streamer):
		return int(_world_streamer.call("get_loaded_chunk_count"))
	return 0


func get_chunk_resource_spawns(coordinate: Vector2i, chunk_size: float) -> Array[Dictionary]:
	var spawns: Array[Dictionary] = []
	var rng := RandomNumberGenerator.new()
	var chunk_seed := world_seed + coordinate.x * 73856093 + coordinate.y * 19349663
	rng.seed = int(abs(chunk_seed))
	var target_count := rng.randi_range(1, 3)
	var origin_x := float(coordinate.x) * chunk_size
	var origin_z := float(coordinate.y) * chunk_size
	var attempts := 0
	var candidate_index := 0
	var valid_spawn_count := 0

	while valid_spawn_count < target_count and attempts < target_count * 16:
		attempts += 1
		var local_x := rng.randf_range(5.0, 59.0)
		var local_z := rng.randf_range(5.0, 59.0)
		var world_x := origin_x + local_x
		var world_z := origin_z + local_z
		var resource_id := "%d:%d:%d" % [coordinate.x, coordinate.y, candidate_index]
		candidate_index += 1
		if Vector2(world_x, world_z).length() < 19.0:
			continue
		if Vector2(world_x - 42.0, world_z + 52.0).length() < 11.0:
			continue

		var height := get_height(world_x, world_z)
		if height < -0.7 or height > 42.0:
			continue
		var slope_x := absf(get_height(world_x + 1.5, world_z) - get_height(world_x - 1.5, world_z))
		var slope_z := absf(get_height(world_x, world_z + 1.5) - get_height(world_x, world_z - 1.5))
		if maxf(slope_x, slope_z) > 6.5:
			continue

		var temperature := get_temperature_celsius(world_x, height, world_z)
		var roll := rng.randf()
		var resource_kind := "iron_ore"
		var display_name := "Iron Ore"
		var amount := rng.randi_range(1, 3)
		if height > 17.0 or temperature < 10.0:
			resource_kind = "quartz"
			display_name = "Quartz"
			amount = rng.randi_range(1, 2)
		elif roll > 0.88:
			resource_kind = "lumen_crystal"
			display_name = "Lumen Crystal"
			amount = 1
		elif roll > 0.64:
			resource_kind = "quartz"
			display_name = "Quartz"
			amount = rng.randi_range(1, 2)

		valid_spawn_count += 1
		if is_resource_collected(resource_id):
			continue

		spawns.append({
			"id": resource_id,
			"kind": resource_kind,
			"label": display_name,
			"amount": amount,
			"local_position": Vector3(local_x, height, local_z)
		})

	return spawns


func mark_resource_collected(resource_id: String) -> void:
	if not resource_id.is_empty():
		_collected_resource_ids[resource_id] = true


func is_resource_collected(resource_id: String) -> bool:
	return _collected_resource_ids.has(resource_id)

func _configure_noise() -> void:
	_height_noise = FastNoiseLite.new()
	_height_noise.seed = world_seed
	_height_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_height_noise.frequency = 0.007
	_height_noise.fractal_octaves = 5
	_height_noise.fractal_gain = 0.48

	_detail_noise = FastNoiseLite.new()
	_detail_noise.seed = world_seed + 17031
	_detail_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_detail_noise.frequency = 0.031
	_detail_noise.fractal_octaves = 3
	_detail_noise.fractal_gain = 0.42

	_ridge_noise = FastNoiseLite.new()
	_ridge_noise.seed = world_seed + 92177
	_ridge_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_ridge_noise.frequency = 0.0085
	_ridge_noise.fractal_octaves = 3

	_climate_noise = FastNoiseLite.new()
	_climate_noise.seed = world_seed + 335921
	_climate_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_climate_noise.frequency = 0.0017
	_climate_noise.fractal_octaves = 3
	_climate_noise.fractal_gain = 0.52

func get_temperature_celsius(world_x: float, world_y: float, world_z: float) -> float:
	var regional_heat := _climate_noise.get_noise_2d(world_x, world_z) * 8.0
	var local_variation := _detail_noise.get_noise_2d(world_x * 0.34 + 612.0, world_z * 0.34 - 241.0) * 2.0
	var altitude_cooling := maxf(world_y, 0.0) * 0.055
	return 21.5 + regional_heat + local_variation - altitude_cooling

func get_temperature_zone(world_x: float, world_y: float, world_z: float) -> String:
	var temperature := get_temperature_celsius(world_x, world_y, world_z)
	if temperature < 5.0:
		return "FROST"
	if temperature < 12.0:
		return "COLD"
	if temperature < 22.0:
		return "TEMPERATE"
	if temperature < 29.0:
		return "WARM"
	return "HOT"

func set_environment_wind(strength: float, direction: Vector2) -> void:
	if is_instance_valid(_foliage_material):
		_foliage_material.set_shader_parameter("wind_strength", clampf(strength, 0.0, 1.0))
		_foliage_material.set_shader_parameter("wind_direction", direction.normalized())

func get_height(x: float, z: float) -> float:
	var broad := _height_noise.get_noise_2d(x, z) * 12.0
	var detail := _detail_noise.get_noise_2d(x, z) * 1.65
	var ridge_value := 1.0 - absf(_ridge_noise.get_noise_2d(x, z))
	var ridges := pow(maxf(ridge_value - 0.70, 0.0), 2.0) * 48.0
	var distance_from_start := Vector2(x, z).length()
	var clearing := clampf(1.0 - distance_from_start / 27.0, 0.0, 1.0)
	return lerpf(broad + detail + ridges, 1.15 + detail * 0.18, clearing * 0.88)

func _create_terrain() -> void:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()

	var half_size := world_size * 0.5
	var step := world_size / float(grid_resolution - 1)

	for z_index in range(grid_resolution):
		for x_index in range(grid_resolution):
			var x := -half_size + float(x_index) * step
			var z := -half_size + float(z_index) * step
			var height := get_height(x, z)
			vertices.append(Vector3(x, height, z))

			var left_height := get_height(x - 1.0, z)
			var right_height := get_height(x + 1.0, z)
			var back_height := get_height(x, z - 1.0)
			var front_height := get_height(x, z + 1.0)
			var normal := Vector3(left_height - right_height, 2.4, back_height - front_height).normalized()
			normals.append(normal)
			colors.append(_terrain_color(height, normal))
			uvs.append(Vector2(float(x_index) / float(grid_resolution - 1), float(z_index) / float(grid_resolution - 1)))

	for z_index in range(grid_resolution - 1):
		for x_index in range(grid_resolution - 1):
			var a := z_index * grid_resolution + x_index
			var b := a + 1
			var c := a + grid_resolution
			var d := c + 1
			indices.append(a)
			indices.append(c)
			indices.append(b)
			indices.append(b)
			indices.append(c)
			indices.append(d)

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices

	var terrain_mesh := ArrayMesh.new()
	terrain_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)

	var terrain_material := StandardMaterial3D.new()
	terrain_material.vertex_color_use_as_albedo = true
	terrain_material.roughness = 0.96
	terrain_material.metallic = 0.0
	terrain_mesh.surface_set_material(0, terrain_material)

	var terrain_instance := MeshInstance3D.new()
	terrain_instance.name = "CodeGeneratedTerrain"
	terrain_instance.mesh = terrain_mesh
	terrain_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(terrain_instance)

	var triangle_faces := PackedVector3Array()
	for index in indices:
		triangle_faces.append(vertices[index])

	var collision := ConcavePolygonShape3D.new()
	collision.set_faces(triangle_faces)
	var static_body := StaticBody3D.new()
	static_body.name = "TerrainCollision"
	var collision_node := CollisionShape3D.new()
	collision_node.shape = collision
	static_body.add_child(collision_node)
	add_child(static_body)

func _terrain_color(height: float, normal: Vector3, world_x: float = 0.0, world_z: float = 0.0) -> Color:
	var grass := Color(0.19, 0.32, 0.19)
	var dry_grass := Color(0.39, 0.38, 0.24)
	var sand := Color(0.48, 0.41, 0.30)
	var rock := Color(0.36, 0.39, 0.39)
	var high_stone := Color(0.63, 0.66, 0.64)
	var wetland := Color(0.16, 0.29, 0.25)
	var alpine_grass := Color(0.34, 0.39, 0.34)

	var moisture := (_detail_noise.get_noise_2d(world_x * 0.72 + 190.0, world_z * 0.72 - 80.0) + 1.0) * 0.5
	var temperature := (_ridge_noise.get_noise_2d(world_x * 0.42 - 310.0, world_z * 0.42 + 120.0) + 1.0) * 0.5
	var color := grass.lerp(dry_grass, clampf((1.0 - moisture) * 0.72, 0.0, 0.72))
	color = color.lerp(wetland, clampf((moisture - 0.66) * 1.8, 0.0, 0.62))
	color = color.lerp(alpine_grass, clampf((0.42 - temperature) * 0.9, 0.0, 0.48))
	var shoreline_weight := 1.0 - clampf(absf(height + 3.8) / 2.3, 0.0, 1.0)
	color = color.lerp(sand, shoreline_weight * 0.88)
	if height > 13.0:
		color = color.lerp(high_stone, clampf((height - 13.0) / 16.0, 0.0, 0.72))
	if normal.y < 0.86:
		color = color.lerp(rock, clampf((0.86 - normal.y) * 3.2, 0.0, 0.88))
	return color

func _create_water() -> void:
	var water_mesh := PlaneMesh.new()
	water_mesh.size = Vector2(1024.0, 1024.0)
	var water_material := StandardMaterial3D.new()
	water_material.albedo_color = Color(0.07, 0.24, 0.31, 0.76)
	water_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water_material.metallic = 0.22
	water_material.roughness = 0.18
	water_mesh.material = water_material

	var water := MeshInstance3D.new()
	water.name = "GeneratedWaterPlane"
	water.mesh = water_mesh
	water.position.y = -3.8
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)

func _create_forest() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed + 480165
	var locations: Array[Vector3] = []
	var scales: Array[float] = []
	var tints: Array[Color] = []
	var attempts := 0

	while locations.size() < tree_count and attempts < tree_count * 18:
		attempts += 1
		var x := rng.randf_range(-world_size * 0.47, world_size * 0.47)
		var z := rng.randf_range(-world_size * 0.47, world_size * 0.47)
		if Vector2(x, z).length() < 17.0:
			continue
		if Vector2(x - 42.0, z + 52.0).length() < 12.0:
			continue
		var height := get_height(x, z)
		if height < -0.8 or height > 27.0:
			continue
		var slope_x := absf(get_height(x + 2.0, z) - get_height(x - 2.0, z))
		var slope_z := absf(get_height(x, z + 2.0) - get_height(x, z - 2.0))
		if maxf(slope_x, slope_z) > 5.2:
			continue
		locations.append(Vector3(x, height, z))
		scales.append(rng.randf_range(0.72, 1.34))
		tints.append(Color(
			rng.randf_range(0.72, 1.0),
			rng.randf_range(0.84, 1.0),
			rng.randf_range(0.70, 0.94)
		))

	if locations.is_empty():
		return

	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.14
	trunk_mesh.bottom_radius = 0.25
	trunk_mesh.height = 2.0
	trunk_mesh.radial_segments = 7
	var trunk_material := StandardMaterial3D.new()
	trunk_material.albedo_color = Color(0.25, 0.16, 0.095)
	trunk_material.roughness = 0.98
	trunk_mesh.material = trunk_material

	var foliage_mesh := CylinderMesh.new()
	foliage_mesh.bottom_radius = 1.28
	foliage_mesh.top_radius = 0.035
	foliage_mesh.height = 3.5
	foliage_mesh.radial_segments = 7
	var foliage_shader := Shader.new()
	foliage_shader.code = """
shader_type spatial;
render_mode cull_back;

uniform float wind_strength : hint_range(0.0, 1.0) = 0.18;
uniform vec2 wind_direction = vec2(-0.88, 0.47);

void vertex() {
	float height_weight = clamp(UV.y, 0.0, 1.0);
	float phase = TIME * 1.25 + float(INSTANCE_ID) * 0.71 + VERTEX.y * 0.8;
	float broad_sway = sin(phase) * 0.10 + cos(phase * 0.43) * 0.025;
	float gust = 0.78 + 0.22 * sin(TIME * 0.38 + float(INSTANCE_ID) * 1.9);
	VERTEX.x += broad_sway * wind_direction.x * wind_strength * gust * height_weight;
	VERTEX.z += cos(phase * 0.72) * 0.035 * wind_direction.y * wind_strength * gust * height_weight;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.92;
}
"""
	_foliage_material = ShaderMaterial.new()
	_foliage_material.shader = foliage_shader
	_foliage_material.set_shader_parameter("wind_strength", 0.18)
	_foliage_material.set_shader_parameter("wind_direction", Vector2(-0.88, 0.47))
	foliage_mesh.material = _foliage_material

	var trunks := MultiMesh.new()
	trunks.transform_format = MultiMesh.TRANSFORM_3D
	trunks.mesh = trunk_mesh
	trunks.instance_count = locations.size()

	var crowns := MultiMesh.new()
	crowns.transform_format = MultiMesh.TRANSFORM_3D
	crowns.use_colors = true
	crowns.mesh = foliage_mesh
	crowns.instance_count = locations.size()

	for i in range(locations.size()):
		var location := locations[i]
		var tree_scale := scales[i]
		var scale_vector := Vector3(tree_scale, tree_scale, tree_scale)
		trunks.set_instance_transform(i, Transform3D(
			Basis().scaled(scale_vector),
			Vector3(location.x, location.y + tree_scale * 0.95, location.z)
		))
		crowns.set_instance_transform(i, Transform3D(
			Basis().scaled(scale_vector),
			Vector3(location.x, location.y + tree_scale * 2.45, location.z)
		))
		crowns.set_instance_color(i, tints[i])

	var trunk_node := MultiMeshInstance3D.new()
	trunk_node.name = "InstancedTreeTrunks"
	trunk_node.multimesh = trunks
	add_child(trunk_node)

	var crown_node := MultiMeshInstance3D.new()
	crown_node.name = "InstancedTreeCrowns"
	crown_node.multimesh = crowns
	add_child(crown_node)

func _create_rocks() -> void:
	if rock_count <= 0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed + 731992
	var rock_mesh := SphereMesh.new()
	rock_mesh.radius = 0.75
	rock_mesh.height = 1.15
	rock_mesh.radial_segments = 8
	rock_mesh.rings = 5
	var rock_material := StandardMaterial3D.new()
	rock_material.albedo_color = Color(0.36, 0.39, 0.38)
	rock_material.roughness = 0.94
	rock_mesh.material = rock_material

	var instances := MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.mesh = rock_mesh
	var positions: Array[Vector3] = []
	var scales: Array[Vector3] = []
	var attempts := 0
	while positions.size() < rock_count and attempts < rock_count * 12:
		attempts += 1
		var x := rng.randf_range(-world_size * 0.46, world_size * 0.46)
		var z := rng.randf_range(-world_size * 0.46, world_size * 0.46)
		if Vector2(x, z).length() < 13.0:
			continue
		var height := get_height(x, z)
		if height < -1.2:
			continue
		positions.append(Vector3(x, height + 0.22, z))
		scales.append(Vector3(
			rng.randf_range(0.55, 1.5),
			rng.randf_range(0.45, 1.0),
			rng.randf_range(0.55, 1.35)
		))
	instances.instance_count = positions.size()
	for i in range(positions.size()):
		instances.set_instance_transform(i, Transform3D(Basis().scaled(scales[i]), positions[i]))

	var rock_node := MultiMeshInstance3D.new()
	rock_node.name = "InstancedProceduralRocks"
	rock_node.multimesh = instances
	add_child(rock_node)

func spawn_rift_anchor(world_position: Vector3) -> Node3D:
	var anchor = RiftAnchorScript.new()
	anchor.name = "RiftAnchor"
	add_child(anchor)
	anchor.global_position = world_position
	return anchor