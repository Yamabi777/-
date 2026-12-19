class_name Vehicle
extends VehicleBody3D
## Автомобиль Lada Granta (импортная модель, fallback — процедурная CarModel): VehicleBody3D + 4 VehicleWheel3D, фары, камера, звук и управление.

const GEAR_RATIO := 26.0

var spec: Dictionary = {}
var title: String = "Лада Гранта"
var model_name: String = "granta"
var using_granta: bool = false
var using_rio: bool = false
var top_speed_kmh: float = 120.0
var engine_power: float = 6500.0
var brake_strength: float = 30.0
var model_wheels: Array = []
var color_idx: int = 0
var accessible: bool = false
var driver: Player = null
var lights_on: bool = false
var lights_env: EnvironmentController = null
var car_len: float = CarModel.L
var car_width: float = CarModel.W
var wheel_radius: float = CarModel.WHEEL_R
var cam_mode: int = 0
var cam: Camera3D
var steering_wheel: Node3D
var wheels: Array = []
var head_mat: StandardMaterial3D
var tail_mat: StandardMaterial3D
var paint_mat: StandardMaterial3D
var headspots: Array = []
var engine_player: AudioStreamPlayer3D
var tire_player: AudioStreamPlayer3D
var horn_cooldown: float = 0.0
var sound_cooldown: float = 0.0
var brake_cd: float = 0.0
var enter_lock: float = 0.0
var _cam_pos: Vector3 = Vector3.ZERO
var _cam_inited: bool = false
# --- сетевой режим: 4 места (0 — водитель, 1–3 — пассажиры), синхронизация чужих машин ---
var net: NetManager = null
var net_id: int = -1
var seats: Array = [-1, -1, -1, -1]
var local_passenger: Player = null
var _remote_driven: bool = false
var _net_target: Transform3D = Transform3D.IDENTITY
var _net_target_valid: bool = false
var _net_vel: Vector3 = Vector3.ZERO
var _net_steer: float = 0.0


var _prev_roll: float = 0.0
var _anti_roll_t: float = 0.0


func free_seat_count() -> int:
	var c := 0
	for i in 4:
		if i < seats.size() and int(seats[i]) == -1:
			c += 1
	return c


func has_free_seat() -> bool:
	return free_seat_count() > 0


func get_exit_point(seat: int) -> Vector3:
	var side := -1.0 if seat in [0, 2] else 1.0
	var lz := 0.30 if seat < 2 else 0.80
	var flat_basis := Basis(Vector3.UP, global_rotation.y)
	var out_pos := Vector3(global_position.x, maxf(global_position.y, 0.04), global_position.z) + flat_basis * Vector3(side * (car_width * 0.5 + 0.68), 0.02, lz)
	out_pos.y = maxf(out_pos.y, 0.05)
	return out_pos


func set_local_passenger(p: Player) -> void:
	local_passenger = p
	cam_mode = 0
	_cam_inited = false
	if cam != null:
		cam.current = true


func clear_local_passenger() -> void:
	local_passenger = null
	if driver == null and cam != null:
		cam.current = false


func play_horn() -> void:
	Sfx.play_3d(self, "car_horn", Vector3(0.0, 0.7, -car_len * 0.5), -3.0, randf_range(0.97, 1.03), 60.0)


func state_dict() -> Dictionary:
	var owner_id := 1
	if net != null:
		owner_id = net.my_id
	return {
		"id": owner_id, "v": net_id, "p": global_position,
		"q": global_transform.basis.get_rotation_quaternion(),
		"lv": linear_velocity, "l": lights_on, "st": steering,
	}


func apply_net_state(st: Dictionary) -> void:
	if net == null or not net.is_online():
		return
	if int(seats[0]) == net.my_id:
		return
	var p: Vector3 = st.get("p", global_position)
	var q: Quaternion = st.get("q", global_transform.basis.get_rotation_quaternion())
	_net_target = Transform3D(Basis(q), p)
	if not _net_target_valid:
		global_transform = _net_target
		_net_target_valid = true
	_net_vel = st.get("lv", Vector3.ZERO)
	_net_steer = float(st.get("st", 0.0))
	var lights := bool(st.get("l", false))
	if lights != lights_on:
		_set_lights(lights)


func setup(spot: Dictionary, w: int, col_idx: int, deco: bool = true) -> void:
	name = "Vehicle_%s" % str(spot.get("name", "car"))
	title = str(spot.get("name", "Лада Гранта"))
	using_rio = String(spot.get("model", "granta")) == "rio"
	top_speed_kmh = 120.0
	engine_power = 6500.0
	brake_strength = 30.0
	if using_rio:
		model_name = "rio"
		car_len = CarRio.L
		car_width = CarRio.W
		wheel_radius = CarRio.WHEEL_R
		top_speed_kmh = 200.0
		engine_power = 19000.0
		brake_strength = 44.0
	else:
		model_name = "granta"
		car_len = CarModel.L
		car_width = CarModel.W
		wheel_radius = CarModel.WHEEL_R
	color_idx = col_idx
	accessible = not deco
	# физика
	collision_layer = 4
	# 1 — мир, 2 — игрок; слой 8 (гуляющие NPC и животные) не блокирует машину на дороге
	collision_mask = 1 | 2
	mass = 1120.0
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0.0, 0.28, 0.0)
	continuous_cd = true
	can_sleep = false
	linear_damp = 0.03
	angular_damp = 1.2
	freeze = true
	_apply_physics_mats()
	_build_collision()

	var pal: Array = CarRio.COLORS if using_rio else CarModel.COLORS
	var color_val: Color = pal[clampi(col_idx, 0, pal.size() - 1)]
	var parts: Dictionary = {}
	if using_rio:
		using_granta = false
		parts = CarRio.build(self, color_val)
	else:
		parts = CarGranta.build(self, color_val)
		using_granta = not parts.is_empty()
		if not using_granta:
			parts = CarModel.build(self, color_val)
	head_mat = parts.get("head_mat") as StandardMaterial3D
	tail_mat = parts.get("tail_mat") as StandardMaterial3D
	paint_mat = parts.get("paint_mat") as StandardMaterial3D
	steering_wheel = parts.get("steering_wheel") as Node3D
	model_wheels = parts.get("wheels", [])

	_build_wheels()
	if accessible:
		contact_monitor = true
		max_contacts_reported = 4
		_build_camera()
		_build_lights()
		_build_audio()
		add_to_group("vehicles")
		body_entered.connect(_on_body_entered)

	var yaw_v := float(spot.get("yaw", 0.0))
	global_transform = Transform3D(Basis(Vector3.UP, yaw_v), Vector3(float(spot["x"]), 0.04, float(spot["z"])))
	if not accessible:
		set_physics_process(false)
		set_process(false)


func _apply_physics_mats() -> void:
	var pm := PhysicsMaterial.new()
	pm.friction = 0.7
	pm.bounce = 0.04
	physics_material_override = pm


func _build_collision() -> void:
	var lower := BoxShape3D.new()
	lower.size = Vector3(car_width - 0.04, 0.66, car_len - 0.08)
	var cs1 := CollisionShape3D.new()
	cs1.name = "LowerShape"
	cs1.shape = lower
	cs1.position = Vector3(0.0, 0.55, 0.0)
	add_child(cs1)
	var cab := BoxShape3D.new()
	cab.size = Vector3(car_width - 0.34, 0.46, 2.0)
	var cs2 := CollisionShape3D.new()
	cs2.name = "CabinShape"
	cs2.shape = cab
	cs2.position = Vector3(0.0, 1.14, 0.35)
	add_child(cs2)


func _build_wheels() -> void:
	var positions: Array
	var w_radius: float = CarModel.WHEEL_R
	var w_rest: float = CarModel.WHEEL_REST
	if using_rio:
		w_radius = CarRio.WHEEL_R
		w_rest = CarRio.WHEEL_REST
		positions = [
			Vector3(-CarRio.TRACK_X, CarRio.CONN_Y, CarRio.FRONT_AXLE_Z),
			Vector3(CarRio.TRACK_X, CarRio.CONN_Y, CarRio.FRONT_AXLE_Z),
			Vector3(-CarRio.TRACK_X, CarRio.CONN_Y, CarRio.REAR_AXLE_Z),
			Vector3(CarRio.TRACK_X, CarRio.CONN_Y, CarRio.REAR_AXLE_Z),
		]
	else:
		positions = [
			Vector3(-CarModel.TRACK_X, CarModel.CONN_Y, CarModel.FRONT_AXLE_Z),
			Vector3(CarModel.TRACK_X, CarModel.CONN_Y, CarModel.FRONT_AXLE_Z),
			Vector3(-CarModel.TRACK_X, CarModel.CONN_Y, CarModel.REAR_AXLE_Z),
			Vector3(CarModel.TRACK_X, CarModel.CONN_Y, CarModel.REAR_AXLE_Z),
		]
	var wheel_mesh: ArrayMesh = CarModel.make_wheel_mesh()
	for i in 4:
		var wnode := VehicleWheel3D.new()
		wnode.name = "Wheel_%d" % i
		wnode.position = positions[i]
		wnode.wheel_radius = w_radius
		wnode.wheel_rest_length = w_rest
		wnode.wheel_friction_slip = 3.4
		wnode.wheel_roll_influence = 0.08
		wnode.suspension_travel = 0.24
		wnode.suspension_stiffness = 92.0
		wnode.suspension_max_force = 36000.0
		wnode.damping_compression = 2.6
		wnode.damping_relaxation = 3.2
		wnode.use_as_traction = true
		wnode.use_as_steering = i < 2
		add_child(wnode)
		wheels.append(wnode)
		if not using_granta and not using_rio:
			# у импортной Granta колёса — родные узлы модели (см. CarGranta); процедурный диск только для fallback
			var wmi := MeshInstance3D.new()
			wmi.name = "WheelMesh_%d" % i
			wmi.mesh = wheel_mesh
			wmi.rotation_degrees = Vector3(0.0, 0.0, 90.0)
			wmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			wnode.add_child(wmi)


func _build_camera() -> void:
	cam = Camera3D.new()
	cam.name = "VehicleCamera"
	cam.fov = 70.0
	cam.near = 0.16
	cam.far = 3400.0
	cam.top_level = true
	cam.current = false
	add_child(cam)


func _build_lights() -> void:
	for sx in [-1.0, 1.0]:
		var sxf := float(sx)
		var sp := SpotLight3D.new()
		sp.name = "Headlight_%s" % ("L" if sxf < 0.0 else "R")
		sp.position = Vector3(sxf * 0.46, 0.69, -2.07)
		sp.rotation_degrees = Vector3(-5.0, 0.0, sxf * 4.0)
		sp.light_color = Color(1.0, 0.93, 0.80)
		sp.light_energy = 4.6
		sp.spot_range = 44.0
		sp.spot_angle = 34.0
		sp.spot_attenuation = 0.9
		sp.shadow_enabled = false
		sp.visible = false
		add_child(sp)
		headspots.append(sp)


func _build_audio() -> void:
	engine_player = AudioStreamPlayer3D.new()
	engine_player.name = "EngineSound"
	engine_player.stream = Sfx.stream("car_engine_loop", true)
	engine_player.volume_db = -80.0
	engine_player.max_distance = 55.0
	engine_player.unit_size = 6.0
	add_child(engine_player)
	tire_player = AudioStreamPlayer3D.new()
	tire_player.name = "TireSound"
	tire_player.stream = Sfx.stream("tire_loop", true)
	tire_player.volume_db = -80.0
	tire_player.max_distance = 45.0
	tire_player.unit_size = 5.0
	add_child(tire_player)


func set_driver(p: Player) -> void:
	if driver != null:
		return
	driver = p
	enter_lock = 0.35
	_remote_driven = false
	_net_target_valid = false
	freeze = false
	sleeping = false
	can_sleep = false
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	_prev_roll = 0.0
	engine_force = 0.0
	brake = 0.0
	steering = 0.0
	cam_mode = 0
	_cam_inited = false
	if cam != null:
		cam.current = true
	Sfx.play_3d(self, "car_door", Vector3.ZERO, -3.0, 1.0, 25.0)
	if engine_player != null and engine_player.stream != null:
		engine_player.volume_db = -13.0
		if not engine_player.playing:
			engine_player.play()
	if tire_player != null and tire_player.stream != null:
		tire_player.volume_db = -40.0
		if not tire_player.playing:
			tire_player.play()


func exit_vehicle() -> void:
	if driver == null:
		return
	var p := driver
	var exit_pos := get_exit_point(0)
	driver = null
	_remote_driven = false
	_net_target_valid = false
	freeze = true
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	engine_force = 0.0
	brake = 0.0
	steering = 0.0
	if cam != null:
		cam.current = false
	if engine_player != null:
		engine_player.volume_db = -80.0
		engine_player.stop()
	if tire_player != null:
		tire_player.volume_db = -80.0
		tire_player.stop()
	if headspots.size() > 0:
		_set_lights(false)
	if net != null and net.is_online():
		net.send_vehicle_state(state_dict())
	Sfx.play_3d(self, "car_door", Vector3.ZERO, -3.0, 1.0, 25.0)
	p.on_vehicle_exit(self, exit_pos)


func _set_lights(on: bool) -> void:
	lights_on = on
	for sp in headspots:
		var sl := sp as SpotLight3D
		if sl != null:
			sl.visible = on
	if head_mat != null:
		head_mat.emission_energy_multiplier = 3.2 if on else 0.10
	if tail_mat != null:
		tail_mat.emission_energy_multiplier = 1.9 if on else 0.22


func get_speed_kmh_signed() -> float:
	return (-global_transform.basis.z.dot(linear_velocity)) * 3.6


func get_speed_kmh() -> float:
	return absf(get_speed_kmh_signed())


func _physics_process(delta: float) -> void:
	if driver == null:
		return
	enter_lock = maxf(0.0, enter_lock - delta)
	sound_cooldown = maxf(0.0, sound_cooldown - delta)
	var modal_open := driver.hud_owns_input()
	# короткая блокировка выхода: иначе то же нажатие F, что посадило героя, в этом же кадре его и высаживает
	if enter_lock <= 0.0 and Input.is_action_just_pressed("enter_vehicle") and not modal_open:
		if net != null and net.is_online():
			enter_lock = 0.5
			net.request_vehicle_exit(net_id)
		else:
			exit_vehicle()
		return
	if not modal_open and Input.is_action_just_pressed("lights"):
		_set_lights(not lights_on)
		if net != null and net.is_online():
			net.send_vehicle_state(state_dict())
	if not modal_open and Input.is_action_just_pressed("camera_toggle"):
		cam_mode = (cam_mode + 1) % 3
		_cam_inited = false

	var steering_in := 0.0 if modal_open else Input.get_axis("move_right", "move_left")
	var fwd_speed := -global_transform.basis.z.dot(linear_velocity)
	var spd_kmh := fwd_speed * 3.6
	var steer_limit := lerpf(1.0, 0.24, clampf(absf(spd_kmh) / 100.0, 0.0, 1.0))
	var max_steer := deg_to_rad(32.0) * steer_limit
	steering = move_toward(steering, steering_in * max_steer, delta * 2.5)

	var throttle := 0.0 if modal_open else Input.get_action_strength("move_forward")
	var back := 0.0 if modal_open else Input.get_action_strength("move_back")
	var eforce := 0.0
	var brk := 0.0
	var power := engine_power
	var top_ms := top_speed_kmh / 3.6
	if throttle > 0.05:
		if fwd_speed < -0.8:
			brk = brake_strength * throttle
		else:
			var lim_span := 8.0 if using_rio else 2.0
			var lim := clampf(1.0 - fwd_speed / (top_ms + lim_span), 0.0, 1.0)
			eforce = -power * throttle * lim
	elif back > 0.05:
		if fwd_speed > 0.8:
			brk = brake_strength * back
		else:
			var lim_r := clampf(1.0 - absf(fwd_speed) / 10.0, 0.0, 1.0)
			eforce = power * 0.62 * back * lim_r
	else:
		brk = 1.4
	if not modal_open and Input.is_action_pressed("jump"):
		brk = maxf(brk, maxf(48.0, brake_strength * 1.5))
	engine_force = eforce
	brake = brk

	# анти-крен: противодействуем наклону кузова вокруг продольной оси (лево/право),
	# чтобы машина не переворачивалась на поворотах и кочках
	var right := global_transform.basis.x
	var up_y := global_transform.basis.y.y
	var roll := asin(clampf(right.y, -1.0, 1.0))
	if up_y < 0.0:
		roll = (PI - absf(roll)) * (1.0 if roll >= 0.0 else -1.0)
	var droll := (roll - _prev_roll) / maxf(delta, 0.0001)
	_prev_roll = roll
	var spd_k := clampf(absf(spd_kmh) / 100.0, 0.0, 1.0)
	var anti := (-roll * 6800.0 - droll * 2200.0) * (1.0 + spd_k * 0.5)
	if absf(roll) > 0.20:
		anti += -roll * 14000.0
	apply_torque(global_transform.basis.z * anti)
	# страховка от затяжного крена: гасим вращение вокруг продольной оси, если кузов наклонился сильно
	if absf(roll) > 0.16:
		var av := angular_velocity
		var roll_rate := av.dot(global_transform.basis.z)
		angular_velocity = av - global_transform.basis.z * roll_rate * clampf(delta * 2.0, 0.0, 0.5)

	if steering_wheel != null:
		steering_wheel.rotation.z = lerp_angle(steering_wheel.rotation.z, -steering * 2.6, clampf(delta * 10.0, 0.0, 1.0))
	_update_model_wheels(steering, fwd_speed, delta)

	# --- сбивание прохожих при движении ---
	if absf(spd_kmh) > 10.0 and is_inside_tree():
		var car_pos := global_position
		var hit_vel := linear_velocity
		for n in get_tree().get_nodes_in_group("npc_walkers"):
			var w := n as NpcWalker
			if w == null or w.ko_active or w._car_hit_cd > 0.0:
				continue
			var d_xz := Vector2(w.global_position.x - car_pos.x, w.global_position.z - car_pos.z)
			if d_xz.length_squared() < 2.15 * 2.15 and absf(w.global_position.y - car_pos.y) < 1.8:
				var forward_dir := -global_transform.basis.z
				var push := hit_vel + forward_dir * 4.0
				w.hit_by_vehicle(push, absf(spd_kmh))

	if engine_player != null and engine_player.stream != null:
		var rpm_f := clampf(absf(spd_kmh) / top_speed_kmh, 0.0, 1.0)
		engine_player.pitch_scale = 0.72 + rpm_f * 0.85 + (0.22 if throttle > 0.1 else 0.0)
		engine_player.volume_db = -14.0 + rpm_f * 5.0 + (2.0 if throttle > 0.1 else 0.0)
	if tire_player != null and tire_player.stream != null:
		var tf := clampf((absf(spd_kmh) - 6.0) / maxf(60.0, top_speed_kmh * 0.55), 0.0, 1.0)
		tire_player.pitch_scale = 0.8 + tf * 0.6
		tire_player.volume_db = -34.0 + tf * 18.0
	brake_cd -= delta
	if Input.is_action_pressed("jump") and absf(spd_kmh) > 22.0 and brake_cd <= 0.0:
		brake_cd = 0.55
		Sfx.play_3d(self, "brake_squeak", Vector3.ZERO, -6.0, randf_range(0.95, 1.05), 30.0)
	horn_cooldown -= delta
	if not modal_open and Input.is_action_pressed("horn") and horn_cooldown <= 0.0:
		horn_cooldown = 0.55
		play_horn()
		if net != null and net.is_online():
			net.send_vehicle_horn(net_id)


func _update_model_wheels(steer: float, fwd_speed: float, delta: float) -> void:
	# передние колёса поворачиваются вместе с рулём, все четыре — крутятся по скорости
	var spin_dir := 1.0 if using_granta else -1.0
	for w in model_wheels:
		var d: Dictionary = w
		var st := d.get("steer") as Node3D
		if bool(d.get("front", false)) and st != null:
			st.rotation.y = steer
		var sp := d.get("spin") as Node3D
		if sp != null:
			sp.rotation.x = wrapf(sp.rotation.x + spin_dir * fwd_speed * delta / wheel_radius, -PI, PI)


func _process(delta: float) -> void:
	if net != null and net.is_online() and _remote_driven and _net_target_valid:
		var k := 1.0 - exp(-16.0 * delta)
		global_transform = global_transform.interpolate_with(_net_target, k)
		var fwd_spd := -global_transform.basis.z.dot(_net_vel)
		_update_model_wheels(_net_steer, fwd_spd, delta)
		if steering_wheel != null:
			steering_wheel.rotation.z = lerp_angle(steering_wheel.rotation.z, -_net_steer * 2.6, clampf(delta * 10.0, 0.0, 1.0))
		var spd_kmh := absf(fwd_spd) * 3.6
		if engine_player != null and engine_player.stream != null:
			if not engine_player.playing:
				engine_player.play()
			var rpm_f := clampf(spd_kmh / top_speed_kmh, 0.0, 1.0)
			engine_player.pitch_scale = 0.72 + rpm_f * 0.85
			engine_player.volume_db = -24.0 + rpm_f * 6.0
		if tire_player != null and tire_player.stream != null:
			var tf := clampf((spd_kmh - 6.0) / maxf(60.0, top_speed_kmh * 0.55), 0.0, 1.0)
			if not tire_player.playing:
				tire_player.play()
			tire_player.volume_db = -40.0 + tf * 16.0
	if (driver == null and local_passenger == null) or cam == null:
		return
	var gt := global_transform
	var target_pos := Vector3.ZERO
	var look_pos := Vector3.ZERO
	match cam_mode:
		0:
			target_pos = gt * Vector3(0.0, 2.35, 5.85)
			look_pos = gt * Vector3(0.0, 1.05, -1.8)
		1:
			target_pos = gt * Vector3(0.0, 4.2, 10.6)
			look_pos = gt * Vector3(0.0, 0.95, -0.4)
		_:
			# вид с капота: у Granta окна — непрозрачные синие панели, из салона обзора нет
			target_pos = gt * Vector3(0.0, 1.16, -0.95)
			look_pos = gt * Vector3(0.0, 0.95, -12.0)
	if not _cam_inited:
		_cam_pos = target_pos
		_cam_inited = true
	else:
		var k := 1.0 - exp(-8.0 * delta)
		_cam_pos = _cam_pos.lerp(target_pos, k)
	cam.global_position = _cam_pos
	if cam_mode == 2:
		cam.global_transform = Transform3D(gt.basis, target_pos).looking_at(look_pos, Vector3.UP)
	else:
		cam.look_at(look_pos, Vector3.UP)


func _on_body_entered(body: Node) -> void:
	if driver == null or body == self:
		return
	var other_v := body as VehicleBody3D
	var impact := linear_velocity.length()
	if other_v != null:
		impact = (linear_velocity - other_v.linear_velocity).length()
	if impact > 3.5 and sound_cooldown <= 0.0:
		sound_cooldown = 0.6
		Sfx.play_3d(self, "collision", Vector3.ZERO, -2.0, randf_range(0.9, 1.1), 45.0)
