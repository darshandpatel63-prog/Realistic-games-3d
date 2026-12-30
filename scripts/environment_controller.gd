extends Node3D

const EnvironmentAudioScript = preload("res://scripts/environment_audio.gd")

signal environment_status_changed(status: String)
signal wind_changed(strength: float, direction: Vector2)

enum Weather { CLEAR, OVERCAST, RAIN, STORM }

@export_range(180.0, 2400.0, 30.0) var day_length_seconds: float = 900.0
@export_range(0.0, 1.0, 0.01) var starting_time_of_day: float = 0.30
@export var weather_seed: int = 90421

var _time_of_day: float
var _weather_rng := RandomNumberGenerator.new()
var _weather_elapsed := 0.0
var _next_weather_after := 150.0
var _weather := Weather.CLEAR
var _cloud_amount := 0.18
var _target_cloud_amount := 0.18
var _rain_strength := 0.0
var _target_rain_strength := 0.0
var _sunlight_factor := 1.0
var _target_sunlight_factor := 1.0
var _wind_strength := 0.18
var _target_wind_strength := 0.18
var _wind_direction := Vector2(-0.88, 0.47)
var _wind_signal_elapsed := 0.0
var _status_elapsed := 0.0

var _environment: Environment
var _sky_material: ProceduralSkyMaterial
var _sun: DirectionalLight3D
var _cloud_material: ShaderMaterial
var _cloud_layer: MeshInstance3D
var _rain_particles: GPUParticles3D
var _rain_process: ParticleProcessMaterial
var _follow_target: Node3D
var _world_reference: Node3D
var _audio_controller: Node
var _audio_update_elapsed := 0.0


func _ready() -> void:
	_time_of_day = starting_time_of_day
	_weather_rng.seed = weather_seed
	_create_sky_and_lighting()
	_create_cloud_layer()
	_create_rain_system()
	_audio_controller = EnvironmentAudioScript.new()
	_audio_controller.name = "ProceduralEnvironmentAudio"
	add_child(_audio_controller)
	_set_weather(Weather.CLEAR)
	_update_environment()
	environment_status_changed.emit(get_status_text())


func _process(delta: float) -> void:
	_time_of_day = fposmod(_time_of_day + delta / day_length_seconds, 1.0)
	_weather_elapsed += delta
	if _weather_elapsed >= _next_weather_after:
		_set_weather(_choose_next_weather())

	var blend := clampf(delta * 0.32, 0.0, 1.0)
	_cloud_amount = lerpf(_cloud_amount, _target_cloud_amount, blend)
	_rain_strength = lerpf(_rain_strength, _target_rain_strength, blend)
	_sunlight_factor = lerpf(_sunlight_factor, _target_sunlight_factor, blend)
	_wind_strength = lerpf(_wind_strength, _target_wind_strength, blend)
	_rain_particles.amount_ratio = _rain_strength
	_rain_process.direction = Vector3(_wind_direction.x * _wind_strength * 0.34, -1.0, _wind_direction.y * _wind_strength * 0.34)
	_update_environment()

	if is_instance_valid(_follow_target):
		var player_position := _follow_target.global_position
		_cloud_layer.global_position = Vector3(player_position.x, 88.0, player_position.z)
		_rain_particles.global_position = player_position + Vector3(0.0, 8.0, 0.0)

	_wind_signal_elapsed += delta
	if _wind_signal_elapsed >= 0.25:
		_wind_signal_elapsed = fposmod(_wind_signal_elapsed, 0.25)
		wind_changed.emit(_wind_strength, _wind_direction)

	_audio_update_elapsed += delta
	if _audio_update_elapsed >= 0.20 and is_instance_valid(_audio_controller):
		var audio_delta := _audio_update_elapsed
		_audio_update_elapsed = fposmod(_audio_update_elapsed, 0.20)
		var daylight := _smooth_range(-0.16, 0.22, sin(_time_of_day * TAU))
		_audio_controller.call("update_environment", _weather_name(), _wind_strength, daylight, audio_delta)

	_status_elapsed += delta
	if _status_elapsed >= 1.0:
		_status_elapsed = fposmod(_status_elapsed, 1.0)
		environment_status_changed.emit(get_status_text())


func set_follow_target(target: Node3D) -> void:
	_follow_target = target


func set_world_reference(world: Node3D) -> void:
	_world_reference = world


func get_audio_controller() -> Node:
	return _audio_controller


func play_bird_call(world_position: Vector3) -> void:
	if not is_instance_valid(_audio_controller):
		return
	if is_instance_valid(_follow_target):
		if _follow_target.global_position.distance_to(world_position) > 36.0:
			return
	_audio_controller.call("play_bird_call", world_position)


func get_wind_strength() -> float:
	return _wind_strength


func get_wind_direction() -> Vector2:
	return _wind_direction


func get_current_temperature() -> float:
	return _get_current_temperature()


func get_rain_strength() -> float:
	return _rain_strength


func get_solar_generation_factor() -> float:
	var daylight := _smooth_range(-0.16, 0.22, sin(_time_of_day * TAU))
	var cloud_transmission := lerpf(1.0, 0.48, _cloud_amount)
	return clampf(daylight * _sunlight_factor * cloud_transmission, 0.0, 1.0)


func get_status_text() -> String:
	var total_minutes := int(floor(_time_of_day * 1440.0))
	var hour := int(total_minutes / 60) % 24
	var minute := total_minutes % 60
	var temperature := _get_current_temperature()
	var zone := _temperature_zone_name(temperature)
	var season := str(_world_reference.call("get_current_season")) if is_instance_valid(_world_reference) and _world_reference.has_method("get_current_season") else "SPRING"
	return "%02d:%02d  |  %s  |  %s  |  %.1f°C %s  |  WIND %d%%" % [hour, minute, season, _weather_name(), temperature, zone, roundi(_wind_strength * 100.0)]


func _create_sky_and_lighting() -> void:
	_environment = Environment.new()
	_environment.background_mode = Environment.BG_SKY

	var sky := Sky.new()
	_sky_material = ProceduralSkyMaterial.new()
	_sky_material.sky_top_color = Color(0.12, 0.25, 0.40)
	_sky_material.sky_horizon_color = Color(0.69, 0.76, 0.78)
	_sky_material.ground_bottom_color = Color(0.12, 0.15, 0.13)
	_sky_material.ground_horizon_color = Color(0.48, 0.55, 0.52)
	_sky_material.sun_angle_max = 18.0
	sky.sky_material = _sky_material
	_environment.sky = sky
	_environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	_environment.ambient_light_energy = 0.72
	_environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_environment.fog_enabled = true
	_environment.fog_light_color = Color(0.66, 0.74, 0.77)
	_environment.fog_density = 0.0028

	var world_environment := WorldEnvironment.new()
	world_environment.name = "DynamicWorldEnvironment"
	world_environment.environment = _environment
	add_child(world_environment)

	_sun = DirectionalLight3D.new()
	_sun.name = "DynamicSun"
	_sun.rotation_degrees = Vector3(-42.0, -28.0, 0.0)
	_sun.light_color = Color(1.0, 0.91, 0.77)
	_sun.light_energy = 1.25
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 150.0
	add_child(_sun)


func _create_cloud_layer() -> void:
	var cloud_shader := Shader.new()
	cloud_shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform float coverage : hint_range(0.0, 1.0) = 0.84;
uniform float opacity : hint_range(0.0, 1.0) = 0.12;
uniform vec3 cloud_tint : source_color = vec3(0.82, 0.87, 0.91);

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float cloud_noise(vec2 p) {
	float result = 0.0;
	float amplitude = 0.55;
	for (int i = 0; i < 4; i++) {
		result += value_noise(p) * amplitude;
		p = p * 2.02 + vec2(13.7, 7.1);
		amplitude *= 0.5;
	}
	return result;
}

void fragment() {
	vec2 drift = vec2(TIME * 0.006, TIME * 0.0025);
	float noise_value = cloud_noise(UV * vec2(13.0, 9.0) + drift);
	float cloud_mask = smoothstep(coverage, coverage + 0.16, noise_value);
	ALBEDO = cloud_tint;
	ALPHA = cloud_mask * opacity;
}
"""
	_cloud_material = ShaderMaterial.new()
	_cloud_material.shader = cloud_shader

	var cloud_mesh := PlaneMesh.new()
	cloud_mesh.size = Vector2(900.0, 900.0)
	cloud_mesh.material = _cloud_material

	_cloud_layer = MeshInstance3D.new()
	_cloud_layer.name = "ProceduralMovingClouds"
	_cloud_layer.mesh = cloud_mesh
	_cloud_layer.position = Vector3(0.0, 88.0, 0.0)
	_cloud_layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_cloud_layer)


func _create_rain_system() -> void:
	_rain_process = ParticleProcessMaterial.new()
	_rain_process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	_rain_process.emission_box_extents = Vector3(22.0, 11.0, 22.0)
	_rain_process.direction = Vector3(-0.14, -1.0, 0.05)
	_rain_process.spread = 5.0
	_rain_process.initial_velocity_min = 22.0
	_rain_process.initial_velocity_max = 29.0
	_rain_process.gravity = Vector3(0.0, -2.0, 0.0)

	var rain_mesh := BoxMesh.new()
	rain_mesh.size = Vector3(0.025, 0.72, 0.025)
	var rain_material := StandardMaterial3D.new()
	rain_material.albedo_color = Color(0.61, 0.76, 0.88, 0.52)
	rain_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rain_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rain_mesh.material = rain_material

	_rain_particles = GPUParticles3D.new()
	_rain_particles.name = "WeatherRainParticles"
	_rain_particles.amount = 220
	_rain_particles.lifetime = 1.5
	_rain_particles.process_material = _rain_process
	_rain_particles.draw_pass_1 = rain_mesh
	_rain_particles.visibility_aabb = AABB(Vector3(-28.0, -18.0, -28.0), Vector3(56.0, 38.0, 56.0))
	_rain_particles.emitting = false
	add_child(_rain_particles)


func _choose_next_weather() -> int:
	var roll := _weather_rng.randf()
	if roll < 0.52:
		return Weather.CLEAR
	if roll < 0.78:
		return Weather.OVERCAST
	if roll < 0.96:
		return Weather.RAIN
	return Weather.STORM


func _set_weather(weather: int) -> void:
	_weather = weather
	_weather_elapsed = 0.0
	_next_weather_after = _weather_rng.randf_range(105.0, 195.0)

	match _weather:
		Weather.CLEAR:
			_target_cloud_amount = 0.16
			_target_rain_strength = 0.0
			_target_sunlight_factor = 1.0
			_target_wind_strength = 0.18
		Weather.OVERCAST:
			_target_cloud_amount = 0.60
			_target_rain_strength = 0.0
			_target_sunlight_factor = 0.78
			_target_wind_strength = 0.34
		Weather.RAIN:
			_target_cloud_amount = 0.78
			_target_rain_strength = 0.72
			_target_sunlight_factor = 0.67
			_target_wind_strength = 0.62
		Weather.STORM:
			_target_cloud_amount = 0.94
			_target_rain_strength = 1.0
			_target_sunlight_factor = 0.48
			_target_wind_strength = 1.0

	var wind_angle := _weather_rng.randf_range(0.0, TAU)
	_wind_direction = Vector2(cos(wind_angle), sin(wind_angle)).normalized()
	_rain_process.direction = Vector3(_wind_direction.x * _target_wind_strength * 0.34, -1.0, _wind_direction.y * _target_wind_strength * 0.34)
	_rain_process.spread = 4.0 + _target_cloud_amount * 6.0
	_rain_particles.emitting = _target_rain_strength > 0.05
	wind_changed.emit(_wind_strength, _wind_direction)
	environment_status_changed.emit(get_status_text())


func _update_environment() -> void:
	var sun_height := sin(_time_of_day * TAU)
	var daylight := _smooth_range(-0.16, 0.22, sun_height)
	var night_top := Color(0.008, 0.016, 0.045)
	var day_top := Color(0.12, 0.25, 0.40)
	var night_horizon := Color(0.025, 0.045, 0.09)
	var day_horizon := Color(0.69, 0.76, 0.78)

	_sun.rotation_degrees = Vector3(-sun_height * 75.0, -28.0, 0.0)
	_sun.light_color = Color(0.55, 0.66, 0.88).lerp(Color(1.0, 0.91, 0.77), daylight)
	_sun.light_energy = daylight * _sunlight_factor * 1.25
	_sky_material.sky_top_color = night_top.lerp(day_top, daylight)
	_sky_material.sky_horizon_color = night_horizon.lerp(day_horizon, daylight)
	_sky_material.ground_bottom_color = Color(0.008, 0.012, 0.025).lerp(Color(0.12, 0.15, 0.13), daylight)
	_sky_material.ground_horizon_color = Color(0.025, 0.035, 0.065).lerp(Color(0.48, 0.55, 0.52), daylight)
	_sky_material.sky_energy_multiplier = lerpf(0.50, 1.0, daylight)

	_environment.ambient_light_energy = lerpf(0.14, 0.72, daylight) * lerpf(1.0, 0.62, _cloud_amount)
	_environment.fog_light_color = night_horizon.lerp(day_horizon, daylight).lerp(Color(0.39, 0.45, 0.50), _cloud_amount * 0.42)
	_environment.fog_density = lerpf(0.0037, 0.0025, daylight) + _cloud_amount * 0.0011

	_cloud_material.set_shader_parameter("coverage", lerpf(0.89, 0.48, _cloud_amount))
	_cloud_material.set_shader_parameter("opacity", lerpf(0.08, 0.66, _cloud_amount))


func _smooth_range(edge_a: float, edge_b: float, value: float) -> float:
	var t := clampf((value - edge_a) / (edge_b - edge_a), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


func _get_current_temperature() -> float:
	if not is_instance_valid(_world_reference):
		return 20.0

	var sample_position := Vector3.ZERO
	if is_instance_valid(_follow_target):
		sample_position = _follow_target.global_position
		sample_position.y = float(_world_reference.call("get_height", sample_position.x, sample_position.z))

	var temperature := float(_world_reference.call(
		"get_temperature_celsius",
		sample_position.x,
		sample_position.y,
		sample_position.z
	))
	var daylight := _smooth_range(-0.16, 0.22, sin(_time_of_day * TAU))
	temperature += lerpf(-3.0, 3.0, daylight)

	match _weather:
		Weather.OVERCAST:
			temperature -= 0.8
		Weather.RAIN:
			temperature -= 1.8
		Weather.STORM:
			temperature -= 3.2

	return temperature


func _temperature_zone_name(temperature: float) -> String:
	if temperature < 5.0:
		return "FROST"
	if temperature < 12.0:
		return "COLD"
	if temperature < 22.0:
		return "TEMPERATE"
	if temperature < 29.0:
		return "WARM"
	return "HOT"

func _weather_name() -> String:
	match _weather:
		Weather.OVERCAST:
			return "OVERCAST"
		Weather.RAIN:
			return "RAIN"
		Weather.STORM:
			return "STORM"
		_:
			return "CLEAR"
