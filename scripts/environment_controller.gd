class_name EnvironmentController
extends Node3D
## Небо, солнце/луна, туман, SSAO/SSR, смена дня и ночи, дождь и включение фонарей.

const SPEEDS := [1.0, 4.0, 16.0, 0.0]
const DAY_MINUTES := 9.0

var world: WorldBuilder
var env: Environment
var world_env: WorldEnvironment
var sky_mat: ProceduralSkyMaterial
var sun: DirectionalLight3D
var moon: DirectionalLight3D
var rain_particles: CPUParticles3D
var rain_player: AudioStreamPlayer
var focus_node: Node3D
var time_of_day: float = 10.2
var speed_idx: int = 0
var raining: bool = false
var _day: float = 1.0
var _night: float = 0.0
var _lamp_factor: float = 0.0
var _last_lamp_f: float = -1.0
var _last_shadow_size: int = 2048
var _env_update_acc: float = 0.0
var _elev: float = 0.5
var _fog_wave: float = 0.0


func setup(w: WorldBuilder) -> void:
	world = w
	name = "Environment"
	sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.16, 0.38, 0.78)
	sky_mat.sky_horizon_color = Color(0.72, 0.83, 0.93)
	sky_mat.sky_curve = 0.12
	sky_mat.ground_horizon_color = Color(0.62, 0.70, 0.74)
	sky_mat.ground_bottom_color = Color(0.16, 0.19, 0.16)
	sky_mat.ground_curve = 0.06
	sky_mat.sun_angle_max = 22.0
	sky_mat.sun_curve = 0.07
	sky_mat.use_debanding = true
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_128

	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 1.0
	env.ambient_light_energy = 0.85
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.0
	env.tonemap_white = 6.0
	env.ssao_enabled = true
	env.ssao_radius = 1.6
	env.ssao_intensity = 1.8
	env.ssao_power = 1.4
	env.ssr_enabled = true
	env.ssr_max_steps = 48
	env.ssr_fade_in = 0.15
	env.ssr_fade_out = 2.0
	env.ssr_depth_tolerance = 0.25
	env.glow_enabled = true
	env.glow_intensity = 0.32
	env.glow_bloom = 0.04
	env.glow_strength = 0.9
	env.glow_hdr_threshold = 1.15
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_density = 0.0019
	env.fog_light_color = Color(0.72, 0.82, 0.90)
	env.fog_light_energy = 1.0
	env.fog_sky_affect = 0.35
	env.fog_aerial_perspective = 0.35
	env.fog_sun_scatter = 0.12
	env.adjustment_enabled = true
	env.adjustment_brightness = 1.0
	env.adjustment_contrast = 1.05
	env.adjustment_saturation = 1.06

	world_env = WorldEnvironment.new()
	world_env.name = "WorldEnvironment"
	world_env.environment = env
	add_child(world_env)

	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 230.0
	sun.directional_shadow_split_1 = 0.06
	sun.directional_shadow_split_2 = 0.18
	sun.directional_shadow_split_3 = 0.42
	sun.directional_shadow_blend_splits = true
	sun.shadow_bias = 0.045
	sun.shadow_normal_bias = 1.7
	sun.light_angular_distance = 0.7
	sun.light_specular = 0.55
	add_child(sun)

	moon = DirectionalLight3D.new()
	moon.name = "Moon"
	moon.shadow_enabled = false
	moon.light_color = Color(0.55, 0.66, 0.95)
	moon.light_energy = 0.0
	moon.light_specular = 0.2
	add_child(moon)
	moon.look_at_from_position(Vector3(110, 260, -90), Vector3.ZERO, Vector3.UP)

	_build_rain()
	apply_graphics_settings()
	_apply_time(true)


func _build_rain() -> void:
	rain_particles = CPUParticles3D.new()
	rain_particles.name = "RainParticles"
	rain_particles.emitting = false
	rain_particles.visible = false
	rain_particles.amount = 1400
	rain_particles.lifetime = 0.9
	rain_particles.preprocess = 0.9
	rain_particles.local_coords = false
	rain_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain_particles.emission_box_extents = Vector3(26.0, 1.0, 26.0)
	rain_particles.direction = Vector3(0.12, -1.0, 0.06)
	rain_particles.spread = 4.0
	rain_particles.initial_velocity_min = 25.0
	rain_particles.initial_velocity_max = 34.0
	rain_particles.gravity = Vector3(2.0, -5.0, 0.4)
	rain_particles.particle_flag_align_y = true
	var drop := QuadMesh.new()
	drop.size = Vector2(0.016, 0.58)
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.albedo_color = Color(0.78, 0.86, 0.95, 0.40)
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.cull_mode = BaseMaterial3D.CULL_DISABLED
	drop.material = dm
	rain_particles.mesh = drop
	add_child(rain_particles)

	rain_player = AudioStreamPlayer.new()
	rain_player.name = "RainSound"
	rain_player.stream = _make_soft_rain_stream()
	rain_player.volume_db = -9.0
	if AudioServer.get_bus_index("Rain") >= 0:
		rain_player.bus = "Rain"
	elif AudioServer.get_bus_index("Ambience") >= 0:
		rain_player.bus = "Ambience"
	add_child(rain_player)


static func _make_soft_rain_stream() -> AudioStreamWAV:
	# Мягкий натуральный шум дождя: розовый/коричневый фильтр + лёгкие капли (без резкого шипения)
	var sr := 22050
	var dur := 6.0
	var n := int(sr * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 44019
	var b0 := 0.0
	var b1 := 0.0
	var b2 := 0.0
	var lp := 0.0
	var drop_env := 0.0
	var drop_phase := 0.0
	var drop_freq := 900.0
	var fade := int(sr * 0.25)
	for i in n:
		var white := rng.randf_range(-1.0, 1.0)
		b0 = 0.997 * b0 + white * 0.029
		b1 = 0.985 * b1 + white * 0.032
		b2 = 0.950 * b2 + white * 0.048
		var pink := (b0 + b1 + b2 + white * 0.04) * 0.45
		# мягкий low-pass чтобы убрать колючие высокие частоты
		lp += 0.16 * (pink - lp)
		# редкие тихие капли по листьям
		if rng.randf() < 0.0022:
			drop_env = rng.randf_range(0.06, 0.16)
			drop_freq = rng.randf_range(650.0, 1450.0)
		var drop := sin(drop_phase) * drop_env
		drop_phase += TAU * drop_freq / float(sr)
		drop_env *= 0.996
		var s := clampf(lp + drop * 0.28, -0.95, 0.95)
		# бесшовное зацикливание по краям
		var w := 1.0
		if i < fade:
			w = float(i) / float(fade)
		elif i > n - fade:
			w = float(n - i) / float(fade)
		var sample := int(round(s * (0.65 + 0.35 * w) * 32767.0))
		data[i * 2] = sample & 0xFF
		data[i * 2 + 1] = (sample >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sr
	wav.stereo = false
	wav.data = data
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = fade
	wav.loop_end = n - fade
	return wav


func apply_graphics_settings() -> void:
	if env == null or sun == null:
		return
	env.ssao_enabled = bool(GameSettings.get_val("ssao"))
	env.ssr_enabled = bool(GameSettings.get_val("ssr"))
	env.glow_enabled = bool(GameSettings.get_val("glow"))
	var shadow_sz := int(GameSettings.get_val("shadow_size"))
	var shadow_dist := float(GameSettings.get_val("shadow_dist"))
	sun.shadow_enabled = shadow_sz > 0
	sun.directional_shadow_max_distance = clampf(shadow_dist, 60.0, 400.0)
	if shadow_sz > 0 and shadow_sz != _last_shadow_size:
		_last_shadow_size = shadow_sz
		RenderingServer.directional_shadow_atlas_set_size(shadow_sz, true)


func toggle_rain() -> void:
	raining = not raining
	rain_particles.emitting = raining
	rain_particles.visible = raining
	if rain_player.stream != null:
		if raining and not rain_player.playing:
			rain_player.play()
		elif not raining and rain_player.playing:
			rain_player.stop()
	_apply_time(true)


func cycle_speed() -> void:
	speed_idx = (speed_idx + 1) % SPEEDS.size()


func get_speed_label() -> String:
	var s: float = SPEEDS[speed_idx]
	if s <= 0.0:
		return "время: пауза"
	if s >= 15.0:
		return "время: ×16"
	if s >= 3.0:
		return "время: ×4"
	return "время: ×1"


func get_clock_text() -> String:
	var total := int(floor(time_of_day * 60.0)) % 1440
	return "%02d:%02d" % [total / 60, total % 60]


func is_night() -> bool:
	return _night > 0.55 or _lamp_factor > 0.5


func set_time(hours: float) -> void:
	time_of_day = fposmod(hours, 24.0)
	_apply_time(true)


func _process(delta: float) -> void:
	_fog_wave += delta * 0.16
	var s: float = SPEEDS[speed_idx]
	if s > 0.0:
		time_of_day = fposmod(time_of_day + delta * s * 24.0 / (DAY_MINUTES * 60.0), 24.0)
	_env_update_acc += delta
	# Обновляем небо/туман/фонари ~10 Гц чтобы туман плавно дышал и наступал
	if _env_update_acc >= 0.10 or s >= 16.0:
		_env_update_acc = 0.0
		_apply_time(false)
	if raining and rain_particles != null:
		var fc := Vector3.ZERO
		if focus_node != null and is_instance_valid(focus_node):
			fc = focus_node.global_position
		rain_particles.global_position = fc + Vector3(0.0, 11.0, 0.0)


func _apply_time(force_lamps: bool = false) -> void:
	var phi := (time_of_day - 6.0) / 12.0 * PI
	var dir := Vector3(cos(phi), sin(phi) * 0.98, 0.42 + 0.12 * sin(phi)).normalized()
	_elev = dir.y
	var d := smoothstep(-0.06, 0.22, _elev)
	_day = d
	_night = 1.0 - d
	var dusk := clampf(1.0 - absf(_elev) / 0.26, 0.0, 1.0)
	var rain_f := 1.0 if raining else 0.0

	if _elev > 0.01:
		sun.visible = true
		sun.look_at_from_position(dir * 300.0, Vector3.ZERO, Vector3.UP)
		sun.light_color = Color(1.0, 0.96, 0.90).lerp(Color(1.0, 0.60, 0.33), dusk)
		sun.light_energy = maxf(_elev, 0.0) * 1.42 * lerpf(1.0, 0.48, rain_f) + 0.03
	else:
		sun.visible = false

	moon.visible = _night > 0.05
	moon.light_energy = _night * 0.28 * lerpf(1.0, 0.55, rain_f)

	var top := Color(0.012, 0.022, 0.06).lerp(Color(0.16, 0.38, 0.78), d)
	var hor := Color(0.035, 0.05, 0.10).lerp(Color(0.72, 0.83, 0.93), d)
	hor = hor.lerp(Color(0.98, 0.55, 0.34), dusk * 0.55 * maxf(d, 0.15))
	var gbot := Color(0.035, 0.045, 0.04).lerp(Color(0.20, 0.24, 0.18), d)
	if raining:
		top = top.lerp(Color(0.27, 0.31, 0.37), 0.62)
		hor = hor.lerp(Color(0.50, 0.53, 0.56), 0.55)
		gbot = gbot.lerp(Color(0.24, 0.26, 0.24), 0.5)
	sky_mat.sky_top_color = top
	sky_mat.sky_horizon_color = hor
	sky_mat.ground_horizon_color = hor
	sky_mat.ground_bottom_color = gbot
	sky_mat.sky_energy_multiplier = lerpf(0.42, 1.0, d) * lerpf(1.0, 0.75, rain_f)

	env.ambient_light_energy = lerpf(0.44, 1.0, d) * lerpf(1.0, 0.80, rain_f)
	env.tonemap_exposure = lerpf(1.08, 0.98, d)

	var fog_day := Color(0.72, 0.82, 0.90)
	var fog_night := Color(0.022, 0.035, 0.065)
	var fog := fog_night.lerp(fog_day, d)
	fog = fog.lerp(Color(0.98, 0.64, 0.44), dusk * 0.32)
	if raining:
		fog = fog.lerp(Color(0.48, 0.51, 0.54), 0.5)
	env.fog_light_color = fog
	var morning_mist := smoothstep(4.5, 6.2, time_of_day) * (1.0 - smoothstep(7.8, 10.2, time_of_day))
	var evening_mist := smoothstep(17.5, 19.8, time_of_day) * (1.0 - smoothstep(22.0, 23.8, time_of_day))
	var wave := 0.5 + 0.5 * sin(_fog_wave)
	var base_fog := lerpf(0.0022, 0.0012, d) + morning_mist * 0.0026 + evening_mist * 0.0018 + dusk * 0.0007
	env.fog_density = (0.0052 + 0.0014 * wave) if raining else (base_fog + 0.0006 * wave)
	env.fog_sky_affect = 0.36 + 0.28 * rain_f + 0.14 * morning_mist

	var lamp_f := clampf((0.12 - _elev) / 0.14, 0.0, 1.0)
	_lamp_factor = lamp_f
	if force_lamps or absf(lamp_f - _last_lamp_f) > 0.004:
		_last_lamp_f = lamp_f
		if world != null:
			for entry in world.lamps:
				var l: OmniLight3D = entry["light"]
				if l != null and is_instance_valid(l):
					l.light_energy = float(entry["energy"]) * lamp_f * 1.7
					l.visible = lamp_f > 0.01
		MatLib.set_night_factor(lamp_f)
