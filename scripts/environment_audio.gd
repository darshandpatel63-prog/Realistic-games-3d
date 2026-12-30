extends Node

const SAMPLE_RATE := 16000
const LOOP_SECONDS := 3.0
const CROSSFADE_SAMPLES := 640

var _wind_player: AudioStreamPlayer
var _forest_player: AudioStreamPlayer
var _rain_player: AudioStreamPlayer
var _bird_player: AudioStreamPlayer3D
var _current_wind_db := -36.0
var _current_forest_db := -28.0
var _current_rain_db := -80.0


func _ready() -> void:
	_wind_player = _make_loop_player("WindAmbience", "wind", -36.0)
	_forest_player = _make_loop_player("ForestAmbience", "forest", -28.0)
	_rain_player = _make_loop_player("RainAmbience", "rain", -80.0)

	_bird_player = AudioStreamPlayer3D.new()
	_bird_player.name = "WildlifeCallPlayer"
	_bird_player.stream = _build_bird_chirp()
	_bird_player.volume_db = -7.0
	_bird_player.unit_size = 7.0
	_bird_player.max_distance = 42.0
	_bird_player.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	add_child(_bird_player)


func _make_loop_player(node_name: String, sound_kind: String, initial_volume: float) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = node_name
	player.stream = _build_loop_stream(sound_kind)
	player.volume_db = initial_volume
	add_child(player)
	player.play()
	return player


func update_environment(weather: String, wind_strength: float, daylight: float, delta: float) -> void:
	var wind := clampf(wind_strength, 0.0, 1.0)
	var day := clampf(daylight, 0.0, 1.0)
	var target_wind_db := lerpf(-36.0, -16.0, wind)
	var target_forest_db := lerpf(-25.0, -19.0, day) - wind * 4.0
	var target_rain_db := -80.0

	if weather == "RAIN":
		target_rain_db = -27.0
	elif weather == "STORM":
		target_rain_db = -19.0

	var blend := clampf(delta * 1.8, 0.0, 1.0)
	_current_wind_db = lerpf(_current_wind_db, target_wind_db, blend)
	_current_forest_db = lerpf(_current_forest_db, target_forest_db, blend)
	_current_rain_db = lerpf(_current_rain_db, target_rain_db, blend)
	_wind_player.volume_db = _current_wind_db
	_forest_player.volume_db = _current_forest_db
	_rain_player.volume_db = _current_rain_db


func play_bird_call(world_position: Vector3) -> void:
	if not is_instance_valid(_bird_player):
		return
	if _bird_player.playing:
		return
	_bird_player.global_position = world_position
	_bird_player.pitch_scale = randf_range(0.92, 1.08)
	_bird_player.play()


func _build_loop_stream(sound_kind: String) -> AudioStreamWAV:
	var sample_count := int(SAMPLE_RATE * LOOP_SECONDS)
	var samples := PackedFloat32Array()
	samples.resize(sample_count)
	var rng := RandomNumberGenerator.new()
	rng.seed = 67129 if sound_kind == "wind" else (88231 if sound_kind == "forest" else 119347)
	var low_state := 0.0
	var mid_state := 0.0

	for i in range(sample_count):
		var noise_value := rng.randf_range(-1.0, 1.0)
		low_state = lerpf(low_state, noise_value, 0.014)
		mid_state = lerpf(mid_state, noise_value, 0.075)
		var time := float(i) / float(SAMPLE_RATE)
		var sample := 0.0

		match sound_kind:
			"wind":
				var gust := 0.48 + 0.52 * (0.5 + 0.5 * sin(TAU * 0.23 * time))
				sample = (low_state * 0.34 + mid_state * 0.11 + noise_value * 0.025) * gust
				sample += sin(TAU * 57.0 * time) * 0.018
			"forest":
				var leaf_sway := 0.55 + 0.45 * sin(TAU * 0.31 * time)
				sample = (mid_state * 0.075 + low_state * 0.055 + noise_value * 0.018) * leaf_sway
				sample += sin(TAU * 263.0 * time) * 0.008
				sample += sin(TAU * 419.0 * time + 0.7) * 0.005
			"rain":
				sample = noise_value * 0.105 + mid_state * 0.052
				sample += sin(TAU * 311.0 * time) * 0.012
				sample += sin(TAU * 487.0 * time + 0.5) * 0.009

		samples[i] = clampf(sample, -0.28, 0.28)

	_crossfade_loop(samples)
	var bytes := PackedByteArray()
	bytes.resize(sample_count * 2)
	for i in range(sample_count):
		bytes.encode_s16(i * 2, roundi(samples[i] * 32767.0))

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = sample_count
	stream.data = bytes
	return stream


func _crossfade_loop(samples: PackedFloat32Array) -> void:
	var fade_count := mini(CROSSFADE_SAMPLES, samples.size() / 8)
	if fade_count <= 1:
		return
	var tail_start := samples.size() - fade_count
	for i in range(fade_count):
		var blend := float(i) / float(fade_count - 1)
		var tail_index := tail_start + i
		samples[tail_index] = lerpf(samples[tail_index], samples[i], blend)


func _build_bird_chirp() -> AudioStreamWAV:
	var duration := 0.42
	var sample_count := int(SAMPLE_RATE * duration)
	var bytes := PackedByteArray()
	bytes.resize(sample_count * 2)

	for i in range(sample_count):
		var time := float(i) / float(SAMPLE_RATE)
		var progress := time / duration
		var frequency_start := 1680.0
		var frequency_rise := 1120.0
		var phase := TAU * (frequency_start * time + frequency_rise * time * time / (2.0 * duration))
		var envelope := pow(sinf(PI * progress), 1.5)
		var trill := 0.72 + 0.28 * sin(TAU * 23.0 * time)
		var sample := sin(phase) * envelope * trill * 0.25
		bytes.encode_s16(i * 2, roundi(clampf(sample, -1.0, 1.0) * 32767.0))

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.loop_mode = AudioStreamWAV.LOOP_DISABLED
	stream.data = bytes
	return stream
